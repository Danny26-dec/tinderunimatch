// Read-only consolidation; never prints messages, email, document IDs or tokens.
const {services}=require('../server/firebase.cjs');
(async()=>{
 const uid=process.argv[2];if(!uid)throw Error('UID requerido');const {db,auth}=services();
 try {
  const user=await auth.getUser(uid),staff=(await db.doc('staff/'+uid).get()).data(),profile=(await db.doc('profiles/'+uid).get()).data();
  const rows=await db.collection('notifications').where('recipientUid','==',uid).get();
  const latest=profile?.latestVerificationId?(await db.doc('verificationRequests/'+profile.latestVerificationId).get()).data():null;
  console.log(JSON.stringify({project:'base-af85d',readOnly:true,verified:user.emailVerified,ownerClaimsPreserved:user.customClaims?.owner===true&&user.customClaims?.role==='superadministrador',staffActive:staff?.active===true,verificationStatus:profile?.verificationStatus??'not_submitted',latestRequestStatus:latest?.status??null,notificationCount:rows.size,unreadCount:rows.docs.filter(d=>d.data().readAt==null).length,reviewNotices:rows.docs.filter(d=>d.data().type==='verification').length,ownCareerTextSaved:typeof profile?.career==='string'&&profile.career.trim().length>1,complete:profile?.complete===true,eligible:profile?.eligible===true,visible:profile?.visible===true,privateContentPrinted:false}));
 }finally{await db.terminate();}
})().catch(()=>{console.error('No se pudo consolidar el estado; no se muestran datos privados.');process.exitCode=1;});
