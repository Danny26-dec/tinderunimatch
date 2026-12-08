const PDFDocument = require('pdfkit');
const {randomUUID}=require('node:crypto');
const {check,can} = require('./policy.cjs');
const {auditLabel,safeAuditDetail,auditText} = require('./admin_audit.cjs');
const {normalize} = require('./administration.cjs');
const {ageFromDob,zodiac,signs} = require('./birth_matches.cjs');
const {readCatalog,saveCatalog} = require('./admin_catalog.cjs');
const FIRST_RECORD_DAY='2026-11-14';

const titles = {
 general:'Informe general de MatchU',students:'Estudiantes registrados',universities:'Universidades',
 careers:'Carreras',departments:'Departamentos',gender:'Género',ages:'Edades',categories:'Categorías',
 interests:'Intereses',verifications:'Verificaciones',like:'Matches enviados',pendingInterests:'Matches pendientes',pass:'PASS',matches:'Matches confirmados',
 conversations:'Conversaciones',messages:'Mensajes',matchRanking:'Ranking de Matches',
 messageRanking:'Ranking de mensajes',complaints:'Denuncias',sanctions:'Suspendidos o bloqueados',
 activity:'Actividad del equipo',zodiac:'Signos zodiacales',hobbies:'Hobbies',likeRanking:'Estudiantes con más intereses recibidos',
 sentLikeRanking:'Estudiantes con más intereses enviados',registrationTimeline:'Registros por mes',activityTimeline:'Actividad de Descubrir y moderación por mes',matchTimeline:'Matches confirmados por mes',interactionComparison:'Interacciones registradas',passTimeline:'Pass por mes',verificationTimeline:'Solicitudes por mes',
 rejectionReasons:'Motivos de rechazo',complaintTimeline:'Denuncias por mes',complaintReasons:'Motivos de denuncia',
 complaintActions:'Medidas aplicadas',conversationParticipation:'Mensajes por participante',
 individualTimeline:'Actividad por fecha',accountStates:'Estado de las cuentas',
};
const states = {active:'Activa',pending:'Pendiente',rejected:'Rechazada',suspended:'Suspendida',
 approved:'Aprobada',in_review:'En revisión',resolved:'Resuelta',blocked:'Bloqueada'};
const human = value => states[value] ?? value;
const iso = value => value?.toDate?.()?.toISOString() ?? (value instanceof Date ? value.toISOString() : value ?? null);
const sortDate = (a,b) => String(b.date ?? '').localeCompare(String(a.date ?? ''));
const group = (rows, values) => {
 const counts = new Map();
 for(const row of rows) for(const value of new Set([].concat(values(row) ?? []))) {
  const label = value === '' || value == null ? 'No registrado' : String(value);
  counts.set(label,(counts.get(label) ?? 0)+1);
 }
 const total = [...counts.values()].reduce((sum,n)=>sum+n,0);
 return [...counts].map(([label,count])=>({label,count,percent:100*count/total}))
  .sort((a,b)=>b.count-a.count || a.label.localeCompare(b.label,'es'));
};
async function read(db,collection,fields) {
 const values = [];
 let cursor;
 for (;;) {
  let q = db.collection(collection).orderBy('__name__').select(...fields).limit(300);
  if (cursor) q = q.startAfter(cursor);
  const page = await q.get();
  values.push(...page.docs.map(d=>({...d.data(),id:d.id})));
  if (page.size < 300) return values;
  cursor=page.docs.at(-1);
 }
}
const boliviaDay = value => Number.isFinite(+new Date(value)) && value ? new Date(+new Date(value)-14400000).toISOString().slice(0,10) : null;
const month = value => boliviaDay(value)?.slice(0,7)??null;
const monthly = rows => group(rows.filter(r=>month(r.date)),r=>month(r.date))
 .sort((a,b)=>a.label.localeCompare(b.label));
function dateFilter(b, now = new Date()) {
 const today = new Intl.DateTimeFormat('sv-SE',{timeZone:'America/La_Paz'}).format(now);
 for (const key of ['from','to']) if (b[key] !== undefined && b[key] !== '') {
  check(typeof b[key]==='string' && /^\d{4}-\d{2}-\d{2}$/.test(b[key]),'Fecha inválida.',400);
  const value = new Date(b[key]+'T04:00:00Z');
  check(Number.isFinite(+value) && value.toISOString().slice(0,10)===b[key],'Fecha inválida.',400);
  check(b[key]>=FIRST_RECORD_DAY,'La fecha es anterior al inicio de los registros.',400);
  check(b[key]<=today,'No puedes seleccionar una fecha futura.',400);
 }
 check(!b.from || !b.to || b.from<=b.to,'La fecha Desde no puede ser posterior a la fecha Hasta.',400);
 const start=b.from ? +new Date(b.from+'T04:00:00Z') : -Infinity;
 const end=b.to ? +new Date(b.to+'T04:00:00Z')+86400000 : Infinity;
 return value => (!b.from&&!b.to) || (!!value && +new Date(value)>=start && +new Date(value)<end);
}
const rowStatus = (u,p) => {
 if (u.status === 'blocked') return 'blocked';
 if (u.status === 'suspended' && (!u.sanction?.until || +new Date(iso(u.sanction.until)) > Date.now())) return 'suspended';
 return p.verificationStatus === 'approved' ? 'active' : p.verificationStatus === 'rejected' ? 'rejected' : 'pending';
};
const actorLabel = i => auditText(i.account?.displayName) || auditText(i.staff?.displayName) ||
 auditText(i.user?.displayName) || auditText(i.user?.email) || 'Administrador sin nombre registrado';

const statScopes={
 students:['students','gender','ages','universities','careers','departments','interests','hobbies','zodiac'],
 universities:['universities'],careers:['careers'],departments:['departments'],
 verifications:['verifications','rejectionReasons','verificationTimeline'],
 complaints:['complaints','complaintReasons','complaintActions','complaintTimeline'],
 like:['sentLikeRanking','likeRanking'],pendingInterests:['pendingInterests'],pass:['pass','passTimeline'],matches:['matches','matchRanking'],
 conversations:['conversations','messages','messageRanking','conversationParticipation'],
 interests:['interests'],hobbies:['hobbies'],zodiac:['zodiac'],
};
function createAdminStage2({db,F,media}) {
 let cached, pending, revision=0;
 const reportSnapshots=new Map();
 function invalidate() { cached=null; revision++; }
 async function source() {
  if(cached?.until>Date.now()) return cached.data;
  if(pending) return pending;
  const current=revision;
  pending=load().then(data=>{if(current===revision)cached={data,until:Date.now()+10000};return data;}).finally(()=>{pending=null;});
  return pending;
 }
 async function load() {
  const [catalog,users,profiles,prefs,votes,matches,messages,verifications,complaints,audit,security,staff,blocks,actions,searches] = await Promise.all([
   readCatalog(db),
   read(db,'users',['firstName','lastName','displayName','email','dob','status','sanction','createdAt']),
   read(db,'profiles',['firstName','lastName','displayName','age','gender','departmentId','universityId','careerId','department','university','career','careerLabel','verificationStatus','bio','semester','photos','mainPhotoId']),
   read(db,'preferences',['interests','hobbies','intentions','careers','gender','minAge','maxAge','zodiacSigns','city','radiusKm','locationConsent','showBirthday','showZodiac','updatedAt']),
   read(db,'interactionEvents',['uid','targetUid','kind','createdAt']),
   read(db,'matches',['members','createdAt','active','lastMessageAt','unmatchedAt','blockedAt','deletedAt','recoveredAt']),
   read(db,'messageEvents',['uid','matchId','createdAt']),
   read(db,'verificationRequests',['uid','status','createdAt','reviewedAt','reason','reviewerUid']),
   read(db,'reports',['reporterUid','targetUid','reason','reasonId','status','createdAt','resolvedAt','details','decision','reviewerName','history']),
   read(db,'auditLogs',['actorUid','actorLabel','action','reason','timestamp','targetId','added']),
   read(db,'securityEvents',['actorUid','actorLabel','action','timestamp','targetId']),
   read(db,'staff',['displayName','email']),
   read(db,'socialBlocks',['members','blockedBy','blockedByUids','active','createdAt','updatedAt']),
   read(db,'accountActions',['uid','action','reason','at','until','actorName']),
   read(db,'searchEvents',['uid','createdAt','candidateCount']),
  ]);
  const index = rows=>new Map(rows.map(r=>[r.id,r]));
  const pIndex=index(profiles), prefsIndex=index(prefs), universities=index(catalog.universities),
   departments=index(catalog.departments), offerings=index(catalog.offerings), categories=index(catalog.categories), staffIndex=index(staff);
  const indexUser=index(users);
  const interestLookup=new Map(catalog.interests.flatMap(x=>[x.label,...(x.previousLabels??[])].map(l=>[normalize(l),x])));
  const students=users.filter(u=>!['deleted','deleting'].includes(u.status)).map(u=>{
   const p=pIndex.get(u.id)??{},pref=prefsIndex.get(u.id)??{},selected=(pref.interests??[]).map(l=>interestLookup.get(normalize(l)));
   const firstName=p.firstName??u.firstName??'',lastName=p.lastName??u.lastName??'';
   const unique=(rows)=>rows.length===1?rows[0].id:'';
   const universityId=p.universityId||unique(catalog.universities.filter(x=>[x.acronym,x.label].some(label=>label&&normalize(label)===normalize(p.university))));
   const university=universities.get(universityId);
   const departmentId=p.departmentId||unique(catalog.departments.filter(x=>normalize(x.label)===normalize(p.department)))||
    unique(Object.keys(university?.locations??{}).map(id=>({id})));
   const offering=offerings.get(universityId+'--'+departmentId);
   const careerId=p.careerId||unique(Object.entries(offering?.careers??{}).filter(([,label])=>normalize(label)===normalize(p.career??p.careerLabel)).map(([id])=>({id})));
   const status=rowStatus(u,p);
   return {id:u.id,name:[firstName,lastName].filter(Boolean).join(' ')||p.displayName||u.displayName||'Estudiante',
    firstName,lastName,email:u.email??'',age:ageFromDob(u.dob)??p.age??null,gender:p.gender??'',
    departmentId,universityId,careerId,zodiac:zodiac(u.dob),hobbies:pref.hobbies??[],
    department:departments.get(departmentId)?.label??p.department??'',university:university?.label??p.university??'',
    career:offering?.careers?.[careerId]??p.career??p.careerLabel??'',
    interests:(pref.interests??[]).map((l,i)=>selected[i]?.label??l),interestIds:selected.filter(Boolean).map(x=>x.id),
    categoryIds:[...new Set(selected.filter(Boolean).map(x=>x.categoryId))],
    categories:[...new Set(selected.filter(Boolean).map(x=>categories.get(x.categoryId)?.label).filter(Boolean))],
    preferences:{hobbies:pref.hobbies??[],intentions:pref.intentions??[],careers:pref.careers??[],gender:pref.gender??'',
     minAge:pref.minAge??null,maxAge:pref.maxAge??null,zodiacSigns:pref.zodiacSigns??[],city:pref.city??null,
     radiusKm:pref.radiusKm??null,locationConsent:pref.locationConsent??null,showBirthday:pref.showBirthday??null,showZodiac:pref.showZodiac??null},
    status,accountStatus:['blocked','suspended'].includes(status)?status:'active',date:iso(u.createdAt)};
  });
  const byId=index(students), member=id=>{
   const u=byId.get(id);
   return u ? {id,name:u.name,email:u.email,age:u.age,university:u.university,career:u.career,
    photoId:pIndex.get(id)?.mainPhotoId??pIndex.get(id)?.photos?.[0]?.id??null} : {id,name:'Estudiante no disponible'};
  };
  const byMatch=new Map(), messagesByMatch=new Map();
  for(const m of messages) {
   if(!byMatch.has(m.matchId))byMatch.set(m.matchId,[]);
   if(!messagesByMatch.has(m.matchId))messagesByMatch.set(m.matchId,[]);
   messagesByMatch.get(m.matchId).push(m);
   byMatch.get(m.matchId).push({uid:m.uid,date:iso(m.createdAt)});
  }
  const pairKey = members => JSON.stringify([...members].sort());
  const canonical = new Map();
  for (const match of matches.filter(m=>m.members?.length===2 && m.members[0]!==m.members[1])
   .sort((a,b)=>String(iso(a.createdAt)??'').localeCompare(String(iso(b.createdAt)??'')))){
   const key=pairKey(match.members), existing=canonical.get(key);
   if(!existing){canonical.set(key,match);continue;}
   const previous=byMatch.get(existing.id)??[];
   previous.push(...(byMatch.get(match.id)??[]));
   byMatch.set(existing.id,previous);
   for(const message of messagesByMatch.get(match.id)??[]) message.matchId=existing.id;
   if(match.active===true && existing.active!==true) canonical.set(key,{...match,id:existing.id,createdAt:existing.createdAt});
  }
  const connections=[...canonical.values()].map(m=>{
   const events=(byMatch.get(m.id)??[]).sort(sortDate);
   const first=events.at(-1), prior=events.at(-2);
   return {id:m.id,members:m.members.map(member),date:iso(m.createdAt),active:m.active??null,start:first?.date??null,last:events[0]?.date??iso(m.lastMessageAt),
    startedBy:first&&(!prior||prior.date!==first.date)?member(first.uid).name:null,end:iso(m.unmatchedAt??m.blockedAt??m.deletedAt),
    recoveredAt:iso(m.recoveredAt),
    messages:events.length,participation:m.members.map(id=>({id,name:member(id).name,count:events.filter(e=>e.uid===id).length}))};
  });
  const isInterest = vote => ['match','like','superlike'].includes(vote.kind);
  const latestVotes = new Map(), latestInterests = new Map();
  for(const vote of votes.filter(v=>isInterest(v)||v.kind==='pass')){
   const key=JSON.stringify([vote.uid,vote.targetUid]);
   for(const index of isInterest(vote)?[latestVotes,latestInterests]:[latestVotes]){
    const previous=index.get(key);
    if(!previous||String(iso(previous.createdAt)??'')<=String(iso(vote.createdAt)??''))index.set(key,vote);
   }
  }
  const blockedPairs=new Set(blocks.filter(b=>b.active!==false&&b.members?.length===2).map(b=>pairKey(b.members)));
  const interactions=votes.filter(v=>!isInterest(v)||
   latestInterests.get(JSON.stringify([v.uid,v.targetUid]))===v).map(v=>{
   const pair=pairKey([v.uid,v.targetUid]);
   const interest=isInterest(v);
   const pending=interest&&!canonical.has(pair)&&!blockedPairs.has(pair)&&
    latestVotes.get(JSON.stringify([v.uid,v.targetUid]))===v&&
    !isInterest(latestVotes.get(JSON.stringify([v.targetUid,v.uid]))??{});
   return {id:v.id,kind:interest?'match':v.kind,members:[member(v.uid),member(v.targetUid)],date:iso(v.createdAt),
    ...(interest?{interestStatus:pending?'pending':'sent'}:{})};
  });
  const reviews=verifications.map(v=>({id:v.id,student:member(v.uid),date:iso(v.createdAt),reviewedAt:iso(v.reviewedAt),status:v.status,reason:v.reason??'',
   reviewer:staffIndex.get(v.reviewerUid)?.displayName??staffIndex.get(v.reviewerUid)?.email??null}));
  const reports=complaints.map(v=>({id:v.id,members:[member(v.reporterUid),member(v.targetUid)],reason:v.reason,
   reasonId:v.reasonId,status:v.status,date:iso(v.createdAt),resolvedAt:iso(v.resolvedAt),details:v.details,
   decision:v.decision??'',reviewerName:v.reviewerName??'',history:v.history??[]}));
  const auditActor=a=>[a.actorLabel,staffIndex.get(a.actorUid)?.displayName,
   byId.get(a.actorUid)?.name,indexUser.get(a.actorUid)?.displayName,staffIndex.get(a.actorUid)?.email]
   .map(auditText).find(Boolean)??'Cuenta sin nombre disponible';
  const auditEvent=a=>{
   const verification=verificationsById.get(a.targetId);
   const complaint=reportsById.get(a.targetId);
   const target=byId.get(verification?.uid??complaint?.targetUid??a.targetId)?.name??catalogNames.get(a.targetId);
   return {id:a.id,actor:auditActor(a),action:auditLabel(a.action),date:iso(a.timestamp),
    reason:[safeAuditDetail(a.action,a.reason),target&&a.targetId!==a.actorUid?'Cuenta o registro: '+target:'',
     Number.isSafeInteger(a.added)?a.added+' categorías agregadas':''].filter(Boolean).join(' · ')};
  };
  const verificationsById=index(verifications),reportsById=index(complaints);
  const catalogNames=new Map(['departments','universities','categories','interests'].flatMap(key=>
   catalog[key].map(row=>[row.id,row.label])));
  const activity=[...audit,...security].filter(a=>staffIndex.has(a.actorUid)).map(auditEvent).sort(sortDate);
  return {catalog,students,byId,member,connections,interactions,reviews,reports,activity,messages,pIndex,prefsIndex,
   userIndex:indexUser,blocks,actions,searches,audit,security,auditEvent,
   logins:security.filter(e=>e.action==='login_verified').map(e=>({uid:e.actorUid,date:iso(e.timestamp)})).sort(sortDate)};
 }
 function filtered(source,b) {
  const period=dateFilter(b), q=normalize(b.query);
  const eventStatus=['verifications','complaints'].includes(b.type);
  const included=new Set(source.students.filter(s=>(!q||normalize(s.name).includes(q)||normalize(s.email).includes(q)) &&
   ['departmentId','universityId','careerId','gender'].every(k=>!b[k]||b[k]===s[k]) &&
   (!b.status||eventStatus||b.status===s.status) &&
   (!b.categoryId||s.categoryIds.includes(b.categoryId)) && (!b.interestId||s.interestIds.includes(b.interestId)) &&
   (!b.zodiac||b.zodiac===s.zodiac)&&(!b.hobby||s.hobbies.includes(b.hobby))).map(s=>s.id));
  const matches = rows=>rows.filter(r=>period(r.date)&&r.members.some(m=>included.has(m.id))).sort(sortDate);
  const students=source.students.filter(s=>included.has(s.id)&&period(s.date));
  const connections=matches(source.connections), interactions=matches(source.interactions);
  const relevant=new Map(source.connections.filter(r=>r.members.some(m=>included.has(m.id))).map(r=>[r.id,r]));
  const messages=source.messages.filter(m=>relevant.has(m.matchId)&&period(iso(m.createdAt)));
  const byMatch=new Map();
  for(const message of messages){
   if(!byMatch.has(message.matchId))byMatch.set(message.matchId,[]);
   byMatch.get(message.matchId).push(message);
  }
  const conversations=[...byMatch].map(([id,events])=>{
   const match=relevant.get(id);
   return {...match,messages:events.length,participation:match.participation.map(p=>({...p,count:events.filter(m=>m.uid===p.id).length}))};
  }).sort(sortDate);
  const like=interactions.filter(x=>x.kind==='match'),pass=interactions.filter(x=>x.kind==='pass');
  const pendingInterests=like.filter(x=>x.interestStatus==='pending');
  const moderation=interactions.filter(x=>['block','unblock','unmatch'].includes(x.kind));
  const reviews=source.reviews.filter(r=>included.has(r.student.id)&&period(r.date)&&
   (b.type!=='verifications'||!b.status||r.status===b.status)).sort(sortDate);
  const reports=matches(source.reports).filter(r=>(!b.reasonId||r.reasonId===b.reasonId)&&(b.type!=='complaints'||!b.status||r.status===b.status));
  const sanctions=students.filter(s=>['suspended','blocked'].includes(s.status));
  const activity=source.activity.filter(a=>period(a.date));
  const messageTotal=messages.length;
  const conversationMessages=conversations.reduce((n,m)=>n+m.messages,0);
  const cohort=connections.filter(m=>m.messages>0).length;
  const overview={matches:connections.length,withConversation:cohort,withoutConversation:connections.length-cohort,
   messages:messageTotal,average:conversations.length?conversationMessages/conversations.length:0,
   percentage:connections.length?100*cohort/connections.length:0};
  const charts={
   accountStates:group(students,s=>human(s.accountStatus)),
   students:group(students,s=>human(s.status)),universities:group(students,s=>s.university),careers:group(students,s=>s.career),
   departments:group(students,s=>s.department),gender:group(students,s=>s.gender),ages:group(students,s=>s.age),
   interests:group(students,s=>s.interests),zodiac:group(students,s=>s.zodiac),hobbies:group(students,s=>s.hobbies),verifications:group(reviews,r=>human(r.status)),
   like:group(like,r=>r.members[0].name),pass:group(pass,r=>r.members[0].name),
   pendingInterests:group(pendingInterests,r=>r.members[0].name),
   registrationTimeline:monthly(students),activityTimeline:monthly(interactions),matchTimeline:monthly(connections),
   interactionComparison:[{label:'PASS',count:pass.length},{label:'Matches enviados',count:like.length},
    {label:'Intereses pendientes',count:pendingInterests.length},
    {label:'Matches confirmados',count:connections.length}],
   moderation:group(moderation,r=>({block:'Bloqueo',unblock:'Desbloqueo',unmatch:'Eliminación de Match'})[r.kind]),
   matches:group(connections,m=>m.messages?'Con conversación':'Sin conversación'),
   conversations:group(conversations,x=>month(x.start)),messages:group(messages,x=>month(iso(x.createdAt))),
   matchRanking:group(connections,r=>r.members.map(m=>m.id)).map(x=>({...x,label:source.member(x.label).name})),
   likeRanking:group(like,r=>r.members[1].id).map(x=>({...x,label:source.member(x.label).name})),
   sentLikeRanking:group(like,r=>r.members[0].id).map(x=>({...x,label:source.member(x.label).name})),
   passTimeline:monthly(pass),
   verificationTimeline:monthly(reviews),
   rejectionReasons:group(reviews.filter(r=>r.status==='rejected'),r=>r.reason),
   complaintTimeline:monthly(reports),
   complaintReasons:group(reports,r=>r.reason),
   complaintActions:group(reports.flatMap(r=>r.history).filter(h=>period(iso(h.at))),h=>({warn:'Advertencia',temporary:'Suspensión temporal',permanent:'Suspensión permanente'}[h.action]?[{warn:'Advertencia',temporary:'Suspensión temporal',permanent:'Suspensión permanente'}[h.action]]:[])),
   conversationParticipation:conversations.flatMap(c=>c.participation.map(p=>({label:p.name+' · '+c.members.map(m=>m.name).join(' / '),count:p.count,percent:100*p.count/c.messages}))),
   messageRanking:group(messages,r=>r.uid).map(x=>({...x,label:source.member(x.label).name})),
   complaints:group(reports,r=>human(r.status)),sanctions:group(sanctions,s=>human(s.status)),activity:group(activity,r=>r.action),
  };
  for(const [key, choices] of [['verifications',['Pendiente','Aprobada','Rechazada']],['complaints',['Pendiente','En revisión','Resuelta','Rechazada']]]){
   for(const label of choices)if(!charts[key].some(row=>row.label===label))charts[key].push({label,count:0,percent:0});
  }
  const rows={students,verifications:reviews,like,pendingInterests,pass,matches:connections,conversations,moderation,
   complaints:reports.map(({details,history,...report})=>report),sanctions,activity};
  const counts=Object.fromEntries(Object.entries(charts).filter(([key])=>!key.endsWith('Timeline')&&!key.endsWith('Ranking')&&!['interactionComparison','accountStates'].includes(key)).map(([key,chart])=>[key,rows[key]?.length??chart.reduce((n,x)=>n+x.count,0)]));
  for(const key of ['universities','careers','departments','interests','zodiac','hobbies'])counts[key]=charts[key].filter(x=>x.label!=='No registrado').length;
  if(!['departmentId','universityId','careerId','gender','status','categoryId','interestId','from','to'].some(k=>b[k])){
   const {catalog}=source;
   counts.universities=catalog.universities.length;
   counts.departments=catalog.departments.length;
   counts.careers=new Set(catalog.offerings.flatMap(o=>Object.keys(o.careers??{}).map(id=>o.universityId+'--'+id))).size;
   counts.interests=catalog.interests.length;
  }
  return {overview,counts,charts,rows,interactions,messages,totalStudents:students.length};
 }
 const page=(rows,b)=>{const start=Number.isSafeInteger(b.offset)&&b.offset>=0?b.offset:0;return {items:rows.slice(start,start+25),total:rows.length,next:start+25<rows.length?start+25:null};};
 async function route(path,b,i) {
  const endpoint=path.split('/').at(-1);
  if(endpoint==='statistics')check(Object.hasOwn(statScopes,b.type),'Estadística no disponible.',400);
  const permission={catalog:'categories',save:'categories',dashboard:'dashboard',interactions:'dashboard',
   detail:'users',detailPdf:'users',detailExport:'users',students:'users',preview:'operationalReports',pdf:'operationalReports',
   statistics:{students:'users',universities:'categories',careers:'categories',departments:'categories',verifications:'verifications',complaints:'reports'}[b.type]??
    (['like','pendingInterests','pass','matches','conversations','interests','hobbies','zodiac'].includes(b.type)?'dashboard':null)}[endpoint];
  check(permission&&(can(i.staff,permission) || endpoint==='catalog' &&
   ['dashboard','users','operationalReports'].some(p=>can(i.staff,p))),'Permiso administrativo requerido.',403);
  if(endpoint==='save'){const result=await saveCatalog(db,F,i,b);invalidate();return result;}
  const current = await db.doc('staff/'+i.uid).get();
  const staff = current.data();
  check(staff?.active&&staff.role==='administrador'&&i.token?.role==='administrador'&&
   (staff.accessVersion??'initial')===(i.token?.accessVersion??'initial')&&
   (can(staff,permission)||endpoint==='catalog'&&['dashboard','users','operationalReports'].some(p=>can(staff,p))),
   'Permiso revocado.',403);
  if(endpoint==='pdf'&&b.snapshotId){
   const saved=reportSnapshots.get(b.snapshotId);
   check(saved&&saved.uid===i.uid&&saved.type===b.type&&saved.until>Date.now(),
    'La consulta venció. Pulsa Buscar de nuevo.',409);
   if(b.exportOnly===true){
    await db.collection('auditLogs').add({actorUid:i.uid,actorLabel:saved.report.actor,
     action:'report_exported_pdf',reason:saved.report.title,timestamp:F.serverTimestamp(),outcome:'success'});
    invalidate();
    return {ok:true};
   }
   const bytes=await pdf(saved.report,b.theme);
   if(b.preview!==true){
    await db.collection('auditLogs').add({actorUid:i.uid,actorLabel:saved.report.actor,
     action:'report_exported_pdf',reason:saved.report.title,timestamp:F.serverTimestamp(),outcome:'success'});
    invalidate();
   }
   return {bytes,contentType:'application/pdf',filename:'MatchU_'+saved.type+'.pdf'};
  }
  check(endpoint!=='pdf'||b.exportOnly!==true,'Busca el informe antes de exportar.',400);
  if(endpoint!=='catalog'&&!['detail','detailPdf','detailExport'].includes(endpoint))dateFilter(b);
  if(endpoint==='catalog'){
   const data=await source();
   const students=data.students;
   return {...data.catalog,signs,usage:{departments:group(students,s=>s.departmentId),universities:group(students,s=>s.universityId),
    universityDepartments:group(students,s=>s.universityId&&s.departmentId?s.universityId+'--'+s.departmentId:[]),
    careers:group(students,s=>s.careerId?s.universityId+'--'+s.departmentId+'--'+s.careerId:[]),
    categories:group(students,s=>s.categoryIds),interests:group(students,s=>s.interestIds)}};
  }
  const data=await source();
  if(['detail','detailPdf','detailExport'].includes(endpoint)){
   const student=data.byId.get(b.uid);check(student,'Cuenta no disponible.',404);
   const related=rows=>rows.filter(r=>r.members.some(m=>m.id===student.id)).sort(sortDate);
   const votes=related(data.interactions);
   const matches=related(data.connections);
   const complaints=related(data.reports);
   const logins=data.logins.filter(e=>e.uid===student.id);
   const p=data.pIndex.get(student.id)??{}, u=data.userIndex.get(student.id), pref=data.prefsIndex.get(student.id);
   const full={student:{...student,photoId:data.member(student.id).photoId},date:new Date().toISOString(),votes,matches,complaints,logins};
   full.sections=require('./admin_student_detail.cjs').studentSections(data,full,u,p,pref);
   const dated=full.sections.at(-1).rows.filter(r=>r.label.startsWith('Actividad del ')).sort((a,b)=>a.label.slice(14).split('/').reverse().join('-').localeCompare(b.label.slice(14).split('/').reverse().join('-')));
   const activityTotal=dated.reduce((sum,r)=>sum+Number(r.value),0);
   full.timeline=dated.map(r=>({label:r.label.slice(14),count:Number(r.value),percent:100*Number(r.value)/activityTotal}));
   const exporting=endpoint!=='detail', action=endpoint==='detail'?'student_history_viewed':
    b.preview===true?'report_generated':'report_exported_pdf';
   async function logDetail(){
    await db.collection('auditLogs').add({actorUid:i.uid,actorLabel:actorLabel(i),action,
     targetId:student.id,...(exporting?{reason:'Detalle de estudiante'}:{}),timestamp:F.serverTimestamp(),outcome:'success'});
    invalidate();
   }
   if(endpoint!=='detailPdf'){
    await logDetail();
    return exporting?{ok:true}:full;
   }
   let subjectImage;
   if(media){
    const rows=full.sections.flatMap(section=>section.rows).filter(row=>row.photo);
    const key=photo=>photo.id+'/'+photo.photoId;
    const accounts=[...new Map(rows.map(row=>[key(row.photo),row.photo])).values()];
    const pictures=new Map();
    for(let offset=0;offset<accounts.length;offset+=6)await Promise.all(accounts.slice(offset,offset+6).map(async photo=>{
     try {
      pictures.set(key(photo),await media.readPhoto(photo.id,photo.photoId));
     } catch(error){
      if(photo.id===student.id&&error.status!==404)throw error;
     }
    }));
    for(const row of rows)row.image=pictures.get(key(row.photo));
    subjectImage=pictures.get(key(full.student));
   }
   const bytes=await pdf({title:'Detalle de estudiante',actor:actorLabel(i),date:full.date,filters:['Estudiante seleccionado'],
    subject:full.student,subjectImage,counts:{like:votes.filter(r=>r.kind==='like'&&r.members[0].id===student.id).length,matches:matches.length,conversations:matches.filter(r=>r.messages>0).length},charts:{individualTimeline:full.timeline},sections:Object.fromEntries(full.sections.map(s=>[s.title,s.rows]))},b.theme);
   await logDetail();
   return {bytes,contentType:'application/pdf',filename:'MatchU_detalle_estudiante.pdf'};
  }
  const result=filtered(data,endpoint==='interactions'&&['zodiac','hobbies'].includes(b.type)?{...b,query:''}:b);
  if(endpoint==='statistics'){
   const keys=statScopes[b.type];
   const catalog={universities:data.catalog.universities.length,departments:data.catalog.departments.length,
    careers:new Set(data.catalog.offerings.flatMap(o=>Object.keys(o.careers??{}).map(id=>o.universityId+'--'+id))).size};
   return {counts:{[b.type]:result.counts[b.type]},catalogTotal:catalog[b.type]??null,studentTotal:result.totalStudents,overview:result.overview,
    charts:Object.fromEntries(keys.map(key=>[key,result.charts[key]]))};
  }
  if(endpoint==='students'){
   const rows=result.rows.students.sort((a,b)=>a.name.localeCompare(b.name,'es'));
   const query=normalize(b.query);
   const exact=query?rows.filter(s=>[s.name,s.email,s.firstName,s.lastName].some(value=>normalize(value)===query)):[];
   return {...page(rows,b),exactId:exact.length===1?exact[0].id:query&&rows.length===1?rows[0].id:null};
  }
  if(endpoint==='dashboard'){
   const rankingTotals=Object.fromEntries(['matchRanking','likeRanking','sentLikeRanking','messageRanking'].map(key=>[key,result.charts[key].reduce((total,row)=>total+row.count,0)]));
   const daily=(rows,date)=>group(rows.map(date).map(boliviaDay).filter(Boolean),day=>day);
   const evolutionDaily={
    registrationTimeline:daily(result.rows.students,row=>row.date),
    activityTimeline:daily(result.interactions,row=>row.date),
    matchTimeline:daily(result.rows.matches,row=>row.date),
    messages:daily(result.messages,row=>iso(row.createdAt)),
   };
   return {counts:{...result.counts,...rankingTotals},charts:result.charts,evolutionDaily,overview:result.overview,activity:result.rows.activity.slice(0,50)};
  }
  if(endpoint==='interactions'){
   check(['like','pendingInterests','pass','matches','conversations','zodiac','hobbies','moderation'].includes(b.type),'Consulta inválida.',400);
   if(['zodiac','hobbies'].includes(b.type)){
    const options=b.type==='zodiac'?signs:data.catalog.hobbies.map(r=>r.label);
    const query=normalize(b.query);
    const rows=options.filter(label=>!query||normalize(label).includes(query)).map(label=>
     result.charts[b.type].find(row=>row.label===label)??{label,count:0,percent:0});
    return page(rows,b);
   }
   const rows=result.rows[b.type];
   const response=page(rows,b);
   if(b.type==='like'||b.type==='pendingInterests'){
    const sent=new Map(), received=new Map();
    for(const row of result.rows.like){
     const [from,to]=row.members.map(m=>m.id);
     sent.set(from,(sent.get(from)??0)+1);
     received.set(to,(received.get(to)??0)+1);
    }
    response.items=response.items.map(row=>({...row,sent:sent.get(row.members[0].id),received:received.get(row.members[1].id)}));
   }
   return {...response,overview:result.overview};
  }
  check(Object.hasOwn(titles,b.type)&&(b.type==='general'||result.rows[b.type]||result.charts[b.type]),'Tipo de reporte inválido.',400);
  const {departments,universities,offerings}=data.catalog;
  const allowedStates={
   verifications:['pending','approved','rejected'],
   complaints:['pending','in_review','resolved','rejected'],
   sanctions:['suspended','blocked'],
  };
  if(b.status)check((allowedStates[b.type]??['active','pending','rejected','suspended','blocked']).includes(b.status),'Estado inválido para el reporte seleccionado.',400);
  if(b.departmentId)check(departments.some(d=>d.id===b.departmentId),'El departamento seleccionado no está disponible.',400);
  if(b.universityId)check(universities.some(u=>u.id===b.universityId)&&(!b.departmentId||offerings.some(o=>o.universityId===b.universityId&&o.departmentId===b.departmentId)||
   universities.some(u=>u.id===b.universityId&&Object.hasOwn(u.locations??{},b.departmentId))),'La universidad no está disponible para el departamento seleccionado.',400);
  if(b.careerId)check(offerings.some(o=>o.universityId===b.universityId&&(!b.departmentId||o.departmentId===b.departmentId)&&Object.hasOwn(o.careers??{},b.careerId)),
   'La carrera no pertenece a la universidad y el departamento seleccionados.',400);
  const all=b.type==='general', rows=result.rows[b.type]??result.charts[b.type];
  const extra=b.type==='messages'?statScopes.conversations:statScopes[b.type]??[];
  const report={title:titles[b.type],counts:all?result.counts:{[b.type]:result.counts[b.type]},
   charts:all?result.charts:Object.fromEntries([...new Set([b.type,...extra])].filter(key=>result.charts[key]).map(key=>[key,result.charts[key]])),items:all?[]:rows,
   overview:all||b.type==='messages'?result.overview:null,
   sections:all?result.rows:b.type==='messages'?{conversations:result.rows.conversations}:{},actor:actorLabel(i),date:new Date().toISOString(),period:{from:b.from||null,to:b.to||null}};
  const option=(arr,id)=>arr.find(x=>x.id===id)?.label;
  const labels={departmentId:'Departamento',universityId:'Universidad',careerId:'Carrera',gender:'Género',status:'Estado',
   categoryId:'Categoría',interestId:'Interés',hobby:'Hobby',zodiac:'Signo zodiacal',from:'Desde',to:'Hasta'};
  const names={departmentId:option(data.catalog.departments,b.departmentId),universityId:option(data.catalog.universities,b.universityId),
   careerId:offerings.find(x=>x.universityId===b.universityId&&(!b.departmentId||x.departmentId===b.departmentId)&&Object.hasOwn(x.careers??{},b.careerId))?.careers?.[b.careerId],
   categoryId:option(data.catalog.categories,b.categoryId),interestId:option(data.catalog.interests,b.interestId),status:human(b.status)};
  report.filters=Object.entries(labels).filter(([k])=>b[k]).map(([k,label])=>label+': '+(names[k]??b[k]));
  const log=action=>db.collection('auditLogs').add({actorUid:i.uid,actorLabel:report.actor,action,reason:report.title,
   timestamp:F.serverTimestamp(),outcome:'success'});
  if(endpoint==='preview'){
   await log('report_generated');invalidate();
   if(reportSnapshots.size>=24)reportSnapshots.delete(reportSnapshots.keys().next().value);
   const snapshotId=randomUUID();
   reportSnapshots.set(snapshotId,{uid:i.uid,type:b.type,until:Date.now()+900000,report});
   return {...report,snapshotId,total:report.items.length};
  }
  const bytes=await pdf(report,b.theme);
  if(b.preview!==true){await log('report_exported_pdf');invalidate();}
  return {bytes,contentType:'application/pdf',filename:'MatchU_'+b.type+'.pdf'};
 }
 return {route,invalidate};
}

const time=value=>value&&Number.isFinite(+new Date(value))
 ?new Date(value).toLocaleString('es-BO',{timeZone:'America/La_Paz'}):'—';
const reportDate=value=>value?new Date(value+'T04:00:00Z').toLocaleDateString('es-BO',{timeZone:'America/La_Paz'}):null;
const reportDescriptions={students:'Cuentas incluidas en el período seleccionado.',accountStates:'Estado actual de las cuentas incluidas.',universities:'Universidades con estudiantes registrados en el período.',careers:'Carreras con estudiantes registrados en el período.',departments:'Departamentos con estudiantes registrados en el período.',gender:'Perfiles por género registrado.',ages:'Perfiles por edad registrada.',interests:'Selecciones de intereses en las preferencias.',hobbies:'Selecciones de hobbies en las preferencias.',zodiac:'Perfiles por signo registrado.',like:'Solicitudes de Match enviadas.',pendingInterests:'Solicitudes que esperan respuesta.',pass:'Decisiones Pass registradas.',matches:'Conexiones aceptadas mutuamente.',conversations:'Conversaciones con mensajes en el período.',messages:'Mensajes enviados en el período.',verifications:'Solicitudes distribuidas por estado.',complaints:'Denuncias distribuidas por estado.',sanctions:'Cuentas suspendidas o bloqueadas.'};
function description(row) {
 if(row.email!==undefined)return [row.name,row.email,row.age===null?'':row.age+' años',row.gender,row.department,row.university,row.career,
  ...(row.categories??[]),...(row.interests??[]),time(row.date),human(row.status)].filter(Boolean).join(' | ');
 if(row.members)return [row.members.map(m=>m.name).join(' / '),row.reason,human(row.status),row.kind==='match'?(row.interestStatus==='pending'?'Match pendiente':'Match enviado'):'',row.decision,
  row.messages===undefined?'':row.messages+' mensajes',time(row.date)].filter(Boolean).join(' | ');
 if(row.student)return [row.student.name,human(row.status),row.reason,time(row.date)].filter(Boolean).join(' | ');
 if(row.actor)return [row.actor,row.action,row.reason,time(row.date)].filter(Boolean).join(' | ');
 return row.label+' | '+row.count+(row.percent===undefined?'':' | '+row.percent.toFixed(1)+' %');
}
function pdf(report, theme) {
 return new Promise((resolve,reject)=>{
  const doc=new PDFDocument({size:'A4',margin:42,bufferPages:true,info:{Title:report.title,Author:report.actor}});
  const chunks=[];doc.on('data',b=>chunks.push(b));doc.on('end',()=>resolve(Buffer.concat(chunks)));doc.on('error',reject);
  // MatchColors from lib/match_theme.dart, including the contrast colors.
  const dark=theme==='dark';
  const ink=dark?'#fcecf8':'#3e243c', accent=dark?'#f68cc3':'#78356f';
  const paper=dark?'#181024':'#ffffff', surface=dark?'#251b36':'#ffffff';
  const edge=dark?'#78265c':'#e8daf5';
  const panels=dark?['#38214f','#78265c','#251b36']:['#e8daf5','#f5dce9','#ffffff'];
  const colors=dark?['#f68cc3','#963ab5','#f5dce9','#c52c79','#e8daf5']:
   ['#a13baa','#3e243c','#c33278','#78356f','#78265c'];
  const left=42, bottom=756;
  const width=doc.page.width-2*left;
  function pageBackground(){
   doc.rect(0,0,doc.page.width,doc.page.height).fill(paper);
   panels.forEach((color,index)=>doc.rect(left+index*width/3,31,width/3,3).fill(color));
   doc.font('Helvetica-Bold').fontSize(9).fillColor(accent).text('MatchU',left,18,{lineBreak:false});
   doc.font('Helvetica').fontSize(9).fillColor(ink).text(report.title,left,18,{width,align:'right',lineBreak:false});
   doc.x=left;doc.y=46;
  }
  pageBackground();
  doc.on('pageAdded',pageBackground);
  const ensure=height=>{if(doc.y+height>bottom)doc.addPage();};
  const line=(text,size=10)=>{ensure(size+7);doc.fontSize(size).fillColor(ink).text(String(text??'No disponible'),left,doc.y,{width});};
  const heading=label=>{ensure(62);doc.moveDown(.75);doc.font('Helvetica-Bold');line(label,14);doc.font('Helvetica').moveDown(.35);};
  doc.font('Helvetica-Bold');line(report.title,21);doc.font('Helvetica');
  line('Emitido el '+time(report.date)+' · '+report.actor);
  if(report.period){
   const p=report.period;
   line('Período: '+(p.from||p.to?`${reportDate(p.from)??'Desde el inicio'} – ${reportDate(p.to)??'Hasta hoy'}`:'Todos los registros disponibles'));
  }
  if(report.subject){
   const subject=report.subject, textX=left+94, textWidth=width-108;
   const details=[subject.university,subject.career].filter(Boolean).join(' · ')||'Datos académicos no registrados';
   const status='Cuenta '+(human(subject.accountStatus??subject.status)??'sin estado registrado').toLowerCase();
   const namedHeight=doc.font('Helvetica-Bold').fontSize(17).heightOfString(subject.name,{width:textWidth});
   const detailsHeight=doc.font('Helvetica').fontSize(10).heightOfString(details,{width:textWidth});
   const height=Math.max(90,namedHeight+detailsHeight+58);
   doc.moveDown(.5);ensure(height+12);
   const y=doc.y, cx=left+45, cy=y+45;
   doc.roundedRect(left,y,width,height,12).fill(panels[0]);
   doc.circle(cx,cy,30).fill(panels[1]);
   doc.circle(cx,cy-8,8).fill(accent);
   doc.ellipse(cx,cy+11,13,8).fill(accent);
   if(report.subjectImage){
    doc.save().circle(cx,cy,30).clip();
    try {doc.image(report.subjectImage,cx-30,cy-30,{cover:[60,60],align:'center',valign:'center'});}
    catch { /* Keep the profile placeholder if the source image is unreadable. */ }
    doc.restore();
   }
   doc.font('Helvetica-Bold').fontSize(17).fillColor(ink).text(subject.name,textX,y+11,{width:textWidth});
   doc.font('Helvetica').fontSize(10).text(details,textX,doc.y+4,{width:textWidth});
   doc.fillColor(accent).text(status,textX,doc.y+4,{width:textWidth});
   doc.fillColor(ink).text('Reporte del '+time(report.date),textX,doc.y+3,{width:textWidth});
   doc.x=left;doc.y=y+height+11;
  }
  line('Filtros: '+(report.filters.join(' · ')||'Todos'));doc.moveDown();
  const cards=Object.entries(report.counts).filter(([key])=>titles[key]);
  if(cards.length)heading('Resumen de resultados');
  for(const [key,count] of cards)line(`${titles[key]}: ${count} · ${reportDescriptions[key]??'Cantidad registrada en el período seleccionado.'}`);
  if(report.overview)for(const [key,label] of Object.entries({matches:'Total de Matches',withConversation:'Con conversación',withoutConversation:'Sin conversación',messages:'Mensajes',average:'Promedio por conversación',percentage:'Porcentaje con conversación'}))
   line(label+': '+Number(report.overview[key]).toLocaleString('es-BO',{maximumFractionDigits:1})+(key==='percentage'?' %':''));
  const reportTheme=key=>['students','accountStates','universities','careers','departments','registrationTimeline'].includes(key)?'Usuarios y universidades':
   ['like','pendingInterests','pass','matches','conversations','messages','matchRanking','messageRanking','likeRanking','sentLikeRanking','interactionComparison','activityTimeline','matchTimeline','passTimeline','conversationParticipation'].includes(key)?'Interacciones y conexiones':
   ['gender','ages','categories','interests','hobbies','zodiac'].includes(key)?'Perfiles y preferencias':'Verificaciones y seguridad';
  let lastTheme='';
  for (const [key,rows] of Object.entries(report.charts)) {
   if(!rows?.some(r=>r.count>0))continue;
   const themeTitle=reportTheme(key);
   if(report.title===titles.general&&themeTitle!==lastTheme){heading(themeTitle);lastTheme=themeTitle;}
   const temporal=key.endsWith('Timeline');
   const circular=rows.length<=12&&['students','accountStates','gender','zodiac','verifications','complaints','matches'].includes(key);
   ensure(circular?225:155);heading(titles[key]??'Distribución');
   if(key==='interactionComparison')line('Los intereses pendientes están incluidos en los intereses enviados.',9);
   const total=rows.reduce((sum,r)=>sum+r.count,0);
   const maxCount=rows.reduce((max,r)=>Math.max(max,r.count),1);
   if(temporal){
    ensure(90);
    const y=doc.y;
    const points=rows.map((r,i)=>[left+10+(width-20)*(rows.length===1?0.5:i/(rows.length-1)),y+65-55*r.count/maxCount]);
    doc.moveTo(...points[0]);
    for(const point of points.slice(1))doc.lineTo(...point);
    doc.strokeColor(colors[0]).lineWidth(1.5).stroke();
    for(const point of points)doc.circle(...point,2.5).fill(colors[0]);
    doc.y=y+75;doc.x=left;
   }
   if(circular){
    const y=doc.y, centerX=left+36, centerY=y+41;
    let angle=-Math.PI/2;
    rows.forEach((row,index)=>{
     if(row.count===0)return;
     const next=angle+2*Math.PI*row.count/total;
     doc.moveTo(centerX,centerY);
     for(let step=0;step<=32;step++){
      const a=angle+(next-angle)*step/32;
      doc.lineTo(centerX+32*Math.cos(a),centerY+32*Math.sin(a));
     }
     doc.closePath().fill(colors[index%colors.length]);angle=next;
    });
    doc.circle(centerX,centerY,20).fill(paper);
    let legendY=y+5;
    for(const [index,row] of rows.entries()){
     doc.circle(left+91,legendY+4,3).fill(colors[index%colors.length]);
     doc.fontSize(9).fillColor(ink).text(description(row),left+102,legendY,{width:width-102});
     legendY=doc.y+4;
    }
    doc.x=left;doc.y=Math.max(y+82,legendY);
    continue;
   }
   for (const [index,row] of rows.entries()) {
    if(doc.y>730)doc.addPage();
    line(description(row));
    const fraction=row.percent===undefined?row.count/maxCount:row.percent/100;
    if(!temporal){
     doc.save().fillOpacity(.13).rect(left,doc.y+2,width,3).fill(ink).restore();
     if(fraction>0)doc.rect(left,doc.y+2,Math.min(1,fraction)*width,3).fill(colors[index%colors.length]);
     doc.y+=8;
    }
   }
  }
  const tables={...(report.items?.length?{result:report.items}:{}),...report.sections};
  function table(rows, studentTable){
   let rowIndex=0;
   const columns=studentTable
    ? [{label:'Estudiante',width:153},{label:'Datos académicos',width:165},{label:'Intereses y registro',width:192}]
    : [{label:'Registro',width:165},{label:'Detalle',width:345}];
   function cells(values, header=false, picture=null){
    doc.font(header?'Helvetica-Bold':'Helvetica').fontSize(9);
    const height=Math.max(...values.map((v,n)=>doc.heightOfString(v,{width:columns[n].width-12-(n===0&&picture?38:0)})),picture?34:0)+12;
    if(doc.y+height>bottom){doc.addPage();if(!header)cells(columns.map(c=>c.label),true);}
    const y=doc.y;
    let x=42;
    for(let n=0;n<columns.length;n++){
     const {width}=columns[n];
     doc.rect(x,y,width,height).fillAndStroke(header?panels[0]:rowIndex%2===0?surface:paper,edge);
     if(n===0&&picture){try{doc.image(picture,x+6,y+6,{fit:[34,34]});}catch{}}
     const inset=n===0&&picture?38:0;
     doc.fillColor(ink).text(values[n],x+6+inset,y+6,{width:width-12-inset});
     x+=width;
    }
    doc.x=42;doc.y=y+height;doc.font('Helvetica');
   }
   cells(columns.map(c=>c.label),true);
   for(const row of rows) {
    const values=studentTable?[
     [row.name,row.email,row.age==null?'':row.age+' años',row.gender].filter(Boolean).join('\n'),
     [row.department,row.university,row.career].filter(Boolean).join('\n'),
     [...[row.categories?.join(', '),row.interests?.join(', ')].filter(Boolean),human(row.status),time(row.date)].join('\n'),
    ]:[
     row.members?.map(m=>m.name).join(' / ')??row.student?.name??row.actor??row.label??row.name??'Registro',
     row.value??(row.members?[human(row.status),row.kind==='match'?(row.interestStatus==='pending'?'Match pendiente':'Match enviado'):'',row.reason,row.decision,row.messages==null?'':row.messages+' mensajes',time(row.date)].filter(Boolean).join(' · '):
      row.student?[human(row.status),row.reason,time(row.date)].filter(Boolean).join(' · '):
       row.actor?[row.action,row.reason,time(row.date)].filter(Boolean).join(' · '):
        row.count==null?description(row):row.count+(row.percent===undefined?'':' · '+row.percent.toFixed(1)+' %')),
    ];
    let remaining=values.map(value=>String(value??'No disponible'));
    let picture=row.image;
    do {
     doc.font('Helvetica').fontSize(9);
     const cellWidth=index=>columns[index].width-12-(index===0&&picture?38:0);
     const height=Math.max(...remaining.map((value,index)=>doc.heightOfString(value,{width:cellWidth(index)})),picture?34:0);
     const available=bottom-doc.y-12;
     if(height<=available){
      cells(remaining,false,picture);
      break;
     }
     if((height<650 && doc.y>85) || available<90){
      doc.addPage();
      cells(columns.map(c=>c.label),true);
      continue;
     }
     const ends=remaining.map((value,index)=>{
      const width=cellWidth(index);
      if(doc.heightOfString(value,{width})<=available)return value.length;
      let low=1, high=value.length;
      while(low+1<high){
       const mid=Math.floor((low+high)/2);
       if(doc.heightOfString(value.slice(0,mid),{width})<=available)low=mid;
       else high=mid;
      }
      const space=value.lastIndexOf(' ',low);
      return space>low*.8?space:low;
     });
     cells(remaining.map((value,index)=>value.slice(0,ends[index])),false,picture);
     remaining=remaining.map((value,index)=>value.slice(ends[index]).trimStart());
     picture=null;
     doc.addPage();
     cells(columns.map(c=>c.label),true);
    }while(remaining.some(Boolean));
    rowIndex++;
   }
  }
  let lastTableTheme='';
  for (const [key,rows] of Object.entries(tables)) {
   if(!rows.length)continue;
   const themeTitle=reportTheme(key);
   if(report.title===titles.general&&themeTitle!==lastTableTheme){heading(themeTitle);lastTableTheme=themeTitle;}
   heading(titles[key]??(key==='result'?'Resultados':key));
   table(rows,rows.every(row=>row.email!==undefined));
  }
  if(!Object.values(tables).some(rows=>rows.length)&&!Object.values(report.charts).some(rows=>rows?.some(r=>r.count>0)))line('No hay registros con estos filtros.');
  const {count}=doc.bufferedPageRange();
  for(let page=0;page<count;page++){
   doc.switchToPage(page);
   doc.moveTo(left,774).lineTo(left+width,774).strokeColor(edge).lineWidth(1).stroke();
   doc.fontSize(9).fillColor(ink).text('MatchU',left,782,{lineBreak:false});
   doc.text('Página '+(page+1)+' de '+count,left,782,{width,align:'right',lineBreak:false});
  }
  doc.end();
 });
}
module.exports={createAdminStage2,titles,dateFilter,group,pdf};
