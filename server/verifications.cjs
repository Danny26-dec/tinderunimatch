const {check,can,staffRole}=require('./policy.cjs');
async function reviewVerification(db,F,{actorUid,id,status,reason='',targetEmailVerified,proofId,reviewerToken,validateOnly=false}){
 check(['approved','rejected'].includes(status),'Estado inválido',400);check(status!=='rejected'||reason.trim().length>=3,'Indica el motivo',400);
 return db.runTransaction(async tx=>{
  const requestRef=db.doc('verificationRequests/'+id);const request=(await tx.get(requestRef)).data();check(request?.status==='pending','La solicitud ya fue revisada',409);
  const profileRef=db.doc('profiles/'+request.uid),userRef=db.doc('users/'+request.uid);const [profileDoc,userDoc]=await tx.getAll(profileRef,userRef);const profile=profileDoc.data();
  if(reviewerToken){const current=(await tx.get(db.doc('staff/'+actorUid))).data();check(can(current,'verifications')&&staffRole(current.role)===staffRole(reviewerToken.role)&&(current.accessVersion??'initial')===(reviewerToken.accessVersion??'initial'),'Permiso de revisión revocado');}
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
module.exports={reviewVerification};


