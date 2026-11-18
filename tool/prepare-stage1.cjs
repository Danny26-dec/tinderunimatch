const {services}=require('../server/firebase.cjs');
const {categoryId,permissions}=require('../server/policy.cjs');
const seed=require('./stage1-catalog.json');

const normalize=value=>String(value??'').normalize('NFKD').replace(/\p{M}/gu,'')
 .toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();
const catalogRows=[
 ...Object.entries(seed.departments).map(([id,label])=>['department--'+id,{label}]),
 ...seed.universities.map(({id,...fields})=>['university--'+id,fields]),
 ...seed.offerings.map(row=>['offering--'+row.universityId+'--'+row.departmentId,row]),
];
const universityNames=university=>[
 university.label,university.acronym,
 ...(university.id==='univalle'?['Universidad del Valle']:[]),
 ...(university.id==='ucb'?['Católica','Universidad Católica Boliviana']:[]),
 ...(university.id==='umss'?['San Simón']:[]),
].map(normalize);

async function migrateProfile(tx,db,ref) {
 const [profile,user,pref]=await tx.getAll(ref,db.doc('users/'+ref.id),db.doc('preferences/'+ref.id));
 if(!profile.exists||['deleting','deleted'].includes(user.get('status')))return false;
 const p=profile.data(), changes={};
 if(!Array.isArray(p.hobbies)&&Array.isArray(pref.get('hobbies')))changes.hobbies=pref.get('hobbies');
 const stored=p.university??user.get('university');
 if(!p.universityId&&stored) {
  const matches=seed.universities.filter(u=>universityNames(u).includes(normalize(stored)));
  const university=matches.length===1?matches[0]:null;
  if(university) {
   const available=Object.keys(university.locations);
   const explicit=available.find(id=>normalize(seed.departments[id])===normalize(p.department??user.get('department')));
   const departmentId=explicit??(available.length===1?available[0]:null);
   if(departmentId) {
    const offering=seed.offerings.find(o=>o.departmentId===departmentId&&o.universityId===university.id);
    const career=p.career??p.careerLabel;
    const careerId=Object.entries(offering?.careers??{}).find(([,label])=>normalize(label)===normalize(career))?.[0];
    Object.assign(changes,{departmentId,department:seed.departments[departmentId],universityId:university.id,
     ...(careerId?{careerId}:{}),legacyUniversity:stored});
   }
  }
 }
 if(!Object.keys(changes).length)return false;
 tx.update(ref,changes);
 return true;
}

async function main() {
 const apply=process.argv.includes('--apply');
 const {auth,db,FieldValue}=services();
 try {
  const stored=await db.collection('staff').get();
  const old=stored.docs.filter(d=>d.get('role')==='superadministrador'||d.get('fullAdministration')===true||d.get('owner')===true);
  const users=await Promise.all(old.map(d=>auth.getUser(d.id)));
  if(!old.some((d,index)=>d.get('owner')===true&&d.get('active')===true&&users[index].emailVerified&&!users[index].disabled&&users[index].customClaims?.owner===true)) {
   throw new Error('No se confirmó una cuenta propietaria activa.');
  }
  if(!apply) {
   const existing=await db.collection('academicCatalog').get();
   console.log({
    departments:Object.keys(seed.departments).length,
    universities:seed.universities.length,
    careers:seed.offerings.reduce((total,offer)=>total+Object.keys(offer.careers).length,0),
    hobbies:seed.hobbies.length,
    existingUniversities:existing.docs.filter(doc=>doc.id.startsWith('university--')).length,
    staff:old.length,
    preview:true,
   });
   return;
  }
  await db.runTransaction(async tx=>{
   const existing=await tx.get(db.collection('categories').where('type','==','hobbies'));
   const labels=new Set(existing.docs.map(d=>normalize(d.get('label'))));
   const catalog=await tx.getAll(...catalogRows.map(([id])=>db.doc('academicCatalog/'+id)));
   for(const [index,[id,data]] of catalogRows.entries()) {
    if(!catalog[index].exists)tx.create(db.doc('academicCatalog/'+id),{...data,enabled:true});
   }
   for(const [order,label] of [...seed.hobbies,'Otros'].entries()) {
    if(labels.has(normalize(label)))continue;
    const id=categoryId('hobbies',label);
    tx.create(db.doc('categories/'+id),{type:'hobbies',label,normalized:normalize(label),enabled:true,order,
     ...(label==='Otros'?{protected:true}:{}),updatedAt:FieldValue.serverTimestamp()});
    tx.set(db.doc('categoryKeys/'+id),{id});
   }
  });
  for(const [index,doc] of old.entries()) {
   const user=users[index];
   if(doc.get('role')==='superadministrador') {
    await db.runTransaction(async tx=>{
     const staff=await tx.get(doc.ref);
     if(staff.get('role')!=='superadministrador')return;
     const account=db.doc('users/'+doc.id);
     const current=await tx.get(account);
     tx.update(doc.ref,{role:'administrador',permissions,fullAdministration:true});
     if(current.get('role')==='superadministrador')tx.update(account,{role:'administrador'});
    });
   }
   if(user.customClaims?.role==='superadministrador') {
    await auth.setCustomUserClaims(doc.id,{...user.customClaims,role:'administrador'});
   }
  }
  let migrated=0,cursor;
  do {
   const page=db.collection('profiles').orderBy('__name__').limit(100);
   const batch=await (cursor?page.startAfter(cursor):page).get();
   for(const profile of batch.docs) {
    if(await db.runTransaction(tx=>migrateProfile(tx,db,profile.ref)))migrated++;
   }
   cursor=batch.size===100?batch.docs.at(-1):null;
  } while(cursor);
  console.log({catalog:catalogRows.length,hobbies:seed.hobbies.length,staff:old.length,profilesUpdated:migrated});
 } finally {
  await db.terminate();
 }
}

main().catch(error=>{console.error(error.message);process.exitCode=1;});
