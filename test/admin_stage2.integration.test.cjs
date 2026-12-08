const {test,before,after} = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const {createAdminStage2} = require('../server/admin_stage2.cjs');
const {createReports} = require('../server/reports.cjs');
const {academicSelection} = require('../server/academic.cjs');
const {listVerifications} = require('../server/verifications.cjs');

process.env.MATCHU_ENV='emulator';
const {db,FieldValue:F} = require('../server/firebase.cjs').services();
const stage = createAdminStage2({db,F});
const reports = createReports({db,F,provider:{}});
const staff = {active:true,role:'administrador',owner:true,displayName:'Administradora de QA'};
const admin = {uid:'stage2-qa-admin',staff,token:{role:'administrador'},user:{displayName:staff.displayName}};
const a = {uid:'stage2-qa-ana',staff:null,token:{},user:{displayName:'Ana Flores'}};
const b = {uid:'stage2-qa-bruno',staff:null,token:{},user:{displayName:'Bruno Paz'}};
const c = {uid:'stage2-qa-celia',staff:null,token:{},user:{displayName:'Celia Flores'}};
const date = new Date('2026-11-17T14:30:00Z');
const academics = {departmentId:'cochabamba',universityId:'univalle',careerId:'ingenieria-de-sistemas'};
const call = (name,body={},actor=admin)=>stage.route('/admin/stage2/'+name,body,actor);
const report = (name,body,actor=admin)=>reports.route('/reports/'+name,body,actor);
const nonce = ()=>crypto.randomBytes(16).toString('hex');

before(async()=>{
 assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');
 const rows={
  ['staff/'+admin.uid]:staff,['users/'+admin.uid]:{status:'active',createdAt:date},
  'academicCatalog/department--cochabamba':{label:'Cochabamba',enabled:true},
  'academicCatalog/university--univalle':{label:'Universidad Privada del Valle',acronym:'UNIVALLE',enabled:true,locations:{cochabamba:['Cochabamba']}},
  'academicCatalog/offering--univalle--cochabamba':{departmentId:'cochabamba',universityId:'univalle',enabled:true,
   careers:{'ingenieria-de-sistemas':'Ingeniería de Sistemas',medicina:'Medicina'}},
  'categories/stage2-qa-reason':{type:'reportReason',label:'Acoso',enabled:true},
  'matches/stage2-qa-match':{members:[a.uid,b.uid],createdAt:date,lastMessagePreview:'CHAT PRIVADO QA'},
  'matches/stage2-qa-match/messages/private':{senderUid:a.uid,text:'CHAT PRIVADO QA',createdAt:date},
  'matches/stage2-qa-empty-match':{members:[a.uid,c.uid],createdAt:date},
  'messageEvents/stage2-qa-one':{uid:a.uid,matchId:'stage2-qa-match',createdAt:date},
  'messageEvents/stage2-qa-two':{uid:b.uid,matchId:'stage2-qa-match',createdAt:new Date(+date+2000)},
  'interactionEvents/stage2-qa-like':{uid:a.uid,targetUid:b.uid,kind:'like',createdAt:date},
  'interactionEvents/stage2-qa-pass':{uid:b.uid,targetUid:c.uid,kind:'pass',createdAt:date},
 };
 for(const actor of [a,b,c]){
  rows['users/'+actor.uid]={displayName:actor.user.displayName,email:actor.uid+'@example.test',
   dob:'2000-01-01',status:'active',createdAt:date};
  rows['profiles/'+actor.uid]={displayName:actor.user.displayName,gender:actor===b?'Hombre':'Mujer',
   ...academics,careerId:actor===b?'medicina':academics.careerId,verificationStatus:'approved',visible:true,eligible:true};
 }
 const batch=db.batch();for(const [path,value] of Object.entries(rows))batch.set(db.doc(path),value);
 await batch.commit();
});
after(()=>db.terminate());

test('Usuarios, Dashboard y Reportes combinan filtros sobre la misma fuente',async()=>{
 await assert.rejects(()=>call('dashboard',{},a),{status:403});
 const users=await call('students',{query:'flores',...academics,status:'active'});
 assert.deepEqual(users.items.map(u=>u.name),['Ana Flores','Celia Flores']);
 assert.equal((await call('students',{query:'BRUNO',...academics})).total,0);
 const filters={type:'students',...academics};
 const preview=await call('preview',filters);
 assert.equal(preview.counts.students,2);
 assert.deepEqual(preview.items.map(u=>u.id).sort(),[a.uid,c.uid].sort());
 assert.ok(preview.filters.includes('Carrera: Ingeniería de Sistemas'));
 assert.equal((await call('dashboard',academics)).counts.students,2);
 const pdf=await call('pdf',filters);
 assert.equal(pdf.contentType,'application/pdf');
 assert.equal(pdf.bytes.subarray(0,5).toString(),'%PDF-');
 const general=await call('preview',{type:'general'});
 assert.ok(general.sections.activity.some(row=>row.action==='Exportó un reporte en PDF'));
 assert.equal(general.charts.matches.length,2);
});

test('Universidades e Interacciones conservan identificadores y hacen visible el nuevo catálogo',async()=>{
 const suffix=nonce().slice(0,8);
 const categoryLabel='Categoría de QA '+suffix, interestLabel='Interés de QA '+suffix, updatedInterest='Interés corregido de QA '+suffix;
 const university=await call('save',{type:'university',label:'Universidad exclusiva QA '+suffix,acronym:'U'+suffix,departmentId:'cochabamba'});
 const course=await call('save',{type:'career',label:'Computación de QA',departmentId:'cochabamba',universityId:university.id});
 await call('save',{type:'career',id:course.id,label:'Ingeniería de QA',departmentId:'cochabamba',universityId:university.id});
 const selection=await db.runTransaction(tx=>academicSelection(tx,db,{
  departmentId:'cochabamba',universityId:university.id,careerId:course.id,
 },{}));
 assert.equal(selection.career,'Ingeniería de QA');
 assert.equal(selection.careerId,course.id);
 await assert.rejects(()=>call('save',{type:'career',label:'Ingeniería de QA',departmentId:'cochabamba',universityId:university.id}),{status:409});
 const category=await call('save',{type:'category',label:categoryLabel});
 const interest=await call('save',{type:'interest',categoryId:category.id,label:interestLabel});
 await db.doc('preferences/'+a.uid).set({interests:[interestLabel]});
 await call('save',{type:'interest',id:interest.id,categoryId:category.id,label:updatedInterest});
 const catalog=await call('catalog');
 assert.ok(catalog.interests.find(row=>row.id===interest.id&&row.categoryId===category.id));
 assert.ok(catalog.universities.find(row=>row.id==='univalle'));
 const detail=await call('detail',{uid:a.uid});
 assert.deepEqual(detail.student.interests,[updatedInterest]);
 assert.deepEqual(detail.student.categories,[categoryLabel]);
});

test('Matches enviados, Pass, conexiones y conversaciones usan eventos y excluyen contenido privado',async()=>{
 const like=await call('interactions',{type:'like',query:'bruno',from:'2026-11-17',to:'2026-11-17'});
 assert.equal(like.total,1);assert.equal(like.items[0].sent,1);assert.equal(like.items[0].received,1);
 assert.equal((await call('interactions',{type:'pass',query:'celia'})).total,1);
 const matches=await call('interactions',{type:'matches',query:'ana'});
 assert.deepEqual(matches.overview,{matches:2,withConversation:1,withoutConversation:1,messages:2,average:2,percentage:50});
 const chat=await call('interactions',{type:'conversations',query:'ana'});
 assert.deepEqual(chat.items[0].participation.map(p=>p.count),[1,1]);
 assert.equal(chat.items[0].last,'2026-11-17T14:30:02.000Z');
 assert.ok(!JSON.stringify(chat).includes('CHAT PRIVADO QA'));
  assert.equal((await call('interactions',{type:'matches',from:'2026-11-18',to:'2026-11-18'})).total,0);
 assert.equal((await call('interactions',{type:'pendingInterests'})).total,0);
 const batch=db.batch();
 batch.set(db.doc('interactionEvents/stage2-qa-historical'),{uid:c.uid,targetUid:b.uid,kind:'superlike',createdAt:date});
 batch.set(db.doc('interactionEvents/stage2-qa-duplicate-like'),{uid:c.uid,targetUid:b.uid,kind:'like',createdAt:new Date(+date+1000)});
 batch.set(db.doc('matches/stage2-qa-duplicate'),{members:[b.uid,a.uid],createdAt:date});
 await batch.commit();stage.invalidate();
 try{
  const pending=await call('interactions',{type:'pendingInterests'});
  assert.equal(pending.total,1);
  assert.equal(pending.items[0].kind,'match');
  assert.equal(pending.items[0].interestStatus,'pending');
  assert.equal((await call('interactions',{type:'like'})).total,2);
  assert.equal((await call('interactions',{type:'matches'})).total,2);
 }finally{
  const cleanup=db.batch();
  cleanup.delete(db.doc('interactionEvents/stage2-qa-historical'));
  cleanup.delete(db.doc('interactionEvents/stage2-qa-duplicate-like'));
  cleanup.delete(db.doc('matches/stage2-qa-duplicate'));
  await cleanup.commit();stage.invalidate();
 }
});

test('Verificaciones conserva los tres estados y exige permiso de administrador', async()=>{
 const states=['pending','approved','rejected'];
 const refs=states.map(status=>db.doc('verificationRequests/stage2-qa-'+status));
 try{
  await Promise.all(refs.map((ref,index)=>ref.set({uid:a.uid,status:states[index],createdAt:date})));
  for(const status of states){
   const response=await listVerifications(db,{status},staff);
   const request=response.items.find(item=>item.id==='stage2-qa-'+status);
   assert.equal(request.student.displayName,'Ana Flores');
   assert.equal(request.status,status);
  }
  await assert.rejects(listVerifications(db,{status:'pending'},null),{status:403});
 }finally{
  await Promise.all(refs.map(ref=>ref.delete()));
 }
});

test('Detalle y PDF de estudiante reúnen el historial real con secciones vacías explícitas',async()=>{
 const search=await call('students',{query:'ANA FLORES'});
 assert.equal(search.exactId,a.uid);
 assert.equal((await call('students',{query:'Flores'})).exactId,null);
 assert.equal(search.items[0].dob,undefined);
 await assert.rejects(()=>call('detail',{uid:a.uid},b),{status:403});
 const detail=await call('detail',{uid:a.uid});
 const sections=Object.fromEntries(detail.sections.map(section=>[section.title,section.rows]));
 assert.equal(Object.keys(sections).length,17);
 assert.ok(sections['DATOS PERSONALES'].some(r=>r.label==='Fecha de nacimiento'&&r.value==='01/01/2000'));
 assert.ok(sections['INTERESES ENVIADOS'].some(r=>r.value.includes(b.uid+'@example.test')));
 assert.equal(sections['INTERESES RECIBIDOS'][0].value,'No tiene intereses recibidos.');
 assert.ok(!JSON.stringify(sections).includes('CHAT PRIVADO QA'));
 assert.ok(sections['MATCHES CONFIRMADOS'].some(r=>r.value.includes('Match enviado')));
 assert.ok(sections['MENSAJES Y CONVERSACIONES'].some(r=>r.value.includes('50.0 %')));
 const inactive=await call('detail',{uid:admin.uid});
 assert.equal(inactive.sections.find(s=>s.title==='MATCHES CONFIRMADOS').rows[0].value,'No tiene Matches.');
 const stats=await call('statistics',{type:'like'});
 assert.equal(stats.counts.like,1);
 assert.equal(stats.charts.sentLikeRanking[0].label,'Ana Flores');
 await assert.rejects(()=>call('statistics',{type:'like'},b),{status:403});
 const document=await call('detailPdf',{uid:a.uid});
 assert.equal(document.bytes.subarray(0,5).toString(),'%PDF-');
});

test('Denuncias registran revisión y sanción temporal idempotente con historial y auditoría',async()=>{
 const submitted=await report('submit',{targetUid:b.uid,reasonId:'stage2-qa-reason',requestId:nonce()},a);
 const listed=await report('moderation-list',{status:'pending',query:'bruno',reasonId:'stage2-qa-reason'});
 assert.equal(listed.items[0].id,submitted.id);
 await assert.rejects(()=>report('moderate',{id:submitted.id,action:'review',reason:'',requestId:nonce()}),{status:400});
 await report('moderate',{id:submitted.id,action:'review',reason:'Revisión de control',requestId:nonce()});
 const decision={id:submitted.id,action:'temporary',days:3,reason:'Sanción aislada de control',requestId:nonce()};
 await assert.rejects(()=>report('moderate',decision,a),{status:403});
 await report('moderate',decision);
 await report('moderate',decision);
 const target=await db.doc('users/'+b.uid).get();
 assert.equal(target.get('status'),'suspended');
 assert.ok(target.get('sanction').until.toMillis()>Date.now()+2*86400000);
 const resolved=await report('moderation-list',{status:'resolved',query:'ana'});
 assert.deepEqual(resolved.items[0].history.map(h=>h.action),['review','temporary']);
 stage.invalidate();
 assert.equal((await call('dashboard')).counts.sanctions,1);
});

test('Todos los tipos de informe disponibles generan una vista previa y un PDF',async()=>{
 const types=['general','students','universities','careers','departments','gender','interests','zodiac','hobbies',
  'verifications','like','pendingInterests','pass','matches','messages','complaints','sanctions'];
 for(const type of types){
  const preview=await call('preview',{type});
  assert.ok(preview.title && preview.snapshotId,type);
  const result=await call('pdf',{type,snapshotId:preview.snapshotId,preview:true});
  assert.equal(result.contentType,'application/pdf',type);
  assert.equal(result.bytes.subarray(0,5).toString(),'%PDF-',type);
  assert.deepEqual(await call('pdf',{type,snapshotId:preview.snapshotId,exportOnly:true}),{ok:true});
 }
 const snapshot=await call('preview',{type:'careers'});
 await assert.rejects(call('pdf',{type:'general',snapshotId:snapshot.snapshotId,exportOnly:true}),{status:409});
});
