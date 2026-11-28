const {randomUUID} = require('node:crypto');
const {check, can, categoryId} = require('./policy.cjs');
const {normalize} = require('./administration.cjs');

const validId = value => typeof value === 'string' && /^[a-zA-Z0-9_-]{1,160}$/.test(value);
const field = (value, name, max = 120) => {
 const text = typeof value === 'string' ? value.trim().replace(/\s+/g, ' ') : '';
 check(text.length >= 2 && text.length <= max, name+' inválido.', 400);
 return text;
};

async function readCatalog(db) {
 const [academic, preferences] = await Promise.all([
  db.collection('academicCatalog').get(),
  db.collection('categories').where('enabled','==',true).get(),
 ]);
 const entries = academic.docs.filter(d => d.get('enabled')).map(d => ({id:d.id,...d.data()}));
 const values = type => entries.filter(d => d.id.startsWith(type+'--'))
  .map(d => ({...d,id:d.id.slice(type.length+2)}));
 const options = preferences.docs.map(d => ({id:d.id,...d.data()}));
 const interests = options.filter(d => d.type === 'interests');
 const categories = options.filter(d => d.type === 'interestCategory');
 if (interests.some(d => !d.categoryId)) categories.push({id:'legacy',label:'Intereses existentes',fixed:true});
 return {departments:values('department'),universities:values('university'),offerings:values('offering'),
  hobbies:options.filter(d=>d.type==='hobbies').map(({id,label})=>({id,label})),
  categories,interests:interests.filter(d=>!d.protected).map(d => ({...d,categoryId:d.categoryId ?? 'legacy'}))};
}

async function saveCatalog(db, F, i, b) {
 check(can(i.staff,'categories'),'Permiso de catálogos requerido.',403);
 check(['university','career','category','interest'].includes(b.type),'Catálogo inválido.',400);
 check(b.id == null || validId(b.id),'Identificador inválido.',400);
 const label = field(b.label,'Nombre'), id = b.id ?? randomUUID(), now = F.serverTimestamp();
 const academic = b.type === 'university' || b.type === 'career';
 if (academic) check(validId(b.departmentId),'Departamento inválido.',400);
 if (b.type === 'career') check(validId(b.universityId),'Universidad inválida.',400);
 if (b.type === 'interest') check(validId(b.categoryId),'Categoría inválida.',400);
 return db.runTransaction(async tx => {
  const [staff, account] = await tx.getAll(db.doc('staff/'+i.uid),db.doc('users/'+i.uid));
  const actor = staff.data();
  check(actor?.active && actor.role==='administrador' && i.token.role==='administrador' && can(actor,'categories') &&
   (actor.accessVersion ?? 'initial') === (i.token.accessVersion ?? 'initial') &&
   (account.get('status') ?? 'active') === 'active','Permiso revocado.',403);
  let ref, data, old;
  if (b.type === 'university') {
   ref = db.doc('academicCatalog/university--'+id);
   const [existing, department] = await tx.getAll(ref,db.doc('academicCatalog/department--'+b.departmentId));
   old = existing.data();
   check(department.get('enabled') && (!b.id || old?.locations?.[b.departmentId]),'Departamento inválido para esta universidad.',400);
   const acronym=field(b.acronym,'Sigla',24);
   const universities=await tx.get(db.collection('academicCatalog').orderBy('__name__').startAt('university--').endAt('university--\uf8ff'));
   check(!universities.docs.some(d=>d.id!==ref.id&&[normalize(d.get('label')),normalize(d.get('acronym'))].some(v=>v===normalize(label)||v===normalize(acronym))),
    'Esta universidad ya existe. Corrige el registro existente.',409);
   data = {label,acronym,locations:old?.locations ?? {[b.departmentId]:[department.get('label')]},enabled:true};
  } else if (b.type === 'career') {
   ref = db.doc('academicCatalog/offering--'+b.universityId+'--'+b.departmentId);
   const [existing, university] = await tx.getAll(ref,db.doc('academicCatalog/university--'+b.universityId));
   const careers = existing.get('careers') ?? {};
   old = careers[id];
   check(university.get('enabled') && university.get('locations')?.[b.departmentId],'Oferta académica inválida.',400);
   check(!Object.entries(careers).some(([key,name])=>key!==id && normalize(name)===normalize(label)),'Esta carrera ya existe.',409);
   data = {careers:{...careers,[id]:label},universityId:b.universityId,departmentId:b.departmentId,enabled:true};
  } else {
   ref = db.doc('categories/'+id);
   const type = b.type === 'category' ? 'interestCategory' : 'interests';
   old = (await tx.get(ref)).data();
   check(normalize(label)!=='otros'&&(!old || old.type === type&&!old.protected),'Opción inválida.',400);
   if (b.type === 'interest' && b.categoryId !== 'legacy') {
    const category = await tx.get(db.doc('categories/'+b.categoryId));
    check(category.get('enabled') && category.get('type') === 'interestCategory','Categoría inválida.',400);
   }
   check(b.type !== 'interest' || !old || (old.categoryId ?? 'legacy')===b.categoryId,'La asociación original debe conservarse.',400);
   const options=await tx.get(db.collection('categories').where('type','==',type));
   check(!options.docs.some(d=>d.id!==id&&[d.get('label'),...(d.get('previousLabels')??[])].some(v=>normalize(v)===normalize(label))),
    'Ya existe una opción con ese nombre.',409);
   const unique=db.doc('categoryKeys/'+categoryId(type,label));
   const collision=await tx.get(unique);
   check(!collision.exists||collision.get('id')===id,'Ya existe una opción con ese nombre.',409);
   tx.set(unique,{id});
   data = {type,label,enabled:true,order:old?.order??1000,normalized:normalize(label),
    ...(b.type === 'interest' ? {categoryId:b.categoryId,previousLabels:[...new Set([...(old?.previousLabels ?? []),old?.label].filter(Boolean))]} : {})};
  }
  check(!b.id || old,'Registro no disponible.',404);
  tx.set(ref,data,{merge:true});
  tx.create(db.collection('auditLogs').doc(),{actorUid:i.uid,action:b.type+(b.id?'_updated':'_created'),targetId:id,
   reason:label,timestamp:now,outcome:'success'});
  return {id,label};
 });
}

module.exports = {readCatalog,saveCatalog};
