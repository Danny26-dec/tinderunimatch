const crypto=require('node:crypto'),{check}=require('./policy.cjs'),{validateImage,cloudProvider}=require('./media.cjs'),{pairId,isBlocked,notificationSettings,chatUnreadRef,recordChatActivity}=require('./social.cjs');
const MAX_ATTACHMENT=10*1024*1024,nonce=v=>typeof v==='string'&&/^[a-f0-9]{32}$/.test(v),mid=v=>typeof v==='string'&&/^[a-f0-9]{64}$/.test(v);
const after=(a,z)=>!a||a.seconds<z.seconds||a.seconds===z.seconds&&a.nanoseconds<z.nanoseconds;
async function validateAttachment(bytes,kind){
 check(Buffer.isBuffer(bytes)&&bytes.length>0&&bytes.length<=MAX_ATTACHMENT,'El archivo debe pesar como máximo 10 MB.',413);
 if(kind==='image')return {bytes:await validateImage(bytes),mime:'image/jpeg',format:'jpg',resourceType:'image'};
 const {fileTypeFromBuffer}=await import('file-type');const type=await fileTypeFromBuffer(bytes).catch(()=>null);
 if(kind==='file'){
  if(type?.mime==='application/pdf'){
   return {bytes:await require('./pdf_validation.cjs').validatePdf(bytes),mime:'application/pdf',format:'pdf',resourceType:'raw'};
  }
  check(!type,'Archivos permitidos: PDF o texto UTF-8 (TXT/CSV).',400);let text;try{text=new TextDecoder('utf-8',{fatal:true}).decode(bytes);}catch{throw Object.assign(new Error('El texto debe usar UTF-8.'),{status:400});}check(!/[\x00-\x08\x0b\x0c\x0e-\x1f]/.test(text)&&!/^(MZ|#!|<!doctype|<html|<script)/i.test(text.trim()),'El archivo no es texto permitido.',400);
  return {bytes,mime:'text/plain; charset=utf-8',format:'txt',resourceType:'raw'};
 }
 check(kind==='audio','Tipo de adjunto inválido.',400);check(type&&['audio/mpeg','audio/mp4','video/mp4','audio/ogg','audio/opus','audio/wav','audio/x-wav','video/webm','audio/webm'].includes(type.mime),'Utiliza audio MP3, M4A, OGG, WAV o WebM.',400);
 const mm=await import('music-metadata');let metadata;try{metadata=await mm.parseBuffer(bytes,{mimeType:type.mime,size:bytes.length},{duration:true,skipCovers:true});}catch{throw Object.assign(new Error('El audio no se pudo validar.'),{status:400});}
 check(Number(metadata.format.numberOfChannels)>0,'El archivo no contiene una pista de audio válida.',400);check(!metadata.format.trackInfo?.some(t=>t.video||t.type===1),'Solo se permite audio, sin vídeo.',400);const duration=metadata.format.duration;check(duration===undefined||Number.isFinite(duration)&&duration>0&&duration<=120,'El audio debe durar como máximo 2 minutos.',400);
 return {bytes,mime:type.mime.replace('video/','audio/'),format:type.ext,resourceType:'video',duration};
}
function createChatMedia({db,F,auth,provider=cloudProvider()}){
 const now=()=>F.serverTimestamp();let activeUploads=0;async function upload(i,bytes,b){check(activeUploads<2,'Hay varias cargas en curso. Reintenta en unos segundos.',429);activeUploads++;try{return await uploadInner(i,bytes,b);}finally{activeUploads--;}}
 async function access(i,id,tx,archive=false){check(mid(id),'Conexión inválida.',400);const get=async refs=>tx?tx.getAll(...refs):db.getAll(...refs);const [m,u]=await get([db.doc('matches/'+id),db.doc('users/'+i.uid)]);const d=m.data();const archived=archive&&d?.deletedParticipant===true;check((d?.active===true||archived)&&d.members?.includes(i.uid)&&(u.data()?.status??'active')==='active','Conversación no disponible.',403);const other=d.members.find(v=>v!==i.uid);const [block,target]=await get([db.doc('socialBlocks/'+id),db.doc('users/'+other)]);check(!isBlocked(block)&&(target.data()?.status??'active')==='active','Conversación restringida.',403);if(auth&&!archived){const users=await auth.getUsers(d.members.map(uid=>({uid})));check(users.users.length===2&&users.users.every(u=>u.emailVerified&&!u.disabled),'Conversación restringida.',403);}return {ref:m.ref,data:d,other};}
 async function uploadInner(i,bytes,b){check(nonce(b.requestId)&&mid(b.matchId),'Adjunto inválido.',400);await access(i,b.matchId);const input=await validateAttachment(bytes,b.kind),hash=crypto.createHash('sha256').update(bytes).digest('hex'),id=crypto.createHash('sha256').update(i.uid+':'+b.requestId).digest('hex'),ref=db.doc('chatMedia/'+id);const originalName=String(b.name??'Adjunto').replace(/[\r\n\x00-\x1f\\/]/g,'_').slice(0,100)||'Adjunto';check(b.kind!=='file'||input.format!=='txt'||/\.(txt|csv)$/i.test(originalName),'Archivos permitidos: PDF, TXT o CSV.',400);const name=originalName.replace(/\.[^.]*$/,'').slice(0,80)+'.'+input.format;
  const existing=await db.runTransaction(async tx=>{await access(i,b.matchId,tx);const d=(await tx.get(ref)).data();if(d){check(d.hash===hash&&d.matchId===b.matchId&&d.kind===b.kind,'El archivo no coincide con este intento.',409);if(d.state==='uploaded')return true;check(d.state!=='reserved'||Date.now()-(d.updatedAt?.toMillis()??0)>300000,'El adjunto se está procesando.',409);}tx.set(ref,{uid:i.uid,matchId:b.matchId,kind:b.kind,hash,name,state:'reserved',updatedAt:now()},{merge:true});return false;});if(existing)return {id,existing:true};
  let asset;try{check(await provider.ready(),'El almacenamiento está temporalmente inactivo.',503);const publicId='matchu/'+crypto.createHash('sha256').update(i.uid).digest('hex')+'/chat-'+b.kind+'/'+b.requestId+(input.resourceType==='raw'?'.'+input.format:'');const result=await provider.uploadResource(input.bytes,publicId,input.resourceType);check(result.public_id===publicId&&result.type==='authenticated'&&result.resource_type===input.resourceType,'El archivo no quedó protegido.',503);asset={publicId,format:input.resourceType==='raw'?null:result.format??input.format,resourceType:input.resourceType};
   if(b.kind==='audio')check(Number.isFinite(result.duration)&&result.duration>0&&result.duration<=120,'El proveedor no confirmó un audio de hasta 2 minutos.',400);
   await db.runTransaction(async tx=>{await access(i,b.matchId,tx);const job=(await tx.get(ref)).data();check(job?.state==='reserved'&&job.hash===hash,'La reserva cambió.',409);tx.update(ref,{asset,mime:input.mime,size:input.bytes.length,...(b.kind==='audio'?{duration:result.duration}:{}),state:'uploaded',updatedAt:now()});});return {id};
  }catch(e){if(asset)await provider.removeResource(asset).catch(()=>{});await ref.set({state:'failed',updatedAt:now()},{merge:true});if(e.status)throw e;throw Object.assign(new Error('No se pudo guardar el adjunto. Reintenta el mismo archivo.'),{status:503});}
 }
 async function send(i,b){check(mid(b.matchId)&&nonce(b.requestId)&&/^[a-f0-9]{64}$/.test(b.attachmentId??''),'Mensaje inválido.',400);return db.runTransaction(async tx=>{const c=await access(i,b.matchId,tx),message=db.doc('matches/'+b.matchId+'/messages/'+b.requestId),[old,file,pref]=await tx.getAll(message,db.doc('chatMedia/'+b.attachmentId),db.doc('notificationPreferences/'+c.other));const a=file.data();check(a?.uid===i.uid&&a.matchId===b.matchId&&a.state==='uploaded','El adjunto no está disponible.',403);if(old.exists){check(old.data().attachmentId===b.attachmentId&&old.data().senderUid===i.uid,'Este intento ya se usó.',409);return {ok:true,existing:true};}check(!a.messageId||a.messageId===b.requestId,'El adjunto ya se envió.',409);tx.create(message,{senderUid:i.uid,type:a.kind,attachmentId:b.attachmentId,name:a.name,mime:a.mime,size:a.size,duration:a.duration??null,createdAt:now()});tx.update(file.ref,{messageId:b.requestId});recordChatActivity(db,tx,c.ref,c.other,{image:'Fotografía',audio:'Audio',file:'Archivo'}[a.kind],now());tx.create(db.doc('messageEvents/'+b.matchId+'_'+b.requestId),{uid:i.uid,matchId:b.matchId,type:a.kind,createdAt:now()});if(notificationSettings(pref.data()).message)tx.create(db.doc('notifications/message_'+b.matchId+'_'+b.requestId),{recipientUid:c.other,type:'message',title:'Nuevo mensaje',body:'Tienes un nuevo mensaje.',entityId:b.matchId,createdAt:now(),readAt:null});return {ok:true};});}
 async function read(i,b){check(/^[a-f0-9]{64}$/.test(b.id??''),'Adjunto inválido.',400);const a=(await db.doc('chatMedia/'+b.id).get()).data();check(a?.state==='uploaded'&&a.messageId,'Adjunto no disponible.',404);await access(i,a.matchId,null,true);const m=await db.doc('matches/'+a.matchId+'/messages/'+a.messageId).get();check(m.data()?.attachmentId===b.id&&!m.get('deletedForEveryoneAt')&&!m.get('hiddenBy')?.includes(i.uid),'Adjunto no disponible.',404);return {bytes:await provider.readResource(a.asset),contentType:a.mime,filename:a.name};}
 async function acknowledge(i,b){check(typeof b.messageId==='string'&&/^[A-Za-z0-9_-]{16,80}$/.test(b.messageId)&&typeof b.read==='boolean','Estado de lectura inválido.',400);return db.runTransaction(async tx=>{const c=await access(i,b.matchId,tx),m=(await tx.get(db.doc('matches/'+b.matchId+'/messages/'+b.messageId))).data();check(m?.createdAt,'Mensaje no disponible.',404);const unread=b.read?await tx.get(chatUnreadRef(db,i.uid,b.matchId)):null;const old=c.data.receipts?.[i.uid]??{};const next={...old};if(after(old.deliveredThrough,m.createdAt))next.deliveredThrough=m.createdAt;if(b.read&&after(old.readThrough,m.createdAt))next.readThrough=m.createdAt;tx.set(c.ref,{receipts:{[i.uid]:next}},{merge:true});if(unread?.exists&&!after(m.createdAt,unread.get('latestAt')))tx.delete(unread.ref);return {ok:true};});}
 async function removeMessage(i,b){
  check(typeof b.messageId==='string'&&/^[A-Za-z0-9_-]{16,80}$/.test(b.messageId)&&['me','everyone'].includes(b.scope),'Acción inválida.',400);
  return db.runTransaction(async tx=>{
   const conversation=await access(i,b.matchId,tx,b.scope==='me');
   const ref=conversation.ref.collection('messages').doc(b.messageId);
   const message=(await tx.get(ref)).data();
   check(message,'Mensaje no disponible.',404);
   if(b.scope==='me'){
    if(!message.hiddenBy?.includes(i.uid))tx.update(ref,{hiddenBy:F.arrayUnion(i.uid)});
    return {ok:true};
   }
   check(message.senderUid===i.uid,'Solo puedes eliminar tus propios mensajes para todos.',403);
   if(message.deletedForEveryoneAt)return {ok:true};
   tx.update(ref,{deletedForEveryoneAt:now(),text:F.delete(),attachmentId:F.delete(),name:F.delete(),mime:F.delete(),size:F.delete(),duration:F.delete(),attachmentRemoved:F.delete()});
   if(conversation.data.lastMessageAt&&message.createdAt?.isEqual(conversation.data.lastMessageAt)){
    tx.update(conversation.ref,{lastMessagePreview:'Mensaje eliminado'});
   }
   return {ok:true};
  });
 }
 async function bootstrapUnread(i){
  const progress=db.doc('chatUnread/'+i.uid),checkpoint=await progress.get();
  if(checkpoint.get('complete')===true)return {done:true};
  const cursor=checkpoint.get('cursor');
  let query=db.collection('matches').where('members','array-contains',i.uid).orderBy('__name__').limit(10);
  if(cursor)query=query.startAfter(cursor);
  const page=await query.get();
  for(const match of page.docs){
   const value=match.data();
   if(!mid(match.id)||value.active!==true||value.lastReceivedAt?.[i.uid]||!value.lastMessageAt)continue;
   const reader=value.receipts?.[i.uid]?.readThrough;
   const other=value.members.find(uid=>uid!==i.uid);
   let messages=match.ref.collection('messages').orderBy('createdAt','desc').limit(100);
   if(reader)messages=messages.where('createdAt','>',reader);
   let last,received;
   do{
    const batch=await (last?messages.startAfter(last):messages).get();
    received=batch.docs.find(message=>message.get('senderUid')===other&&
     !message.get('hiddenBy')?.includes(i.uid));
    last=batch.size===100?batch.docs.at(-1):null;
   }while(last&&!received);
   if(!received)continue;
   const stamp=received.get('createdAt');
   await db.runTransaction(async tx=>{
    const [fresh,block,account,message]=await tx.getAll(match.ref,db.doc('socialBlocks/'+match.id),db.doc('users/'+other),received.ref);
    const data=fresh.data();
    if(data?.active!==true||!data.members?.includes(i.uid)||data.lastReceivedAt?.[i.uid]||
      isBlocked(block)||(account.get('status')??'active')!=='active'||!message.exists||
      message.get('hiddenBy')?.includes(i.uid)||!after(data.receipts?.[i.uid]?.readThrough,stamp))return;
    tx.set(match.ref,{lastReceivedAt:{[i.uid]:stamp}},{merge:true});
    tx.set(chatUnreadRef(db,i.uid,match.id),{latestAt:stamp});
   });
  }
  const done=page.size<10;
  await db.runTransaction(async tx=>{
   const state=await tx.get(progress);
   if(state.get('complete')===true||state.get('cursor')!==cursor)return;
   tx.set(progress,{complete:done,cursor:page.docs.at(-1)?.id??null});
  });
  return {done};
 }
 return {upload,send,read,acknowledge,removeMessage,bootstrapUnread};
}
module.exports={createChatMedia,validateAttachment,MAX_ATTACHMENT};
