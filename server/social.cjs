const crypto=require('node:crypto');
const {check}=require('./policy.cjs');
const {zodiac,signs,ageFromDob,publicBirth}=require('./birth_matches.cjs');
const pairId=(a,b)=>crypto.createHash('sha256').update(JSON.stringify([a,b].sort())).digest('hex');
const validUid=u=>typeof u==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(u);
const normalize=s=>String(s??'').normalize('NFKD').replace(/[\u0300-\u036f]/g,'').trim().toLowerCase();
const isBlocked=s=>s.exists&&s.data()?.active!==false;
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
const publicProfile=(id,p)=>({uid:id,displayName:p.displayName,firstName:p.firstName,age:p.age,career:p.career??p.careerLabel,careerLabel:p.careerLabel,hobbies:p.hobbies??[],semester:p.semester,city:p.city,bio:p.bio,gender:p.gender,photoIds:(p.photos??[]).map(a=>a.id),mainPhotoId:p.mainPhotoId,coverPhotoId:p.coverPhotoId});
function createSocial({db,F,media,auth}){
 if(process.env.MATCHU_ENV==='production'&&!auth)throw Error('Auth obligatorio para validar candidatos');
 const authUsers=async ids=>auth&&ids.length?new Map((await auth.getUsers(ids.map(uid=>({uid})))).users.map(u=>[u.uid,u])):new Map();
 const now=()=>F.serverTimestamp();
 const refs=(a,b)=>[db.doc('profiles/'+a),db.doc('profiles/'+b),db.doc('socialBlocks/'+pairId(a,b)),db.doc('users/'+a),db.doc('users/'+b)];
 function eligible(p,u,account){return (!auth||(account?.emailVerified===true&&!account.disabled))&& p?.visible===true&&p?.eligible===true&&p?.complete===true&&p?.moderationStatus!=='restricted'&&p?.verificationStatus==='approved'&&(u?.status===undefined||u?.status==='active')&&p?.photos?.length>=1&&p.photos.length<=4;}
 async function ready(uid,account){if(auth&&!account)account=(await authUsers([uid])).get(uid);const [p,u]=await db.getAll(db.doc('profiles/'+uid),db.doc('users/'+uid));check(eligible(p.data(),u.data(),account),'Activa tu perfil completo y aprobado para descubrir y conectar.',403);return {profile:p.data(),user:u.data()};}
 const notice=(uid,type,title,body,entityId)=>({recipientUid:uid,type,title,body,entityId,readAt:null,createdAt:now()});
 async function route(path,b,i){const uid=i.uid;
 if(path==='/social/preferences/get'){const [pref,user]=await db.getAll(db.doc('preferences/'+uid),db.doc('users/'+uid));return {preferences:pref.data()??null,birth:{age:ageFromDob(user.data()?.dob),zodiac:zodiac(user.data()?.dob)}};}
 if(path==='/social/preferences/save'){
  const values=preferences(b), profile=db.doc('profiles/'+uid);
  await db.runTransaction(async tx=>{
   const current=await tx.get(profile);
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
  const related=candidates.length?await db.getAll(...candidates.flatMap(d=>[db.doc('socialBlocks/'+pairId(uid,d.id)),db.doc('votes/'+uid+'/targets/'+d.id),db.doc('users/'+d.id),db.doc('preferences/'+d.id)])):[];
  const verifiedCandidates=await authUsers(candidates.map(d=>d.id));
  const items=[];for(let index=0;index<candidates.length;index++){const d=candidates[index],[block,vote,user,theirPref]=related.slice(index*4,index*4+4),p={...d.data()};const currentAge=ageFromDob(user.data()?.dob);if(currentAge!==null)p.age=currentAge;if(!eligible(p,user.data(),verifiedCandidates.get(d.id))||isBlocked(block)||vote.exists)continue;
   if(p.age<(pref.minAge??18)||p.age>(pref.maxAge??100)||(pref.gender&&pref.gender!=='Todos'&&p.gender!==pref.gender))continue;
   if(pref.filterCity!==false&&normalize(pref.city)&&normalize(p.city)&&normalize(p.city)!==normalize(pref.city))continue;
   const career=normalize(p.career??p.careerLabel);
   if(pref.careers?.length&&career&&!pref.careers.some(c=>normalize(c)===career))continue;
   const targetPref=theirPref.data()??{};
   const sharedSign=targetPref.showZodiac===true?zodiac(user.data()?.dob):null;
   if(pref.zodiacSigns?.length&&sharedSign&&!pref.zodiacSigns.includes(sharedSign))continue;
   let distanceKmApprox;
   if(hasLocation(pref)&&hasLocation(targetPref)&&Number.isFinite(pref.radiusKm)&&pref.radiusKm>0){const km=distance(pref.location,targetPref.location);if(km>pref.radiusKm)continue;distanceKmApprox=Math.ceil(km/5)*5;}
   items.push({...publicProfile(d.id,p),...publicBirth(me.user?.dob,user.data()?.dob,pref,targetPref),compatibility:compatibility(pref,targetPref,p),...(distanceKmApprox!==undefined?{distanceKmApprox}:{})});}
  items.sort((a,b)=>b.compatibility.score-a.compatibility.score||a.uid.localeCompare(b.uid));
  if(b.searchId!==undefined){check(typeof b.searchId==='string'&&/^[a-f0-9]{32}$/.test(b.searchId),'Búsqueda inválida.',400);const ref=db.doc('searchEvents/'+pairId(uid,b.searchId));await db.runTransaction(async tx=>{if(!(await tx.get(ref)).exists)tx.create(ref,{uid,candidateCount:items.length,filters:{city:pref.city??'',careers:pref.careers??[],minAge:pref.minAge??18,maxAge:pref.maxAge??100,gender:pref.gender??'Todos',locationConsent:pref.locationConsent===true,zodiacSigns:pref.zodiacSigns??[]},createdAt:now()});});}
  return {items,cursor:page.size===50?page.docs.at(-1).id:null};
 }
 if(path==='/social/photo'){check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);const [[p,other,block,u,target],users]=await Promise.all([db.getAll(...refs(uid,b.uid)),authUsers([uid,b.uid])]);check(eligible(p.data(),u.data(),users.get(uid))&&eligible(other.data(),target.data(),users.get(b.uid))&&!isBlocked(block),'Perfil no disponible.',403);return media.readPhoto(b.uid,b.id);}
 if(path==='/social/match/photo'){
  check(typeof b.matchId==='string'&&/^[a-f0-9]{64}$/.test(b.matchId)&&['self','other'].includes(b.side),'Conexión inválida.',400);
  const m=(await db.doc('matches/'+b.matchId).get()).data();check(m?.active===true&&m.members?.includes(uid),'Match no disponible.',403);const other=m.members.find(v=>v!==uid);
  const [block,a,z,p]=await db.getAll(db.doc('socialBlocks/'+b.matchId),db.doc('users/'+uid),db.doc('users/'+other),db.doc('profiles/'+(b.side==='self'?uid:other)));
  const users=await authUsers(m.members);check(!isBlocked(block)&&(a.data()?.status??'active')==='active'&&(z.data()?.status??'active')==='active'&&(!auth||m.members.every(v=>users.get(v)?.emailVerified&&!users.get(v)?.disabled)),'Match restringido.',403);
  const profile=p.data(),id=profile?.mainPhotoId??profile?.photos?.[0]?.id;check(id,'Este perfil no tiene fotografía.',404);return media.readPhoto(b.side==='self'?uid:other,id);
 }
 if(path==='/social/vote'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);check(['like','pass','superlike'].includes(b.kind),'Acción inválida.',400);const id=pairId(uid,b.uid),verified=await authUsers([uid,b.uid]);
  return db.runTransaction(async tx=>{const matchNotices=[db.doc('notifications/match_'+id+'_'+uid),db.doc('notifications/match_'+id+'_'+b.uid)];const [a,c,block,ua,uc,vote,reverse,match,pa,pc,...oldNotices]=await tx.getAll(...refs(uid,b.uid),db.doc('votes/'+uid+'/targets/'+b.uid),db.doc('votes/'+b.uid+'/targets/'+uid),db.doc('matches/'+id),db.doc('notificationPreferences/'+uid),db.doc('notificationPreferences/'+b.uid),...matchNotices);check(eligible(a.data(),ua.data(),verified.get(uid))&&eligible(c.data(),uc.data(),verified.get(b.uid))&&!isBlocked(block),'Perfil no disponible.',403);
   const reciprocal=['like','superlike'].includes(vote.exists?vote.data()?.kind:b.kind)&&['like','superlike'].includes(reverse.data()?.kind);
   // A prior vote must not hide a reciprocal like when an older deployment
   // failed between recording the votes and creating the match document.
   const repaired=reciprocal&&!match.exists;
   if(!vote.exists){tx.create(vote.ref,{uid,targetUid:b.uid,kind:b.kind,createdAt:now()});tx.set(db.doc('interactionEvents/'+id+'_'+uid),{uid,targetUid:b.uid,kind:b.kind,createdAt:now()});}
   const matched=reciprocal&&!match.exists;
   if(matched){
    const members=[uid,b.uid].sort();
    tx.create(match.ref,{members,active:true,names:{[uid]:a.data().displayName,[b.uid]:c.data().displayName},createdAt:now(),updatedAt:now()});
    for(const [index,[recipientUid,settings]] of [[uid,pa],[b.uid,pc]].entries())if(notificationSettings(settings.data()).match&&!oldNotices[index].exists)tx.create(matchNotices[index],notice(recipientUid,'match','¡Tienes un Match!','El interés es mutuo. Ya pueden conversar.',id));
   }
   if(!vote.exists&&b.kind==='superlike'&&notificationSettings(pc.data()).superlike)tx.create(db.doc('notifications/superlike_'+pairId(uid,b.uid)+'_'+b.uid+'_'+uid),notice(b.uid,'superlike','Has recibido un Superlike','Alguien ha expresado un interés especial en conocerte.',id));
   return {ok:true,matched,matchId:matched?id:null,existing:vote.exists,repaired:repaired&&matched};});
 }
 if(path==='/social/message'){
  check(typeof b.matchId==='string'&&/^[a-f0-9]{64}$/.test(b.matchId),'Conexión inválida.',400);check(typeof b.text==='string'&&b.text.trim().length>=1&&b.text.trim().length<=2000,'Escribe entre 1 y 2000 caracteres.',400);check(typeof b.requestId==='string'&&/^[a-zA-Z0-9_-]{16,80}$/.test(b.requestId),'Mensaje inválido.',400);
  return db.runTransaction(async tx=>{const matchRef=db.doc('matches/'+b.matchId),m=(await tx.get(matchRef)).data();check(m?.active===true&&m.members.includes(uid),'Chat no disponible.',403);const accounts=await authUsers(m.members);check(!auth||m.members.every(v=>accounts.get(v)?.emailVerified===true&&!accounts.get(v)?.disabled),'Chat no disponible.',403);const other=m.members.find(v=>v!==uid);const [block,me,them,old,pref]=await tx.getAll(db.doc('socialBlocks/'+pairId(uid,other)),db.doc('users/'+uid),db.doc('users/'+other),db.doc('matches/'+b.matchId+'/messages/'+b.requestId),db.doc('notificationPreferences/'+other));check(!isBlocked(block)&&(me.data()?.status===undefined||me.data()?.status==='active')&&(them.data()?.status===undefined||them.data()?.status==='active'),'Chat no disponible.',403);if(old.exists){check(old.data().senderUid===uid&&old.data().text===b.text.trim(),'Identificador duplicado.',409);return {ok:true,existing:true};}tx.create(old.ref,{senderUid:uid,type:'text',text:b.text.trim(),createdAt:now()});tx.create(db.doc('messageEvents/'+b.matchId+'_'+b.requestId),{uid,matchId:b.matchId,type:'text',createdAt:now()});tx.update(matchRef,{updatedAt:now(),lastMessageAt:now(),lastMessagePreview:b.text.trim().slice(0,100)});if(notificationSettings(pref.data()).message)tx.create(db.doc('notifications/message_'+b.matchId+'_'+b.requestId),notice(other,'message','Nuevo mensaje','Tienes un mensaje en una de tus conversaciones.',b.matchId));return {ok:true};});
 }
 if(path==='/social/blocked/list'){
  let q=db.collection('socialBlocks').where('members','array-contains',uid).orderBy('__name__').limit(25);if(b.cursor){check(/^[a-f0-9]{64}$/.test(b.cursor),'Página inválida.',400);q=q.startAfter(b.cursor);}const page=await q.get(),mine=page.docs.filter(d=>isBlocked(d)&&owners(d.data()).includes(uid));const profiles=mine.length?await db.getAll(...mine.map(d=>db.doc('profiles/'+d.data().members.find(m=>m!==uid)))):[];return {items:mine.map((d,j)=>({uid:d.data().members.find(m=>m!==uid),name:profiles[j].data()?.displayName??'Estudiante'})),cursor:page.size===25?page.docs.at(-1).id:null};
 }
 if(path==='/social/unblock'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);await db.runTransaction(async tx=>{const ref=db.doc('socialBlocks/'+pairId(uid,b.uid)),old=await tx.get(ref);check(old.exists&&owners(old.data()).includes(uid),'Ese bloqueo no te pertenece.',403);const remaining=owners(old.data()).filter(v=>v!==uid);tx.update(ref,{blockedByUids:remaining,active:remaining.length>0,updatedAt:now()});});return {ok:true};
 }
 if(path==='/social/unmatch'||path==='/social/block'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);const id=pairId(uid,b.uid);await db.runTransaction(async tx=>{const ref=db.doc('matches/'+id),blockRef=db.doc('socialBlocks/'+id);const [m,old,p,own]=await tx.getAll(ref,blockRef,db.doc('profiles/'+b.uid),db.doc('profiles/'+uid));if(path.endsWith('block')){check(p.exists&&(own.data()?.visible===true&&own.data()?.eligible===true&&p.data().visible===true&&p.data().eligible===true||m.data()?.members?.includes(uid)||owners(old.data()).includes(uid)),'Perfil no disponible.',403);tx.set(blockRef,{members:[uid,b.uid].sort(),blockedBy:old.data()?.blockedBy??uid,blockedByUids:[...new Set([...owners(old.data()),uid])],active:true,createdAt:old.data()?.createdAt??now(),updatedAt:now()});}else check(m.exists&&m.data().members.includes(uid),'Conexión no disponible.',403);if(m.data()?.active===true)tx.update(ref,{active:false,updatedAt:now(),...(path.endsWith('unmatch')?{unmatchedAt:now()}:{})});});return {ok:true};
 }
 throw Object.assign(new Error('Ruta no disponible'),{status:404});
 }
 return {route};
}
module.exports={createSocial,pairId,preferences,publicProfile,compatibility,distance,notificationSettings,isBlocked};
