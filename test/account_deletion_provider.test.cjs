const {test}=require('node:test'),assert=require('node:assert/strict'),crypto=require('node:crypto');
process.env.MATCHU_ENV='emulator';
test('provider purge is private, scoped, idempotent and verifies remaining resources',async()=>{
 const cloud=require('cloudinary').v2,{cloudProvider}=require('../server/media.cjs');
 const remove=cloud.api.delete_resources_by_prefix,list=cloud.api.resources,calls=[];let remaining=false;
 cloud.api.delete_resources_by_prefix=async(prefix,options)=>{calls.push({prefix,options});return {deleted:{fixture:'deleted'}};};cloud.api.resources=async()=>({resources:remaining?[{public_id:'only-emulator-fixture'}]:[]});
 try{const p=cloudProvider(),uid='synthetic-only',prefix='matchu/'+crypto.createHash('sha256').update(uid).digest('hex')+'/';await p.purgeAccount(uid,{retainCard:true,retainReports:true});assert.equal(calls.length,1);assert.equal(calls[0].prefix,prefix+'photo/');assert.equal(calls[0].options.type,'authenticated');assert.equal(calls[0].options.resource_type,'image');await p.purgeAccount(uid);assert.deepEqual(calls.slice(1).map(c=>c.prefix),['photo/','card/','reports/'].map(k=>prefix+k));remaining=true;await assert.rejects(()=>p.purgeAccount(uid));}
 finally{cloud.api.delete_resources_by_prefix=remove;cloud.api.resources=list;}
});
