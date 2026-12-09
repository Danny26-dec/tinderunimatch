const {test,before,after}=require('node:test');const assert=require('node:assert/strict');const {spawn}=require('node:child_process');
process.env.MATCHU_ENV='emulator';const {services}=require('../server/firebase.cjs');const {auth,db}=services();let child,owner,student,ownerToken,studentToken,legacyToken;
async function token(email,password){const r=await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo-key',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});const b=await r.json();assert.ok(b.idToken);return b.idToken;}
async function call(path,token,data={}){const r=await fetch('http://127.0.0.1:8788'+path,{method:'POST',headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify(data)});return {status:r.status,body:await r.json()};}
before(async()=>{
 owner=await auth.createUser({email:'owner@example.test',password:'EmulatorOnly!123',emailVerified:true});student=await auth.createUser({email:'student@example.test',password:'EmulatorOnly!123',emailVerified:true});
 await auth.setCustomUserClaims(owner.uid,{role:'administrador',owner:true});await db.doc('staff/'+owner.uid).set({uid:owner.uid,email:owner.email,role:'administrador',owner:true,active:true,permissions:[]});
 const legacy=await auth.createUser({email:'legacy@example.test',password:'EmulatorOnly!123',emailVerified:true});
 await auth.setCustomUserClaims(legacy.uid,{role:'superadministrador',owner:true});
 await db.doc('staff/'+legacy.uid).set({uid:legacy.uid,email:legacy.email,role:'administrador',owner:true,active:true,permissions:['team']});
 legacyToken=await token(legacy.email,'EmulatorOnly!123');
 ownerToken=await token(owner.email,'EmulatorOnly!123');studentToken=await token(student.email,'EmulatorOnly!123');
 child=spawn(process.execPath,['server/index.cjs'],{env:process.env,stdio:['ignore','pipe','pipe']});
 await new Promise((resolve,reject)=>{const timer=setTimeout(()=>reject(new Error('Backend no inició')),15000);child.stdout.on('data',()=>{clearTimeout(timer);resolve()});child.on('exit',code=>reject(new Error('Backend exit '+code)));});
});
after(async()=>{child?.kill();await db.terminate();});
test('sesiones y permisos de estudiante y propietaria, con evento fiable',async()=>{
 assert.equal((await call('/session',studentToken)).body.role,'estudiante');assert.equal((await call('/session',ownerToken)).body.owner,true);assert.equal((await call('/staff/list',studentToken)).status,403);const roster=await call('/staff/list',ownerToken);assert.equal(roster.status,200);assert.deepEqual(roster.body.items.map(row=>row.id),[owner.uid]);assert.deepEqual(Object.keys(roster.body.items[0]).sort(),['active','displayName','email','id','owner','role']);
 assert.equal((await call('/staff/lookup',studentToken,{email:student.email})).status,403);const lookup=await call('/staff/lookup',ownerToken,{email:student.email});assert.equal(lookup.status,200);assert.equal(lookup.body.account.email,student.email);assert.equal(lookup.body.account.administrator,false);
 assert.equal((await call('/staff/revoke',ownerToken,{email:owner.email,reason:'Intento de prueba'})).status,403);
 assert.equal((await call('/staff/grant',ownerToken,{email:student.email,role:'administrador',permissions:['team']})).status,200);
 assert.ok([401,403].includes((await call('/staff/list',studentToken)).status));
 studentToken=await token(student.email,'EmulatorOnly!123');const delegatedRoster=await call('/staff/list',studentToken);assert.equal(delegatedRoster.status,200);assert.deepEqual(new Set(delegatedRoster.body.items.map(row=>row.id)),new Set([owner.uid,student.uid]));assert.equal((await call('/staff/lookup',studentToken,{email:owner.email})).status,403);
 assert.equal((await call('/staff/revoke',ownerToken,{email:student.email})).status,400);assert.equal((await call('/staff/revoke',ownerToken,{email:student.email,reason:'Cambio de responsabilidades'})).status,200);assert.notEqual((await call('/staff/list',studentToken)).status,200);assert.equal((await db.doc('staff/'+student.uid).get()).data().role,'estudiante');assert.equal((await db.doc('staff/'+student.uid).get()).data().active,false);assert.equal((await db.doc('users/'+student.uid).get()).data().status,'active');assert.equal((await auth.getUser(student.uid)).customClaims.role,'estudiante');
 const history=await db.collection('auditLogs').where('actorUid','==',owner.uid).get();assert.ok(history.docs.some(doc=>doc.data().action==='staff_granted'&&doc.data().targetId===student.uid));assert.ok(history.docs.some(doc=>doc.data().action==='staff_revoked'&&doc.data().targetId===student.uid&&doc.data().reason==='Cambio de responsabilidades'&&doc.data().timestamp));
});
test('SEGURIDAD NEGATIVA: claim heredado no obtiene panel aunque exista un registro admin activo',async()=>{
 assert.equal((await call('/session',legacyToken)).body.role,'estudiante');
 assert.equal((await call('/staff/list',legacyToken)).status,403);
});
test('categorías protegidas, perfil real del emulador y visibilidad bloqueada sin carnet',async()=>{
 assert.equal((await call('/categories/seed',ownerToken)).status,200);
 const career=(await db.collection('categories').where('label','==','Medicina').get()).docs[0];
 assert.equal((await call('/categories/save',ownerToken,{id:career.id,type:'career',label:'Otros'})).status,400);
 assert.equal((await call('/categories/save',ownerToken,{type:'career',label:'medicina'})).status,400);
 const profile={firstName:'Eva',lastName:'Prueba',dob:'2000-01-01',city:'La Paz',bio:'QA solo emulador',gender:'Mujer',career:'Medicina',semester:1};
 assert.equal((await call('/profile/save',ownerToken,profile)).status,200);assert.equal((await db.doc('users/'+owner.uid).get()).data().dob,'2000-01-01');assert.equal((await db.doc('profiles/'+owner.uid).get()).data().dob,undefined);
 await career.ref.set({historicalMarker:'preserved-in-emulator'},{merge:true});assert.equal((await call('/categories/save',ownerToken,{id:career.id,type:'career',label:'Medicina',enabled:false})).status,200);assert.equal((await career.ref.get()).data().historicalMarker,'preserved-in-emulator');assert.equal((await call('/profile/save',ownerToken,{...profile,bio:'Edición con carrera histórica deshabilitada'})).status,200);assert.equal((await call('/categories/save',ownerToken,{id:career.id,type:'career',label:'Medicina',enabled:true})).status,200);
 assert.equal((await call('/profile/visibility',ownerToken,{visible:true})).status,400);
 // Solo estado de compuerta en emulador: este marcador no representa una foto real.
 await db.doc('profiles/'+owner.uid).update({photos:[{id:'only-emulator-gating-fixture'}],complete:true,verificationStatus:'approved'});assert.equal((await call('/profile/visibility',ownerToken,{visible:true})).status,200);assert.equal((await db.doc('profiles/'+owner.uid).get()).data().visible,true);assert.equal((await call('/profile/visibility',ownerToken,{visible:false})).status,200);
 const unverified=await auth.createUser({email:'unverified@example.test',password:'EmulatorOnly!123'});const unverifiedToken=await token(unverified.email,'EmulatorOnly!123');assert.equal((await call('/session',unverifiedToken)).status,403);
 assert.equal((await call('/logout',ownerToken)).status,200);assert.equal((await call('/audit/list',ownerToken)).status,200);assert.equal((await call('/security/list',ownerToken)).status,200);
});



test('QA aislado: 20 estudiantes y dos administradores conservan sus permisos y perfiles',async()=>{
 const career=(await db.collection('categories').where('label','==','Medicina').get()).docs[0];let students=0;
 for(let n=1;n<=20;n++){
  const uid='s1-student-'+n;const email='s1-student-'+n+'@example.test';await auth.createUser({uid,email,password:'EMULATOR_ONLY_PROFILE_QA!',emailVerified:true});const jwt=await token(email,'EMULATOR_ONLY_PROFILE_QA!');
  assert.equal((await call('/session',jwt)).body.role,'estudiante');
  const p={firstName:'Fixture '+n,lastName:'Solo emulador',dob:(1980+n)+'-01-01',city:['La Paz','Cochabamba','Santa Cruz'][n%3],bio:'Perfil sintético exclusivo de QA aislado',gender:['Mujer','Hombre','Prefiero no decirlo'][n%3],career:'Medicina',semester:1+n%10};
  assert.equal((await call('/profile/save',jwt,p)).status,200);assert.equal((await call('/staff/list',jwt)).status,403);const saved=(await db.doc('profiles/'+uid).get()).data();assert.equal(saved.career,'Medicina');assert.equal(saved.visible,false);assert.equal(saved.eligible,false);students++;
 }
 for(const [uid,permission] of [['s1-admin-a','team'],['s1-admin-b','verifications']]){
  const email=uid+'@example.test';await auth.createUser({uid,email,password:'EMULATOR_ONLY_ADMIN_QA!',emailVerified:true});await auth.setCustomUserClaims(uid,{role:'administrador'});await db.doc('staff/'+uid).set({uid,email,role:'administrador',permissions:[permission],active:true});const jwt=await token(email,'EMULATOR_ONLY_ADMIN_QA!');
  assert.equal((await call('/session',jwt)).body.role,'administrador');assert.equal((await call(permission==='team'?'/staff/list':'/verifications/list',jwt,{status:'pending'})).status,200);assert.equal((await call('/categories/seed',jwt)).status,403);
 }
 const batch=db.batch();for(let n=1;n<=30;n++)batch.set(db.doc('verificationRequests/s1-pagination-'+n.toString().padStart(2,'0')),{uid:'s1-student-'+(1+n%20),status:'pending',createdAt:new Date(),fixtureOnly:true});await batch.commit();const first=(await call('/verifications/list',ownerToken,{status:'pending'})).body;assert.equal(first.items.length,25);assert.ok(first.cursor);const second=(await call('/verifications/list',ownerToken,{status:'pending',cursor:first.cursor})).body;assert.ok(second.items.length>=5);assert.equal(new Set([...first.items,...second.items].map(i=>i.id)).size,first.items.length+second.items.length);assert.ok(first.items[0].student);assert.equal(students,20);assert.equal((await call('/session',ownerToken)).body.owner,true);console.log('QA exclusivamente emulador: 20 estudiantes + 2 admins + 1 propietario; cero fotografías reales afirmadas.');
});

