const {initializeApp}=require('firebase-admin/app');
const {getAuth}=require('firebase-admin/auth');
const {FieldValue,Timestamp}=require('firebase-admin/firestore');
const cli='C:/Users/lenovo/AppData/Roaming/npm/node_modules/firebase-tools/lib/';
function services(){
 if(process.env.MATCHU_ENV==='emulator'){
  if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8080'||process.env.FIREBASE_AUTH_EMULATOR_HOST!=='127.0.0.1:9099')throw new Error('Emuladores locales obligatorios');
  const {Firestore}=require('@google-cloud/firestore');const app=initializeApp({projectId:'demo-matchu'});return {auth:getAuth(app),db:new Firestore({projectId:'demo-matchu'}),FieldValue,Timestamp};
 }
 const {configstore}=require(cli+'configstore');
 const credential={getAccessToken:async()=>{const t=await require(cli+'auth').getAccessToken(configstore.get('tokens').refresh_token,['https://www.googleapis.com/auth/cloud-platform','https://www.googleapis.com/auth/firebase']);return {access_token:t.access_token,expires_in:3600};}};
 const app=initializeApp({projectId:'base-af85d',credential});

 const api=require(cli+'api');


 const {Firestore}=require('@google-cloud/firestore');
 const db=new Firestore({projectId:'base-af85d',credentials:{type:'authorized_user',client_id:api.clientId(),client_secret:api.clientSecret(),refresh_token:configstore.get('tokens').refresh_token}});
 return {auth:getAuth(app),db,FieldValue,Timestamp};
}
module.exports={services};




