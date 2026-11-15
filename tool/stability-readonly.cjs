const {services}=require('../server/firebase.cjs');const crypto=require('node:crypto');
(async()=>{
 const {auth,db}=services();const accounts=process.argv.slice(2);if(accounts.length!==2)throw Error('Se requieren las dos cuentas previamente autorizadas');
 const results=[];
 for(let n=0;n<accounts.length;n++){
  const u=await auth.getUserByEmail(accounts[n]);const [privateDoc,profileDoc,staffDoc]=await db.getAll(db.doc('users/'+u.uid),db.doc('profiles/'+u.uid),db.doc('staff/'+u.uid));const p=profileDoc.data()??{},staff=staffDoc.data()??{};
  const projection={photos:p.photos??[],main:p.mainPhotoId??null,cover:p.coverPhotoId??null,career:p.career??null,visible:p.visible===true};
  const second=(await db.doc('profiles/'+u.uid).get()).data()??{};
  const secondProjection={photos:second.photos??[],main:second.mainPhotoId??null,cover:second.coverPhotoId??null,career:second.career??null,visible:second.visible===true};
  const views=['estudiante'];if(staff.active&&['administrador','superadministrador'].includes(u.customClaims?.role))views.push('administrador');if(staff.active&&u.customClaims?.role==='superadministrador')views.push('superadministrador');
  let matchQueryValid=false;try{await db.collection('matches').where('members','array-contains',u.uid).limit(1).get();matchQueryValid=true;}catch{}
  results.push({account:n===0?'propietaria':'estudiante-autorizada',emailVerified:u.emailVerified,disabled:u.disabled,userDocument:privateDoc.exists,profileSaved:profileDoc.exists,photosCount:p.photos?.length??0,mainAndCoverStored:!!p.mainPhotoId&&!!p.coverPhotoId,verificationStatus:p.verificationStatus??'not_submitted',complete:p.complete===true,eligible:p.eligible===true,visible:p.visible===true,views,ownerPrivilegesIntact:staff.owner===true&&u.customClaims?.owner===true,consistentIndependentReads:JSON.stringify(projection)===JSON.stringify(secondProjection),matchQueryValid,fingerprint:crypto.createHash('sha256').update(JSON.stringify(projection)).digest('hex').slice(0,12)});
 }
 const indexChecks={};
 for(const [name,query] of [
  ['categoriesEqualityMerge',db.collection('categories').where('type','==','career').where('normalized','==','medicina').limit(1)],
  ['verificationStatus',db.collection('verificationRequests').where('status','==','pending').limit(1)],
  ['profileDocumentOrder',db.collection('profiles').orderBy('__name__').limit(1)],
 ]){try{await query.get();indexChecks[name]=true;}catch{indexChecks[name]=false;}}
 console.log(JSON.stringify({project:'base-af85d',readOnly:true,accounts:results,indexChecks,personalDataPrinted:false}));await db.terminate();
})().catch(()=>{console.error('No se completó la consulta protegida de estabilidad.');process.exitCode=1});
