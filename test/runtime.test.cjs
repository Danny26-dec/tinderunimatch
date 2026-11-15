const {test}=require('node:test');const assert=require('node:assert/strict');const fs=require('node:fs');const os=require('node:os');const path=require('node:path');const {runtime,allowedOrigin,validateServiceAccount}=require('../server/runtime.cjs');
test('producción usa puerto público y solo base-af85d; local no cambia',()=>{
 assert.deepEqual(runtime({MATCHU_ENV:'production',PORT:'10000',FIREBASE_PROJECT_ID:'base-af85d'}),{mode:'production',project:'base-af85d',port:10000,host:'0.0.0.0'});
 assert.equal(runtime({}).host,'127.0.0.1');assert.equal(runtime({}).port,8787);
 for(const env of [{MATCHU_ENV:'production',FIREBASE_PROJECT_ID:'otro'},{MATCHU_ENV:'production',PORT:'bad'},{MATCHU_ENV:'production',FIRESTORE_EMULATOR_HOST:'127.0.0.1:8080'}])assert.throws(()=>runtime(env));
});
test('CORS permite Hosting, no orígenes arbitrarios o localhost en producción',()=>{
 for(const origin of ['https://base-af85d.web.app','https://base-af85d.firebaseapp.com'])assert.equal(allowedOrigin(origin,'production'),true);
 for(const origin of ['https://attacker.example','https://base-af85d.web.app.attacker.example','http://localhost:5858'])assert.equal(allowedOrigin(origin,'production'),false);
 assert.equal(allowedOrigin('http://localhost:5858','local'),true);
});
test('credenciales públicas no admiten refresh tokens personales ni otro proyecto',()=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'matchu-runtime-'));const file=path.join(dir,'fixture.json');
 try{assert.throws(()=>validateServiceAccount(undefined));for(const value of [{type:'authorized_user',refresh_token:'fixture-only'},{type:'service_account',project_id:'otro',private_key:'fixture',client_email:'fixture@example.test'}]){fs.writeFileSync(file,JSON.stringify(value));assert.throws(()=>validateServiceAccount(file));}}finally{fs.unlinkSync(file);fs.rmdirSync(dir);}
});
test('producción usa variables privadas y no lee .env.local',()=>{
 const old={...process.env};try{process.env.MATCHU_ENV='production';process.env.CLOUDINARY_CLOUD_NAME=' qa-cloud ';process.env.CLOUDINARY_API_KEY=' qa-key ';process.env.CLOUDINARY_API_SECRET=' qa-secret ';const meta=require('../server/env.cjs').loadLocalEnv();assert.equal(meta.fileRead,false);assert.equal(meta.source,'server-environment');assert.equal(process.env.CLOUDINARY_API_SECRET,'qa-secret');}finally{for(const key of ['MATCHU_ENV','CLOUDINARY_CLOUD_NAME','CLOUDINARY_API_KEY','CLOUDINARY_API_SECRET']){if(old[key]===undefined)delete process.env[key];else process.env[key]=old[key];}}
});
