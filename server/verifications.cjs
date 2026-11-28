const {check,can}=require('./policy.cjs');
const {ageFromDob}=require('./birth_matches.cjs');
const {auditText}=require('./admin_audit.cjs');

async function listVerifications(db, {status, cursor}, staff) {
 check(can(staff, 'verifications'), 'Permiso de verificación requerido.', 403);
 check(['pending','approved','rejected'].includes(status),'Estado inválido',400);
 let query=db.collection('verificationRequests').where('status','==',status).orderBy('__name__').limit(25);
 if(cursor){
  check(typeof cursor==='string'&&!cursor.includes('/'),'Cursor inválido',400);
  query=query.startAfter(cursor);
 }
 const rows=await query.get();
 const ids=[...new Set(rows.docs.map(doc=>doc.get('uid')).filter(id=>typeof id==='string'&&id&&!id.includes('/')))];
 const refs=ids.flatMap(id=>[db.doc('profiles/'+id),db.doc('users/'+id)]);
 const accounts=new Map(refs.length?(await db.getAll(...refs)).map(doc=>[doc.ref.path,doc.data()]):[]);
 return {items:rows.docs.map(doc=>{
  const request=doc.data();
  const profile=accounts.get('profiles/'+request.uid)??{}, user=accounts.get('users/'+request.uid)??{};
  const displayName=[profile.firstName??user.firstName,profile.lastName??user.lastName].map(auditText).filter(Boolean).join(' ')||
   auditText(profile.displayName)||auditText(user.displayName)||'Estudiante';
  return {id:doc.id,status:request.status,reason:auditText(request.reason),
   createdAt:request.createdAt,reviewedAt:request.reviewedAt,
   student:{displayName,age:ageFromDob(user.dob)??profile.age,
    career:profile.careerLabel??profile.career,semester:profile.semester,email:user.email,
    university:profile.university,department:profile.department,gender:profile.gender}};
 }),cursor:rows.size===25?rows.docs.at(-1).id:null};
}
async function reviewVerification(db,F,{actorUid,id,status,reason='',targetEmailVerified,proofId,reviewerToken,validateOnly=false}){
 check(['approved','rejected'].includes(status),'Estado inválido',400);check(status!=='rejected'||reason.trim().length>=3,'Indica el motivo',400);
 return db.runTransaction(async tx=>{
  const requestRef=db.doc('verificationRequests/'+id);const request=(await tx.get(requestRef)).data();check(request?.status==='pending','La solicitud ya fue revisada',409);
  const profileRef=db.doc('profiles/'+request.uid),userRef=db.doc('users/'+request.uid);const [profileDoc,userDoc]=await tx.getAll(profileRef,userRef);const profile=profileDoc.data();
  if(reviewerToken){const current=(await tx.get(db.doc('staff/'+actorUid))).data();check(can(current,'verifications')&&current.role==='administrador'&&reviewerToken.role==='administrador'&&(current.accessVersion??'initial')===(reviewerToken.accessVersion??'initial'),'Permiso de revisión revocado');}
  if(proofId){const proof=(await tx.get(db.doc('mediaReviewSessions/'+proofId))).data();check(proof?.reviewerUid===actorUid&&proof.requestId===id&&proof.assetId===request.asset?.assetId&&proof.expiresAt?.toMillis()>Date.now()&&!proof.usedAt,'La revisión de evidencia venció',403);}
  check(profile,'Perfil no disponible',409);check(!profile.latestVerificationId||profile.latestVerificationId===id,'Existe una revisión más reciente',409);
  const active=userDoc.data()?.status===undefined||userDoc.data()?.status==='active';
  const eligible=status==='approved'&&targetEmailVerified===true&&active&&profile.moderationStatus!=='restricted'&&profile.complete===true&&Array.isArray(profile.photos)&&profile.photos.length>=1&&profile.photos.length<=4;
  if(validateOnly)return {validated:true,decisionNotApplied:true};
  if(proofId)tx.update(db.doc('mediaReviewSessions/'+proofId),{usedAt:F.serverTimestamp()});
  tx.update(requestRef,{status,reason:status==='rejected'?reason.trim():'',reviewerUid:actorUid,reviewedAt:F.serverTimestamp()});
  tx.update(profileRef,{verificationStatus:status,eligible,visible:profile.visible===true&&eligible,updatedAt:F.serverTimestamp()});
  tx.create(db.doc('notifications/'+id+'_review'),{recipientUid:request.uid,type:'verification',entityId:id,title:status==='approved'?'Carnet aprobado':'Carnet rechazado',body:status==='approved'?'Tu carnet fue aprobado. Completa los demás requisitos para activar tu perfil.':reason.trim(),createdAt:F.serverTimestamp(),readAt:null});
  tx.create(db.collection('auditLogs').doc(),{actorUid,action:'verification_'+status,targetId:id,
   reason:status==='rejected'?reason.trim():'',outcome:'success',timestamp:F.serverTimestamp()});
  return {ok:true};
 });
}
module.exports={reviewVerification,listVerifications};


