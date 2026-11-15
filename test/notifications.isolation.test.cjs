// Only the local demo-matchu emulator. No real accounts/messages/roles are changed.
const {test,before,after}=require('node:test');
const fs=require('node:fs');const assert=require('node:assert/strict');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,collection,query,where,getDocs,onSnapshot,serverTimestamp}=require('firebase/firestore');
const roles=['estudiante','administrador','superadministrador'];let env;
const uid=role=>'notification-test-'+role;
const db=(role,verified=true)=>env.authenticatedContext(uid(role),{role,email_verified:verified}).firestore();
const notice=(recipientUid)=>({recipientUid,type:'verification',title:'Solo emulador',body:'Fixture aislado',createdAt:serverTimestamp(),readAt:null});
before(async()=>{
 env=await initializeTestEnvironment({projectId:'demo-matchu',firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
 await env.withSecurityRulesDisabled(async context=>{for(const role of roles){await setDoc(doc(context.firestore(),'notifications/own-'+role),notice(uid(role)));if(role!=='estudiante')await setDoc(doc(context.firestore(),'staff/'+uid(role)),{role,active:true,permissions:[]});}});
});
after(async()=>{await env?.cleanup();});

for(const role of roles)test(role+': bandeja propia y readAt autorizados; bandeja ajena y cambios de contenido denegados',async()=>{
 const client=db(role),own=doc(client,'notifications/own-'+role),foreign='notifications/own-'+(role==='estudiante'?'administrador':'estudiante');
 const ownQuery=query(collection(client,'notifications'),where('recipientUid','==',uid(role)));
 assert.equal((await assertSucceeds(getDocs(ownQuery))).size,1);
 await assertFails(getDocs(collection(client,'notifications')));
 await assertFails(getDocs(query(collection(client,'notifications'),where('recipientUid','==',uid(role==='estudiante'?'administrador':'estudiante')))));
 await assertFails(getDoc(doc(client,foreign)));
 await assertFails(updateDoc(doc(client,foreign),{readAt:serverTimestamp()}));
 await assertFails(updateDoc(own,{recipientUid:uid('other')}));
 await assertFails(updateDoc(own,{title:'Client override'}));
 await assertFails(setDoc(doc(client,'notifications/client-'+role),notice(uid(role))));
 await assertSucceeds(updateDoc(own,{readAt:serverTimestamp()}));
});

test('tres roles: listener continuo pasa de una sin leer a cero y reaparece con una nueva propia',async()=>{
 for(const role of roles){
  const recipient=uid(role),client=db(role),first='live-first-'+role,second='live-second-'+role;
  await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'notifications/'+first),notice(recipient)));
  let last=-1,error;const waiting=[];
  const stop=onSnapshot(query(collection(client,'notifications'),where('recipientUid','==',recipient)),snapshot=>{
   if(snapshot.docs.some(d=>d.data().recipientUid!==recipient))error=Error('Aislamiento roto');
   last=snapshot.docs.filter(d=>d.data().readAt==null).length;
   for(const waiter of [...waiting])if(error||last===waiter.expected){waiting.splice(waiting.indexOf(waiter),1);clearTimeout(waiter.timer);error?waiter.reject(error):waiter.resolve();}
  },err=>{error=err;for(const waiter of waiting){clearTimeout(waiter.timer);waiter.reject(err);}waiting.length=0;});
  const waitUnread=expected=>error?Promise.reject(error):last===expected?Promise.resolve():new Promise((resolve,reject)=>{const waiter={expected,resolve,reject,timer:setTimeout(()=>reject(Error('Listener timeout')),10000)};waiting.push(waiter);});
  try{
   await waitUnread(1);
   await assertSucceeds(updateDoc(doc(client,'notifications/'+first),{readAt:serverTimestamp()}));await waitUnread(0);
   await env.withSecurityRulesDisabled(async c=>{
    await setDoc(doc(c.firestore(),'notifications/'+second),notice(recipient));
    await setDoc(doc(c.firestore(),'notifications/foreign-'+role),notice('unrelated-isolated-user'));
   });await waitUnread(1);
   const rows=await getDocs(query(collection(client,'notifications'),where('recipientUid','==',recipient)));assert.ok(rows.docs.every(d=>d.data().recipientUid===recipient));
  }finally{stop();for(const waiter of waiting)clearTimeout(waiter.timer);}
 }
});

test('sin sesión o correo sin verificar no se permite leer ni marcar avisos',async()=>{
 const guest=env.unauthenticatedContext().firestore();await assertFails(getDoc(doc(guest,'notifications/own-estudiante')));
 await assertFails(getDoc(doc(db('estudiante',false),'notifications/own-estudiante')));
 await assertFails(updateDoc(doc(db('estudiante',false),'notifications/own-estudiante'),{readAt:serverTimestamp()}));
});
