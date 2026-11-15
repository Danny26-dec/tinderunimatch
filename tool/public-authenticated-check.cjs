// Real HTTPS checks with previously authorized accounts. Technical custom-token sessions, NOT password-login evidence.
// Secrets/tokens stay in memory; no uploads, review decisions, readAt updates or profile mutations.
const fs=require('node:fs');const assert=require('node:assert/strict');
const {initializeApp,cert,deleteApp}=require('firebase-admin/app');const {getAuth}=require('firebase-admin/auth');const {getFirestore}=require('firebase-admin/firestore');
const base='https://tinderunimatch.onrender.com',origin='https://base-af85d.web.app';let phase='configuration';
(async()=>{
 const key=JSON.parse(fs.readFileSync('secrets/firebase-service-account.json','utf8').replace(/^\uFEFF/,''));assert.equal(key.project_id,'base-af85d');
 const app=initializeApp({projectId:'base-af85d',credential:cert(key)},'public-backend-readiness');const auth=getAuth(app),db=getFirestore(app);
 try{
  const apiKey=fs.readFileSync('lib/firebase_options.dart','utf8').match(/apiKey: '([^']+)'/)[1];const emails=process.argv.slice(2);assert.equal(emails.length,2);const results=[];
  for(let index=0;index<emails.length;index++){
   phase='technical-auth-'+index;const user=await auth.getUserByEmail(emails[index]);assert.ok(user.emailVerified&&!user.disabled);
   const custom=await auth.createCustomToken(user.uid);const signed=await fetch('https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key='+apiKey,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({token:custom,returnSecureToken:true})});const credentials=await signed.json();assert.equal(signed.status,200);assert.notEqual(credentials.isNewUser,true);const token=credentials.idToken;
   const verified=await auth.verifyIdToken(token,true);assert.equal(verified.uid,user.uid);
   async function call(path,body={},binary=false){phase='public-'+index+'-'+path;const response=await fetch(base+path,{method:'POST',headers:{Origin:origin,Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify(body),signal:AbortSignal.timeout(90000)});assert.equal(response.headers.get('access-control-allow-origin'),origin);if(binary){const bytes=Buffer.from(await response.arrayBuffer());return {status:response.status,image:response.headers.get('content-type')?.startsWith('image/'),bytes:bytes.length};}return {status:response.status,body:await response.json()};}
   const session=await call('/session');assert.equal(session.status,200);assert.equal(session.body.role,index===0?'superadministrador':'estudiante');assert.equal(session.body.owner,index===0);
   const media=await call('/media/status');assert.equal(media.status,200);assert.equal(media.body.ready,true);
   const photos=await call('/media/photos');assert.equal(photos.status,200);
   const team=await call('/staff/list');assert.equal(team.status,index===0?200:403);
   const result={account:index===0?'propietaria':'estudiante-autorizada',technicalAuthentication:true,sessionStatus:session.status,role:session.body.role,owner:session.body.owner,cloudinaryReady:media.body.ready,photosListed:photos.body.items.length,teamStatus:team.status};
   if(index===0){
    if(photos.body.items.length){const image=await call('/media/photo-bytes',{id:photos.body.items[0].id},true);assert.equal(image.status,200);assert.ok(image.image&&image.bytes>0);result.realPhotoRead=true;}
    const p=(await db.doc('profiles/'+user.uid).get()).data();if(p?.latestVerificationId){const card=await call('/media/card-bytes',{id:p.latestVerificationId},true);assert.equal(card.status,200);assert.ok(card.image&&card.bytes>0);result.privateCardRead=true;}
    const requests=await call('/verifications/list',{status:'pending'});assert.equal(requests.status,200);result.verificationQueueRead=true;
   }else{
    const owner=await auth.getUserByEmail(emails[0]);const p=(await db.doc('profiles/'+owner.uid).get()).data();if(p?.latestVerificationId){const denied=await call('/media/card-bytes',{id:p.latestVerificationId});assert.equal(denied.status,403);result.foreignCardDenied=true;}
   }
   phase='firestore-notifications-'+index;
   const notices=await fetch('https://firestore.googleapis.com/v1/projects/base-af85d/databases/(default)/documents:runQuery',{method:'POST',headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},body:JSON.stringify({structuredQuery:{from:[{collectionId:'notifications'}],where:{fieldFilter:{field:{fieldPath:'recipientUid'},op:'EQUAL',value:{stringValue:user.uid}}},limit:25}})});const noticeRows=await notices.json();assert.equal(notices.status,200);assert.ok(noticeRows.every(row=>!row.document||row.document.fields.recipientUid.stringValue===user.uid));result.privateNotificationQuery=true;
   results.push(result);
  }
  console.log(JSON.stringify({project:'base-af85d',backend:base,realPublicHttps:true,accounts:results,passwordLoginTested:false,registrationRetested:false,reviewsRepeated:false,uploadsCreated:0,profileMutations:0,onlyNormalSessionSecurityAndPrivateAccessAuditEvents:true,secretsPrinted:false}));
 }finally{await db.terminate();await deleteApp(app);}
})().catch(error=>{console.error(JSON.stringify({phase,status:'failed',reason:error.code??error.name??'unknown',actualStatus:typeof error.actual==='number'?error.actual:undefined,expectedStatus:typeof error.expected==='number'?error.expected:undefined,secretsPrinted:false}));process.exitCode=1});
