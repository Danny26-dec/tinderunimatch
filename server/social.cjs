const crypto=require('node:crypto');
const {check}=require('./policy.cjs');
const {zodiac,signs,ageFromDob,publicBirth}=require('./birth_matches.cjs');
const pairId=(a,b)=>crypto.createHash('sha256').update(JSON.stringify([a,b].sort())).digest('hex');
const validUid=u=>typeof u==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(u);
const normalize=s=>String(s??'').normalize('NFKD').replace(/[\u0300-\u036f]/g,'').trim().toLowerCase();
const isBlocked=s=>s.exists&&s.data()?.active!==false;
const isLike=kind=>kind==='match'||kind==='like'||kind==='superlike';
const validMatchId=id=>typeof id==='string'&&/^[a-f0-9]{64}$/.test(id);
const chatUnreadRef=(db,uid,matchId)=>db.doc('chatUnread/'+uid+'/conversations/'+matchId);
function recordChatActivity(db,tx,matchRef,recipient,preview,stamp){
 tx.set(matchRef,{updatedAt:stamp,lastMessageAt:stamp,lastMessagePreview:preview,lastReceivedAt:{[recipient]:stamp}},{merge:true});
 tx.set(chatUnreadRef(db,recipient,matchRef.id),{latestAt:stamp});
}
const owners=p=>Array.isArray(p?.blockedByUids)?p.blockedByUids:p?.blockedBy?[p.blockedBy]:[];
const notificationSettings=p=>({match:p?.match!==false,message:p?.message!==false,superlike:p?.superlike!==false,compatibility:p?.compatibility===true});
function preferences(b){
 const list=k=>{check(Array.isArray(b[k])&&b[k].length<=30,'Selecciona hasta 30 opciones.',400);const values=b[k].map(v=>{check(typeof v==='string'&&v.trim().length>=2&&v.trim().length<=100&&normalize(v)!=='otros','Escribe el nombre de la opción personalizada.',400);return v.trim();});return [...new Map(values.map(v=>[normalize(v),v])).values()];};
 check(Number.isInteger(b.minAge)&&Number.isInteger(b.maxAge)&&b.minAge>=18&&b.maxAge<=100&&b.minAge<=b.maxAge,'Elige edades entre 18 y 100.',400);check(['Todos','Mujer','Hombre','Prefiero no decirlo'].includes(b.gender),'Género inválido.',400);check(typeof b.city==='string'&&b.city.trim().length<=100,'Ciudad inválida.',400);check(b.filterCity!==true||b.city.trim().length>=2,'Escribe la ciudad que quieres utilizar como filtro.',400);
 let location=null,radiusKm=null;
 if(b.locationConsent===true){check(Number.isFinite(b.location?.latitude)&&Math.abs(b.location.latitude)<=90&&Number.isFinite(b.location?.longitude)&&Math.abs(b.location.longitude)<=180,'Autoriza una ubicación aproximada válida.',400);check(Number.isInteger(b.radiusKm)&&b.radiusKm>=5&&b.radiusKm<=500,'Selecciona una distancia de 5 a 500 km.',400);location={latitude:Math.round(b.location.latitude*20)/20,longitude:Math.round(b.location.longitude*20)/20};radiusKm=b.radiusKm;}
 const zodiacSigns=b.zodiacSigns??[];check(Array.isArray(zodiacSigns)&&zodiacSigns.length<=12&&zodiacSigns.every(v=>signs.includes(v)),'Selecciona signos validos.',400);for(const k of ['showBirthday','showZodiac'])check(b[k]===undefined||typeof b[k]==='boolean','Privacidad invalida.',400);
 const filterCity=b.filterCity??(b.city.trim().length>0);
 return {zodiacSigns:[...new Set(b.zodiacSigns??[])],showBirthday:b.showBirthday===true,showZodiac:b.showZodiac===true,interests:list('interests'),hobbies:list('hobbies'),careers:list('careers'),intentions:list('intentions'),minAge:b.minAge,maxAge:b.maxAge,gender:b.gender,filterCity:filterCity===true,city:filterCity===true?b.city.trim():'',locationConsent:b.locationConsent===true,location,radiusKm};
}
function compatibility(a,b,p){const common=k=>(a[k]??[]).filter(x=>(b[k]??[]).some(y=>normalize(y)===normalize(x)));const sharedInterests=common('interests'),sharedHobbies=common('hobbies'),sharedIntentions=common('intentions'),careerMatch=(a.careers??[]).some(x=>normalize(x)===normalize(p.career??p.careerLabel));return {sharedInterests,sharedHobbies,sharedIntentions,careerMatch,score:Math.min(100,sharedInterests.length*20+sharedHobbies.length*10+sharedIntentions.length*20+(careerMatch?20:0))};}
function distance(a,b){const rad=x=>x*Math.PI/180,dy=rad(b.latitude-a.latitude),dx=rad(b.longitude-a.longitude);const h=Math.sin(dy/2)**2+Math.cos(rad(a.latitude))*Math.cos(rad(b.latitude))*Math.sin(dx/2)**2;return 6371*2*Math.asin(Math.sqrt(Math.min(1,h)));}
const hasLocation=p=>p.locationConsent===true&&Number.isFinite(p.location?.latitude)&&Number.isFinite(p.location?.longitude);
const publicProfile=(id,p,prefs={})=>({uid:id,displayName:p.displayName,firstName:p.firstName,age:p.age,university:p.university,career:p.career??p.careerLabel,careerLabel:p.careerLabel,interests:p.interests??prefs.interests??[],hobbies:p.hobbies??prefs.hobbies??[],intentions:p.intentions??prefs.intentions??[],careersOfInterest:p.careersOfInterest??prefs.careers??[],semester:p.semester,city:p.city,bio:p.bio,gender:p.gender,photoIds:(p.photos??[]).map(a=>a.id),mainPhotoId:p.mainPhotoId,coverPhotoId:p.coverPhotoId});
function createSocial({db,F,media,auth}){
 if(process.env.MATCHU_ENV==='production'&&!auth)throw Error('Auth obligatorio para validar candidatos');
 const pairOperations=new Map();
 function serializePair(id,operation){
  // Avoid competing read-to-write lock upgrades on the same pair in this process.
  // Firestore transactions still enforce consistency across processes.
  const result=(pairOperations.get(id)??Promise.resolve()).then(operation);
  const settled=result.catch(()=>{});
  pairOperations.set(id,settled);
  return result.finally(()=>{if(pairOperations.get(id)===settled)pairOperations.delete(id);});
 }
 const authUsers=async ids=>auth&&ids.length?new Map((await auth.getUsers(ids.map(uid=>({uid})))).users.map(u=>[u.uid,u])):new Map();
 const now=()=>F.serverTimestamp();
 const refs=(a,b)=>[db.doc('profiles/'+a),db.doc('profiles/'+b),db.doc('socialBlocks/'+pairId(a,b)),db.doc('users/'+a),db.doc('users/'+b)];
 async function matchedProfile(uid,matchId){
  check(validMatchId(matchId),'ConexiÃ³n invÃ¡lida.',400);
  const match=(await db.doc('matches/'+matchId).get()).data();
  check(match?.active===true&&match.members?.length===2&&match.members.includes(uid),'Perfil no disponible.',403);
  const otherUid=match.members.find(member=>member!==uid);
  const [block,ownAccount,targetAccount,targetProfile,ownPrefs,targetPrefs]=await db.getAll(db.doc('socialBlocks/'+matchId),db.doc('users/'+uid),db.doc('users/'+otherUid),db.doc('profiles/'+otherUid),db.doc('preferences/'+uid),db.doc('preferences/'+otherUid));
  const accounts=await authUsers([uid,otherUid]);
  const active=account=>(account.data()?.status??'active')==='active';
  check(!isBlocked(block)&&active(ownAccount)&&active(targetAccount)&&accounts.get(uid)?.emailVerified===true&&!accounts.get(uid)?.disabled&&accounts.get(otherUid)?.emailVerified===true&&!accounts.get(otherUid)?.disabled&&targetProfile.exists,'Perfil no disponible.',403);
  return {otherUid,ownAccount:ownAccount.data(),targetAccount:targetAccount.data(),targetProfile:targetProfile.data(),ownPrefs:ownPrefs.data()??{},targetPrefs:targetPrefs.data()??{}};
 }
 function eligible(p,u,account){
  const age=ageFromDob(u?.dob)??p?.age;
  return (!auth||(account?.emailVerified===true&&!account.disabled))&&(age==null||age>=18)&&p?.visible===true&&p?.eligible===true&&p?.complete===true&&p?.moderationStatus!=='restricted'&&p?.verificationStatus==='approved'&&(u?.status===undefined||u?.status==='active')&&p?.photos?.length>=1&&p.photos.length<=4;
 }
 async function ready(uid,account){if(auth&&!account)account=(await authUsers([uid])).get(uid);const [p,u]=await db.getAll(db.doc('profiles/'+uid),db.doc('users/'+uid));check(eligible(p.data(),u.data(),account),'Activa tu perfil completo y aprobado para descubrir y conectar.',403);return {profile:p.data(),user:u.data()};}
 const notice=(uid,type,title,body,entityId)=>({recipientUid:uid,type,title,body,entityId,readAt:null,createdAt:now()});
 const celebration=(uid,id)=>db.doc('matchCelebrations/'+uid+'/pending/'+id);
 const outcome=(actorUid,action,targetId)=>({actorUid,action,targetId,timestamp:now(),outcome:'success'});
 const moderation=(tx,uid,targetUid,kind)=>tx.create(db.collection('interactionEvents').doc(),{uid,targetUid,kind,createdAt:now()});

 async function existingPair(tx,uid,targetUid,canonical){
  if(canonical.exists)return canonical;
  const previous=await tx.get(db.collection('matches').where('members','array-contains',uid).select('members','active'));
  return previous.docs.find(d=>d.get('members')?.length===2&&d.get('members').includes(targetUid));
 }

 async function prepareMatch(tx,uid,targetUid,id){
  const members=[uid,targetUid].sort();
  const notificationRefs=members.map(member=>db.doc('notifications/match_'+id+'_'+member));
  const docs=await tx.getAll(...members.map(member=>db.doc('notificationPreferences/'+member)),...notificationRefs);
  return {members,settings:docs.slice(0,2),notifications:docs.slice(2)};
 }

 function createMatch(tx,ref,names,prepared,recovered){
  const {members,settings,notifications}=prepared;
  tx.create(ref,{members,names,active:true,createdAt:now(),updatedAt:now(),...(recovered?{recoveredAt:now()}: {})});
  for(const [index,member] of members.entries()){
   tx.set(celebration(member,ref.id),{createdAt:now()});
   const previous=notifications[index];
   if(!previous.exists&&notificationSettings(settings[index].data()).match){
    tx.create(previous.ref,notice(member,'match','¡Es un Match!','Ambos quieren conocerse',ref.id));
   }
  }
  if(recovered)tx.create(db.collection('auditLogs').doc('match_recovered_'+ref.id),outcome('system','match_recovered',ref.id));
 }

 async function reconcilePair(uid,targetUid,{apply=false}={}){
  if(!validUid(uid)||!validUid(targetUid)||uid===targetUid)return 'invalid';
  const id=pairId(uid,targetUid),matchRef=db.doc('matches/'+id);
  const voteRefs=[db.doc('votes/'+uid+'/targets/'+targetUid),db.doc('votes/'+targetUid+'/targets/'+uid)];
  const reverse=await voteRefs[1].get();
  if(!isLike(reverse.get('kind')))return 'notReciprocal';
  const verified=await authUsers([uid,targetUid]);
  const inspect=async tx=>{
   const [a,c,block,ua,uc,vote,other,match]=await tx.getAll(...refs(uid,targetUid),...voteRefs,matchRef);
   if(!isLike(vote.get('kind'))||!isLike(other.get('kind')))return 'notReciprocal';
   const previous=await existingPair(tx,uid,targetUid,match);
   if(previous)return previous.get('active')===true?'existingMatch':'closed';
   // A historical block is kept as a reason to skip automatic recovery after unblock.
   if(block.exists)return 'blocked';
   if(!ua.exists||!uc.exists||!eligible(a.data(),ua.data(),verified.get(uid))||!eligible(c.data(),uc.data(),verified.get(targetUid)))return 'ineligible';
   // Historical one-way votes are not a current acceptance. Leave them intact
   // and require the recipient to answer the incoming interest explicitly.
   return 'needsResponse';
  };
  return apply?serializePair(id,()=>db.runTransaction(inspect)):db.runTransaction(inspect,{readOnly:true});
 }
 async function route(path,b,i){const uid=i.uid;
 if(path==='/social/preferences/get'){const [pref,user]=await db.getAll(db.doc('preferences/'+uid),db.doc('users/'+uid));return {preferences:pref.data()??null,birth:{age:ageFromDob(user.data()?.dob),zodiac:zodiac(user.data()?.dob)}};}
 if(path==='/social/preferences/save'){
  const values=preferences(b), profile=db.doc('profiles/'+uid);
  await db.runTransaction(async tx=>{
   const [current,prefs]=await tx.getAll(profile,db.doc('preferences/'+uid));
   const previous=prefs.data()??{};
   const unchanged=Object.keys(values).every(key=>JSON.stringify(previous[key]??null)===JSON.stringify(values[key]??null));
   if(unchanged)return;
   tx.set(db.doc('preferences/'+uid),{...values,updatedAt:now()});
   if(current.exists)tx.update(profile,{hobbies:values.hobbies});
   tx.create(db.collection('auditLogs').doc(),{actorUid:uid,targetId:uid,action:'preferences_saved',timestamp:now(),outcome:'success'});
  });
  return {ok:true};
 }
 if(path==='/social/notifications/get')return {preferences:notificationSettings((await db.doc('notificationPreferences/'+uid).get()).data())};
 if(path==='/social/notifications/save'){const keys=['match','message','superlike','compatibility'];check(keys.every(k=>typeof b[k]==='boolean'),'Preferencias inválidas.',400);const p=Object.fromEntries(keys.map(k=>[k,b[k]]));await db.doc('notificationPreferences/'+uid).set({...p,updatedAt:now()});return {ok:true};}
 if(path==='/social/discover'){
  const [me,prefDoc]=await Promise.all([ready(uid,i.user),db.doc('preferences/'+uid).get()]);const pref=prefDoc.data()??{};
  let q=db.collection('profiles').where('visible','==',true).orderBy('__name__').limit(50);if(b.cursor){check(validUid(b.cursor),'Cursor inválido.',400);q=q.startAfter(b.cursor);}const page=await q.get(),candidates=page.docs.filter(d=>d.id!==uid&&d.data().eligible===true);
  const related=candidates.length?await db.getAll(...candidates.flatMap(d=>[db.doc('socialBlocks/'+pairId(uid,d.id)),db.doc('votes/'+uid+'/targets/'+d.id),db.doc('votes/'+d.id+'/targets/'+uid),db.doc('matchResponses/'+pairId(uid,d.id)+'_'+uid),db.doc('users/'+d.id),db.doc('preferences/'+d.id)])):[];
  const verifiedCandidates=await authUsers(candidates.map(d=>d.id));
  const ranked=[];for(let index=0;index<candidates.length;index++){const d=candidates[index],[block,vote,reverse,response,user,theirPref]=related.slice(index*6,index*6+6),p={...d.data()};const currentAge=ageFromDob(user.data()?.dob);if(currentAge!==null)p.age=currentAge;if(!eligible(p,user.data(),verifiedCandidates.get(d.id))||isBlocked(block)||vote.exists||response.exists)continue;
   // Incoming interest bypasses discovery preferences only after the eligibility gates.
   const incomingInterest=isLike(reverse.get('kind'));
   const targetPref=theirPref.data()??{};
   if(!incomingInterest){
    if(p.age<(pref.minAge??18)||p.age>(pref.maxAge??100)||(pref.gender&&pref.gender!=='Todos'&&p.gender!==pref.gender))continue;
    if(pref.filterCity!==false&&normalize(pref.city)&&normalize(p.city)&&normalize(p.city)!==normalize(pref.city))continue;
    const career=normalize(p.career??p.careerLabel);
    if(pref.careers?.length&&career&&!pref.careers.some(c=>normalize(c)===career))continue;
    const sharedSign=targetPref.showZodiac===true?zodiac(user.data()?.dob):null;
    if(pref.zodiacSigns?.length&&sharedSign&&!pref.zodiacSigns.includes(sharedSign))continue;
   }
   let distanceKmApprox;
   if(hasLocation(pref)&&hasLocation(targetPref)&&Number.isFinite(pref.radiusKm)&&pref.radiusKm>0){
    const km=distance(pref.location,targetPref.location);
    if(km>pref.radiusKm){if(!incomingInterest)continue;}
    else distanceKmApprox=Math.ceil(km/5)*5;
   }
   const item={...publicProfile(d.id,p,targetPref),...publicBirth(me.user?.dob,user.data()?.dob,pref,targetPref),compatibility:compatibility(pref,targetPref,p),...(distanceKmApprox!==undefined?{distanceKmApprox}:{})};
   ranked.push({incomingInterest,item});
  }
  ranked.sort((a,b)=>Number(b.incomingInterest)-Number(a.incomingInterest)||b.item.compatibility.score-a.item.compatibility.score||a.item.uid.localeCompare(b.item.uid));
  const items=ranked.map(row=>row.item);
  if(b.searchId!==undefined){check(typeof b.searchId==='string'&&/^[a-f0-9]{32}$/.test(b.searchId),'Búsqueda inválida.',400);const ref=db.doc('searchEvents/'+pairId(uid,b.searchId));await db.runTransaction(async tx=>{if(!(await tx.get(ref)).exists)tx.create(ref,{uid,candidateCount:items.length,filters:{city:pref.city??'',careers:pref.careers??[],minAge:pref.minAge??18,maxAge:pref.maxAge??100,gender:pref.gender??'Todos',locationConsent:pref.locationConsent===true,zodiacSigns:pref.zodiacSigns??[]},createdAt:now()});});}
  return {items,cursor:page.size===50?page.docs.at(-1).id:null};
 }
 if(path==='/social/profile'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);
  const [[mine,other,block,user,target],accounts]=await Promise.all([db.getAll(...refs(uid,b.uid)),authUsers([uid,b.uid])]);
  check(eligible(mine.data(),user.data(),accounts.get(uid))&&eligible(other.data(),target.data(),accounts.get(b.uid))&&!isBlocked(block),'Perfil no disponible.',403);
  return {profile:publicProfile(b.uid,other.data())};
 }
 if(path==='/social/photo'){check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);const [[p,other,block,u,target],users]=await Promise.all([db.getAll(...refs(uid,b.uid)),authUsers([uid,b.uid])]);check(eligible(p.data(),u.data(),users.get(uid))&&eligible(other.data(),target.data(),users.get(b.uid))&&!isBlocked(block),'Perfil no disponible.',403);return media.readPhoto(b.uid,b.id);}
 if(path==='/social/match/profile'){
  const view=await matchedProfile(uid,b.matchId),profile=view.targetProfile;
  const result=publicProfile(view.otherUid,profile,view.targetPrefs);
  result.age=ageFromDob(view.targetAccount?.dob)??result.age;
  return {profile:{...result,...publicBirth(view.ownAccount?.dob,view.targetAccount?.dob,view.ownPrefs,view.targetPrefs)}};
 }
 if(path==='/social/match/profile-photo'){
  const view=await matchedProfile(uid,b.matchId),id=b.id;
  check(typeof id==='string'&&view.targetProfile.photos?.some(photo=>photo.id===id),'FotografÃ­a no disponible.',404);
  return media.readPhoto(view.otherUid,id);
 }
 if(path==='/social/match/photo'){
  check(typeof b.matchId==='string'&&/^[a-f0-9]{64}$/.test(b.matchId)&&['self','other'].includes(b.side),'Conexión inválida.',400);
  const m=(await db.doc('matches/'+b.matchId).get()).data();check(m?.active===true&&m.members?.includes(uid),'Match no disponible.',403);const other=m.members.find(v=>v!==uid);
  const [block,a,z,p]=await db.getAll(db.doc('socialBlocks/'+b.matchId),db.doc('users/'+uid),db.doc('users/'+other),db.doc('profiles/'+(b.side==='self'?uid:other)));
  const users=await authUsers(m.members);check(!isBlocked(block)&&(a.data()?.status??'active')==='active'&&(z.data()?.status??'active')==='active'&&(!auth||m.members.every(v=>users.get(v)?.emailVerified&&!users.get(v)?.disabled)),'Match restringido.',403);
  const profile=p.data(),id=profile?.mainPhotoId??profile?.photos?.[0]?.id;check(id,'Este perfil no tiene fotografía.',404);return media.readPhoto(b.side==='self'?uid:other,id);
 }
 if(path==='/social/vote'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);
  check(['match','pass'].includes(b.kind),'Acción inválida.',400);
  const targetUid=b.uid,id=pairId(uid,targetUid),verified=await authUsers([uid,targetUid]);
  return serializePair(id,()=>db.runTransaction(async tx=>{
   const [a,c,block,ua,uc,vote,incoming]=await tx.getAll(...refs(uid,targetUid),db.doc('votes/'+uid+'/targets/'+targetUid),db.doc('notifications/interest_'+id+'_'+targetUid+'_'+uid));
   const existing={ok:true,matched:false,matchId:null,existing:true};
   if(vote.exists)return {...existing,pending:b.kind==='match'&&isLike(vote.get('kind'))};
   check(eligible(a.data(),ua.data(),verified.get(uid))&&eligible(c.data(),uc.data(),verified.get(targetUid))&&!isBlocked(block),'Perfil no disponible.',403);
   // Match in Descubrir always starts a pending request. Only /social/respond
   // may create the connection after the recipient accepts it.
   tx.create(vote.ref,{uid,targetUid,kind:b.kind,createdAt:now()});
   tx.set(db.doc('interactionEvents/'+id+'_'+uid),{uid,targetUid,kind:b.kind,createdAt:now()});
   const pending=b.kind==='match';
   if(pending&&!incoming.exists){
    const name=a.get('displayName')??a.get('firstName')??'Un estudiante';
    tx.create(incoming.ref,notice(targetUid,'interest','¡Le interesas a alguien!',name+' quiere conectar contigo',uid));
   }
   return {ok:true,matched:false,matchId:null,existing:false,pending};
  }));
 }
 if(path==='/social/respond'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);
  check(['match','pass'].includes(b.action),'Acción inválida.',400);
  const fromUid=b.uid,id=pairId(uid,fromUid),responseRef=db.doc('matchResponses/'+id+'_'+uid),matchRef=db.doc('matches/'+id),noticeRef=db.doc('notifications/interest_'+id+'_'+uid+'_'+fromUid),verified=await authUsers([uid,fromUid]);
  return serializePair(id,()=>db.runTransaction(async tx=>{
   const [response,request,block,me,them,meUser,themUser,match,incoming]=await tx.getAll(responseRef,db.doc('votes/'+fromUid+'/targets/'+uid),db.doc('socialBlocks/'+id),db.doc('profiles/'+uid),db.doc('profiles/'+fromUid),db.doc('users/'+uid),db.doc('users/'+fromUid),matchRef,noticeRef);
   if(response.exists){const matched=response.get('action')==='match'&&match.get('active')===true;return {ok:true,existing:true,matched,matchId:matched?id:null};}
   check(isLike(request.get('kind'))&&incoming.exists&&incoming.get('respondedAt')==null,'Este interés ya no está disponible.',404);
   check(eligible(me.data(),meUser.data(),verified.get(uid))&&eligible(them.data(),themUser.data(),verified.get(fromUid))&&!isBlocked(block),'Perfil no disponible.',403);
   const previous=await existingPair(tx,uid,fromUid,match);
   if(previous)return {ok:true,existing:true,matched:previous.get('active')===true,matchId:previous.get('active')===true?id:null};
   const prepared=b.action==='match'?await prepareMatch(tx,uid,fromUid,id):null;
   tx.create(responseRef,{uid,fromUid,action:b.action,createdAt:now()});
   tx.update(noticeRef,{respondedAt:now(),response:b.action});
   tx.create(db.doc('interactionEvents/'+id+'_response_'+uid),{uid,targetUid:fromUid,kind:b.action,createdAt:now()});
   if(b.action==='pass')return {ok:true,matched:false,matchId:null,existing:false};
   createMatch(tx,matchRef,{[uid]:me.get('displayName')??me.get('firstName')??'Estudiante',[fromUid]:them.get('displayName')??them.get('firstName')??'Estudiante'},prepared,false);
   return {ok:true,matched:true,matchId:id,existing:false};
  }));
 }
 if(path==='/social/match/celebrate'){
  check(validMatchId(b.matchId),'Conexión inválida.',400);
  return serializePair(b.matchId,()=>db.runTransaction(async tx=>{
   const [pending,match,block]=await tx.getAll(celebration(uid,b.matchId),db.doc('matches/'+b.matchId),db.doc('socialBlocks/'+b.matchId));
   const data=match.data();
   if(!pending.exists)return {show:false};
   tx.delete(pending.ref);
   if(data?.active!==true||!data.members?.includes(uid)||isBlocked(block))return {show:false};
   const other=data.members.find(member=>member!==uid);
   return {show:true,name:data.names?.[other]??'Match'};
  }));
 }
 if(path==='/social/message'){
  check(typeof b.matchId==='string'&&/^[a-f0-9]{64}$/.test(b.matchId),'Conexión inválida.',400);check(typeof b.text==='string'&&b.text.trim().length>=1&&b.text.trim().length<=2000,'Escribe entre 1 y 2000 caracteres.',400);check(typeof b.requestId==='string'&&/^[a-zA-Z0-9_-]{16,80}$/.test(b.requestId),'Mensaje inválido.',400);
  return db.runTransaction(async tx=>{const matchRef=db.doc('matches/'+b.matchId),m=(await tx.get(matchRef)).data();check(m?.active===true&&m.members.includes(uid),'Chat no disponible.',403);const accounts=await authUsers(m.members);check(!auth||m.members.every(v=>accounts.get(v)?.emailVerified===true&&!accounts.get(v)?.disabled),'Chat no disponible.',403);const other=m.members.find(v=>v!==uid);const [block,me,them,old,pref]=await tx.getAll(db.doc('socialBlocks/'+pairId(uid,other)),db.doc('users/'+uid),db.doc('users/'+other),db.doc('matches/'+b.matchId+'/messages/'+b.requestId),db.doc('notificationPreferences/'+other));check(!isBlocked(block)&&(me.data()?.status===undefined||me.data()?.status==='active')&&(them.data()?.status===undefined||them.data()?.status==='active'),'Chat no disponible.',403);if(old.exists){check(old.data().senderUid===uid&&old.data().text===b.text.trim(),'Identificador duplicado.',409);return {ok:true,existing:true};}tx.create(old.ref,{senderUid:uid,type:'text',text:b.text.trim(),createdAt:now()});tx.create(db.doc('messageEvents/'+b.matchId+'_'+b.requestId),{uid,matchId:b.matchId,type:'text',createdAt:now()});recordChatActivity(db,tx,matchRef,other,b.text.trim().slice(0,100),now());if(notificationSettings(pref.data()).message)tx.create(db.doc('notifications/message_'+b.matchId+'_'+b.requestId),notice(other,'message','Nuevo mensaje','Tienes un mensaje en una de tus conversaciones.',b.matchId));return {ok:true};});
 }
 if(path==='/social/blocked/list'){
  let q=db.collection('socialBlocks').where('members','array-contains',uid).orderBy('__name__').limit(25);if(b.cursor){check(/^[a-f0-9]{64}$/.test(b.cursor),'Página inválida.',400);q=q.startAfter(b.cursor);}const page=await q.get(),mine=page.docs.filter(d=>isBlocked(d)&&owners(d.data()).includes(uid));const profiles=mine.length?await db.getAll(...mine.map(d=>db.doc('profiles/'+d.data().members.find(m=>m!==uid)))):[];return {items:mine.map((d,j)=>({uid:d.data().members.find(m=>m!==uid),name:profiles[j].data()?.displayName??'Estudiante'})),cursor:page.size===25?page.docs.at(-1).id:null};
 }
 if(path==='/social/unblock'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);
  const id=pairId(uid,b.uid);
  await serializePair(id,()=>db.runTransaction(async tx=>{
   const ref=db.doc('socialBlocks/'+id),old=await tx.get(ref);
   check(old.exists&&owners(old.data()).includes(uid),'Ese bloqueo no te pertenece.',403);
   const remaining=owners(old.data()).filter(v=>v!==uid);
   tx.update(ref,{blockedByUids:remaining,active:remaining.length>0,updatedAt:now()});
   moderation(tx,uid,b.uid,'unblock');
  }));
  return {ok:true};
 }
 if(path==='/social/unmatch'||path==='/social/block'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);
  const id=pairId(uid,b.uid),blocking=path==='/social/block';
  await serializePair(id,()=>db.runTransaction(async tx=>{
   const ref=db.doc('matches/'+id),blockRef=db.doc('socialBlocks/'+id);
   const [canonical,old,p,own]=await tx.getAll(ref,blockRef,db.doc('profiles/'+b.uid),db.doc('profiles/'+uid));
   const match=await existingPair(tx,uid,b.uid,canonical);
   const data=match?.data();
   if(blocking){
    const blockers=owners(old.data());
    check(p.exists&&(own.data()?.visible===true&&own.data()?.eligible===true&&p.data().visible===true&&p.data().eligible===true||data?.members?.includes(uid)||blockers.includes(uid)),'Perfil no disponible.',403);
    if(!blockers.includes(uid)){
     tx.set(blockRef,{members:[uid,b.uid].sort(),blockedBy:old.data()?.blockedBy??uid,blockedByUids:[...blockers,uid],active:true,createdAt:old.data()?.createdAt??now(),updatedAt:now()});
     moderation(tx,uid,b.uid,'block');
    }
   }else check(data?.members?.includes(uid),'Conexión no disponible.',403);
   if(data?.active===true){
    tx.update(match.ref,{active:false,updatedAt:now(),...(blocking?{blockedAt:now()}:{unmatchedAt:now()})});
    if(!blocking)moderation(tx,uid,b.uid,'unmatch');
    for(const member of data.members){
     tx.delete(celebration(member,match.id));
     tx.delete(chatUnreadRef(db,member,match.id));
    }
   }
  }));
  return {ok:true};
 }
 throw Object.assign(new Error('Ruta no disponible'),{status:404});
 }
 return {route,reconcilePair};
}
module.exports={createSocial,pairId,preferences,publicProfile,compatibility,distance,notificationSettings,isBlocked,isLike,chatUnreadRef,recordChatActivity};
