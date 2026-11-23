const {isLike}=require('./social.cjs');
const PAGE_SIZE=25;

// Walk one bounded page at a time without a collection-group index.
// A cursor with a UID and no vote starts that student's targets.
function createMatchRecovery({db,social}){
 async function page(cursor=null,{apply=false}={}){
  let uid=cursor?.uid,vote=cursor?.vote;
  if(!uid||vote===null){
   let users=db.collection('users').orderBy('__name__').limit(1);
   if(uid)users=users.startAfter(uid);
   uid=(await users.get()).docs[0]?.id;
   if(!uid)return {cursor:null,counts:{}};
   vote=undefined;
  }
  let targets=db.collection('votes/'+uid+'/targets').orderBy('__name__').limit(PAGE_SIZE);
  if(vote)targets=targets.startAfter(vote);
  const rows=await targets.get();
  const counts={students:vote?0:1,votes:rows.size};
  for(const target of rows.docs){
   if(uid>=target.id||!isLike(target.get('kind')))continue;
   const result=await social.reconcilePair(uid,target.id,{apply});
   counts[result]=(counts[result]??0)+1;
  }
  return {cursor:{uid,vote:rows.size===PAGE_SIZE?rows.docs.at(-1).id:null},counts};
 }

 async function audit(){
  const totals={students:0,votes:0,notReciprocal:0,existingMatch:0,closed:0,blocked:0,ineligible:0,recoverable:0,invalid:0};
  let cursor=null;
  do{
   const result=await page(cursor);
   for(const [key,count] of Object.entries(result.counts))totals[key]=(totals[key]??0)+count;
   cursor=result.cursor;
  }while(cursor);
  return totals;
 }
 return {page,audit};
}

function startMatchRecovery({db,F,recovery,onPage}){
 const progress=db.doc('maintenance/matchRecoveryV1');
 let busy=false;
 const timer=setInterval(async()=>{
  if(busy)return;
  busy=true;
  try{
   const snapshot=await progress.get();
   if(snapshot.get('complete')===true){clearInterval(timer);return;}
   const result=await recovery.page(snapshot.get('cursor')??null,{apply:true});
   if(result.counts.recovered)onPage();
   await db.runTransaction(async tx=>{
    const current=await tx.get(progress);
    if(current.exists!==snapshot.exists||current.exists&&!current.updateTime.isEqual(snapshot.updateTime))return;
    tx.set(progress,{cursor:result.cursor,complete:result.cursor===null,updatedAt:F.serverTimestamp()});
   });
  }catch(error){
   console.error(JSON.stringify({event:'match_recovery_page_failed',code:error.code??'unknown'}));
  }finally{busy=false;}
 },3000);
 timer.unref();
}

module.exports={createMatchRecovery,startMatchRecovery};
