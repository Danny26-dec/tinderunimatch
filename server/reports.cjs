const crypto=require('node:crypto');const {check,can,staffRole}=require('./policy.cjs');const {pairId}=require('./social.cjs');const {validateImage,MAX_BYTES,cloudProvider}=require('./media.cjs');
const nonce=v=>typeof v==='string'&&/^[a-f0-9]{32}$/.test(v);const uid=v=>typeof v==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(v);const evidenceId=v=>typeof v==='string'&&/^[a-f0-9]{64}_[a-f0-9]{32}$/.test(v);const hash=v=>crypto.createHash('sha256').update(v).digest('hex');
const states=['pending','in_review','resolved','rejected'];
function createReports({db,F,provider=cloudProvider()}){
 const now=()=>F.serverTimestamp(),audit=(i,action,id)=>({actorUid:i.uid,action,targetId:id,outcome:'success',timestamp:now()});
 function validStaff(s,i){return s?.active===true&&['administrador','superadministrador'].includes(s.role)&&can(s,'reports')&&staffRole(i.token?.role)===staffRole(s.role)&&(i.token.accessVersion??'initial')===(s.accessVersion??'initial');}
 async function staff(i){const s=(await db.doc('staff/'+i.uid).get()).data();check(validStaff(s,i));return s;}
 async function upload(i,bytes,requestId){
  check(nonce(requestId),'Identificador de evidencia inválido.',400);check(Buffer.isBuffer(bytes)&&bytes.length<=MAX_BYTES,'La evidencia debe pesar como máximo 5 MB.',413);
  const image=await validateImage(bytes),digest=hash(bytes),id=hash(i.uid)+'_'+requestId,ref=db.doc('reportEvidence/'+id);
  const exists=await db.runTransaction(async tx=>{const [job,account]=await tx.getAll(ref,db.doc('users/'+i.uid));check(account.data()?.status===undefined||account.data()?.status==='active','Cuenta restringida');const old=job.data();if(old){check(old.hash===digest,'La evidencia cambió; selecciona la imagen nuevamente.',409);if(old.state==='uploaded')return true;check(old.state!=='reserved'||Date.now()-(old.updatedAt?.toMillis()??0)>300000,'La evidencia se está procesando. Espera unos momentos.',409);}tx.set(ref,{uid:i.uid,hash:digest,state:'reserved',updatedAt:now()},{merge:true});return false;});
  if(exists)return {evidenceId:id,existing:true};
  try{check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);const publicId='matchu/'+hash(i.uid)+'/reports/'+requestId;const response=await provider.upload(image,publicId);check(response?.public_id===publicId&&response.type==='authenticated'&&response.resource_type==='image','No se pudo guardar la evidencia de forma privada.',503);const asset={id:requestId,publicId,assetId:response.asset_id,format:'jpg'};
   await db.runTransaction(async tx=>{const [job,account]=await tx.getAll(ref,db.doc('users/'+i.uid));check(account.data()?.status===undefined||account.data()?.status==='active','Cuenta restringida');check(job.data()?.hash===digest,'Evidencia no válida.',409);tx.update(ref,{asset,state:'uploaded',updatedAt:now()});});return {evidenceId:id};
  }catch(error){await ref.set({state:'failed',updatedAt:now()},{merge:true});if(error.status)throw error;throw Object.assign(new Error('No se pudo guardar la evidencia. Puedes intentarlo nuevamente.'),{status:503});}
 }
 async function submit(i,b){
  check(nonce(b.requestId),'Solicitud inválida.',400);check(uid(b.targetUid)&&b.targetUid!==i.uid,'Selecciona otra cuenta para denunciar.',400);check(typeof b.reasonId==='string'&&/^[A-Za-z0-9_-]{1,160}$/.test(b.reasonId),'Selecciona un motivo.',400);check(typeof (b.details??'')==='string'&&(b.details??'').trim().length<=1500,'Utiliza hasta 1500 caracteres en los detalles.',400);check(b.evidenceId==null||evidenceId(b.evidenceId),'Evidencia inválida.',400);
  const id=hash(i.uid)+'_'+b.requestId,ref=db.doc('reports/'+id);const fingerprint=hash(JSON.stringify({target:b.targetUid,reasonId:b.reasonId,customReason:typeof b.customReason==='string'?b.customReason.trim():'',details:(b.details??'').trim(),evidence:b.evidenceId??null}));
  return db.runTransaction(async tx=>{const old=await tx.get(ref);if(old.exists){check(old.data().fingerprint===fingerprint,'Esta solicitud ya se envió con otros datos.',409);return {id,status:old.data().status,existing:true};}
   const refs=[db.doc('users/'+i.uid),db.doc('profiles/'+b.targetUid),db.doc('categories/'+b.reasonId),db.doc('matches/'+pairId(i.uid,b.targetUid))];if(b.evidenceId)refs.push(db.doc('reportEvidence/'+b.evidenceId));const [account,target,category,match,evidence]=await tx.getAll(...refs);const c=category.data(),p=target.data();check(account.data()?.status===undefined||account.data()?.status==='active','Cuenta restringida');check(target.exists&&((p.visible===true&&p.eligible===true&&p.verificationStatus==='approved')||match.data()?.members?.includes(i.uid)),'No puedes denunciar un perfil que no está disponible para ti.',403);check(c?.type==='reportReason'&&c.enabled===true,'El motivo ya no está disponible. Actualiza la lista.',400);
   const reason=c.label==='Otros'?(typeof b.customReason==='string'?b.customReason.trim():''):c.label;check(typeof reason==='string'&&reason.length>=3&&reason.length<=500&&reason.toLocaleLowerCase('es')!=='otros','Escribe el motivo de la denuncia.',400);if(evidence)check(evidence.data()?.uid===i.uid&&evidence.data()?.state==='uploaded','La evidencia no te pertenece o no se guardó.',403);
   tx.create(ref,{reporterUid:i.uid,targetUid:b.targetUid,reporterName:i.user?.displayName?.slice(0,100)||'Estudiante',targetName:p.displayName??'Estudiante',reasonId:b.reasonId,reason,details:(b.details??'').trim(),evidenceId:b.evidenceId??null,status:'pending',decision:'',reviewerUid:null,reviewerName:null,createdAt:now(),updatedAt:now(),fingerprint});tx.create(db.collection('auditLogs').doc(),audit(i,'report_submitted',id));return {id,status:'pending'};
  });
 }
 async function list(i,b){await staff(i);check(states.includes(b.status),'Estado inválido.',400);let q=db.collection('reports').where('status','==',b.status).limit(25);if(b.cursor){check(evidenceId(b.cursor),'Página inválida.',400);const last=await db.doc('reports/'+b.cursor).get();check(last.exists&&last.data().status===b.status,'Página inválida.',400);q=q.startAfter(last);}const docs=await q.get();return {items:docs.docs.map(d=>{const p=d.data();return {id:d.id,reporterName:p.reporterName,targetName:p.targetName,reason:p.reason,details:p.details,status:p.status,hasEvidence:!!p.evidenceId,decision:p.decision,reviewerName:p.reviewerName,createdAt:p.createdAt,updatedAt:p.updatedAt};}),cursor:docs.size===25?docs.docs.at(-1).id:null};}
 async function read(i,b){check(evidenceId(b.id),'Denuncia inválida.',400);const report=(await db.doc('reports/'+b.id).get()).data();check(report,'Denuncia no disponible.',404);if(report.reporterUid!==i.uid)await staff(i);check(report.evidenceId,'Esta denuncia no tiene evidencia adjunta.',404);const evidence=(await db.doc('reportEvidence/'+report.evidenceId).get()).data();check(evidence?.state==='uploaded'&&evidence.uid===report.reporterUid,'Evidencia no disponible.',404);check(await provider.ready(),'El servicio de imágenes no está disponible.',503);const bytes=await provider.read(evidence.asset);await db.collection('auditLogs').add(audit(i,'report_evidence_access',b.id));return bytes;}
 async function review(i,b){check(evidenceId(b.id)&&['in_review','resolved'].includes(b.status),'Revisión inválida.',400);const decision=typeof b.decision==='string'?b.decision.trim():'';if(b.status==='resolved')check(decision.length>=3&&decision.length<=1500,'Escribe la decisión, entre 3 y 1500 caracteres.',400);
  return db.runTransaction(async tx=>{const ref=db.doc('reports/'+b.id);const [old,s,account]=await tx.getAll(ref,db.doc('staff/'+i.uid),db.doc('users/'+i.uid));check(validStaff(s.data(),i)&& (account.data()?.status===undefined||account.data()?.status==='active'));const r=old.data();check(r,'Denuncia no disponible.',404);if(r.status==='resolved'){check(b.status==='resolved'&&r.reviewerUid===i.uid&&r.decision===decision,'La denuncia ya fue resuelta.',409);return {ok:true,status:'resolved',existing:true};}if(b.status==='in_review'&&r.status==='in_review')return {ok:true,status:'in_review',existing:true};
   tx.update(ref,{status:b.status,decision:b.status==='resolved'?decision:r.decision,reviewerUid:i.uid,reviewerName:i.user?.displayName?.slice(0,100)||'Personal autorizado',updatedAt:now(),...(b.status==='resolved'?{resolvedAt:now()}:{})});tx.create(db.collection('auditLogs').doc(),audit(i,b.status==='resolved'?'report_resolved':'report_review_started',b.id));
   if(b.status==='resolved')tx.create(db.doc('notifications/'+b.id+'_report_resolved'),{recipientUid:r.reporterUid,type:'report',title:'Denuncia resuelta',body:decision,entityId:b.id,readAt:null,createdAt:now()});return {ok:true,status:b.status};
  });
 }
 async function moderationList(i,b){
  await staff(i);
  check(states.includes(b.status),'Estado inválido.',400);
  const period=require('./admin_stage2.cjs').dateFilter(b);
  const normalize=require('./administration.cjs').normalize,q=normalize(b.query);
  const snapshot=await db.collection('reports').where('status','==',b.status).get();
  const candidates=snapshot.docs.map(d=>({id:d.id,...d.data()}))
   .filter(r=>period(r.createdAt?.toDate())&&(!b.reasonId||b.reasonId===r.reasonId));
  const emails=new Map();
  if(q){
   const ids=[...new Set(candidates.flatMap(r=>[r.reporterUid,r.targetUid]).filter(uid))];
   for(let n=0;n<ids.length;n+=100){
    const accounts=await db.getAll(...ids.slice(n,n+100).map(id=>db.doc('users/'+id)));
    for(const account of accounts)emails.set(account.id,account.get('email'));
   }
  }
  const rows=candidates.filter(r=>!q||[r.reporterName,r.targetName,emails.get(r.reporterUid),emails.get(r.targetUid)].some(v=>normalize(v).includes(q)))
   .sort((a,b)=>(b.createdAt?.toMillis()??0)-(a.createdAt?.toMillis()??0));
  const offset=Number.isSafeInteger(b.offset)&&b.offset>=0?b.offset:0;
  const categories=await db.collection('categories').where('type','==','reportReason').get();
  return {items:rows.slice(offset,offset+25).map(r=>({id:r.id,reporterName:r.reporterName,targetName:r.targetName,
   reason:r.reason,details:r.details,status:r.status,hasEvidence:!!r.evidenceId,date:r.createdAt?.toDate(),history:(r.history??[]).map(h=>({...h,label:require('./admin_audit.cjs').auditLabel('report_'+h.action)})),
   decision:r.decision,reviewerName:r.reviewerName})),total:rows.length,next:offset+25<rows.length?offset+25:null,
   reasons:categories.docs.filter(d=>d.get('enabled')).map(d=>({id:d.id,label:d.get('label')}))};
 }
 async function moderate(i,b){
  const actions={review:'in_review',warn:'resolved',temporary:'resolved',permanent:'resolved',reject:'rejected'};
  check(evidenceId(b.id)&&Object.hasOwn(actions,b.action)&&nonce(b.requestId),'Decisión inválida.',400);
  const reason=typeof b.reason==='string'?b.reason.trim():'';
  check(reason.length>=3&&reason.length<=1500,'Indica el motivo de la decisión.',400);
  check(b.action!=='temporary'||[1,3,7,30].includes(b.days),'Duración inválida.',400);
  const status=actions[b.action], sanction=['temporary','permanent'].includes(b.action),ref=db.doc('reports/'+b.id);
  const fingerprint=hash(JSON.stringify([b.action,reason,b.days??null]));
  return db.runTransaction(async tx=>{
   const op=db.doc('reportActions/'+hash(i.uid+':'+b.requestId));
   const [current,actor,account,previous]=await tx.getAll(ref,db.doc('staff/'+i.uid),db.doc('users/'+i.uid),op);
   check(validStaff(actor.data(),i)&&(!account.get('status')||account.get('status')==='active'),'Permiso revocado.',403);
   if(previous.exists){check(previous.get('reportId')===b.id&&previous.get('fingerprint')===fingerprint,'Solicitud duplicada.',409);return {status};}
   const report=current.data();
   check(report&&['pending','in_review'].includes(report.status),'La denuncia ya no está abierta.',409);
   let target,profile;
   if(sanction){
    const [u,p,s]=await tx.getAll(db.doc('users/'+report.targetUid),db.doc('profiles/'+report.targetUid),db.doc('staff/'+report.targetUid));
    check(report.targetUid!==i.uid&&!s.get('owner')&&!s.get('active'),'La cuenta administrativa está protegida.',403);
    check(u.exists&&['active','suspended'].includes(u.get('status')??'active'),'Cuenta no disponible.',409);
    check(u.get('status')!=='suspended'||u.get('sanction')?.until,'La cuenta ya tiene una suspensión permanente.',409);
    target=u;profile=p;
   }
   const actorName=actor.get('displayName')||i.user?.displayName||i.user?.email||i.uid;
   const until=b.action==='temporary'?new Date(Date.now()+b.days*86400000):null;
   const entry={actorUid:i.uid,actorName,reason,action:b.action,at:new Date(),until};
   tx.update(ref,{status,decision:reason,reviewerUid:i.uid,reviewerName:actorName,updatedAt:now(),history:[...(report.history??[]),entry]});
   tx.create(op,{reportId:b.id,fingerprint,timestamp:now()});
   tx.create(db.collection('auditLogs').doc(),{...audit(i,'report_'+b.action,b.id),actorLabel:actorName,reason});
   if(sanction){
    tx.update(target.ref,{status:'suspended',sanction:entry,updatedAt:now()});
    if(profile.exists)tx.update(profile.ref,{visible:false,eligible:false,updatedAt:now()});
    tx.create(db.collection('auditLogs').doc(),{...audit(i,'account_suspended',report.targetUid),actorLabel:actorName,reason});
   }
   const notify=(to,title,text)=>tx.create(db.collection('notifications').doc(),{recipientUid:to,type:'report',
    title,body:text,entityId:b.id,createdAt:now(),readAt:null});
   if(status!=='in_review')notify(report.reporterUid,status==='rejected'?'Denuncia rechazada':'Denuncia resuelta',reason);
   if(sanction||b.action==='warn')notify(report.targetUid,sanction?'Tu cuenta fue suspendida':'Advertencia administrativa',reason);
   return {status};
  });
 }
 async function route(path,b,i){if(path==='/reports/submit')return submit(i,b);if(path==='/reports/list')return list(i,b);if(path==='/reports/evidence-bytes')return read(i,b);if(path==='/reports/review')return review(i,b);if(path==='/reports/moderation-list')return moderationList(i,b);if(path==='/reports/moderate')return moderate(i,b);throw Object.assign(new Error('Ruta no disponible'),{status:404});}
 return {upload,route};
}
module.exports={createReports};
