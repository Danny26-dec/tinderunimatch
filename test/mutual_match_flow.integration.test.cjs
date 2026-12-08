const {test,before,after}=require('node:test');
const assert=require('node:assert/strict');
const {randomUUID}=require('node:crypto');
process.env.MATCHU_ENV='emulator';
const {services}=require('../server/firebase.cjs');
const {auth,db,FieldValue:F}=services();
const {createSocial,pairId}=require('../server/social.cjs');
const social=createSocial({db,F,auth,media:{readPhoto:async()=>Buffer.from('only-isolated-test-photo')}});
const prefix='mutual-flow-'+randomUUID().replaceAll('-','').slice(0,12);
const ids=['a','b','c','d','admin'].map(x=>prefix+'-'+x);
const call=(actor,path,body={})=>social.route('/social/'+path,body,{uid:ids[actor]});
const matchId=(a,b)=>pairId(ids[a],ids[b]);

before(async()=>{
 assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');
 assert.equal(process.env.FIREBASE_AUTH_EMULATOR_HOST,'127.0.0.1:9099');
 for(const [index,uid] of ids.entries()){
  await auth.createUser({uid,email:uid+'@example.test',emailVerified:true});
  await db.doc('users/'+uid).set({status:'active',displayName:index===4?'Administradora QA':'Estudiante QA '+index});
  await db.doc('profiles/'+uid).set({uid,displayName:index===4?'Administradora QA':'Estudiante QA '+index,firstName:index===4?'Administradora':'Estudiante',age:24,career:'Medicina',visible:true,eligible:true,complete:true,verificationStatus:'approved',photos:[{id:'qa-photo'}]});
 }
 await db.doc('staff/'+ids[4]).set({role:'administrador',active:true,permissions:['users']});
});

after(async()=>{
 for(const uid of ids){
  const votes=await db.collection('votes/'+uid+'/targets').get();
  await Promise.all(votes.docs.map(doc=>doc.ref.delete()));
  for(const collection of ['users','profiles','staff','preferences','notificationPreferences','matchResponses']){
   const ref=db.doc(collection+'/'+uid);await ref.delete().catch(()=>{});
  }
  await auth.deleteUser(uid).catch(()=>{});
 }
 for(const collection of ['matches','notifications','interactionEvents','matchCelebrations','votes','matchResponses']){
  const rows=await db.collection(collection).get();
  await Promise.all(rows.docs.filter(d=>JSON.stringify(d.data()).includes(prefix)||d.id.includes(prefix)).map(d=>d.ref.delete()));
 }
 await db.terminate();
});

test('Match envoyé reste pendiente y el destinatario recibe aviso con nombre y perfil consultable',async()=>{
 const result=await call(0,'vote',{uid:ids[1],kind:'match'}),id=matchId(0,1);
 assert.equal(result.pending,true);assert.equal(result.matched,false);assert.equal(result.matchId,null);
 assert.equal((await db.doc('matches/'+id).get()).exists,false);
 const notice=await db.doc('notifications/interest_'+id+'_'+ids[1]+'_'+ids[0]).get();
 assert.equal(notice.get('title'),'¡Le interesas a alguien!');
 assert.equal(notice.get('body'),'Estudiante QA 0 quiere conectar contigo');
 assert.equal(notice.get('entityId'),ids[0]);
 assert.equal(notice.get('respondedAt'),undefined);
 const profile=await call(1,'profile',{uid:ids[0]});
 assert.equal(profile.profile.displayName,'Estudiante QA 0');
 assert.deepEqual(profile.profile.photoIds,['qa-photo']);
 await assert.rejects(()=>call(0,'message',{matchId:id,text:'Sin aceptación',requestId:'pending_chat_000001'}),{status:403});
});

test('Pass cierra el interés sin conexión, chat ni aviso de rechazo',async()=>{
 const id=matchId(2,3);
 await call(2,'vote',{uid:ids[3],kind:'match'});
 const pass=await call(3,'respond',{uid:ids[2],action:'pass'});
 assert.equal(pass.matched,false);assert.equal((await db.doc('matches/'+id).get()).exists,false);
 assert.equal((await db.doc('matchResponses/'+id+'_'+ids[3]).get()).get('action'),'pass');
 assert.equal((await db.doc('notifications/interest_'+id+'_'+ids[3]+'_'+ids[2]).get()).get('response'),'pass');
 assert.equal((await db.collection('notifications').where('recipientUid','==',ids[2]).where('type','==','match').get()).size,0);
 await assert.rejects(()=>call(3,'message',{matchId:id,text:'Sin aceptación',requestId:'passed_chat_000001'}),{status:403});
 assert.equal((await call(3,'respond',{uid:ids[2],action:'match'})).matched,false);
});

test('aceptación mutua idempotente crea una conexión y dos avisos únicos; ambos pueden conversar',async()=>{
 const id=matchId(0,1);
 // Simulates the historical reverse vote that previously caused an immediate Match.
 await db.doc('votes/'+ids[1]+'/targets/'+ids[0]).set({uid:ids[1],targetUid:ids[0],kind:'like',createdAt:F.serverTimestamp()});
 const sent=await call(0,'vote',{uid:ids[1],kind:'match'});
 assert.equal(sent.matched,false);assert.equal(sent.pending,true);
 assert.equal((await db.doc('matches/'+id).get()).exists,false);
 const results=await Promise.all(Array.from({length:8},()=>call(1,'respond',{uid:ids[0],action:'match'})));
 assert.equal(results.filter(r=>r.matched).length,8);
 assert.equal((await db.doc('matches/'+id).get()).get('active'),true);
 assert.deepEqual((await db.doc('matches/'+id).get()).get('members'),[ids[0],ids[1]].sort());
 for(const uid of [ids[0],ids[1]]){
  assert.equal((await db.collection('notifications').where('recipientUid','==',uid).where('type','==','match').get()).size,1);
  assert.equal((await db.doc('matchCelebrations/'+uid+'/pending/'+id).get()).exists,true);
 }
 const body={matchId:id,text:'Hola desde la prueba aislada',requestId:'mutual_chat_message_0001'};
 assert.equal((await call(0,'message',body)).ok,true);
 assert.equal((await call(1,'message',{...body,requestId:'mutual_chat_message_0002'})).ok,true);
 assert.equal((await db.collection('matches/'+id+'/messages').get()).size,2);
});

test('una cuenta Administrador también puede responder a un Match y aparecer en Descubrir',async()=>{
 const feed=await call(0,'discover');assert.ok(feed.items.some(profile=>profile.uid===ids[4]));
 const id=matchId(0,4);await call(0,'vote',{uid:ids[4],kind:'match'});
 assert.equal((await call(4,'respond',{uid:ids[0],action:'match'})).matched,true);
 assert.equal((await db.doc('matches/'+id).get()).get('active'),true);
});
