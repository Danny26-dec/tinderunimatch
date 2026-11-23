const {services}=require('../server/firebase.cjs');
const {createSocial}=require('../server/social.cjs');
const {createMatchRecovery}=require('../server/match_recovery.cjs');

async function main(){
 if(process.argv.length!==2||!['emulator','production'].includes(process.env.MATCHU_ENV)){
  throw Error('Selecciona MATCHU_ENV=emulator o production. Esta auditoría no acepta opciones de escritura.');
 }
 const {db,auth,FieldValue:F}=services();
 try{
  const social=createSocial({db,auth,F});
  const counts=await createMatchRecovery({db,social}).audit();
  console.log(JSON.stringify({mode:process.env.MATCHU_ENV,readOnly:true,counts},null,2));
 }finally{await db.terminate();}
}

main().catch(error=>{
 console.error('No se completó la auditoría:',error.code??error.message);
 process.exitCode=1;
});
