const {services}=require('../server/firebase.cjs');const {careers,categoryId}=require('../server/policy.cjs');
(async()=>{const {auth,db,FieldValue:F}=services();const uid=process.argv[2];if(!uid)throw new Error('Indica UID propietario');const user=await auth.getUser(uid);const staff=(await db.doc('staff/'+uid).get()).data();if(!user.emailVerified||!user.customClaims?.owner||!staff?.owner||!staff.active)throw new Error('Propietario no autorizado');
 const entries=[...careers.map(label=>['career',label]),...['interests','hobbies','reportReason'].map(t=>[t,'Otros']),...['Amistad','Relación','Estudio'].map(l=>['intention',l])];
 let added=0;
 await db.runTransaction(async tx=>{
  added=0;const existing=await tx.get(db.collection('categories'));const labels=new Set(existing.docs.map(d=>d.data().type+':'+d.data().label?.trim().toLocaleLowerCase('es')));
  entries.forEach(([type,label],order)=>{if(labels.has(type+':'+label.toLocaleLowerCase('es')))return;const id=categoryId(type,label);tx.create(db.doc('categories/'+id),{type,label,normalized:label.toLocaleLowerCase('es'),enabled:true,order:label==='Otros'?99999:order,protected:label==='Otros',updatedAt:F.serverTimestamp()});tx.create(db.doc('categoryKeys/'+id),{id});added++;});
  tx.create(db.collection('auditLogs').doc(),{actorUid:uid,action:'official_categories_seeded',targetId:'categories',source:'admin_cli',outcome:'success',timestamp:F.serverTimestamp()});
 });console.log(JSON.stringify({project:'base-af85d',added,preservedExisting:true}));await db.terminate();
})().catch(e=>{console.error(e.message);process.exitCode=1});
