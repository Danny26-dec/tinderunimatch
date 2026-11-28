const {test,before,after}=require('node:test');
const fs=require('node:fs');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,serverTimestamp,collection,getDocs,query,limit}=require('firebase/firestore');
let env;
before(async()=>{env=await initializeTestEnvironment({projectId:'demo-matchu',firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});await env.withSecurityRulesDisabled(async c=>{
 const d=c.firestore();for(const uid of ['admin','root'])await setDoc(doc(d,'users/'+uid),{status:'active'});for(const [uid,role,permissions]of [['admin','administrador',['team','verifications','audit']],['root','administrador',[]]])await setDoc(doc(d,'staff/'+uid),{role,permissions,active:true});
 await setDoc(doc(d,'users/private'),data('private'));await setDoc(doc(d,'profiles/private'),{visible:false});await setDoc(doc(d,'verificationRequests/v'),{uid:'private',status:'pending'});await setDoc(doc(d,'notifications/n'),{recipientUid:'private',readAt:null});
});});
after(async()=>{await env?.cleanup()});
const data=(uid,role='estudiante')=>({uid,email:uid+'@example.com',displayName:'Estudiante',role,createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
const db=(uid,role='estudiante',verified=true)=>env.authenticatedContext(uid,{email:uid+'@example.com',email_verified:verified,role}).firestore();
test('estudiante crea solo su cuenta, no altera roles ni campos internos',async()=>{
 const a=db('alice');await assertFails(setDoc(doc(a,'users/alice'),data('alice','administrador')));await assertSucceeds(setDoc(doc(a,'users/alice'),data('alice')));
 for(const change of [{role:'administrador'},{status:'active'},{owner:true},{email:'otro@example.com'}])await assertFails(updateDoc(doc(a,'users/alice'),{...change,updatedAt:serverTimestamp()}));
 await assertFails(setDoc(doc(a,'users/bob'),data('bob')));await assertSucceeds(updateDoc(doc(a,'users/alice'),{displayName:'Alice',updatedAt:serverTimestamp()}));
});
test('datos privados no accesibles por otro estudiante ni por claims sin personal vigente',async()=>{
 await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'users/private')));await assertFails(getDoc(doc(db('other'),'users/private')));
 await assertFails(getDoc(doc(db('admin','administrador'),'users/private')));await assertFails(getDocs(collection(db('other'),'users')));
 await assertFails(getDoc(doc(db('other'),'profiles/private')));await assertSucceeds(getDoc(doc(db('private'),'profiles/private')));
 await assertFails(getDoc(doc(db('fake','administrador'),'staff/admin')));await assertSucceeds(getDoc(doc(db('admin','administrador'),'staff/root')));
 await assertFails(getDoc(doc(db('unverified','administrador',false),'staff/admin')));
});
test('revocación vigente, listados limitados y ausencia de autoasignación',async()=>{
 await assertSucceeds(getDocs(query(collection(db('admin','administrador'),'staff'),limit(25))));await assertFails(getDocs(collection(db('admin','administrador'),'staff')));
 await assertFails(setDoc(doc(db('alice'),'staff/alice'),{role:'administrador',active:true}));
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'staff/admin'),{active:false}));await assertFails(getDoc(doc(db('admin','administrador'),'staff/root')));
 await assertFails(updateDoc(doc(db('root','administrador'),'users/private'),{role:'administrador',updatedAt:serverTimestamp()}));
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'staff/admin'),{active:true}));
});
test('SEGURIDAD NEGATIVA: claim heredado no concede el panel a un registro de Administrador',async()=>{
 const legacyRole='superadministrador';
 await assertFails(getDocs(query(collection(db('admin',legacyRole),'staff'),limit(25))));
 await assertFails(getDocs(query(collection(db('admin',legacyRole),'auditLogs'),limit(25))));
 await assertSucceeds(getDocs(query(collection(db('admin','administrador'),'staff'),limit(25))));
});
test('carnet y notificaciones: acceso por titular, sin crear evidencia o aprobación cliente',async()=>{
 await assertFails(getDoc(doc(db('other'),'verificationRequests/v')));await assertSucceeds(getDoc(doc(db('private'),'verificationRequests/v')));
 await assertFails(updateDoc(doc(db('root','administrador'),'verificationRequests/v'),{status:'approved'}));
 await assertFails(getDoc(doc(db('other'),'notifications/n')));await assertSucceeds(updateDoc(doc(db('private'),'notifications/n'),{readAt:serverTimestamp()}));await assertFails(updateDoc(doc(db('private'),'notifications/n'),{recipientUid:'other'}));
 await assertFails(setDoc(doc(db('root','administrador'),'categories/x'),{label:'Otros'}));await assertFails(setDoc(doc(db('root','administrador'),'anything/x'),{public:true}));
});


test('una cuenta administrativa suspendida pierde acceso de personal aunque el token siga vigente',async()=>{
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'staff/admin'),{active:true}));
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'users/admin'),{status:'suspended'}));
 try{await assertFails(getDocs(query(collection(db('admin','administrador'),'staff'),limit(25))));await assertFails(getDocs(query(collection(db('admin','administrador'),'auditLogs'),limit(25))));}
 finally{await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'users/admin'),{status:'active'}));}
 await assertSucceeds(getDocs(query(collection(db('admin','administrador'),'staff'),limit(25))));
});

test('searchReady: registro sin verificar solo admite marcador falso, sin privilegios ni indices cliente',async()=>{
 await assertSucceeds(setDoc(doc(db('searchnew','estudiante',false),'users/searchnew'),{...data('searchnew'),searchReady:false}));await assertFails(updateDoc(doc(db('searchnew'),'users/searchnew'),{searchReady:true,updatedAt:serverTimestamp()}));await assertFails(setDoc(doc(db('searchbad','estudiante',false),'users/searchbad'),{...data('searchbad'),searchReady:true}));await assertFails(setDoc(doc(db('searchrole'),'users/searchrole'),{...data('searchrole','administrador'),searchReady:false}));
});
