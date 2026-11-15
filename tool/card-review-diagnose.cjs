// Validates existing owner's real request without approving/rejecting or changing claims.
const {services}=require('../server/firebase.cjs');
const {createMediaService}=require('../server/media.cjs');
(async()=>{
 const uid=process.argv[2];if(!uid)throw Error('UID requerido');const {db,auth,FieldValue:F}=services();
 let stage='identity';
 try {
  const user=await auth.getUser(uid),staff=(await db.doc('staff/'+uid).get()).data(),token=user.customClaims??{};
  const p=(await db.doc('profiles/'+uid).get()).data();
  const media=createMediaService({db,F}),identity={uid,staff,token};
  const identityReport={verified:user.emailVerified,active:staff?.active===true,roleMatches:token.role===staff?.role,ownerPreserved:token.owner===true&&staff?.owner===true,superadmin:staff?.role==='superadministrador',explicitVerificationPermission:staff?.permissions?.includes('verifications')===true,versionMatches:(token.accessVersion??'initial')===(staff?.accessVersion??'initial')};
  stage='private-image';const bytes=await media.readCard(identity,p.latestVerificationId);
  stage='review-proof';const evidence=await media.card(identity,p.latestVerificationId);
  stage='approval-validation';const result=await media.review(identity,{id:p.latestVerificationId,proofId:evidence.proofId,status:'approved'},auth,{validateOnly:true});
  console.log(JSON.stringify({project:'base-af85d',...identityReport,privateImageReadable:bytes.length>0,proofIssued:!!evidence.proofId,...result,statusUnchanged:(await db.doc('verificationRequests/'+p.latestVerificationId).get()).data().status,privateContentPrinted:false}));
 }catch(e){console.log(JSON.stringify({case:'real-card-review-diagnosis',stage,status:e.status??500,errorCode:typeof e.code==='number'?e.code:null,decisionNotApplied:true}));process.exitCode=1;}
 finally{await db.terminate();}
})().catch(()=>{console.error('Diagnóstico no completado; no se exponen credenciales.');process.exitCode=1});
