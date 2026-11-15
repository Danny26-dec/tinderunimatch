// Explicit real-media regression: reuse ONLY this authorized account's existing card.
// Retains history, creates a new private pending request, never approves or changes roles.
const crypto=require('node:crypto');const {services}=require('../server/firebase.cjs');const {createMediaService,cloudProvider}=require('../server/media.cjs');
(async()=>{
 const uid=process.argv[2];if(!uid)throw Error('UID requerido');const {db,auth,FieldValue:F}=services();let stage='read-existing';
 try{
  const user=await auth.getUser(uid),claims=JSON.stringify(user.customClaims);if(!user.emailVerified||user.disabled)throw Error('Cuenta no habilitada');
  const p=(await db.doc('profiles/'+uid).get()).data(),oldRef=db.doc('verificationRequests/'+p.latestVerificationId),old=(await oldRef.get()).data();
  if(old?.uid!==uid||!['pending','rejected'].includes(old.status)||!old.asset)throw Error('No hay evidencia propia sustituible');
  const provider=cloudProvider(),service=createMediaService({db,F,provider});stage='read-private-source';const bytes=await provider.read(old.asset);
  stage='upload-real-card';const result=await service.upload({uid,kind:'card',requestId:crypto.randomBytes(16).toString('hex'),bytes,emailVerified:user.emailVerified});
  stage='verify-persistence';const current=(await db.doc('profiles/'+uid).get()).data(),request=(await db.doc('verificationRequests/'+result.verificationId).get()).data();
  const stored=await service.readCard({uid,staff:null},result.verificationId),requests=await db.collection('verificationRequests').where('uid','==',uid).get();
  const unsigned=require('cloudinary').v2.url(request.asset.publicId,{resource_type:'image',type:'authenticated',format:'jpg',secure:true,sign_url:false});const response=await fetch(unsigned,{signal:AbortSignal.timeout(15000)});await response.body?.cancel();
  const report={project:'base-af85d',source:'existing-authorized-real-card',cloudinaryPrivateRead:stored.length>0,unsignedHttpStatus:response.status,firestorePending:request.status==='pending',profileLatestUpdated:current.latestVerificationId===result.verificationId,previousRequestStatus:(await oldRef.get()).data().status,pendingCount:requests.docs.filter(d=>d.data().status==='pending').length,claimsUnchanged:claims===JSON.stringify((await auth.getUser(uid)).customClaims),approvalApplied:false,privateContentPrinted:false};
  console.log(JSON.stringify(report));if(!report.firestorePending||!report.profileLatestUpdated||!report.claimsUnchanged||report.pendingCount!==1)process.exitCode=1;
 }catch(e){console.log(JSON.stringify({case:'real-card-upload',stage,status:e.status??500,code:typeof e.code==='number'?e.code:null,approvalApplied:false,privateContentPrinted:false}));process.exitCode=1;}
 finally{await db.terminate();}
})().catch(()=>{console.error('Carga real no completada; no se exponen datos privados.');process.exitCode=1;});
