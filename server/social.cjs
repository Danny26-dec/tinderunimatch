const crypto=require('node:crypto');
const {check}=require('./policy.cjs');
const {birthMatches}=require('./birth_matches.cjs');
const pairId=(a,b)=>crypto.createHash('sha256').update(JSON.stringify([a,b].sort())).digest('hex');
const validUid=u=>typeof u==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(u);
function preferences(b){
 const list=k=>{check(Array.isArray(b[k])&&b[k].length<=30,'Selecciona hasta 30 opciones.',400);const values=b[k].map(v=>{check(typeof v==='string'&&v.trim().length>=2&&v.trim().length<=100&&v.trim().toLowerCase()!=='otros','Escribe el nombre de la opción personalizada.',400);return v.trim();});return [...new Map(values.map(v=>[v.toLocaleLowerCase('es'),v])).values()];};
 check(Number.isInteger(b.minAge)&&Number.isInteger(b.maxAge)&&b.minAge>=18&&b.maxAge<=100&&b.minAge<=b.maxAge,'Elige edades entre 18 y 100.',400);
 check(['Todos','Mujer','Hombre','Prefiero no decirlo'].includes(b.gender),'Género inválido.',400);
 check(typeof b.city==='string'&&b.city.trim().length<=100,'Ciudad inválida.',400);
 return {interests:list('interests'),hobbies:list('hobbies'),careers:list('careers'),intentions:list('intentions'),minAge:b.minAge,maxAge:b.maxAge,gender:b.gender,city:b.city.trim()};
}
const publicProfile=(id,p)=>({uid:id,displayName:p.displayName,firstName:p.firstName,age:p.age,careerLabel:p.careerLabel,semester:p.semester,city:p.city,bio:p.bio,gender:p.gender,photoIds:(p.photos??[]).map(a=>a.id),mainPhotoId:p.mainPhotoId});
function createSocial({db,F,media}){
 const now=()=>F.serverTimestamp();
 const refs=(a,b)=>[db.doc('profiles/'+a),db.doc('profiles/'+b),db.doc('socialBlocks/'+pairId(a,b)),db.doc('users/'+a),db.doc('users/'+b)];
 function eligible(p,u){return p?.visible===true&&p?.eligible===true&&p?.complete===true&&p?.verificationStatus==='approved'&&(u?.status===undefined||u?.status==='active')&&p?.photos?.length>=1;}
 async function ready(uid){const [p,u]=await db.getAll(db.doc('profiles/'+uid),db.doc('users/'+uid));check(eligible(p.data(),u.data()),'Activa tu perfil completo y aprobado para descubrir y conectar.',403);return {profile:p.data(),user:u.data()};}
 async function route(path,b,i){const uid=i.uid;
 if(path==='/social/preferences/get'){return {preferences:(await db.doc('preferences/'+uid).get()).data()??null};}
 if(path==='/social/preferences/save'){const p=preferences(b);await db.doc('preferences/'+uid).set({...p,updatedAt:now()});return {ok:true};}
 if(path==='/social/discover'){
  const me=await ready(uid);const pref=(await db.doc('preferences/'+uid).get()).data()??{};
  let q=db.collection('profiles').orderBy('__name__').limit(50);if(b.cursor){check(validUid(b.cursor),'Cursor inválido.',400);q=q.startAfter(b.cursor);}const page=await q.get();
  const candidates=page.docs.filter(d=>d.id!==uid&&d.data().visible===true&&d.data().eligible===true);
  const items=[];for(const d of candidates){const p=d.data();const [block,vote,user]=await db.getAll(db.doc('socialBlocks/'+pairId(uid,d.id)),db.doc('votes/'+uid+'/targets/'+d.id),db.doc('users/'+d.id));if(!eligible(p,user.data())||block.exists||vote.exists)continue;
   if(p.age<(pref.minAge??18)||p.age>(pref.maxAge??100)||(pref.gender&&pref.gender!=='Todos'&&p.gender!==pref.gender)||(pref.city&&p.city?.toLocaleLowerCase('es')!==pref.city.toLocaleLowerCase('es'))||(pref.careers?.length&&!pref.careers.some(c=>c.toLocaleLowerCase('es')===(p.career??p.careerLabel??'').toLocaleLowerCase('es'))))continue;
   items.push({...publicProfile(d.id,p),...birthMatches(me.user?.dob,user.data()?.dob)});}
  return {items,cursor:page.size===50?page.docs.at(-1).id:null};
 }
 if(path==='/social/photo'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);await ready(uid);const [p,other,block,u,target]=await db.getAll(...refs(uid,b.uid));check(eligible(other.data(),target.data())&&!block.exists,'Perfil no disponible.',403);return media.readPhoto(b.uid,b.id);
 }
 if(path==='/social/vote'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);check(['like','pass','superlike'].includes(b.kind),'Acción inválida.',400);const id=pairId(uid,b.uid);
  return db.runTransaction(async tx=>{const [a,c,block,ua,uc,vote,reverse,match]=await tx.getAll(...refs(uid,b.uid),db.doc('votes/'+uid+'/targets/'+b.uid),db.doc('votes/'+b.uid+'/targets/'+uid),db.doc('matches/'+id));check(eligible(a.data(),ua.data())&&eligible(c.data(),uc.data())&&!block.exists,'Perfil no disponible.',403);
   if(vote.exists)return {ok:true,matched:match.data()?.active===true,matchId:match.data()?.active===true?id:null,existing:true};
   const matched=b.kind!=='pass'&&['like','superlike'].includes(reverse.data()?.kind)&&!match.exists;
   tx.create(vote.ref,{uid,targetUid:b.uid,kind:b.kind,createdAt:now()});
   if(matched){tx.create(match.ref,{members:[uid,b.uid].sort(),active:true,names:{[uid]:a.data().displayName,[b.uid]:c.data().displayName},createdAt:now(),updatedAt:now()});for(const recipientUid of [uid,b.uid])tx.create(db.doc('notifications/match_'+id+'_'+recipientUid),{recipientUid,title:'¡Tienes un Match!',body:'El interés es mutuo. Ya pueden conversar.',type:'match',readAt:null,createdAt:now()});}
   return {ok:true,matched,matchId:matched?id:null};});
 }
 if(path==='/social/message'){
  check(typeof b.matchId==='string'&&/^[a-f0-9]{64}$/.test(b.matchId),'Conexión inválida.',400);check(typeof b.text==='string'&&b.text.trim().length>=1&&b.text.trim().length<=2000,'Escribe entre 1 y 2000 caracteres.',400);check(typeof b.requestId==='string'&&/^[a-zA-Z0-9_-]{16,80}$/.test(b.requestId),'Mensaje inválido.',400);
  return db.runTransaction(async tx=>{const matchRef=db.doc('matches/'+b.matchId),m=(await tx.get(matchRef)).data();check(m?.active===true&&m.members.includes(uid),'Chat no disponible.',403);const other=m.members.find(v=>v!==uid);const [block,me,them,old]=await tx.getAll(db.doc('socialBlocks/'+pairId(uid,other)),db.doc('users/'+uid),db.doc('users/'+other),db.doc('matches/'+b.matchId+'/messages/'+b.requestId));check(!block.exists&&(me.data()?.status===undefined||me.data()?.status==='active')&&(them.data()?.status===undefined||them.data()?.status==='active'),'Chat no disponible.',403);if(old.exists){check(old.data().senderUid===uid&&old.data().text===b.text.trim(),'Identificador duplicado.',409);return {ok:true,existing:true};}tx.create(old.ref,{senderUid:uid,text:b.text.trim(),createdAt:now()});tx.update(matchRef,{updatedAt:now()});return {ok:true};});
 }
 if(path==='/social/unmatch'||path==='/social/block'){
  check(validUid(b.uid)&&b.uid!==uid,'Perfil inválido.',400);const id=pairId(uid,b.uid);await db.runTransaction(async tx=>{const ref=db.doc('matches/'+id);const m=await tx.get(ref);if(path.endsWith('block'))tx.set(db.doc('socialBlocks/'+id),{members:[uid,b.uid].sort(),blockedBy:uid,createdAt:now()});else check(m.exists&&m.data().members.includes(uid),'Conexión no disponible.',403);if(m.exists)tx.update(ref,{active:false,updatedAt:now()});});return {ok:true};
 }
 throw Object.assign(new Error('Ruta no disponible'),{status:404});
 }
 return {route};
}
module.exports={createSocial,pairId,preferences,publicProfile};
