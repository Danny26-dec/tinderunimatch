const {test,after}=require('node:test');const assert=require('node:assert/strict');process.env.MATCHU_ENV='emulator';const {services}=require('../server/firebase.cjs');const {db,FieldValue:F}=services();const {reviewVerification}=require('../server/verifications.cjs');
after(()=>db.terminate());
test('revisión concurrente produce una decisión, notificación y auditoría',async()=>{
 await db.doc('profiles/verification-test').set({complete:true,photos:['only-emulator-fixture'],visible:false,latestVerificationId:'review-concurrent'});await db.doc('verificationRequests/review-concurrent').set({uid:'verification-test',status:'pending',assetPath:'only-emulator-fixture'});
 const results=await Promise.allSettled([reviewVerification(db,F,{actorUid:'reviewer-a',id:'review-concurrent',status:'approved',targetEmailVerified:true}),reviewVerification(db,F,{actorUid:'reviewer-b',id:'review-concurrent',status:'rejected',reason:'Evidencia ilegible',targetEmailVerified:true})]);
 assert.equal(results.filter(r=>r.status==='fulfilled').length,1);assert.equal(results.filter(r=>r.status==='rejected').length,1);assert.equal((await db.doc('notifications/review-concurrent_review').get()).exists,true);
 assert.equal((await db.collection('auditLogs').where('targetId','==','review-concurrent').get()).size,1);
});
test('rechazo exige motivo y no deja perfil elegible',async()=>{
 await db.doc('profiles/rejected-test').set({complete:true,photos:['only-emulator-fixture'],visible:true});await db.doc('verificationRequests/review-rejected').set({uid:'rejected-test',status:'pending'});
 await assert.rejects(reviewVerification(db,F,{actorUid:'reviewer',id:'review-rejected',status:'rejected',reason:'',targetEmailVerified:true}));
 await reviewVerification(db,F,{actorUid:'reviewer',id:'review-rejected',status:'rejected',reason:'Documento ilegible',targetEmailVerified:true});assert.equal((await db.doc('profiles/rejected-test').get()).data().visible,false);assert.equal((await db.doc('notifications/review-rejected_review').get()).data().body,'Documento ilegible');
});
