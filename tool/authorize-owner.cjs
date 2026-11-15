const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
const root='C:/Users/lenovo/AppData/Roaming/npm/node_modules/firebase-tools/lib/';
(async()=>{
 const {configstore}=require(root+'configstore');
 const credential={getAccessToken:async()=>{const t=await require(root+'auth').getAccessToken(configstore.get('tokens').refresh_token,['https://www.googleapis.com/auth/cloud-platform','https://www.googleapis.com/auth/firebase']);return {access_token:t.access_token,expires_in:3600};}};
 const app=initializeApp({projectId:'base-af85d',credential});
 try {
 const auth=getAuth(app);
 const uid=process.argv[2]; if(!uid) throw new Error('Indica el UID propietario autorizado');
 const user=await auth.getUser(uid);
 if(!user.emailVerified||user.disabled) throw new Error('La cuenta no cumple correo, verificación o estado requerido');
 const claims={...user.customClaims,role:'superadministrador',owner:true};
 await auth.setCustomUserClaims(user.uid,claims);
 const verified=await auth.getUser(user.uid);
 if(verified.customClaims?.role!=='superadministrador'||verified.customClaims?.owner!==true) throw new Error('Claims no confirmados');
 console.log(JSON.stringify({project:'base-af85d',uid:verified.uid,email:verified.email,emailVerified:verified.emailVerified,role:verified.customClaims.role,owner:verified.customClaims.owner}));
 }finally{await deleteApp(app);}
})().catch(e=>{console.error(e.message);process.exitCode=1});

