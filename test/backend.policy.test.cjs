const {test}=require('node:test');const assert=require('node:assert/strict');const {can,profileInput,categoryId,staffInput}=require('../server/policy.cjs');
const profile={firstName:'Ana',lastName:'Flores',dob:'2000-01-01',city:'La Paz',bio:'Estudiante',gender:'Mujer',semester:1,career:'Ingenier?a de Sistemas'};
test('guardar sin ciudad conserva el valor anterior al fusionar el perfil',()=>{
 const {city,...fields}=profile;
 for(const fieldsToSave of [fields,{...fields,departmentId:'la-paz'}]){
  const update=profileInput(fieldsToSave,new Date('2026-11-14'));
  assert.equal(update.age,26);
  assert.equal(Object.hasOwn(update,'city'),false);
  assert.equal({...profile,...update}.city,city);
 }
});
test('permisos activos y revocados',()=>{assert.equal(can({role:'administrador',active:true,owner:true},'team'),true);assert.equal(can({role:'administrador',active:false,owner:true},'team'),false);assert.equal(can({role:'administrador',active:true,permissions:[]},'categories'),false);assert.equal(can(null,'team'),false);});
test('SEGURIDAD NEGATIVA: solo Administrador activo con claim exacto recibe permisos',()=>{
 const legacyRole='superadministrador';
 for(const role of [legacyRole,legacyRole.toUpperCase(),'moderador','ADMINISTRADOR'])
  assert.equal(can({role,active:true,owner:true,fullAdministration:true,permissions:['team']},'team'),false,role);
 assert.equal(can({role:'administrador',active:true,permissions:['team']},'team'),true);
});
test('fechas reales, edad mínima, semestre y género',()=>{assert.equal(profileInput(profile,new Date('2026-11-14')).age,26);for(const patch of [{dob:'2010-01-01'},{dob:'2000-02-30'},{semester:0},{semester:1.5},{gender:'otro'},{firstName:''}])assert.throws(()=>profileInput({...profile,...patch}));});
test('normalización y listas cerradas de permisos',()=>{assert.equal(categoryId('career','Medicina'),categoryId('career',' medicina '));assert.throws(()=>staffInput({role:'owner',permissions:[]}));assert.throws(()=>staffInput({role:'administrador',permissions:['all']}));});
test('la mayoría de edad usa el día de America/La_Paz, no el día UTC adelantado',()=>{const p={...profile,dob:'2008-11-15'};assert.throws(()=>profileInput(p,new Date('2026-11-15T01:00:00Z')));assert.equal(profileInput(p,new Date('2026-11-15T04:00:00Z')).age,18);});
test('carrera propia de texto libre, una sola y sin Otros',()=>{
 assert.equal(profileInput({...profile,career:'  Arte y Diseño  '}).career,'Arte y Diseño');
 for(const career of ['', 'Otros', ' otros ', ['Medicina','Derecho'], 'Medicina\nDerecho', 'a'.repeat(101)])assert.throws(()=>profileInput({...profile,career}));
});
