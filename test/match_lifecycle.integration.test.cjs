const assert=require('node:assert/strict');
const {randomUUID}=require('node:crypto');
const {after,before,test}=require('node:test');
const {initializeApp,deleteApp}=require('firebase/app');
const {getAuth,connectAuthEmulator,signInWithEmailAndPassword,signOut}=require('firebase/auth');
const {getFirestore,connectFirestoreEmulator,collection,query,where,limit,getDocs}=require('firebase/firestore');
const {createSocial,pairId}=require('../server/social.cjs');
const {createMatchRecovery}=require('../server/match_recovery.cjs');
const {createAdminStage2}=require('../server/admin_stage2.cjs');
const {createReports}=require('../server/reports.cjs');

process.env.MATCHU_ENV='emulator';
const {db,auth,FieldValue:F}=require('../server/firebase.cjs').services();
const social=createSocial({db,auth,F,media:{readPhoto:async()=>Buffer.from('QA photo')}});
const recovery=createMatchRecovery({db,social});
const students=Array.from({length:18},()=>({uid:randomUUID(),password:randomUUID()}));
const uid=index=>students[index].uid;
const call=(index,path,body)=>social.route('/social/'+path,body,{uid:uid(index)});
const vote=(from,to,kind)=>call(from,'vote',{uid:uid(to),kind:kind==='pass'?'pass':'match'});
const makeMatch=async(from,to)=>{await vote(from,to,'match');return call(to,'respond',{uid:uid(from),action:'match'});};
const id=(a,b)=>pairId(uid(a),uid(b));
const pending=(index,match)=>db.doc('matchCelebrations/'+uid(index)+'/pending/'+match);
const pairDocs=async (a,b)=>(await db.collection('matches').where('members','array-contains',uid(a)).get()).docs.filter(d=>d.get('members').includes(uid(b)));
const historical=async (a,b)=>{
 const date=new Date('2024-01-01');
 for(const [sender,target,kind] of [[a,b,'like'],[b,a,'superlike']]){
  await db.doc('votes/'+uid(sender)+'/targets/'+uid(target)).set({uid:uid(sender),targetUid:uid(target),kind,createdAt:date});
 }
};

before(async()=>{
 for(const student of students){
  student.email=student.uid+'@example.test';
  await auth.createUser({...student,emailVerified:true});
  await db.doc('users/'+student.uid).set({status:'active',email:student.email,dob:'2001-04-01',createdAt:F.serverTimestamp()});
  await db.doc('profiles/'+student.uid).set({visible:true,complete:true,eligible:true,verificationStatus:'approved',
   displayName:'Estudiante '+student.uid.slice(0,8),photos:[{id:'qa'}],city:'Cochabamba',career:'Medicina',gender:'Mujer'});
 }
});
after(()=>db.terminate());

test('Match queda pendiente hasta respuesta; Pass no crea conexión y reintentos no duplican',async()=>{
 const combinations=[[0,1,'match','match',true],[0,2,'match','pass',false],[1,2,'pass','match',false],
  [1,3,'pass','pass',false],[2,3,'match','match',true],[3,4,'match','match',true]];
 for(const [a,b,left,right,matched] of combinations){
  const first=await vote(a,b,left),second=await vote(b,a,right);
  assert.equal(first.matched,false);assert.equal(second.matched,false);
  if(matched){const accepted=await call(b,'respond',{uid:uid(a),action:'match'});assert.equal(accepted.matched,true);}
  else if(left==='match')await call(b,'respond',{uid:uid(a),action:'pass'});
  else if(right==='match')await call(a,'respond',{uid:uid(b),action:'pass'});
  const attempts=await Promise.all([vote(a,b,left),vote(b,a,right)]);
  assert.equal(attempts.every(r=>r.existing),true);
  assert.equal((await pairDocs(a,b)).filter(d=>d.get('active')===true).length,Number(matched));
 }
 await vote(4,5,'match');
 assert.equal((await pairDocs(4,5)).length,0);
 assert.equal((await call(4,'discover',{})).items.some(profile=>profile.uid===uid(5)),false);
});

test('auditoría de solo lectura y recuperación paginada sin recrear pares cerrados o restringidos',async()=>{
 for(const [a,b] of [[6,7],[8,9],[10,11],[12,13],[14,15],[16,17]])await historical(a,b);
 await db.doc('matches/'+id(8,9)).set({members:[uid(8),uid(9)],active:false});
 await db.doc('socialBlocks/'+id(10,11)).set({active:true});
 await db.doc('profiles/'+uid(12)).update({visible:false});
 await db.collection('matches').add({members:[uid(14),uid(15)],active:false});
 await auth.updateUser(uid(16),{disabled:true});
 const baseline=await recovery.audit();
 assert.ok(baseline.needsResponse>=1);
 assert.ok(baseline.closed>=2);
 assert.ok(baseline.blocked>=1);
 assert.ok(baseline.ineligible>=2);
 assert.equal((await pairDocs(6,7)).length,0);
 assert.equal((await pending(6,id(6,7)).get()).exists,false);
 const attempts=await Promise.all([
  social.reconcilePair(uid(6),uid(7),{apply:true}),
  social.reconcilePair(uid(7),uid(6),{apply:true}),
 ]);
 assert.deepEqual(attempts.sort(),['needsResponse','needsResponse']);
 await historical(0,7);
 let cursor=null,recovered=0,needsResponse=0;
 do{
  const result=await recovery.page(cursor,{apply:true});
  recovered+=result.counts.recovered??0;
  needsResponse+=result.counts.needsResponse??0;
  cursor=result.cursor;
 }while(cursor);
 assert.equal(recovered,0);assert.ok(needsResponse>=1);
 assert.equal((await pairDocs(0,7)).length,0);
 assert.equal((await db.doc('auditLogs/match_recovered_'+id(6,7)).get()).exists,false);
 for(const [a,b,expected] of [[8,9,1],[10,11,0],[12,13,0],[14,15,1],[16,17,0]]){
  assert.equal((await pairDocs(a,b)).length,expected);
 }
});

test('el participante desconectado encuentra su celebración sin notificación y la reclama una sola vez',async()=>{
 const match=id(4,5),student=students[5];
 await db.doc('notificationPreferences/'+student.uid).set({match:false});
 assert.equal((await call(5,'respond',{uid:uid(4),action:'match'})).matched,true);
 assert.equal((await db.doc('notifications/match_'+match+'_'+student.uid).get()).exists,false);
 const app=initializeApp({projectId:'demo-matchu',apiKey:'demo-key'},randomUUID());
 try{
  const session=getAuth(app);
  connectAuthEmulator(session,'http://127.0.0.1:9099',{disableWarnings:true});
  const store=getFirestore(app);
  connectFirestoreEmulator(store,'127.0.0.1',8080);
  const celebrations=query(collection(store,'matchCelebrations',student.uid,'pending'),limit(25));
  await signInWithEmailAndPassword(session,student.email,student.password);
  assert.ok((await getDocs(celebrations)).docs.some(doc=>doc.id===match));
  assert.equal((await call(2,'match/celebrate',{matchId:match})).show,false);
  const claims=await Promise.all(Array.from({length:4},()=>call(5,'match/celebrate',{matchId:match})));
  assert.equal(claims.filter(r=>r.show).length,1);
  assert.equal((await call(4,'match/celebrate',{matchId:match})).show,true);
  assert.equal((await call(4,'match/celebrate',{matchId:match})).show,false);
  await signOut(session);
  await signInWithEmailAndPassword(session,student.email,student.password);
  assert.equal((await getDocs(celebrations)).docs.some(doc=>doc.id===match),false);
 }finally{await deleteApp(app);}
});

test('chat, denuncia, bloqueo, desbloqueo y cierre conservan métricas sin duplicados',async()=>{
 const admin=createAdminStage2({db,F});
 const identity={uid:randomUUID(),staff:{active:true,owner:true,role:'administrador'},token:{role:'administrador'}};
 await db.doc('staff/'+identity.uid).set(identity.staff);
 const dashboardBaseline=await admin.route('/admin/stage2/dashboard',{},identity);
 const moderationBaseline=dashboardBaseline.counts.moderation,complaintBaseline=dashboardBaseline.counts.complaints;
 const match=id(0,1);
 for(const author of [0,1]){
  const message={matchId:match,text:'Mensaje local',requestId:randomUUID()};
  await call(author,'message',message);
  await call(author,'message',message);
 }
 assert.equal((await db.collection('matches/'+match+'/messages').get()).size,2);
 const reports=createReports({db,F,provider:{}});
 const reasonId=randomUUID();
 await db.doc('categories/'+reasonId).set({type:'reportReason',label:'Prueba local',enabled:true});
 const complaint={targetUid:uid(1),reasonId,requestId:randomUUID().replaceAll('-','')};
 const submitted=await reports.route('/reports/submit',complaint,{uid:uid(0)});
 const repeated=await reports.route('/reports/submit',complaint,{uid:uid(0)});
 assert.equal(repeated.id,submitted.id);
 assert.equal(repeated.existing,true);
 await call(0,'block',{uid:uid(1)});
 await call(0,'block',{uid:uid(1)});
 await assert.rejects(call(1,'message',{matchId:match,text:'Revocado',requestId:randomUUID()}),{status:403});
 assert.equal((await pending(1,match).get()).exists,false);
 await pending(1,match).set({createdAt:F.serverTimestamp()});
 assert.equal((await call(1,'match/celebrate',{matchId:match})).show,false);
 assert.equal((await pending(1,match).get()).exists,false);
 await call(0,'unblock',{uid:uid(1)});
 assert.equal((await pairDocs(0,1))[0].get('active'),false);
 await call(3,'unmatch',{uid:uid(2)});
 await call(3,'unmatch',{uid:uid(2)});
 admin.invalidate();
 const report=await admin.route('/admin/stage2/interactions',{type:'moderation'},identity);
 const related=report.items.filter(row=>row.members.some(member=>[uid(0),uid(1),uid(2),uid(3)].includes(member.id)));
 assert.deepEqual(related.map(row=>row.kind).sort(),['block','unblock','unmatch']);
 const dashboard=await admin.route('/admin/stage2/dashboard',{},identity);
 assert.equal(dashboard.counts.moderation,moderationBaseline+3);
 assert.equal(dashboard.counts.complaints,complaintBaseline+1);
});

test('interés recibido supera filtros opcionales sin revelar datos privados ni anular seguridad',async()=>{
 const viewer=17;
 const prefs={interests:[],hobbies:[],intentions:[],careers:['Derecho'],minAge:40,maxAge:50,
  gender:'Hombre',filterCity:true,city:'La Paz',zodiacSigns:['Tauro'],
  locationConsent:true,location:{latitude:-16.5,longitude:-68.15},radiusKm:25};
 await call(viewer,'preferences/save',prefs);
 await call(5,'preferences/save',{...prefs,showBirthday:false,showZodiac:false,
  location:{latitude:-17.4,longitude:-66.15}});
 assert.ok(!(await call(viewer,'discover',{})).items.some(p=>p.uid===uid(5)));
 const firstInterest=await vote(5,viewer,'match');
 assert.equal(firstInterest.matched,false);
 assert.equal(firstInterest.pending,true);
 assert.equal((await vote(4,viewer,'pass')).pending,false);
 await vote(6,viewer,'match');
 await call(viewer,'block',{uid:uid(6)});
 await vote(11,viewer,'match');
 await db.doc('users/'+uid(11)).update({status:'suspended'});
 await vote(13,viewer,'match');
 await db.doc('profiles/'+uid(13)).update({verificationStatus:'pending'});
 await vote(15,viewer,'match');
 await db.doc('users/'+uid(15)).update({dob:F.delete()});
 await db.doc('profiles/'+uid(15)).update({age:17});
 const {items}=await call(viewer,'discover',{});
 assert.equal(items[0]?.uid,uid(5));
 for(const excluded of [4,6,11,13,15])assert.ok(!items.some(p=>p.uid===uid(excluded)));
 for(const field of ['zodiac','birthdayDayMonth','dob','distanceKmApprox','incomingInterest'])assert.equal(items[0][field],undefined);
 assert.equal((await pairDocs(viewer,5)).length,0);
 await assert.rejects(call(viewer,'message',{matchId:id(viewer,5),text:'Pendiente',requestId:randomUUID()}),{status:403});
 for(const excluded of [6,11,13,15])await assert.rejects(vote(viewer,excluded,'match'),{status:403});
 const result=await call(viewer,'respond',{uid:uid(5),action:'match'});
 assert.equal(result.pending,undefined);
 assert.equal(result.matchId,id(viewer,5));
 assert.ok((await pairDocs(viewer,5))[0].get('active'));
 assert.equal((await pending(viewer,result.matchId).get()).exists,true);
 assert.equal((await pending(5,result.matchId).get()).exists,true);
 const app=initializeApp({projectId:'demo-matchu',apiKey:'demo-key'},randomUUID());
 try{
  const session=getAuth(app);
  connectAuthEmulator(session,'http://127.0.0.1:9099',{disableWarnings:true});
  await signInWithEmailAndPassword(session,students[viewer].email,students[viewer].password);
  const store=getFirestore(app);
  connectFirestoreEmulator(store,'127.0.0.1',8080);
  const matches=await getDocs(query(collection(store,'matches'),where('members','array-contains',uid(viewer)),limit(50)));
  assert.equal(matches.docs.filter(doc=>doc.id===result.matchId&&doc.get('active')===true).length,1);
 }finally{await deleteApp(app);}
});
