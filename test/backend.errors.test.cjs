const {test}=require('node:test');const assert=require('node:assert/strict');const {classifyError}=require('../server/errors.cjs');
test('códigos numéricos de Firestore no rompen el manejador ni exponen errores internos',()=>{
 const result=classifyError({code:9,message:'INTERNAL_PRIVATE_PROVIDER_DATA'});assert.equal(result.status,500);assert.equal(result.code,9);assert.equal(result.message,'No se pudo completar la operación');
 assert.equal(classifyError({code:'auth/id-token-expired'}).status,401);
 assert.equal(classifyError({status:409,message:'La solicitud ya fue revisada'}).status,409);
});
