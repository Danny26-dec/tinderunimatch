const PDFDocument = require('pdfkit');
const {check,can,staffRole} = require('./policy.cjs');
const {normalize} = require('./administration.cjs');
const {ageFromDob,zodiac,signs} = require('./birth_matches.cjs');
const {readCatalog,saveCatalog} = require('./admin_catalog.cjs');

const titles = {
 general:'Informe general de MatchU',students:'Estudiantes registrados',universities:'Universidades',
 careers:'Carreras',departments:'Departamentos',gender:'Género',ages:'Edades',categories:'Categorías',
 interests:'Intereses',verifications:'Verificaciones',like:'Likes',pass:'Pass',matches:'Matches',
 conversations:'Conversaciones',messages:'Mensajes',matchRanking:'Ranking de Matches',
 messageRanking:'Ranking de mensajes',complaints:'Denuncias',sanctions:'Suspendidos o bloqueados',
 activity:'Actividad del equipo',zodiac:'Signos zodiacales',hobbies:'Hobbies',likeRanking:'Estudiantes con más Likes',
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
function dateFilter(b) {
 for (const key of ['from','to']) if (b[key]) {
  check(typeof b[key]==='string' && /^\d{4}-\d{2}-\d{2}$/.test(b[key]),'Fecha inválida.',400);
  const value = new Date(b[key]+'T04:00:00Z');
  check(Number.isFinite(+value) && value.toISOString().slice(0,10)===b[key],'Fecha inválida.',400);
 }
 check(!b.from || !b.to || b.from<=b.to,'Rango de fechas inválido.',400);
 const start=b.from ? +new Date(b.from+'T04:00:00Z') : -Infinity;
 const end=b.to ? +new Date(b.to+'T04:00:00Z')+86400000 : Infinity;
 return value => (!b.from&&!b.to) || (!!value && +new Date(value)>=start && +new Date(value)<end);
}
const rowStatus = (u,p) => {
 if (u.status === 'blocked') return 'blocked';
 if (u.status === 'suspended' && (!u.sanction?.until || +new Date(iso(u.sanction.until)) > Date.now())) return 'suspended';
 return p.verificationStatus === 'approved' ? 'active' : p.verificationStatus === 'rejected' ? 'rejected' : 'pending';
};
const actorLabel = i => i.staff.displayName || i.user.displayName || i.user.email || i.uid;

function createAdminStage2({db,F}) {
 let cached, pending, revision=0;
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
   read(db,'preferences',['interests','hobbies','intentions','careers','gender','minAge','maxAge','zodiacSigns','city','radiusKm','locationConsent','showBirthday','showZodiac']),
   read(db,'interactionEvents',['uid','targetUid','kind','createdAt']),
   read(db,'matches',['members','createdAt','active','lastMessageAt']),
   read(db,'messageEvents',['uid','matchId','createdAt']),
   read(db,'verificationRequests',['uid','status','createdAt','reviewedAt','reason']),
   read(db,'reports',['reporterUid','targetUid','reason','reasonId','status','createdAt','decision','reviewerName','history']),
   read(db,'auditLogs',['actorUid','actorLabel','action','reason','timestamp','targetId']),
   read(db,'securityEvents',['actorUid','action','timestamp']),
   read(db,'staff',['displayName','email']),
   read(db,'socialBlocks',['members','blockedBy','blockedByUids','active','createdAt','updatedAt']),
   read(db,'accountActions',['uid','action','reason','at','until','actorName']),
   read(db,'searchEvents',['uid','createdAt','candidateCount']),
  ]);
  const index = rows=>new Map(rows.map(r=>[r.id,r]));
  const pIndex=index(profiles), prefsIndex=index(prefs), universities=index(catalog.universities),
   departments=index(catalog.departments), offerings=index(catalog.offerings), categories=index(catalog.categories), staffIndex=index(staff);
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
    status:rowStatus(u,p),date:iso(u.createdAt)};
  });
  const byId=index(students), member=id=>{
   const u=byId.get(id);
   return u ? {id,name:u.name,email:u.email,university:u.university,career:u.career,
    photoId:pIndex.get(id)?.mainPhotoId??pIndex.get(id)?.photos?.[0]?.id??null} : {id,name:'Estudiante no disponible'};
  };
  const byMatch=new Map();
  for(const m of messages) {
   if(!byMatch.has(m.matchId))byMatch.set(m.matchId,[]);
   byMatch.get(m.matchId).push({uid:m.uid,date:iso(m.createdAt)});
  }
  const connections=matches.filter(m=>m.members?.length===2).map(m=>{
   const events=(byMatch.get(m.id)??[]).sort(sortDate);
   return {id:m.id,members:m.members.map(member),date:iso(m.createdAt),active:m.active??null,start:events.at(-1)?.date??null,last:events[0]?.date??iso(m.lastMessageAt),
    messages:events.length,participation:m.members.map(id=>({id,name:member(id).name,count:events.filter(e=>e.uid===id).length}))};
  });
  const likesSent=new Map(),likesReceived=new Map();
  for(const v of votes.filter(v=>v.kind==='like')){
   likesSent.set(v.uid,(likesSent.get(v.uid)??0)+1);
   likesReceived.set(v.targetUid,(likesReceived.get(v.targetUid)??0)+1);
  }
  const interactions=votes.map(v=>({id:v.id,kind:v.kind,members:[member(v.uid),member(v.targetUid)],date:iso(v.createdAt),
   ...(v.kind==='like'?{sent:likesSent.get(v.uid),received:likesReceived.get(v.targetUid)}:{})}));
  const reviews=verifications.map(v=>({id:v.id,student:member(v.uid),date:iso(v.createdAt),reviewedAt:iso(v.reviewedAt),status:v.status,reason:v.reason??''}));
  const reports=complaints.map(v=>({id:v.id,members:[member(v.reporterUid),member(v.targetUid)],reason:v.reason,
   reasonId:v.reasonId,status:v.status,date:iso(v.createdAt),decision:v.decision??'',reviewerName:v.reviewerName??'',history:v.history??[]}));
  const activity=[...audit,...security.filter(a=>a.action!=='login_verified'&&a.action!=='logout_requested')]
   .filter(a=>staffIndex.has(a.actorUid)).map(a=>({id:a.id,actor:a.actorLabel??staffIndex.get(a.actorUid).displayName??staffIndex.get(a.actorUid).email??a.actorUid,
    action:a.action,reason:a.reason??'',date:iso(a.timestamp)})).sort(sortDate);
  return {catalog,students,byId,member,connections,interactions,reviews,reports,activity,messages,pIndex,prefsIndex,
   userIndex:index(users),blocks,actions,searches,audit,security,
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
  const connections=matches(source.connections), conversations=connections.filter(x=>x.messages>0), interactions=matches(source.interactions);
  const like=interactions.filter(x=>x.kind==='like'),pass=interactions.filter(x=>x.kind==='pass');
  const reviews=source.reviews.filter(r=>included.has(r.student.id)&&period(r.date)&&
   (b.type!=='verifications'||!b.status||r.status===b.status)).sort(sortDate);
  const reports=matches(source.reports).filter(r=>b.type!=='complaints'||!b.status||r.status===b.status);
  const sanctions=students.filter(s=>['suspended','blocked'].includes(s.status));
  const messages=source.messages.filter(m=>included.has(m.uid)&&period(iso(m.createdAt)));
  const activity=source.activity.filter(a=>period(a.date));
  const messageTotal=conversations.reduce((n,m)=>n+m.messages,0);
  const overview={matches:connections.length,withConversation:conversations.length,withoutConversation:connections.length-conversations.length,
   messages:messageTotal,average:conversations.length?messageTotal/conversations.length:0,
   percentage:connections.length?100*conversations.length/connections.length:0};
  const charts={
   students:group(students,s=>human(s.status)),universities:group(students,s=>s.university),careers:group(students,s=>s.career),
   departments:group(students,s=>s.department),gender:group(students,s=>s.gender),ages:group(students,s=>s.age),
   interests:group(students,s=>s.interests),zodiac:group(students,s=>s.zodiac),hobbies:group(students,s=>s.hobbies),verifications:group(reviews,r=>human(r.status)),
   like:group(like,r=>r.members[0].name),pass:group(pass,r=>r.members[0].name),
   matches:group(connections,m=>m.messages?'Con conversación':'Sin conversación'),
   conversations:group(conversations,x=>x.date?.slice(0,7)),messages:group(messages,x=>iso(x.createdAt)?.slice(0,7)),
   matchRanking:group(connections,r=>r.members.map(m=>m.id)).map(x=>({...x,label:source.member(x.label).name})),
   likeRanking:group(like,r=>r.members[1].id).map(x=>({...x,label:source.member(x.label).name})),
   messageRanking:group(messages,r=>r.uid).map(x=>({...x,label:source.member(x.label).name})),
   complaints:group(reports,r=>human(r.status)),sanctions:group(sanctions,s=>human(s.status)),activity:group(activity,r=>r.action),
  };
  for(const [key, choices] of [['verifications',['Pendiente','Aprobada','Rechazada']],['complaints',['Pendiente','En revisión','Resuelta','Rechazada']]]){
   for(const label of choices)if(!charts[key].some(row=>row.label===label))charts[key].push({label,count:0,percent:0});
  }
  const rows={students,verifications:reviews,like,pass,matches:connections,conversations,complaints:reports,sanctions,activity};
  const counts=Object.fromEntries(Object.entries(charts).map(([key,chart])=>[key,rows[key]?.length??chart.reduce((n,x)=>n+x.count,0)]));
  for(const key of ['universities','careers','departments','interests','zodiac','hobbies'])counts[key]=charts[key].filter(x=>x.label!=='No registrado').length;
  if(!['departmentId','universityId','careerId','gender','status','categoryId','interestId','from','to'].some(k=>b[k])){
   const {catalog}=source;
   counts.universities=catalog.universities.length;
   counts.departments=catalog.departments.length;
   counts.careers=new Set(catalog.offerings.flatMap(o=>Object.keys(o.careers??{}).map(id=>o.universityId+'--'+id))).size;
   counts.interests=catalog.interests.length;
  }
  return {overview,counts,charts,rows};
 }
 const page=(rows,b)=>{const start=Number.isSafeInteger(b.offset)&&b.offset>=0?b.offset:0;return {items:rows.slice(start,start+25),total:rows.length,next:start+25<rows.length?start+25:null};};
 async function route(path,b,i) {
  const endpoint=path.split('/').at(-1);
  const permission={catalog:'categories',save:'categories',dashboard:'dashboard',interactions:'dashboard',
   detail:'users',detailPdf:'users',students:'users',preview:'operationalReports',pdf:'operationalReports'}[endpoint];
  check(permission&&(can(i.staff,permission) || endpoint==='catalog' &&
   ['dashboard','users','operationalReports'].some(p=>can(i.staff,p))),'Permiso administrativo requerido.',403);
  if(endpoint==='save'){const result=await saveCatalog(db,F,i,b);invalidate();return result;}
  const current = await db.doc('staff/'+i.uid).get();
  const staff = current.data();
  check(staff?.active&&staffRole(staff.role)===staffRole(i.token?.role)&&
   (staff.accessVersion??'initial')===(i.token?.accessVersion??'initial')&&
   (can(staff,permission)||endpoint==='catalog'&&['dashboard','users','operationalReports'].some(p=>can(staff,p))),
   'Permiso revocado.',403);
  if(endpoint==='catalog'){
   const data=await source();
   const students=data.students;
   return {...data.catalog,signs,usage:{departments:group(students,s=>s.departmentId),universities:group(students,s=>s.universityId),
    universityDepartments:group(students,s=>s.universityId&&s.departmentId?s.universityId+'--'+s.departmentId:[]),
    careers:group(students,s=>s.careerId?s.universityId+'--'+s.departmentId+'--'+s.careerId:[]),
    categories:group(students,s=>s.categoryIds),interests:group(students,s=>s.interestIds)}};
  }
  const data=await source();
  if(endpoint==='detail'||endpoint==='detailPdf'){
   const student=data.byId.get(b.uid);check(student,'Cuenta no disponible.',404);
   const related=rows=>rows.filter(r=>r.members.some(m=>m.id===student.id)).sort(sortDate);
   const votes=related(data.interactions);
   const matches=related(data.connections);
   const complaints=related(data.reports);
   const logins=data.logins.filter(e=>e.uid===student.id);
   const p=data.pIndex.get(student.id)??{}, u=data.userIndex.get(student.id), pref=data.prefsIndex.get(student.id);
   const full={student,votes,matches,complaints,logins};
   full.sections=require('./admin_student_detail.cjs').studentSections(data,full,u,p,pref);
   const exporting=endpoint==='detailPdf';
   await db.collection('auditLogs').add({actorUid:i.uid,actorLabel:actorLabel(i),action:exporting?'report_exported_pdf':'student_history_viewed',
    targetId:student.id,...(exporting?{reason:'Detalle de estudiante'}:{}),timestamp:F.serverTimestamp(),outcome:'success'});
   invalidate();
   if(!exporting)return full;
   const bytes=await pdf({title:'Detalle de estudiante',actor:actorLabel(i),date:new Date().toISOString(),filters:[],
    counts:{},charts:{},sections:Object.fromEntries(full.sections.map(s=>[s.title,s.rows]))});
   return {bytes,contentType:'application/pdf',filename:'MatchU_detalle_estudiante.pdf'};
  }
  const result=filtered(data,endpoint==='interactions'&&['zodiac','hobbies'].includes(b.type)?{...b,query:''}:b);
  if(endpoint==='students'){
   const rows=result.rows.students.sort((a,b)=>a.name.localeCompare(b.name,'es'));
   const query=normalize(b.query);
   const exact=query?rows.filter(s=>[s.name,s.email,s.firstName,s.lastName].some(value=>normalize(value)===query)):[];
   return {...page(rows,b),exactId:exact.length===1?exact[0].id:null};
  }
  if(endpoint==='dashboard')return {counts:result.counts,charts:result.charts,overview:result.overview,activity:result.rows.activity.slice(0,50)};
  if(endpoint==='interactions'){
   check(['like','pass','matches','conversations','zodiac','hobbies'].includes(b.type),'Consulta inválida.',400);
   if(['zodiac','hobbies'].includes(b.type)){
    const options=b.type==='zodiac'?signs:data.catalog.hobbies.map(r=>r.label);
    const query=normalize(b.query);
    const rows=options.filter(label=>!query||normalize(label).includes(query)).map(label=>
     result.charts[b.type].find(row=>row.label===label)??{label,count:0,percent:0});
    return page(rows,b);
   }
   return {...page(result.rows[b.type],b),overview:result.overview};
  }
  check(Object.hasOwn(titles,b.type),'Tipo de reporte inválido.',400);
  const all=b.type==='general', rows=result.rows[b.type]??result.charts[b.type];
  const extra={students:['ages'],like:['likeRanking'],matches:['matchRanking'],messages:['messageRanking','conversations','matches']}[b.type]??[];
  const report={title:titles[b.type],counts:all?result.counts:{[b.type]:result.counts[b.type]},
   charts:all?result.charts:Object.fromEntries([b.type,...extra].map(key=>[key,result.charts[key]])),items:all?[]:rows,
   overview:all||b.type==='messages'?result.overview:null,
   sections:all?result.rows:b.type==='messages'?{conversations:result.rows.conversations}:{},actor:actorLabel(i),date:new Date().toISOString()};
  const option=(arr,id)=>arr.find(x=>x.id===id)?.label;
  const labels={departmentId:'Departamento',universityId:'Universidad',careerId:'Carrera',gender:'Género',status:'Estado',
   categoryId:'Categoría',interestId:'Interés',hobby:'Hobby',zodiac:'Signo zodiacal',from:'Desde',to:'Hasta'};
  const names={departmentId:option(data.catalog.departments,b.departmentId),universityId:option(data.catalog.universities,b.universityId),
   careerId:data.catalog.offerings.find(x=>x.universityId===b.universityId&&x.departmentId===b.departmentId)?.careers?.[b.careerId],
   categoryId:option(data.catalog.categories,b.categoryId),interestId:option(data.catalog.interests,b.interestId),status:human(b.status)};
  report.filters=Object.entries(labels).filter(([k])=>b[k]).map(([k,label])=>label+': '+(names[k]??b[k]));
  const log=action=>db.collection('auditLogs').add({actorUid:i.uid,actorLabel:report.actor,action,reason:report.title,
   timestamp:F.serverTimestamp(),outcome:'success'});
  if(endpoint==='preview'){
   await log('report_generated');invalidate();
   return {...report,sections:Object.fromEntries(Object.entries(report.sections).map(([key,items])=>[key,items.slice(0,20)])),
    items:report.items.slice(0,100),total:report.items.length};
  }
  const bytes=await pdf(report);
  await log('report_exported_pdf');invalidate();
  return {bytes,contentType:'application/pdf',filename:'MatchU_'+b.type+'.pdf'};
 }
 return {route,invalidate};
}

const time=value=>value?new Date(value).toLocaleString('es-BO',{timeZone:'America/La_Paz'}):'—';
function description(row) {
 if(row.email!==undefined)return [row.name,row.email,row.age===null?'':row.age+' años',row.gender,row.department,row.university,row.career,
  ...(row.categories??[]),...(row.interests??[]),time(row.date),human(row.status)].filter(Boolean).join(' | ');
 if(row.members)return [row.members.map(m=>m.name).join(' / '),row.reason,human(row.status),row.decision,
  row.messages===undefined?'':row.messages+' mensajes',time(row.date)].filter(Boolean).join(' | ');
 if(row.student)return [row.student.name,human(row.status),row.reason,time(row.date)].filter(Boolean).join(' | ');
 if(row.actor)return [row.actor,row.action,row.reason,time(row.date)].filter(Boolean).join(' | ');
 return row.label+' | '+row.count+(row.percent===undefined?'':' | '+row.percent.toFixed(1)+' %');
}
function pdf(report) {
 return new Promise((resolve,reject)=>{
  const doc=new PDFDocument({size:'A4',margin:42,bufferPages:true,info:{Title:report.title,Author:report.actor}});
  const chunks=[];doc.on('data',b=>chunks.push(b));doc.on('end',()=>resolve(Buffer.concat(chunks)));doc.on('error',reject);
  const line=(text,size=10)=>{if(doc.y>746)doc.addPage();doc.fontSize(size).fillColor('#3e243c').text(text);};
  doc.save().translate(42,43).scale(1.1).path('M12 22 C10 20 0 13 0 7 C0 0 8 -2 12 4 C16 -2 24 0 24 7 C24 13 14 20 12 22 Z').fill('#e95d36').restore();
  doc.fontSize(23).fillColor('#e95d36').text('MatchU',76,43);
  doc.x=42;
  line(report.title,18);line('Fecha y hora: '+time(report.date));line('Administrador: '+report.actor);
  line('Filtros: '+(report.filters.join(' · ')||'Todos'));doc.moveDown();
  for (const [key,count] of Object.entries(report.counts))line(titles[key]+': '+count);
  if(report.overview)for(const [key,label] of Object.entries({matches:'Total de Matches',withConversation:'Con conversación',withoutConversation:'Sin conversación',messages:'Mensajes',average:'Promedio por conversación',percentage:'Porcentaje con conversación'}))
   line(label+': '+Number(report.overview[key]).toLocaleString('es-BO',{maximumFractionDigits:1})+(key==='percentage'?' %':''));
  for (const [key,rows] of Object.entries(report.charts)) {
   doc.moveDown();line(titles[key],14);
   for (const [index,row] of rows.entries()) {
    if(doc.y>730)doc.addPage();
    line(description(row));
    const colors=['#087e8b','#a42462','#a85b12','#435bbb','#417047','#8344a2'];
    doc.fillColor(colors[index%colors.length]).rect(42,doc.y+2,Math.max(1,row.percent*4.5),5).fill();
    doc.y+=11;
   }
  }
  const tables={...(report.items?.length?{result:report.items}:{}),...report.sections};
  function table(rows, studentTable){
   const columns=studentTable
    ? [{label:'Estudiante',width:153},{label:'Datos académicos',width:165},{label:'Intereses y registro',width:192}]
    : [{label:'Registro',width:165},{label:'Detalle',width:345}];
   function cells(values, header=false){
    doc.font(header?'Helvetica-Bold':'Helvetica').fontSize(9);
    const height=Math.max(...values.map((v,n)=>doc.heightOfString(v,{width:columns[n].width-12})))+12;
    if(doc.y+height>755){doc.addPage();if(!header)cells(columns.map(c=>c.label),true);}
    const y=doc.y;
    let x=42;
    for(let n=0;n<columns.length;n++){
     const {width}=columns[n];
     doc.rect(x,y,width,height).fillAndStroke(header?'#f9e5df':'#ffffff','#e0d1df');
     doc.fillColor('#3e243c').text(values[n],x+6,y+6,{width:width-12});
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
     row.value??(row.members?[human(row.status),row.reason,row.decision,row.messages==null?'':row.messages+' mensajes',time(row.date)].filter(Boolean).join(' · '):
      row.student?[human(row.status),row.reason,time(row.date)].filter(Boolean).join(' · '):
       row.actor?[row.action,row.reason,time(row.date)].filter(Boolean).join(' · '):
        row.count==null?description(row):row.count+(row.percent===undefined?'':' · '+row.percent.toFixed(1)+' %')),
    ];
    cells(values);
   }
  }
  for (const [key,rows] of Object.entries(tables)) {
   if(!rows.length)continue;
   doc.moveDown();line(titles[key]??(key==='result'?'Resultados':key),14);
   table(rows,rows.every(row=>row.email!==undefined));
  }
  const {count}=doc.bufferedPageRange();
  for(let page=0;page<count;page++){
   doc.switchToPage(page);doc.fontSize(9).fillColor('#3e243c').text('Página '+(page+1)+' de '+count,42,782,{width:511,align:'right',lineBreak:false});
  }
  doc.end();
 });
}
module.exports={createAdminStage2,titles,dateFilter,group,pdf};
