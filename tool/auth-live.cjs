const crypto=require('node:crypto');
const fs=require('node:fs');
const key=fs.readFileSync('lib/firebase_options.dart','utf8').match(/apiKey: '([^']+)'/)[1];
const email=process.argv[2]; if(!email) throw new Error('Indica un correo de prueba autorizado');
(async()=>{
 const password=crypto.randomBytes(30).toString('base64url');
 async function call(method,body){const r=await fetch('https://identitytoolkit.googleapis.com/v1/'+method+'?key='+key,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});const b=await r.json();console.log(JSON.stringify({operation:method,status:r.status,error:b.error?.message}));return b;}
 const user=await call('accounts:signUp',{email,password,returnSecureToken:true});
 if(user.idToken){
  await call('accounts:sendOobCode',{requestType:'VERIFY_EMAIL',idToken:user.idToken});
  const signed=await call('accounts:signInWithPassword',{email,password,returnSecureToken:true});
  console.log(JSON.stringify({loginSucceeded:!!signed.idToken,emailVerified: signed.emailVerified ?? 'not asserted'}));
  await call('accounts:signUp',{email,password,returnSecureToken:true});
  const profile={fields:{uid:{stringValue:user.localId},email:{stringValue:email},displayName:{stringValue:'Cuenta de prueba autorizada'},role:{stringValue:'estudiante'}}};
  // Timestamps must be server transforms to satisfy deployed rules.
  const r=await fetch('https://firestore.googleapis.com/v1/projects/base-af85d/databases/(default)/documents:commit',{method:'POST',headers:{Authorization:'Bearer '+user.idToken,'Content-Type':'application/json'},body:JSON.stringify({writes:[{update:{name:'projects/base-af85d/databases/(default)/documents/users/'+user.localId,...profile},currentDocument:{exists:false},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'},{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]})});
  console.log(JSON.stringify({operation:'create UID profile',status:r.status,error:(await r.json()).error?.status}));
 }
 await call('accounts:sendOobCode',{requestType:'PASSWORD_RESET',email});
})().catch(()=>{console.error('No se pudo completar la prueba real');process.exitCode=1});

