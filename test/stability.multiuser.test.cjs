// End-to-end SDK Auth + HTTP API + Firestore, isolated emulator only. No real accounts/media.
const {test,before,after}=require('node:test');const assert=require('node:assert/strict');const {spawn}=require('node:child_process');
process.env.MATCHU_ENV='emulator';
const {services}=require('../server/firebase.cjs');const {auth,db}=services();
const {initializeApp,deleteApp}=require('firebase/app');const {getAuth,connectAuthEmulator,signInWithEmailAndPassword,signOut,inMemoryPersistence,setPersistence}=require('firebase/auth');
const {getFirestore,connectFirestoreEmulator,doc,getDocFromServer,setDoc,collection,query,orderBy,limit,onSnapshot,getDocs}=require('firebase/firestore');
const {pairId}=require('../server/social.cjs');const clients=[];const members=[];let backend;
const password='EMULATOR_ONLY_STABILITY_2026!';
async function client(uid){const app=initializeApp({projectId:'demo-matchu',apiKey:'demo-key',appId:'emulator-only-stability',authDomain:'localhost'},'stability-'+uid+'-'+clients.length);const a=getAuth(app);connectAuthEmulator(a,'http://127.0.0.1:9099',{disableWarnings:true});await setPersistence(a,inMemoryPersistence);const d=getFirestore(app);connectFirestoreEmulator(d,'127.0.0.1',8080);const c={app,auth:a,db:d,uid};clients.push(c);await signInWithEmailAndPassword(a,uid+'@example.test',password);return c;}
async function call(c,path,b={}){const token=await c.auth.currentUser.getIdToken();const r=await fetch('http://127.0.0.1:8788'+path,{method:'POST',headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify(b)});return {status:r.status,body:await r.json()};}
const profile=n=>({firstName:'Aislado '+n,lastName:'Prueba',dob:'2000-01-01',city:'La Paz',bio:'Datos exclusivamente del emulador '+n,gender:'Mujer',career:'Medicina',semester:2});
before(async()=>{
 assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST,'127.0.0.1:9099');
 backend=spawn(process.execPath,['server/index.cjs'],{env:process.env,stdio:['ignore','pipe','pipe']});await new Promise((resolve,reject)=>{const t=setTimeout(()=>reject(Error('No inició el backend aislado')),15000);backend.stdout.once('data',()=>{clearTimeout(t);resolve();});backend.once('exit',()=>{clearTimeout(t);reject(Error('El backend aislado terminó'));});});
 const identities=[...Array.from({length:6},(_,n)=>['stability-s'+n,'estudiante',true]),['stability-owner','administrador',true],['stability-team','administrador',true],['stability-review','administrador',true],['stability-unverified','estudiante',false]];
 await Promise.all(identities.map(async([uid,role,verified])=>{await auth.createUser({uid,email:uid+'@example.test',password,emailVerified:verified});if(role!=='estudiante'){const owner=uid==='stability-owner';await auth.setCustomUserClaims(uid,{role,owner});await db.doc('staff/'+uid).set({uid,role,owner,active:true,permissions:uid.endsWith('team')?['team']:['verifications']});}members.push({uid,role,verified,client:await client(uid)});}));
});
after(async()=>{backend?.kill();for(const c of clients){await signOut(c.auth).catch(()=>{});await deleteApp(c.app);}await db.terminate();});
test('10 identidades independientes: sesión, permisos y correo sin verificar bloqueado',async()=>{
 for(const m of members){const result=await call(m.client,'/session');assert.equal(result.status,m.verified?200:403);if(m.verified){assert.equal(result.body.role,m.role==='administrador'?'administrador':m.role);assert.equal((await call(m.client,'/categories/seed')).status,m.uid==='stability-owner'?200:403);}}
 const root=members.find(m=>m.uid==='stability-owner');assert.equal((await call(root.client,'/session')).body.owner,true);
 const team=members.find(m=>m.uid==='stability-team');assert.equal((await call(team.client,'/staff/list')).status,200);assert.equal((await call(team.client,'/audit/list')).status,403);
});
test('seis estudiantes guardan simultáneamente, no se asignan roles y sus datos persisten al reingresar',async()=>{
 const students=members.filter(m=>m.uid.startsWith('stability-s'));
 await Promise.all(students.map(async(m,n)=>{assert.equal((await call(m.client,'/profile/save',profile(n))).status,200);const own=await getDocFromServer(doc(m.client.db,'profiles/'+m.uid));assert.equal(own.data().career,'Medicina');assert.equal(own.data().dob,undefined);await assert.rejects(setDoc(doc(m.client.db,'users/'+m.uid),{role:'administrador'},{merge:true}));}));
 for(const [n,m] of students.entries()){await signOut(m.client.auth);await signInWithEmailAndPassword(m.client.auth,m.uid+'@example.test',password);assert.equal((await getDocFromServer(doc(m.client.db,'profiles/'+m.uid))).data().firstName,profile(n).firstName);assert.equal((await call(m.client,'/session')).body.role,'estudiante');}
 const a=students[0].client,b=students[1].client;await assert.rejects(getDocFromServer(doc(a.db,'users/'+b.uid)));await assert.rejects(getDocFromServer(doc(a.db,'profiles/'+b.uid)));assert.equal((await call(a,'/profile/visibility',{visible:true})).status,400);
});
test('sesiones simultáneas de una cuenta no mezclan perfiles y distinguen vacíos de errores',async()=>{
 const a=members.find(m=>m.uid==='stability-s0').client;const second=await client(a.uid);await Promise.all([call(a,'/profile/save',profile('sesion-a')),call(second,'/profile/save',profile('sesion-b'))]);const firstRead=(await getDocFromServer(doc(a.db,'profiles/'+a.uid))).data();const secondRead=(await getDocFromServer(doc(second.db,'profiles/'+a.uid))).data();assert.equal(firstRead.firstName,secondRead.firstName);assert.ok(['Aislado sesion-a','Aislado sesion-b'].includes(firstRead.firstName));assert.equal((await call(a,'/social/discover')).status,403);
 const health=await fetch('http://127.0.0.1:8788/healthz');assert.equal(health.status,200);assert.equal((await health.json()).project,'demo-matchu');const bad=await fetch('http://127.0.0.1:8788/session',{method:'POST',headers:{'Content-Type':'application/json'},body:'null'});assert.equal(bad.status,400);
});
test('chat recibe en dos SDK distintos, persiste y niega acceso de terceros o de una cuenta suspendida',async()=>{
 const a=members.find(m=>m.uid==='stability-s0').client,b=members.find(m=>m.uid==='stability-s1').client,outsider=members.find(m=>m.uid==='stability-s2').client;
 // Eligibility fixtures ONLY in demo-matchu. This is not approval or real photo evidence.
 for(const c of [a,b])await db.doc('profiles/'+c.uid).update({photos:[{id:'e'.repeat(32)}],complete:true,eligible:true,visible:true,verificationStatus:'approved'});
 await call(a,'/social/vote',{uid:b.uid,kind:'match'});const id=pairId(a.uid,b.uid);assert.equal((await db.doc('matches/'+id).get()).exists,false);await call(b,'/social/respond',{uid:a.uid,action:'match'});assert.equal((await db.doc('matches/'+id).get()).get('active'),true);
 const stream=query(collection(b.db,'matches/'+id+'/messages'),orderBy('createdAt','desc'),limit(100));let stop;const received=new Promise((resolve,reject)=>{const timer=setTimeout(()=>reject(Error('No llegó el mensaje a la segunda sesión')),10000);stop=onSnapshot(stream,s=>{if(s.docs.some(d=>d.data().text==='Mensaje aislado de estabilidad 💜')){clearTimeout(timer);resolve();}},e=>{clearTimeout(timer);reject(e);});});
 try{assert.equal((await call(a,'/social/message',{matchId:id,text:'Mensaje aislado de estabilidad 💜',requestId:'stability_message_0001'})).status,200);await received;}finally{stop?.();}
 assert.equal((await getDocs(stream)).size,1);await assert.rejects(getDocs(query(collection(outsider.db,'matches/'+id+'/messages'),limit(100))));assert.equal((await call(outsider,'/social/message',{matchId:id,text:'No autorizado',requestId:'stability_message_0002'})).status,403);
 await db.doc('users/'+b.uid).update({status:'suspended'});await assert.rejects(getDocs(stream));assert.equal((await call(b,'/social/message',{matchId:id,text:'Bloqueado',requestId:'stability_message_0003'})).status,403);await db.doc('users/'+b.uid).update({status:'active'});assert.equal((await getDocs(stream)).size,1);
});
