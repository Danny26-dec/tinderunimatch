const envMetadata=require('./env.cjs').loadLocalEnv();
const crypto=require('node:crypto');const sharp=require('sharp');const {check}=require('./policy.cjs');
const MAX_BYTES=5*1024*1024;
function safeProviderMessage(error){
 let message=error?.error?.message??error?.message??'El proveedor no detalló el motivo.';
 if(typeof message!=='string')return 'El proveedor no detalló el motivo.';
 for(const key of ['CLOUDINARY_CLOUD_NAME','CLOUDINARY_API_KEY','CLOUDINARY_API_SECRET']){const value=process.env[key];if(value)message=message.split(value).join('[oculto]');}
 const basic=Buffer.from((process.env.CLOUDINARY_API_KEY??'')+':'+(process.env.CLOUDINARY_API_SECRET??'')).toString('base64');if(basic)message=message.split(basic).join('[credencial oculta]');
 return message.replace(/https?:\/\/\S+/gi,'[URL omitida]').replace(/(?:Basic|Bearer)\s+\S+/gi,'[credencial oculta]').replace(/\b[a-f0-9]{32,}\b/gi,'[firma omitida]').replace(/\b\d{5,}\b/g,'[valor omitido]').slice(0,240);
}
function cloudProvider(){
 const cloud=require('cloudinary').v2;
 const configured=!!(process.env.CLOUDINARY_CLOUD_NAME&&process.env.CLOUDINARY_API_KEY&&process.env.CLOUDINARY_API_SECRET);
 if(configured)cloud.config({cloud_name:process.env.CLOUDINARY_CLOUD_NAME,api_key:process.env.CLOUDINARY_API_KEY,api_secret:process.env.CLOUDINARY_API_SECRET,secure:true});
 let checkedAt=0,healthy=false,httpStatus=null,errorKind=null,providerMessage=null;
 return {
  diagnostics(){const sdk=cloud.config();return {configured,httpStatus,errorKind,providerMessage,environment:envMetadata,sdkMatchesEnvironment:{cloudName:sdk.cloud_name===process.env.CLOUDINARY_CLOUD_NAME,apiKey:sdk.api_key===process.env.CLOUDINARY_API_KEY,apiSecret:sdk.api_secret===process.env.CLOUDINARY_API_SECRET}};},
  async ready(){if(!configured||process.env.MATCHU_ENV==='emulator')return false;if(Date.now()-checkedAt<60000)return healthy;try{const r=await cloud.api.ping({timeout:10000});healthy=r.status==='ok';httpStatus=200;}catch(error){healthy=false;const status=error?.http_code??error?.error?.http_code??error?.response?.status;httpStatus=Number.isInteger(status)?status:null;providerMessage=safeProviderMessage(error);errorKind=['TypeError','TimeoutError','AbortError'].includes(error?.name)?error.name:(/^E[A-Z]+$/.test(error?.code??'')?error.code:'provider-error');}checkedAt=Date.now();return healthy;},
  async upload(buffer,publicId){return new Promise((resolve,reject)=>{cloud.uploader.upload_stream({public_id:publicId,resource_type:'image',type:'authenticated',overwrite:false,unique_filename:false,allowed_formats:['jpg'],timeout:90000},(error,result)=>error?reject(new Error('El proveedor no pudo guardar la imagen.')):resolve(result)).end(buffer);});},
  async purgeAccount(uid,{retainCard=false,retainReports=false}={}){const prefix='matchu/'+crypto.createHash('sha256').update(uid).digest('hex')+'/';for(const kind of ['photo',...(!retainCard?['card']:[]),...(!retainReports?['reports']:[])]){let cursor;do{const r=await cloud.api.delete_resources_by_prefix(prefix+kind+'/',{resource_type:'image',type:'authenticated',invalidate:true,...(cursor?{next_cursor:cursor}:{})});check(r&&r.deleted&&typeof r.deleted==='object','No se pudo confirmar la eliminacion de archivos.',503);check(Object.values(r.deleted).every(v=>v==='deleted'||v==='not_found'),'Hay archivos pendientes de eliminar.',503);cursor=r.next_cursor;check(!r.partial||cursor,'La eliminacion requiere continuar.',503);}while(cursor);const remaining=await cloud.api.resources({resource_type:'image',type:'authenticated',prefix:prefix+kind+'/',max_results:1});check(Array.isArray(remaining.resources)&&remaining.resources.length===0,'Hay archivos pendientes de eliminar.',503);}},
  async uploadResource(buffer,publicId,resourceType){return new Promise((resolve,reject)=>cloud.uploader.upload_stream({public_id:publicId,resource_type:resourceType,type:'authenticated',overwrite:false,timeout:90000},(e,r)=>e?reject(Error('Almacenamiento no disponible')):resolve(r)).end(buffer));},
  async readResource(asset){const url=cloud.utils.private_download_url(asset.publicId,asset.format??undefined,{resource_type:asset.resourceType,type:'authenticated',expires_at:Math.floor(Date.now()/1000)+60,attachment:false});const r=await fetch(url,{signal:AbortSignal.timeout(20000)});check(r.ok,'No se pudo abrir el adjunto privado.',503);const bytes=Buffer.from(await r.arrayBuffer());check(bytes.length<=10*1024*1024,'Adjunto fuera de limite.',503);return bytes;},
  async removeResource(asset){const r=await cloud.uploader.destroy(asset.publicId,{resource_type:asset.resourceType,type:'authenticated',invalidate:true});check(['ok','not found'].includes(r.result),'El archivo requiere reintento de limpieza.',503);},
  async purgeChat(uid){const prefix='matchu/'+crypto.createHash('sha256').update(uid).digest('hex')+'/';for(const [kind,type]of [['chat-image','image'],['chat-file','raw'],['chat-audio','video']]){let cursor;do{const r=await cloud.api.delete_resources_by_prefix(prefix+kind+'/',{resource_type:type,type:'authenticated',invalidate:true,...(cursor?{next_cursor:cursor}:{})});check(r?.deleted&&Object.values(r.deleted).every(v=>v==='deleted'||v==='not_found'),'Limpieza multimedia pendiente.',503);cursor=r.next_cursor;check(!r.partial||cursor,'Limpieza pendiente.',503);}while(cursor);const remaining=await cloud.api.resources({resource_type:type,type:'authenticated',prefix:prefix+kind+'/',max_results:1});check(remaining.resources?.length===0,'Adjuntos pendientes de retirar.',503);}},
  url(asset){return cloud.utils.private_download_url(asset.publicId,'jpg',{resource_type:'image',type:'authenticated',expires_at:Math.floor(Date.now()/1000)+60,attachment:false});},
  async read(asset){const url=this.url(asset);const response=await fetch(url,{signal:AbortSignal.timeout(15000)});check(response.ok&&response.headers.get('content-type')?.startsWith('image/'),'No se pudo abrir la imagen privada.',503);const bytes=Buffer.from(await response.arrayBuffer());check(bytes.length<=MAX_BYTES,'Imagen fuera de límites.',503);return bytes;},
 };
}
async function validateImage(bytes){
 check(Buffer.isBuffer(bytes)&&bytes.length>0,'Selecciona una imagen válida.',400);check(bytes.length<=MAX_BYTES,'La imagen debe pesar como máximo 5 MB.',413);
 const {fileTypeFromBuffer}=await import('file-type');let kind;try{kind=await fileTypeFromBuffer(bytes);}catch{kind=null;}
 check(kind&&['image/jpeg','image/png','image/webp'].includes(kind.mime),'Utiliza una imagen JPG, PNG o WebP válida.',400);
 try{return await sharp(bytes,{limitInputPixels:24000000,failOn:'error'}).rotate().resize({width:2048,height:2048,fit:'inside',withoutEnlargement:true}).flatten({background:'#ffffff'}).jpeg({quality:85}).toBuffer();}
 catch{throw Object.assign(new Error('La imagen está dañada o supera los límites de resolución.'),{status:400});}
}
function complete(p,photos){return ['firstName','lastName','city','bio'].every(k=>typeof p[k]==='string'&&p[k].trim().length>0)&&!!(p.career||p.careerLabel||p.careerId)&&Number.isInteger(p.age)&&p.age>=18&&Number.isInteger(p.semester)&&p.semester>0&&photos.length>=1&&photos.length<=4;}
function createMediaService({db,F,provider=cloudProvider()}){
 const now=()=>F.serverTimestamp();
 async function status(){return {ready:await provider.ready()};}
 async function upload({uid,kind,requestId,replaceId=null,bytes,emailVerified}){
  check(emailVerified===true,'Verifica tu correo antes de subir imagenes.',403);
  check(['photo','card'].includes(kind),'Tipo de imagen inválido',400);check(/^[a-f0-9]{32}$/.test(requestId??''),'Identificador de carga inválido',400);
  check(replaceId===null||(kind==='photo'&&/^[a-f0-9]{32}$/.test(replaceId)),'Fotografía a sustituir inválida',400);
  check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);
  const image=await validateImage(bytes);const hash=crypto.createHash('sha256').update(bytes).digest('hex');
  const uidHash=crypto.createHash('sha256').update(uid).digest('hex');const jobId=uidHash+'_'+kind+'_'+requestId;
  const jobRef=db.doc('mediaJobs/'+jobId),quotaRef=db.doc('mediaQuota/'+uid),profileRef=db.doc('profiles/'+uid);
  const existing=await db.runTransaction(async tx=>{
   const [jobDoc,quotaDoc,profileDoc,accountDoc]=await tx.getAll(jobRef,quotaRef,profileRef,db.doc('users/'+uid));check((accountDoc.data()?.status??'active')==='active','Cuenta restringida.',403);const job=jobDoc.data();const p=profileDoc.data()??{};const q=quotaDoc.data()??{};
   if(kind==='card')check(p&&p.firstName&&(p.career||p.careerLabel||p.careerId),'Guarda los datos academicos de tu perfil antes de enviar el carnet.',400);
   if(job){check(job.hash===hash&&(job.replaceId??null)===replaceId,'La carga no coincide con el intento anterior.',409);if(job.state==='uploaded')return job.asset;check(job.state!=='reserved'||Date.now()-(job.updatedAt?.toMillis()??0)>300000,'Esta imagen se está procesando. Inténtalo de nuevo en unos momentos.',409);}
   const reservedIds=[...new Set([...(q.photos??[]),...(q.card?[q.card]:[])])];
   const reservations=reservedIds.length?await tx.getAll(...reservedIds.map(id=>db.doc('mediaJobs/'+id))):[];
   const live=new Set(reservations.filter(d=>d.data()?.state==='reserved'&&Date.now()-(d.data().updatedAt?.toMillis()??0)<300000).map(d=>d.id));
   let photos=(q.photos??[]).filter(id=>live.has(id));let card=live.has(q.card)?q.card:null;
   if(kind==='photo'){
    if(replaceId){check(p.photos?.some(a=>a.id===replaceId),'La fotografía ya no está disponible.',409);check(!reservations.some(d=>live.has(d.id)&&d.data().replaceId===replaceId),'Esta fotografía ya se está sustituyendo.',409);}
    else{const additions=reservations.filter(d=>live.has(d.id)&&d.data().kind==='photo'&&!d.data().replaceId).length;check((p.photos?.length??0)+additions<4,'Solo puedes tener hasta cuatro fotos personales.',409);}
    photos=[...photos,jobId];
   }
   else{check(p.verificationStatus!=='approved','Tu carnet ya está aprobado.',409);check(!card,'Tu carnet se está procesando.',409);card=jobId;}
   tx.set(quotaRef,{photos,card});tx.set(jobRef,{uid,kind,hash,replaceId,state:'reserved',updatedAt:now()},{merge:true});return null;
  });
  if(existing)return {asset:existing,requestId,existing:true};
  try{
   const publicId='matchu/'+uidHash+'/'+kind+'/'+requestId;const response=await provider.upload(image,publicId);
   check(response?.public_id===publicId&&response.type==='authenticated'&&response.resource_type==='image','La imagen no se guardó con la protección requerida.',503);
   const asset={id:requestId,publicId,format:'jpg',assetId:response.asset_id};
   await db.runTransaction(async tx=>{
    const [pdoc,qdoc,jdoc,udoc]=await tx.getAll(profileRef,quotaRef,jobRef,db.doc('users/'+uid));const p=pdoc.data()??{},q=qdoc.data()??{};
    if(jdoc.data()?.state==='uploaded')return;check(jdoc.data()?.state==='reserved','La carga venció; vuelve a intentarlo.',409);check(udoc.data()?.status===undefined||udoc.data()?.status==='active','Cuenta restringida');
    let previousCardRef=null,previousCard;
    if(kind==='card'&&p.latestVerificationId){previousCardRef=db.doc('verificationRequests/'+p.latestVerificationId);previousCard=(await tx.get(previousCardRef)).data();}
    if(kind==='photo'){
     check(!replaceId||p.photos?.some(a=>a.id===replaceId),'La fotografía a sustituir ya no está disponible.',409);
     const photos=replaceId?p.photos.map(a=>a.id===replaceId?asset:a):[...(p.photos??[]),asset];check(photos.length<=4,'Solo puedes tener hasta cuatro fotos personales.',409);
     const isComplete=complete(p,photos),eligible=isComplete&&emailVerified===true&&p.verificationStatus==='approved'&&p.moderationStatus!=='restricted';
     tx.set(profileRef,{uid,verificationStatus:p.verificationStatus??'not_submitted',photos,mainPhotoId:p.mainPhotoId===replaceId?asset.id:p.mainPhotoId??asset.id,coverPhotoId:p.coverPhotoId===replaceId?asset.id:p.coverPhotoId??asset.id,complete:isComplete,eligible,visible:p.visible===true&&eligible,updatedAt:now()},{merge:true});
    }else{
     check(p.verificationStatus!=='approved','El carnet ya fue aprobado.',409);
     if(previousCard?.status==='pending')tx.update(previousCardRef,{status:'superseded',supersededBy:jobId,updatedAt:now()});
     tx.create(db.doc('verificationRequests/'+jobId),{uid,asset,status:'pending',reason:'',createdAt:now()});
     tx.update(profileRef,{latestVerificationId:jobId,verificationStatus:'pending',eligible:false,visible:false,updatedAt:now()});
    }
    tx.set(quotaRef,{photos:(q.photos??[]).filter(id=>id!==jobId),card:q.card===jobId?null:q.card??null});
    tx.update(jobRef,{state:'uploaded',asset,updatedAt:now()});
    tx.create(db.collection('auditLogs').doc(),{actorUid:uid,action:kind==='photo'?'photo_uploaded':'card_submitted',targetId:kind==='photo'?uid:jobId,outcome:'success',timestamp:now()});
   });return {asset,requestId,verificationId:kind==='card'?jobId:null};
  }catch(error){
   await db.runTransaction(async tx=>{const [job,qdoc]=await tx.getAll(jobRef,quotaRef);const q=qdoc.data()??{};if(job.data()?.state==='reserved'){tx.update(jobRef,{state:'failed',updatedAt:now()});tx.set(quotaRef,{photos:(q.photos??[]).filter(id=>id!==jobId),card:q.card===jobId?null:q.card??null});}});
   if(error.status)throw error;throw Object.assign(new Error('No se pudo guardar la imagen. Puedes reintentar sin duplicar la carga.'),{status:503});
  }
 }
 async function photos(uid){check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);const p=(await db.doc('profiles/'+uid).get()).data()??{};return {items:(p.photos??[]).filter(a=>a.publicId).map(a=>({id:a.id,main:a.id===p.mainPhotoId,cover:a.id===p.coverPhotoId}))};}
 async function select(uid,body){await db.runTransaction(async tx=>{const ref=db.doc('profiles/'+uid);const p=(await tx.get(ref)).data();check(p,'Perfil no disponible',400);check((p.photos??[]).some(a=>a.id===body.id),'Fotografía no disponible',400);check(['mainPhotoId','coverPhotoId'].includes(body.field),'Selección inválida',400);tx.update(ref,{[body.field]:body.id,updatedAt:now()});});return {ok:true};}
 async function remove(uid,id){
  check(/^[a-f0-9]{32}$/.test(id??''),'Fotografía inválida',400);
  await db.runTransaction(async tx=>{const ref=db.doc('profiles/'+uid);const p=(await tx.get(ref)).data();check(p?.photos?.some(a=>a.id===id),'Fotografía no disponible',404);
   const photos=p.photos.filter(a=>a.id!==id),isComplete=complete(p,photos),eligible=p.eligible===true&&isComplete;
   tx.update(ref,{photos,mainPhotoId:p.mainPhotoId===id?(photos[0]?.id??null):p.mainPhotoId??null,coverPhotoId:p.coverPhotoId===id?(photos[0]?.id??null):p.coverPhotoId??null,complete:isComplete,eligible,visible:p.visible===true&&eligible,updatedAt:now()});
   tx.create(db.collection('auditLogs').doc(),{actorUid:uid,action:'photo_removed',targetId:uid,outcome:'success',timestamp:now()});
  });return {ok:true};
 }
 async function card(identity,id){
  check(typeof id==='string'&&/^[a-f0-9]{64}_(photo|card)_[a-f0-9]{32}$/.test(id),'Solicitud inválida',400);check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);
  const request=(await db.doc('verificationRequests/'+id).get()).data();check(request?.asset,'Evidencia no disponible',404);
  const {can}=require('./policy.cjs');const reviewing=can(identity.staff,'verifications');check(request.uid===identity.uid||reviewing);
  let proofId=null;if(reviewing&&request.status==='pending'){proofId=crypto.randomBytes(32).toString('hex');await db.doc('mediaReviewSessions/'+proofId).create({reviewerUid:identity.uid,requestId:id,assetId:request.asset.assetId,expiresAt:new Date(Date.now()+300000)});}
  return {proofId,status:request.status};
 }
 async function readPhoto(uid,id){check(/^[a-f0-9]{32}$/.test(id??''),'Fotografía inválida',400);check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);const p=(await db.doc('profiles/'+uid).get()).data();const asset=p?.photos?.find(a=>a.id===id);check(asset,'Fotografía no disponible',404);return provider.read(asset);}
 async function readCard(identity,id){check(/^[a-f0-9]{64}_card_[a-f0-9]{32}$/.test(id??''),'Solicitud inválida',400);check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);const request=(await db.doc('verificationRequests/'+id).get()).data();const {can}=require('./policy.cjs');check(request?.asset,'Evidencia no disponible',404);check(request.uid===identity.uid||can(identity.staff,'verifications'));const bytes=await provider.read(request.asset);await db.collection('auditLogs').add({actorUid:identity.uid,action:'private_card_access_authorized',targetId:id,outcome:'success',timestamp:now()});return bytes;}
 async function review(identity,body,auth,{validateOnly=false}={}){
  const {can}=require('./policy.cjs');check(can(identity.staff,'verifications'));check(await provider.ready(),'El servicio de imágenes no está disponible temporalmente.',503);
  check(/^[a-f0-9]{64}_card_[a-f0-9]{32}$/.test(body.id??''),'Solicitud inválida',400);
  check(/^[a-f0-9]{64}$/.test(body.proofId??''),'Abre la evidencia antes de revisarla.',400);
  const proof=(await db.doc('mediaReviewSessions/'+body.proofId).get()).data();const request=(await db.doc('verificationRequests/'+body.id).get()).data();
  check(proof?.reviewerUid===identity.uid&&proof.requestId===body.id&&proof.assetId===request?.asset?.assetId&&proof.expiresAt.toMillis()>Date.now(),'La revisión de evidencia venció. Ábrela nuevamente.',403);
  const target=await auth.getUser(request.uid);const {reviewVerification}=require('./verifications.cjs');
  return reviewVerification(db,F,{actorUid:identity.uid,id:body.id,status:body.status,reason:body.reason??'',targetEmailVerified:target.emailVerified&&!target.disabled,proofId:body.proofId,reviewerToken:identity.token,validateOnly});
 }
 return {status,upload,photos,select,remove,card,readPhoto,readCard,review};
}
module.exports={createMediaService,validateImage,MAX_BYTES,complete,cloudProvider};







