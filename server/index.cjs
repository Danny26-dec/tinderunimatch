const http=require('node:http');
const crypto=require('node:crypto');
const {classifyError}=require('./errors.cjs');
const {services}=require('./firebase.cjs');
const {check,can,fullAdministration,staffInput,categoryId,profileInput,careers,permissions}=require('./policy.cjs');
const {academicSelection}=require('./academic.cjs');
const {runtime,allowedOrigin}=require('./runtime.cjs');
const runtimeConfig=runtime();
const {auth,db,FieldValue:F,Timestamp}=services();
const time=()=>F.serverTimestamp();
const {createMediaService,MAX_BYTES}=require('./media.cjs');
const media=createMediaService({db,F});
const social=require('./social.cjs').createSocial({db,F,media,auth});
const chatMedia=require('./chat_media.cjs').createChatMedia({db,F,auth});
const reports=require('./reports.cjs').createReports({db,F});
const administration=require('./administration.cjs').createAdministration({db,F,auth,media});
const insights=require('./insights.cjs').createInsights({db,F,administration});
const stage2=require('./admin_stage2.cjs').createAdminStage2({db,F,media});
const stage2Changes=new Set(['/profile/save','/profile/visibility','/social/vote','/social/message','/social/preferences/save','/social/unmatch','/social/block','/social/unblock','/chat/send',
 '/reports/submit','/reports/review','/reports/moderate','/verifications/review','/admin/users/action','/media/card','/media/card-bytes',
 '/media/card-upload','/logout','/session','/account/delete']);
const {normalize,searchPrefixes}=require('./administration.cjs');
const deletions=require('./account_deletion.cjs').createAccountDeletion({db,auth,F,provider:require('./media.cjs').cloudProvider()});
const audit=(actorUid,action,targetId)=>({actorUid,action,targetId,timestamp:time(),outcome:'success'});
async function identity(req){
 const match=/^Bearer (.+)$/.exec(req.headers.authorization||'');check(match,'Inicia sesión',401);
 const token=await auth.verifyIdToken(match[1],true);
 const user=await auth.getUser(token.uid);check(user.emailVerified&&!user.disabled,'Verifica tu correo',403);
 const userDoc=await db.doc('users/'+user.uid).get();
 const account=userDoc.data();
 if(account?.status==='suspended'&&account.sanction?.until?.toMillis()<=Date.now()){
  await db.runTransaction(async tx=>{
   const [current,profile]=await tx.getAll(userDoc.ref,db.doc('profiles/'+user.uid));
   const u=current.data(),p=profile.data();
   if(u?.status!=='suspended'||!(u.sanction?.until?.toMillis()<=Date.now())){
    check(!u?.status||u.status==='active','Cuenta restringida');return;
   }
   tx.update(current.ref,{status:'active',updatedAt:time()});
   if(p)tx.update(profile.ref,{visible:false,eligible:p.complete===true&&p.verificationStatus==='approved'&&
    p.moderationStatus!=='restricted'&&p.photos?.length>=1&&p.photos.length<=4,updatedAt:time()});
  });
  stage2.invalidate();
 }else check(!account?.status||account.status==='active','Cuenta restringida');
 let staff=(await db.doc('staff/'+user.uid).get()).data();
 if(staff && (token.role!=='administrador' || staff.role!=='administrador' ||
  (token.accessVersion??'initial')!==(staff.accessVersion??'initial')))staff=null;
 return {uid:user.uid,user,token,staff,account};
}
async function page(collection,body){let q=db.collection(collection).orderBy('timestamp','desc').limit(25);if(body.cursor){check(typeof body.cursor==='string'&&!body.cursor.includes('/'),'Cursor inválido',400);const cursor=await db.doc(collection+'/'+body.cursor).get();check(cursor.exists,'Cursor inválido',400);q=q.startAfter(cursor);}const rows=await q.get();return {items:rows.docs.map(d=>({id:d.id,...d.data()})),cursor:rows.size===25?rows.docs.at(-1).id:null};}
async function route(path,b,i){
 const {uid,user,staff,token}=i;
 if(path==='/account/delete')return deletions.begin(i,b);
 if(path.startsWith('/insights/'))return insights.route(path,b,i);
 if(path.startsWith('/admin/stage2/'))return stage2.route(path,b,i);
 if(path==='/chat/send')return chatMedia.send(i,b);
 if(path==='/chat/ack')return chatMedia.acknowledge(i,b);
 if(path==='/chat/unread/bootstrap')return chatMedia.bootstrapUnread(i);
 if(path==='/chat/delete')return chatMedia.removeMessage(i,b);
 if(path==='/chat/read')return chatMedia.read(i,b);
 if(path.startsWith('/admin/'))return administration.route(path,b,i);
 if(path.startsWith('/social/'))return social.route(path,b,i);
 if(path.startsWith('/reports/'))return reports.route(path,b,i);
 if(path==='/media/status')return media.status();
 if(path==='/media/photos')return media.photos(uid);
 if(path==='/media/select')return media.select(uid,b);
 if(path==='/media/remove')return media.remove(uid,b.id);
 if(path==='/media/card')return media.card(i,b.id);
 const need=p=>check(can(staff,p));
 if(path==='/session'){
  await db.runTransaction(async tx=>{const ref=db.doc('users/'+uid);const account=await tx.get(ref);if(!account.exists){tx.create(ref,{uid,email:user.email,emailLower:(user.email??'').trim().toLowerCase(),searchName:normalize(user.displayName),searchReady:true,searchPrefixes:searchPrefixes(user.displayName),displayName:user.displayName?.trim().slice(0,80)||'Estudiante',role:'estudiante',status:'active',createdAt:time(),updatedAt:time()});}else if(account.data().status===undefined||!account.data().searchName||!account.data().emailLower||!Array.isArray(account.data().searchPrefixes)){tx.update(ref,{status:account.data().status??'active',searchName:normalize([account.data().firstName,account.data().lastName].filter(Boolean).join(' ')||account.data().displayName||user.displayName),searchReady:true,searchPrefixes:searchPrefixes([account.data().firstName,account.data().lastName].filter(Boolean).join(' ')||account.data().displayName||user.displayName),emailLower:(user.email??'').trim().toLowerCase(),updatedAt:time()});}});
  const session=crypto.createHash('sha256').update(uid+':'+token.auth_time).digest('hex');
  const ref=db.doc('securityEvents/login_'+session);
  await db.runTransaction(async tx=>{const old=await tx.get(ref);if(!old.exists)tx.create(ref,audit(uid,'login_verified',uid));});
  const isAdministrator=staff?.active===true&&staff.role==='administrador';
  return {adminName:isAdministrator?i.account?.displayName??user.displayName??staff.displayName??null:null,role:isAdministrator?'administrador':'estudiante',owner:isAdministrator&&staff.owner===true,fullAdministration:isAdministrator&&fullAdministration(staff),permissions:isAdministrator?(fullAdministration(staff)?permissions:staff.permissions??[]):[]};
 }
 if(path==='/logout'){await db.collection('securityEvents').add(audit(uid,'logout_requested',uid));return {ok:true};}
 if(path==='/profile/save'){
  const p=profileInput(b);
  await db.runTransaction(async tx=>{const privateRef=db.doc('users/'+uid),publicRef=db.doc('profiles/'+uid);const [account,current,pref]=await tx.getAll(privateRef,publicRef,db.doc('preferences/'+uid));check((account.data()?.status??'active')==='active','Cuenta restringida');const old=current.data()??{};
   const academic=await academicSelection(tx,db,b,old);
   tx.set(privateRef,{dob:p.dob,firstName:p.firstName,lastName:p.lastName,searchName:normalize(p.firstName+' '+p.lastName),searchReady:true,searchPrefixes:searchPrefixes(p.firstName+' '+p.lastName),emailLower:(user.email??'').trim().toLowerCase(),displayName:p.firstName+' '+p.lastName,updatedAt:time()},{merge:true});
   const {dob,...publicFields}=p;
   const complete=Array.isArray(old.photos)&&old.photos.length>=1&&old.photos.length<=4;
   const eligible=complete&&old.verificationStatus==='approved'&&user.emailVerified&&old.moderationStatus!=='restricted';
   tx.set(publicRef,{...publicFields,...academic,hobbies:pref.data()?.hobbies??old.hobbies??[],uid,displayName:p.firstName+' '+p.lastName,photos:old.photos??[],verificationStatus:old.verificationStatus??'not_submitted',complete,eligible,visible:old.visible===true&&eligible,updatedAt:time()},{merge:true});
   tx.create(db.collection('auditLogs').doc(),audit(uid,'profile_saved',uid));
  });return {ok:true};
 }
 if(path==='/profile/visibility'){
  check(typeof b.visible==='boolean','Estado inválido',400);
  await db.runTransaction(async tx=>{const ref=db.doc('profiles/'+uid);const p=(await tx.get(ref)).data();check(p,'Completa tu perfil',400);
   const eligible=user.emailVerified&&p.verificationStatus==='approved'&&p.moderationStatus!=='restricted'&&p.complete===true&&p.photos?.length>=1&&p.photos?.length<=4;
   check(!b.visible||eligible,'Necesitas perfil completo, fotos y carnet aprobado',400);tx.update(ref,{visible:b.visible,eligible,updatedAt:time()});
  });return {ok:true};
 }
 if(path==='/staff/list'){
  need('team');let q=db.collection('staff').orderBy('email').limit(25);if(b.cursor){check(typeof b.cursor==='string'&&!b.cursor.includes('/'),'Cursor inválido',400);const c=await db.doc('staff/'+b.cursor).get();check(c.exists,'Página inválida',400);q=q.startAfter(c);}const rows=await q.get();const ownerQuery=await db.collection('staff').where('owner','==',true).limit(1).get();const ownerDoc=ownerQuery.docs.find(d=>d.data().role==='administrador'&&d.data().active===true);const candidates=[...(ownerDoc?[ownerDoc]:[]),...rows.docs.filter(d=>d.id!==ownerDoc?.id&&d.data().role==='administrador'&&d.data().active===true)];let valid=new Set(),authByUid=new Map();if(candidates.length){const accounts=await db.getAll(...candidates.map(d=>db.doc('users/'+d.id))),authRows=await auth.getUsers(candidates.map(d=>({uid:d.id})));authByUid=new Map(authRows.users.map(user=>[user.uid,user]));candidates.forEach((d,index)=>{const staff=d.data(),user=authByUid.get(d.id),account=accounts[index].data();if(user?.emailVerified===true&&!user.disabled&&user.customClaims?.role==='administrador'&&(user.customClaims?.accessVersion??'initial')===(staff.accessVersion??'initial')&&(account?.status??'active')==='active')valid.add(d.id);});}return {items:candidates.filter(d=>valid.has(d.id)).map(d=>{const value=d.data(),user=authByUid.get(d.id);return {id:d.id,email:typeof value.email==='string'?value.email:user?.email??null,displayName:typeof value.displayName==='string'?value.displayName:user?.displayName??null,role:'administrador',active:true,owner:value.owner===true};}),cursor:rows.size===25?rows.docs.at(-1).id:null};
 }
 if(path==='/staff/lookup'){
  check(fullAdministration(staff),'Operación no autorizada',403);check(typeof b.email==='string'&&b.email.trim().length>=3&&b.email.trim().length<=254&&/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(b.email.trim()),'Escribe un correo válido.',400);
  let account;try{account=await auth.getUserByEmail(b.email.trim());}catch(error){if(error.code==='auth/user-not-found'||error.code==='auth/invalid-email')throw Object.assign(new Error('No encontramos una cuenta con ese correo.'),{status:404});throw error;}
  const [currentDoc,userDoc]=await db.getAll(db.doc('staff/'+account.uid),db.doc('users/'+account.uid));const current=currentDoc.data()??{},status=userDoc.data()?.status??'active';return {account:{email:account.email,displayName:account.displayName??'',emailVerified:account.emailVerified,disabled:account.disabled,active:status==='active',administrator:current.role==='administrador'&&current.active===true,owner:current.owner===true||account.customClaims?.owner===true}};
 }
 if(path==='/staff/grant'||path==='/staff/revoke'){
  check(fullAdministration(staff),'Operación no autorizada',403);check(typeof b.email==='string'&&b.email.trim().length>=3&&b.email.trim().length<=254,'Correo inválido',400);
  let target;try{target=await auth.getUserByEmail(b.email.trim());}catch(error){if(error.code==='auth/user-not-found'||error.code==='auth/invalid-email')throw Object.assign(new Error('La cuenta debe registrarse con un correo válido antes de autorizarla.'),{status:400});throw error;}
  check(target.emailVerified&&!target.disabled,'El correo debe estar verificado y la cuenta activa.',400);check(target.uid!==i.uid,'No puedes quitarte el acceso desde esta pantalla.',403);check(target.customClaims?.owner!==true,'No se puede modificar el acceso de la cuenta propietaria.',403);
  if(path==='/staff/revoke')check(typeof b.reason==='string'&&b.reason.trim().length>=1&&b.reason.trim().length<=1000,'Indica el motivo de la revocación.',400);
  const granting=path.endsWith('grant'),input=granting?staffInput({role:'administrador',permissions:['team']}):{role:'estudiante',permissions:[]};
  const targetRef=db.doc('staff/'+target.uid),actorRef=db.doc('staff/'+i.uid),actorAccountRef=db.doc('users/'+i.uid),targetAccountRef=db.doc('users/'+target.uid),guardRef=db.doc('adminControlLocks/administratorRoster'),accessVersion=crypto.randomUUID(),requestId=crypto.randomUUID();
  async function assertOperator(tx){const [operator,operatorAccount]=await tx.getAll(actorRef,actorAccountRef);const data=operator.data();check(fullAdministration(data)&&i.token?.role==='administrador'&&(i.token.accessVersion??'initial')===(data.accessVersion??'initial')&&(operatorAccount.data()?.status??'active')==='active','Permiso revocado.',403);}
  async function effectiveAdmins(tx){
   const snapshot=await tx.get(db.collection('staff').where('active','==',true));const rows=snapshot.docs.filter(doc=>doc.data().role==='administrador');check(rows.length<=100,'No se pudo confirmar el equipo administrativo.',503);if(!rows.length)return [];
   const accounts=await tx.getAll(...rows.map(doc=>db.doc('users/'+doc.id)));const authRows=await auth.getUsers(rows.map(doc=>({uid:doc.id}))),authByUid=new Map(authRows.users.map(user=>[user.uid,user]));
   return rows.filter((doc,index)=>{const data=doc.data(),account=accounts[index].data(),user=authByUid.get(doc.id);return user?.emailVerified===true&&!user.disabled&&user.customClaims?.role==='administrador'&&(user.customClaims?.accessVersion??'initial')===(data.accessVersion??'initial')&&(account?.status??'active')==='active';}).map(doc=>doc.id);
  }
  const staged=await db.runTransaction(async tx=>{
   const [guard,operator,operatorAccount,current,targetAccount]=await tx.getAll(guardRef,actorRef,actorAccountRef,targetRef,targetAccountRef);const staffData=operator.data(),old=current.data()??{};
   check(fullAdministration(staffData)&&i.token?.role==='administrador'&&(i.token.accessVersion??'initial')===(staffData.accessVersion??'initial')&&(operatorAccount.data()?.status??'active')==='active','Permiso revocado.',403);
   check(old.owner!==true,'No se puede modificar el acceso de la cuenta propietaria.',403);
   check(old.fullAdministration!==true||staffData.owner===true,'Solo la cuenta propietaria puede modificar un administrador con acceso completo.',403);
   if(granting)check((targetAccount.data()?.status??'active')==='active','La cuenta no está activa.',400);
   const active=await effectiveAdmins(tx);
   if(granting&&old.role==='administrador'&&old.active===true&&active.includes(target.uid))return {existing:true};
   if(!granting&&old.role!=='administrador')return {existing:true};
   if(!granting&&old.active===true&&active.includes(target.uid))check(active.length>1,'Debe quedar al menos un administrador activo.',409);
   tx.set(guardRef,{actorUid:i.uid,action:granting?'grant':'revoke',requestId,updatedAt:time()},{merge:true});
   if(granting)tx.set(targetRef,{uid:target.uid,email:target.email,role:'administrador',permissions:input.permissions,accessVersion,owner:false,fullAdministration:false,active:false,updatedAt:time()},{merge:true});
   else{tx.set(targetRef,{uid:target.uid,email:target.email,role:'estudiante',permissions:[],accessVersion,owner:false,fullAdministration:false,active:false,updatedAt:time()},{merge:true});tx.create(db.collection('auditLogs').doc(),{...audit(i.uid,'staff_revoked',target.uid),reason:b.reason.trim(),requestId});}
   return {existing:false};
  });
  if(staged.existing)return {ok:true,existing:true};
  if(!granting){let claimsUpdated=true;try{await auth.setCustomUserClaims(target.uid,{...target.customClaims,role:'estudiante',owner:false,accessVersion});await auth.revokeRefreshTokens(target.uid);}catch(_){claimsUpdated=false;}return {ok:true,claimsRefreshPending:!claimsUpdated};}
  try{
   await auth.setCustomUserClaims(target.uid,{...target.customClaims,role:'administrador',owner:false,accessVersion});await auth.revokeRefreshTokens(target.uid);
   await db.runTransaction(async tx=>{const [guard,operator,operatorAccount,current]=await tx.getAll(guardRef,actorRef,actorAccountRef,targetRef);const data=current.data();check(fullAdministration(operator.data())&&i.token?.role==='administrador'&&(i.token.accessVersion??'initial')===(operator.data()?.accessVersion??'initial')&&(operatorAccount.data()?.status??'active')==='active','Permiso revocado.',403);check(data?.role==='administrador'&&data.active===false&&data.accessVersion===accessVersion,'La autorización cambió. Vuelve a intentarlo.',409);tx.set(targetRef,{active:true,updatedAt:time()},{merge:true});tx.set(guardRef,{actorUid:i.uid,action:'grant',requestId,updatedAt:time()},{merge:true});tx.create(db.collection('auditLogs').doc(),{...audit(i.uid,'staff_granted',target.uid),requestId});});
  }catch(error){await db.collection('auditLogs').add({...audit(i.uid,'staff_grant_failed',target.uid),requestId,outcome:'failed'}).catch(()=>{});throw error;}
  return {ok:true};
 } if(path==='/categories/seed'){
  need('categories');const entries=[...careers.map(label=>['career',label]),...['interests','hobbies','reportReason'].map(t=>[t,'Otros']),...['Amistad','Relación','Estudio'].map(l=>['intention',l])];
  await db.runTransaction(async tx=>{const refs=entries.map(([type,label])=>db.doc('categories/'+categoryId(type,label)));const docs=await tx.getAll(...refs);entries.forEach(([type,label],idx)=>{if(!docs[idx].exists)tx.create(refs[idx],{type,label,normalized:label.toLocaleLowerCase('es'),enabled:true,order:label==='Otros'?99999:idx,protected:label==='Otros',updatedAt:time()});});tx.create(db.collection('auditLogs').doc(),audit(uid,'categories_seeded','categories'));});return {ok:true};
 }
 if(path==='/categories/save'){
  need('categories');check(['career','interests','hobbies','reportReason','intention'].includes(b.type),'Tipo inválido',400);check(typeof b.label==='string'&&b.label.trim().length>=2&&b.label.length<=80,'Nombre inválido',400);
  const label=b.label.trim();check(label.toLocaleLowerCase('es')!=='otros','Otros está protegido',400);const id=b.id??categoryId(b.type,label);check(/^[a-zA-Z0-9_]+$/.test(id),'ID inválido',400);
  const key=categoryId(b.type,label);await db.runTransaction(async tx=>{const ref=db.doc('categories/'+id),unique=db.doc('categoryKeys/'+key);const [old,collision]=await tx.getAll(ref,unique);const duplicates=await tx.get(db.collection('categories').where('type','==',b.type).where('normalized','==',label.toLocaleLowerCase('es')).limit(2));check(!duplicates.docs.some(d=>d.id!==id),'Categoría duplicada',400);check(b.id||!old.exists,'Categoría duplicada',400);check(!old.data()?.protected,'Otros está protegido');check(!collision.exists||collision.data().id===id,'Categoría duplicada',400);check(!old.exists||old.data().type===b.type,'No se puede cambiar el tipo',400);tx.set(unique,{id});tx.set(ref,{type:b.type,label,normalized:label.toLocaleLowerCase('es'),enabled:b.enabled!==false,order:old.data()?.order??100,protected:false,updatedAt:time()},{merge:true});tx.create(db.collection('auditLogs').doc(),audit(uid,'category_saved',id));});return {ok:true};
 }
 if(path==='/verifications/list'){
  return require('./verifications.cjs').listVerifications(db,b,staff);
 }
 if(path==='/verifications/review'){return media.review(i,b,auth);}
 if(path==='/audit/list'){need('audit');return page('auditLogs',b);}
 if(path==='/security/list'){need('security');return {...await page('securityEvents',b),coverage:'Sesiones verificadas, solicitudes de salida y denegaciones con identidad verificada de este backend. No cubre exhaustivamente los intentos fallidos directos de Firebase.'};}
 throw Object.assign(new Error('Ruta no disponible'),{status:404});
}
const server=http.createServer(async(req,res)=>{
 const requestId=crypto.randomBytes(8).toString('hex');
 const origin=req.headers.origin;
 const allowed=origin&&allowedOrigin(origin,runtimeConfig.mode);
 if(allowed){res.setHeader('Access-Control-Allow-Origin',origin);res.setHeader('Vary','Origin');}
 res.setHeader('Cache-Control','no-store');res.setHeader('Content-Type','application/json; charset=utf-8');
 res.setHeader('X-Content-Type-Options','nosniff');
 if(req.method==='GET'&&req.url==='/healthz'){if(origin&&!allowed){res.writeHead(403);return res.end('{}');}res.writeHead(200);return res.end(JSON.stringify({service:'MatchU',project:runtimeConfig.project,status:'ok',revision:process.env.RENDER_GIT_COMMIT?.slice(0,12)??null,features:['birth-matches-v1','reports-v1','sprint2-social-admin-v1','sprint2-complete-v1','account-deletion-v1','sprint2-academic-v2','sprint2-user-search-v3','sprint3-media-insights-v1','social-persistence-match-v4','admin-user-filters-v5','stage1-academic-hobbies-v1','stage2-admin-v1','match-durable-celebration-v1']}));}
 if(req.method==='OPTIONS'){if(!allowed){res.writeHead(403);return res.end('{}');}res.setHeader('Access-Control-Allow-Headers','Authorization, Content-Type, X-Request-Id, X-Replace-Id, X-Match-Id, X-Media-Kind, X-File-Name');res.setHeader('Access-Control-Allow-Methods','POST, OPTIONS');res.setHeader('Access-Control-Allow-Private-Network','true');res.writeHead(204);return res.end();}
 let trustedIdentity;
 try {check(!origin||allowed,'Origen no permitido');check(req.method==='POST','Método no permitido',405);
  if(['/media/photo','/media/card-upload','/reports/evidence','/chat/upload'].includes(req.url)){
   const i=await identity(req);trustedIdentity=i;const maxBytes=req.url==='/chat/upload'?10*1024*1024:MAX_BYTES;check(Number(req.headers['content-length']??0)<=maxBytes,req.url==='/chat/upload'?'El archivo debe pesar como máximo 10 MB.':'La imagen debe pesar como máximo 5 MB.',413);let size=0;const chunks=[];for await(const chunk of req){size+=chunk.length;check(size<=maxBytes,req.url==='/chat/upload'?'El archivo debe pesar como máximo 10 MB.':'La imagen debe pesar como máximo 5 MB.',413);chunks.push(chunk);}
   const result=req.url==='/chat/upload'?await chatMedia.upload(i,Buffer.concat(chunks),{requestId:req.headers['x-request-id'],matchId:req.headers['x-match-id'],kind:req.headers['x-media-kind'],name:decodeURIComponent(req.headers['x-file-name']??'Adjunto')}):req.url==='/reports/evidence'?await reports.upload(i,Buffer.concat(chunks),req.headers['x-request-id']):await media.upload({uid:i.uid,kind:req.url==='/media/photo'?'photo':'card',requestId:req.headers['x-request-id'],replaceId:req.headers['x-replace-id']??null,bytes:Buffer.concat(chunks),emailVerified:i.user.emailVerified});res.writeHead(200);res.end(JSON.stringify(result));if(stage2Changes.has(req.url))stage2.invalidate();return;
  }
  let raw='';for await(const chunk of req){raw+=chunk;check(Buffer.byteLength(raw)<16384,'Solicitud demasiado grande',413);}let b;try{b=JSON.parse(raw||'{}');}catch{throw Object.assign(new Error('JSON inválido'),{status:400});}check(b!==null&&typeof b==='object'&&!Array.isArray(b),'Solicitud inválida',400);
  if(req.url==='/account/deletion-status'){const result=await deletions.status(b);res.writeHead(200);res.end(JSON.stringify(result));if(stage2Changes.has(req.url))stage2.invalidate();return;}
  const i=await identity(req);trustedIdentity=i;if(['/media/photo-bytes','/media/card-bytes'].includes(req.url)){const bytes=req.url==='/media/photo-bytes'?await media.readPhoto(i.uid,b.id):await media.readCard(i,b.id);res.writeHead(200,{'Content-Type':'image/jpeg','Cache-Control':'private, no-store'});res.end(bytes);if(stage2Changes.has(req.url))stage2.invalidate();return;}const result=await route(req.url,b,i);if(stage2Changes.has(req.url))stage2.invalidate();if(!req.url.startsWith('/insights/')&&/save|message|vote|block|review|grant|revoke|delete|send|select|remove/.test(req.url))insights.invalidate();if(result?.bytes&&Buffer.isBuffer(result.bytes)){res.writeHead(200,{'Content-Type':result.contentType,'Cache-Control':'private, no-store','Content-Disposition':'attachment; filename*=UTF-8\'\''+encodeURIComponent(result.filename??'Adjunto')});res.end(result.bytes);}else if(Buffer.isBuffer(result)){res.writeHead(200,{'Content-Type':'image/jpeg','Cache-Control':'private, no-store'});res.end(result);}else{res.writeHead(200);res.end(JSON.stringify(result));}
 }catch(e){if(e.status===403&&trustedIdentity){try{await db.collection('securityEvents').add({...audit(trustedIdentity.uid,'access_denied','protected_operation'),outcome:'denied',source:'backend_authorization'});}catch{/* Do not expose logging failures. */}}const error=classifyError(e);const operation=['/media/card','/media/card-bytes','/media/card-upload','/verifications/review','/verifications/list'].includes(req.url)?req.url:'other';console.warn(JSON.stringify({event:'request_failed',requestId,operation,status:error.status,code:error.code}));res.writeHead(error.status);res.end(JSON.stringify({error:error.message,requestId}));}
});
const deletionWorker=setInterval(()=>deletions.drain().catch(()=>{}),30000);deletionWorker.unref();
if(runtimeConfig.mode==='production'&&process.env.MATCHU_MATCH_RECOVERY==='approved'){
 const {createMatchRecovery,startMatchRecovery}=require('./match_recovery.cjs');
 startMatchRecovery({db,F,recovery:createMatchRecovery({db,social}),onPage:()=>{stage2.invalidate();insights.invalidate();}});
}
server.listen(runtimeConfig.port,runtimeConfig.host,()=>console.log('MatchU backend: '+runtimeConfig.mode+' — '+runtimeConfig.project+' — puerto '+runtimeConfig.port));
















