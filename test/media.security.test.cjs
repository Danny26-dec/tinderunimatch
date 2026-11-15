const {test,after}=require('node:test');const assert=require('node:assert/strict');const sharp=require('sharp');
process.env.MATCHU_ENV='emulator';const {services}=require('../server/firebase.cjs');const {db,auth,FieldValue:F}=services();const {createMediaService,validateImage,MAX_BYTES}=require('../server/media.cjs');
after(()=>db.terminate());
const profile={firstName:'Fixture',lastName:'Emulador',age:25,city:'QA',bio:'Solo pruebas aisladas',careerId:'fixture-career',semester:1,photos:[],verificationStatus:'not_submitted',visible:false};
const id=n=>n.toString(16).padStart(32,'0');
let uploads=0;const provider={ready:async()=>true,upload:async(bytes,publicId)=>{uploads++;await new Promise(r=>setTimeout(r,20));return {public_id:publicId,asset_id:'fixture-'+publicId,type:'authenticated',resource_type:'image'};},read:async()=>sharp(await image()).jpeg().toBuffer(),url:()=> 'https://example.invalid/only-emulator-fixture'};
const service=createMediaService({db,F,provider});
const image=()=>sharp({create:{width:2,height:2,channels:3,background:'#ffffff'}}).png().toBuffer();
test('valida bytes reales y elimina EXIF; rechaza ejecutable, vacío, truncado y más de 5 MB',async()=>{
 const input=await sharp(await image()).withMetadata({exif:{IFD0:{Artist:'Only emulator fixture'}}}).png().toBuffer();assert.ok((await sharp(input).metadata()).exif);assert.equal((await sharp(await validateImage(input)).metadata()).exif,undefined);
 for(const bytes of [Buffer.alloc(0),Buffer.from('MZ executable is not an image'),Buffer.from([137,80,78,71,13,10,26,10]),Buffer.alloc(MAX_BYTES+1)])await assert.rejects(validateImage(bytes));
});
test('cuatro fotos como máximo incluso con cargas simultáneas, reintento idempotente y selección principal/portada',async()=>{
 const uid='media-quota-fixture';await db.doc('profiles/'+uid).set(profile);const bytes=await image();const initial=uploads;
 const results=await Promise.allSettled([1,2,3,4,5].map(n=>service.upload({uid,kind:'photo',requestId:id(n),bytes,emailVerified:true})));
 assert.equal(results.filter(r=>r.status==='fulfilled').length,4);assert.equal(results.filter(r=>r.status==='rejected').length,1);assert.equal(uploads-initial,4);
 const p=(await db.doc('profiles/'+uid).get()).data();assert.equal(p.photos.length,4);assert.equal(Buffer.isBuffer(await service.readPhoto(uid,p.photos[0].id)),true);await assert.rejects(service.readPhoto('other-user',p.photos[0].id));await service.upload({uid,kind:'photo',requestId:p.photos[0].id,bytes,emailVerified:true});assert.equal(uploads-initial,4);
 await service.select(uid,{id:p.photos[1].id,field:'mainPhotoId'});await service.select(uid,{id:p.photos[1].id,field:'coverPhotoId'});const selected=(await db.doc('profiles/'+uid).get()).data();assert.equal(selected.mainPhotoId,selected.coverPhotoId);
 await assert.rejects(service.select(uid,{id:'foreign',field:'mainPhotoId'}));
});
test('carnet separado, evidencia privada, permiso vigente y reenvío tras rechazo',async()=>{
 const uid='media-card-fixture';await auth.createUser({uid,email:'media-fixture@example.test',emailVerified:true});await db.doc('profiles/'+uid).set(profile);const bytes=await image();
 const result=await service.upload({uid,kind:'card',requestId:id(101),bytes,emailVerified:true});const request=result.verificationId;
 assert.equal((await db.doc('profiles/'+uid).get()).data().photos.length,0);await assert.rejects(service.card({uid:'stranger',staff:null},request));await assert.rejects(service.readCard({uid:'stranger',staff:null},request));assert.equal(Buffer.isBuffer(await service.readCard({uid,staff:null},request)),true);
 const staff={active:true,role:'administrador',permissions:['verifications']};const identity={uid:'media-reviewer-fixture',staff,token:{role:'administrador'}};await db.doc('staff/'+identity.uid).set(staff);
 const evidence=await service.card(identity,request);await db.doc('staff/'+identity.uid).update({active:false});await assert.rejects(service.review(identity,{id:request,proofId:evidence.proofId,status:'approved'},auth));assert.equal((await db.doc('verificationRequests/'+request).get()).data().status,'pending');
 await db.doc('staff/'+identity.uid).update({active:true});const fresh=await service.card(identity,request);await service.review(identity,{id:request,proofId:fresh.proofId,status:'rejected',reason:'Imagen ilegible'},auth);
 const retry=await service.upload({uid,kind:'card',requestId:id(102),bytes,emailVerified:true});assert.notEqual(retry.verificationId,request);assert.equal((await db.doc('verificationRequests/'+request).get()).data().status,'rejected');assert.equal((await db.doc('verificationRequests/'+retry.verificationId).get()).data().status,'pending');
});

test('fallo del proveedor libera la reserva y el reintento no duplica fotos ni expone URL',async()=>{
 const uid='media-retry-fixture';await db.doc('profiles/'+uid).set(profile);
 let failed=true,attempts=0;
 const retryService=createMediaService({db,F,provider:{...provider,upload:async(bytes,publicId)=>{
  attempts++;if(failed)throw new Error('Only emulator provider failure');
  return {public_id:publicId,asset_id:'retry-fixture',type:'authenticated',resource_type:'image'};
 }}});
 const bytes=await image(),requestId=id(201),input={uid,kind:'photo',requestId,bytes,emailVerified:true};
 await assert.rejects(retryService.upload(input),/Puedes reintentar/);
 assert.deepEqual((await db.doc('mediaQuota/'+uid).get()).data().photos,[]);
 assert.equal((await db.doc('profiles/'+uid).get()).data().photos.length,0);
 failed=false;await retryService.upload(input);await retryService.upload(input);
 assert.equal(attempts,2);assert.equal((await db.doc('profiles/'+uid).get()).data().photos.length,1);
 const publicMetadata=await retryService.photos(uid);
 assert.deepEqual(Object.keys(publicMetadata.items[0]).sort(),['cover','id','main']);
 const changed=await sharp({create:{width:3,height:3,channels:3,background:'#000000'}}).png().toBuffer();
 await assert.rejects(retryService.upload({...input,bytes:changed}),/intento anterior/);
 assert.equal(attempts,2);
});

test('sustituye con álbum lleno, conserva principal/portada y quitar la última foto despublica',async()=>{
 const uid='media-edit-fixture';await db.doc('profiles/'+uid).set({...profile,career:'Arte',careerId:null});const bytes=await image();
 for(let n=301;n<=304;n++)await service.upload({uid,kind:'photo',requestId:id(n),bytes,emailVerified:true});
 const old=(await db.doc('profiles/'+uid).get()).data().photos[0];
 await service.select(uid,{id:old.id,field:'mainPhotoId'});await service.select(uid,{id:old.id,field:'coverPhotoId'});
 await assert.rejects(service.upload({uid,kind:'photo',requestId:id(305),replaceId:id(999),bytes,emailVerified:true}));
 await service.upload({uid,kind:'photo',requestId:id(306),replaceId:old.id,bytes,emailVerified:true});
 let p=(await db.doc('profiles/'+uid).get()).data();assert.equal(p.photos.length,4);assert.equal(p.mainPhotoId,id(306));assert.equal(p.coverPhotoId,id(306));
 await assert.rejects(service.readPhoto(uid,old.id));await assert.rejects(service.remove('another-owner',id(306)));
 // Separate service instance = fresh server-side read, no album cache.
 const reloaded=createMediaService({db,F,provider});assert.equal((await reloaded.photos(uid)).items.length,4);
 await db.doc('profiles/'+uid).update({eligible:true,visible:true,verificationStatus:'approved'});
 for(const photo of p.photos)await reloaded.remove(uid,photo.id);
 p=(await db.doc('profiles/'+uid).get()).data();assert.equal(p.photos.length,0);assert.equal(p.visible,false);assert.equal(p.eligible,false);assert.equal(p.mainPhotoId,null);assert.equal(p.coverPhotoId,null);
 await assert.rejects(service.readPhoto(uid,id(306)));
});

test('ciclo completo de carnet: sustitución pendiente, rechazo, reenvío, aprobación única por ambos roles',async()=>{
 for(const role of ['administrador','superadministrador']){
  const uid='card-cycle-'+role,reviewer='card-reviewer-'+role;
  await auth.createUser({uid,email:uid+'@example.test',emailVerified:true});await db.doc('profiles/'+uid).set(profile);
  const staff={active:true,role,permissions:role==='administrador'?['verifications']:[],owner:role==='superadministrador'};
  await db.doc('staff/'+reviewer).set(staff);const identity={uid:reviewer,staff,token:{role}},bytes=await image();
  const first=await service.upload({uid,kind:'card',requestId:id(401),bytes,emailVerified:true});const stale=await service.card(identity,first.verificationId);
  const second=await service.upload({uid,kind:'card',requestId:id(402),bytes,emailVerified:true});
  assert.equal((await db.doc('verificationRequests/'+first.verificationId).get()).data().status,'superseded');
  assert.equal((await db.doc('profiles/'+uid).get()).data().latestVerificationId,second.verificationId);
  assert.equal((await service.card(identity,first.verificationId)).proofId,null);
  await assert.rejects(service.review(identity,{id:first.verificationId,proofId:stale.proofId,status:'approved'},auth));
  let evidence=await service.card(identity,second.verificationId);
  await assert.rejects(service.review(identity,{id:second.verificationId,proofId:evidence.proofId,status:'rejected',reason:''},auth));
  await service.review(identity,{id:second.verificationId,proofId:evidence.proofId,status:'rejected',reason:'Prueba aislada de reenvío'},auth);
  const third=await service.upload({uid,kind:'card',requestId:id(403),bytes,emailVerified:true});evidence=await service.card(identity,third.verificationId);
  assert.equal((await service.review(identity,{id:third.verificationId,proofId:evidence.proofId,status:'approved'},auth,{validateOnly:true})).decisionNotApplied,true);
  assert.equal((await db.doc('verificationRequests/'+third.verificationId).get()).data().status,'pending');
  assert.equal((await db.doc('mediaReviewSessions/'+evidence.proofId).get()).data().usedAt,undefined);
  await service.review(identity,{id:third.verificationId,proofId:evidence.proofId,status:'approved'},auth);
  await assert.rejects(service.review(identity,{id:third.verificationId,proofId:evidence.proofId,status:'approved'},auth));
  assert.equal((await db.doc('profiles/'+uid).get()).data().verificationStatus,'approved');
  assert.equal((await db.doc('notifications/'+third.verificationId+'_review').get()).exists,true);
  assert.equal((await db.collection('auditLogs').where('targetId','==',third.verificationId).where('action','==','verification_approved').get()).size,1);
  await assert.rejects(service.upload({uid,kind:'card',requestId:id(404),bytes,emailVerified:true}));
  assert.deepEqual((await db.doc('staff/'+reviewer).get()).data(),staff);
 }
});

