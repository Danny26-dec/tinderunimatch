const {test,before,after}=require('node:test'),assert=require('node:assert/strict');
process.env.MATCHU_ENV='emulator';
const {services}=require('../server/firebase.cjs'),{auth,db,FieldValue:F}=services();
const {createAccountDeletion}=require('../server/account_deletion.cjs');
const {initializeApp,deleteApp}=require('firebase/app');
const {getAuth,connectAuthEmulator,signInWithEmailAndPassword}=require('firebase/auth');
const {getFirestore,connectFirestoreEmulator,doc,getDoc,collection,query,limit,getDocs}=require('firebase/firestore');
let fail=true,calls=[],victim,other,receipt;const apps=[];
const service=createAccountDeletion({db,auth,F,provider:{purgeAccount:async(uid,plan)=>{calls.push({uid,...plan});if(uid==='delete-qa-victim'&&fail){fail=false;throw Error('Isolated provider unavailable');}}}});
const identity=uid=>({uid,token:{auth_time:Math.floor(Date.now()/1000)}});
async function client(uid){const app=initializeApp({projectId:'demo-matchu',apiKey:'demo-key'},uid);apps.push(app);const a=getAuth(app);connectAuthEmulator(a,'http://127.0.0.1:9099',{disableWarnings:true});await signInWithEmailAndPassword(a,uid+'@example.test','IsolatedDeletionOnly!2026');const d=getFirestore(app);connectFirestoreEmulator(d,'127.0.0.1',8080);return d;}
before(async()=>{
 assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST,'127.0.0.1:9099');
 for(const uid of ['delete-qa-victim','delete-qa-other','delete-qa-owner','delete-qa-held']){await auth.createUser({uid,email:uid+'@example.test',password:'IsolatedDeletionOnly!2026',emailVerified:true});await db.doc('users/'+uid).set({status:'active',email:uid+'@example.test',displayName:'Private fixture',dob:'2000-01-01'});await db.doc('profiles/'+uid).set({visible:true,eligible:true,photos:[{publicId:'fixture-only'}],displayName:'Private fixture'});await db.doc('preferences/'+uid).set({interests:['Fixture']});}
 await db.doc('mediaReviewSessions/deletion-proof-fixture').set({requestId:'delete-qa-card',reviewerUid:'delete-qa-other'});
 await db.doc('accountActions/deletion-audit-fixture').set({uid:'delete-qa-victim',actorUid:'delete-qa-victim',actorName:'Nombre privado fixture'});
 await auth.setCustomUserClaims('delete-qa-owner',{owner:true,role:'superadministrador'});await db.doc('staff/delete-qa-owner').set({owner:true,active:true,role:'superadministrador'});
 await db.doc('matches/delete-qa-pair').set({members:['delete-qa-victim','delete-qa-other'],names:{'delete-qa-victim':'Private fixture','delete-qa-other':'Other fixture'},active:true,lastMessageAt:new Date()});
 await db.doc('matches/delete-qa-pair/messages/a').set({senderUid:'delete-qa-victim',text:'Legitimate history fixture',createdAt:new Date()});
 await db.doc('verificationRequests/delete-qa-card').set({uid:'delete-qa-victim',asset:{publicId:'fixture-only'},status:'approved'});
 await db.doc('mediaJobs/delete-qa-job').set({uid:'delete-qa-victim',asset:{publicId:'fixture-only'}});
 await db.doc('votes/delete-qa-victim/targets/delete-qa-other').set({uid:'delete-qa-victim',targetUid:'delete-qa-other'});await db.doc('votes/delete-qa-other/targets/delete-qa-victim').set({uid:'delete-qa-other',targetUid:'delete-qa-victim'});
 victim=await client('delete-qa-victim');other=await client('delete-qa-other');
});
after(async()=>{for(const app of apps)await deleteApp(app);await db.terminate();});
test('HU-44: confirmation, fresh reauthentication and owner protection',async()=>{
 await assert.rejects(()=>service.begin(identity('delete-qa-victim'),{confirmation:'no'}));
 await assert.rejects(()=>service.begin({...identity('delete-qa-victim'),token:{auth_time:1}},{confirmation:'ELIMINAR MI CUENTA'}));
 await assert.rejects(()=>service.begin({...identity('delete-qa-victim'),token:{auth_time:Math.floor(Date.now()/1000)-900}},{confirmation:'ELIMINAR MI CUENTA'}));
 await assert.rejects(()=>service.begin(identity('delete-qa-victim'),{confirmation:'No confirmado'}));
 await assert.rejects(()=>service.begin(identity('delete-qa-owner'),{confirmation:'ELIMINAR MI CUENTA'}));
 assert.equal((await db.doc('profiles/delete-qa-owner').get()).data().visible,true);
 receipt=await service.begin(identity('delete-qa-victim'),{confirmation:'ELIMINAR MI CUENTA'});assert.equal(receipt.state,'pending');assert.equal((await db.doc('profiles/delete-qa-victim').get()).data().visible,false);
 for(const path of ['users/delete-qa-victim','profiles/delete-qa-victim','preferences/delete-qa-victim'])await assert.rejects(()=>getDoc(doc(victim,path)));
 await assert.rejects(()=>getDocs(query(collection(victim,'matches/delete-qa-pair/messages'),limit(100))));
 await assert.rejects(()=>service.status({...receipt,receipt:'a'.repeat(64)}));
});
test('HU-44: partial failure, safe retry, anonymized history and no duplicate completion',async()=>{
 await assert.rejects(()=>service.run(receipt.id));assert.equal((await service.status(receipt)).state,'retry');assert.equal((await auth.getUser('delete-qa-victim')).disabled,true);
 await Promise.all([service.run(receipt.id),service.run(receipt.id)]);assert.equal((await service.status(receipt)).state,'complete');assert.equal(calls.filter(c=>c.uid==='delete-qa-victim').length,2);
 await assert.rejects(()=>auth.getUser('delete-qa-victim'),{code:'auth/user-not-found'});
 assert.equal((await db.doc('mediaReviewSessions/deletion-proof-fixture').get()).exists,false);assert.equal((await db.doc('accountActions/deletion-audit-fixture').get()).data().actorName,'Cuenta eliminada');
 assert.deepEqual(Object.keys((await db.doc('users/delete-qa-victim').get()).data()).sort(),['deletedAt','status']);
 for(const path of ['profiles/delete-qa-victim','preferences/delete-qa-victim','verificationRequests/delete-qa-card','mediaJobs/delete-qa-job','votes/delete-qa-other/targets/delete-qa-victim','votes/delete-qa-victim/targets/delete-qa-other'])assert.equal((await db.doc(path).get()).exists,false,path);
 const match=(await db.doc('matches/delete-qa-pair').get()).data();assert.equal(match.active,false);assert.ok(!JSON.stringify(match).includes('delete-qa-victim'));assert.equal(match.names['delete-qa-other'],'Other fixture');
 const history=await getDocs(query(collection(other,'matches/delete-qa-pair/messages'),limit(100)));assert.equal(history.size,1);assert.equal(history.docs[0].data().text,'Legitimate history fixture');assert.ok(history.docs[0].data().senderUid.startsWith('removed_'));
 await service.run(receipt.id);assert.equal(calls.length,2);
});
test('HU-44: justified legal hold preserves only private card; personal data still removed',async()=>{
 await db.doc('retentionHolds/delete-qa-held').set({active:true,reason:'Investigacion documentada exclusivamente de QA',caseId:'isolated-case',until:new Date(Date.now()+3600000)});await db.doc('verificationRequests/delete-qa-held-card').set({uid:'delete-qa-held',asset:{publicId:'fixture-only'},status:'approved'});
 const r=await service.begin(identity('delete-qa-held'),{confirmation:'ELIMINAR MI CUENTA'});await service.run(r.id);assert.equal((await service.status(r)).retainedCard,true);assert.equal(calls.at(-1).retainCard,true);assert.equal((await db.doc('profiles/delete-qa-held').get()).exists,false);assert.ok((await db.doc('verificationRequests/delete-qa-held-card').get()).data().uid.startsWith('removed_'));
});

test('HU-44: carga reservada en curso se drena antes de purgar archivos',async()=>{
 const uid='delete-qa-upload';await auth.createUser({uid,email:uid+'@example.test',password:'IsolatedDeletionOnly!2026',emailVerified:true});await db.doc('users/'+uid).set({status:'active'});await db.doc('profiles/'+uid).set({visible:true});await db.doc('mediaJobs/deletion-inflight').set({uid,state:'reserved',updatedAt:F.serverTimestamp()});
 const proof={id:'b'.repeat(64),receipt:'c'.repeat(64)};const r=await service.begin(identity(uid),{confirmation:'ELIMINAR MI CUENTA',...proof});const count=calls.length;await assert.rejects(()=>service.run(r.id));assert.equal(calls.length,count);assert.equal((await service.status(proof)).state,'retry');await db.doc('mediaJobs/deletion-inflight').update({state:'failed'});await service.run(r.id);assert.equal((await service.status(proof)).state,'complete');
});

test('HTTP: nueva ruta, CORS, comprobante privado y propietaria protegida',async()=>{
 const {spawn}=require('node:child_process');const child=spawn(process.execPath,['server/index.cjs'],{env:process.env,stdio:['ignore','pipe','ignore']});
 try{await new Promise((resolve,reject)=>{const timer=setTimeout(()=>reject(Error('Backend QA did not start')),15000);child.stdout.once('data',()=>{clearTimeout(timer);resolve();});child.once('exit',()=>{clearTimeout(timer);reject(Error('Backend QA exited'));});});
 const base='http://127.0.0.1:8788',origin='https://base-af85d.web.app';let r=await fetch(base+'/healthz',{headers:{Origin:origin}});assert.equal(r.status,200);assert.equal(r.headers.get('access-control-allow-origin'),origin);assert.ok((await r.json()).features.includes('account-deletion-v1'));
 const post=(path,b,token)=>fetch(base+path,{method:'POST',headers:{Origin:origin,'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(b)});
 assert.equal((await post('/account/delete',{})).status,401);assert.equal((await post('/account/deletion-status',{id:'0'.repeat(64),receipt:'0'.repeat(64)})).status,403);
 await client('delete-qa-owner');const token=await getAuth(apps.at(-1)).currentUser.getIdToken();assert.equal((await post('/account/delete',{confirmation:'ELIMINAR MI CUENTA'},token)).status,403);assert.equal((await db.doc('profiles/delete-qa-owner').get()).data().visible,true);
 }finally{child.kill();}
});

test('investigacion: denuncia y evidencia retenidas, identidades anonimizadas, lectura solo autorizada',async()=>{
 const uid='delete-qa-reporter';await auth.createUser({uid,email:uid+'@example.test',password:'IsolatedDeletionOnly!2026',emailVerified:true});await db.doc('users/'+uid).set({status:'active',displayName:'Identidad privada QA'});
 const reportId='e'.repeat(64)+'_'+'1'.repeat(32),evidenceId='f'.repeat(64)+'_'+'2'.repeat(32);
 await db.doc('reports/'+reportId).set({reporterUid:uid,reporterName:'Identidad privada QA',targetUid:'delete-qa-other',targetName:'Otra cuenta',status:'pending',evidenceId});await db.doc('reportEvidence/'+evidenceId).set({uid,state:'uploaded',asset:{publicId:'only-isolated-fixture'}});
 const r=await service.begin(identity(uid),{confirmation:'ELIMINAR MI CUENTA'});await service.run(r.id);assert.equal((await service.status(r)).state,'complete');assert.equal(calls.at(-1).retainReports,true);const report=(await db.doc('reports/'+reportId).get()).data();assert.equal(report.reporterName,'Cuenta eliminada');assert.ok(report.reporterUid.startsWith('removed_'));assert.equal((await db.doc('reportEvidence/'+evidenceId).get()).data().uid,report.reporterUid);await assert.rejects(()=>getDoc(doc(other,'reportEvidence',evidenceId)));
 const reports=require('../server/reports.cjs').createReports({db,F,provider:{ready:async()=>true,read:async()=>Buffer.from('isolated-retained-evidence')}});const owner={uid:'delete-qa-owner',token:{role:'superadministrador'},user:{displayName:'QA'}};assert.ok(Buffer.isBuffer(await reports.route('/reports/evidence-bytes',{id:reportId},owner)));await assert.rejects(()=>reports.route('/reports/evidence-bytes',{id:reportId},{uid:'delete-qa-other',token:{}}));
});
