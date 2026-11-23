const crypto=require('node:crypto');
const {check}=require('./policy.cjs');
const digest=v=>crypto.createHash('sha256').update(v).digest('hex');
// Explicitly confirmed jobs only. Never a retention timer or a public deletion API.
function createAccountDeletion({db,auth,F,provider}){
 const now=()=>F.serverTimestamp();
 async function begin(i,b){
  check(b.confirmation==='ELIMINAR MI CUENTA','Escribe ELIMINAR MI CUENTA para confirmar.',400);
  check(Number.isFinite(i.token.auth_time)&&Date.now()/1000-i.token.auth_time>=-30&&Date.now()/1000-i.token.auth_time<=300,'Vuelve a confirmar tu contraseña antes de continuar.',401);
  const fresh=await auth.getUser(i.uid);check(!fresh.customClaims?.owner,'La cuenta propietaria está protegida.',403);
  check(b.id===undefined||/^[a-f0-9]{64}$/.test(b.id),'Solicitud invalida.',400);check(b.receipt===undefined||/^[a-f0-9]{64}$/.test(b.receipt),'Comprobante invalido.',400);
  const receipt=b.receipt??crypto.randomBytes(32).toString('hex'),id=b.id??digest(i.uid),ref=db.doc('accountDeletions/'+id);
  await db.runTransaction(async tx=>{
   const [u,p,s,old]=await tx.getAll(db.doc('users/'+i.uid),db.doc('profiles/'+i.uid),db.doc('staff/'+i.uid),ref);
   check(!s.data()?.owner,'La cuenta propietaria está protegida.',403);check(u.exists&&(u.data().status??'active')==='active','La cuenta no está activa.',409);check(!old.exists,'La eliminación ya fue solicitada.',409);
   tx.set(ref,{uid:i.uid,state:'pending',receiptHash:digest(receipt),confirmedAt:now(),updatedAt:now()});
   tx.set(u.ref,{status:'deleting',updatedAt:now()},{merge:true});if(p.exists)tx.update(p.ref,{visible:false,eligible:false,updatedAt:now()});if(s.exists)tx.update(s.ref,{active:false,updatedAt:now()});
  });
  try{await auth.revokeRefreshTokens(i.uid);await auth.updateUser(i.uid,{disabled:true});}catch{/* The confirmed worker retries; database state already denies access. */}
  // Access is already denied by the database state, even if revocation fails temporarily.
  return {accepted:true,id,receipt,state:'pending'};
 }
 async function editQuery(q,transform){
  let cursor;for(;;){let page=q.orderBy('__name__').limit(100);if(cursor)page=page.startAfter(cursor);const rows=await page.get();if(rows.empty)break;const batch=db.batch();for(const d of rows.docs){const data=await transform(d.data(),d.id);if(data===null)batch.delete(d.ref);else batch.update(d.ref,data);}await batch.commit();cursor=rows.docs.at(-1);if(rows.size<100)break;}
 }
 async function run(id){
  const ref=db.doc('accountDeletions/'+id),lease=crypto.randomUUID();let uid,plan;
  const locked=await db.runTransaction(async tx=>{const d=(await tx.get(ref)).data();if(!d||d.state==='complete'||d.leaseUntil?.toMillis()>Date.now())return false;uid=d.uid;plan=d.retentionPlan;tx.update(ref,{state:'processing',lease,leaseUntil:new Date(Date.now()+300000),updatedAt:now()});return true;});if(!locked)return;
  try{
   let user;try{user=await auth.getUser(uid);}catch(e){if(e.code!=='auth/user-not-found')throw e;}
   const staff=(await db.doc('staff/'+uid).get()).data();check(!user?.customClaims?.owner&&!staff?.owner,'La cuenta propietaria está protegida.',403);
   if(user){await auth.updateUser(uid,{disabled:true});await auth.revokeRefreshTokens(uid);}
   for(const collection of ['mediaJobs','reportEvidence','chatMedia']){const uploads=await db.collection(collection).where('uid','==',uid).get();check(!uploads.docs.some(d=>d.data().state==='reserved'&&Date.now()-(d.data().updatedAt?.toMillis()??0)<300000),'Esperando finalizar una carga en curso.',503);}
   const hold=(await db.doc('retentionHolds/'+uid).get()).data();const retainedCardDecision=hold?.active===true&&typeof hold.reason==='string'&&hold.reason.trim().length>=10&&typeof hold.caseId==='string'&&hold.caseId.length>0&&hold.until?.toMillis()>Date.now();
   const investigations=await Promise.all(['reporterUid','targetUid'].map(field=>db.collection('reports').where(field,'==',uid).get()));const reportsDecision=investigations.some(rows=>rows.docs.some(d=>['pending','in_review'].includes(d.data().status)));
   if(!plan){plan={retainCard:retainedCardDecision,retainReports:reportsDecision,reason:retainedCardDecision?hold.reason:null,caseId:retainedCardDecision?hold.caseId:null};await ref.update({retentionPlan:plan});}const {retainCard,retainReports}=plan;
   await provider.purgeAccount(uid,{retainCard,retainReports});if(provider.purgeChat)await provider.purgeChat(uid);
   for(const field of ['reporterUid','targetUid','reviewerUid'])await editQuery(db.collection('reports').where(field,'==',uid),d=>({...d,[field]:'removed_'+id.slice(0,24),[field.replace('Uid','Name')]:'Cuenta eliminada'}));
   await editQuery(db.collection('reportEvidence').where('uid','==',uid),d=>retainReports?{...d,uid:'removed_'+id.slice(0,24),retentionReason:'Investigacion pendiente documentada en reports'}:null);
   const alias='removed_'+id.slice(0,24);
   // Preserve the other participant's legitimate history, remove the departed identity.
   await editQuery(db.collection('matches').where('members','array-contains',uid),async(d,matchId)=>{await editQuery(db.collection('matches/'+matchId+'/messages').where('senderUid','==',uid),m=>({...m,senderUid:alias,...(m.attachmentId?{attachmentRemoved:true,attachmentId:F.delete(),name:'Adjunto retirado'}:{})}));await editQuery(db.collection('matches/'+matchId+'/messages').where('hiddenBy','array-contains',uid),()=>({hiddenBy:F.arrayRemove(uid)}));await Promise.all(d.members.flatMap(member=>[db.doc('matchCelebrations/'+member+'/pending/'+matchId).delete(),db.doc('chatUnread/'+member+'/conversations/'+matchId).delete()]));const names={...(d.names??{})};delete names[uid];names[alias]='Cuenta eliminada';return {...d,members:d.members.map(v=>v===uid?alias:v),names,active:false,deletedParticipant:true,lastReceivedAt:F.delete(),lastMessagePreview:F.delete(),updatedAt:now()};});
   // Message sender IDs are pseudonymized. Text is retained solely for the other participant.

   for(const collection of ['preferences','notificationPreferences','mediaQuota','profiles','staff','chatUnread'])await db.doc(collection+'/'+uid).delete();
   for(const [collection,field]of [['searchEvents','uid'],['notifications','recipientUid'],['mediaJobs','uid']])await editQuery(db.collection(collection).where(field,'==',uid),()=>null);
   await editQuery(db.collection('chatMedia').where('uid','==',uid),()=>null);
   await editQuery(db.collection('interactionEvents').where('targetUid','==',uid),d=>({...d,targetUid:alias}));
   await editQuery(db.collection('generatedReports').where('subjectUids','array-contains',uid),async(d,reportId)=>{await db.recursiveDelete(db.doc('reportSnapshots/'+reportId));return {...d,subjectUids:F.delete(),fingerprint:F.delete(),...(d.targetUid===uid?{targetUid:alias,targetName:'Cuenta eliminada',targetEmailLower:F.delete()}:{}),status:'withdrawn',withdrawalReason:'Eliminación explícita de cuenta'};});
   await editQuery(db.collection('generatedReports').where('actorUid','==',uid),d=>({...d,actorUid:alias,actorLabel:'Cuenta eliminada'}));
   for(const collection of ['messageEvents','interactionEvents'])await editQuery(db.collection(collection).where('uid','==',uid),d=>({...d,uid:alias}));
   await db.recursiveDelete(db.doc('votes/'+uid));
   let userCursor;for(;;){let q=db.collection('users').orderBy('__name__').limit(100);if(userCursor)q=q.startAfter(userCursor);const rows=await q.get();if(rows.empty)break;const batch=db.batch();for(const u of rows.docs)batch.delete(db.doc('votes/'+u.id+'/targets/'+uid));await batch.commit();userCursor=rows.docs.at(-1);if(rows.size<100)break;}
   await editQuery(db.collection('socialBlocks').where('members','array-contains',uid),d=>({...d,members:d.members.map(v=>v===uid?alias:v),blockedBy:d.blockedBy===uid?alias:d.blockedBy,blockedByUids:(d.blockedByUids??[]).map(v=>v===uid?alias:v)}));
   await editQuery(db.collection('verificationRequests').where('uid','==',uid),async(d,requestId)=>{await editQuery(db.collection('mediaReviewSessions').where('requestId','==',requestId),()=>null);return retainCard?{...d,uid:alias,status:'retained',previousStatus:d.status,retentionReason:plan.reason,retentionCaseId:plan.caseId}:null;});
   for(const collection of ['auditLogs','securityEvents']){
    await editQuery(db.collection(collection).where('actorUid','==',uid),d=>({...d,actorUid:alias,actorName:F.delete(),actorEmail:F.delete()}));
    await editQuery(db.collection(collection).where('targetId','==',uid),d=>({...d,targetId:alias}));
   }
   await editQuery(db.collection('accountActions').where('uid','==',uid),d=>({...d,uid:alias}));
   await editQuery(db.collection('accountActions').where('actorUid','==',uid),d=>({...d,actorUid:alias,actorName:'Cuenta eliminada'}));
   await editQuery(db.collection('users').where('sanction.actorUid','==',uid),d=>({...d,sanction:{...d.sanction,actorUid:alias,actorName:'Cuenta eliminada'}}));
   await editQuery(db.collection('profiles').where('moderationDecision.actorUid','==',uid),d=>({...d,moderationDecision:{...d.moderationDecision,actorUid:alias,actorName:'Cuenta eliminada'}}));
   await editQuery(db.collection('verificationRequests').where('reviewerUid','==',uid),d=>({...d,reviewerUid:alias}));
   await editQuery(db.collection('mediaReviewSessions').where('reviewerUid','==',uid),()=>null);
   // No email/name/DOB remain. Tombstone denies cached tokens and excludes active statistics.
   await db.doc('users/'+uid).set({status:'deleted',deletedAt:now()});
   if(user)await auth.deleteUser(uid);
   await db.doc('auditLogs/account_deleted_'+id).set({actorUid:alias,targetId:alias,action:'account_deleted',timestamp:now(),retentionMonths:12,outcome:'success'});
   await db.runTransaction(async tx=>{const d=(await tx.get(ref)).data();if(d?.lease===lease)tx.update(ref,{state:'complete',uid:F.delete(),leaseUntil:F.delete(),lease:F.delete(),updatedAt:now(),retainedCard:retainCard});});
  }catch(e){await db.runTransaction(async tx=>{const d=(await tx.get(ref)).data();if(d?.lease===lease)tx.update(ref,{state:'retry',leaseUntil:F.delete(),lease:F.delete(),updatedAt:now(),errorCode:'deletion_incomplete'});});throw Object.assign(new Error('El acceso está retirado; la eliminación está pendiente de reintento seguro.'),{status:503});}
 }
 async function status(b){check(/^[a-f0-9]{64}$/.test(b.id??'')&&/^[a-f0-9]{64}$/.test(b.receipt??''),'Comprobante inválido.',403);const d=(await db.doc('accountDeletions/'+b.id).get()).data();check(d&&crypto.timingSafeEqual(Buffer.from(d.receiptHash,'hex'),Buffer.from(digest(b.receipt),'hex')),'Comprobante inválido.',403);return {state:d.state,retainedCard:d.state==='complete'?d.retainedCard:undefined};}
 async function drain(){const rows=await db.collection('accountDeletions').where('state','in',['pending','retry','processing']).limit(3).get();for(const d of rows.docs)await run(d.id).catch(()=>{});}
 return {begin,run,status,drain};
}
module.exports={createAccountDeletion};
