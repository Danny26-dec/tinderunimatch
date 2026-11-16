// No tokens or private data are sent. A health response alone is not authenticated E2E proof.
const assert=require('node:assert/strict');
(async()=>{
 const base=new URL(process.argv[2]);assert.equal(base.protocol,'https:');assert.ok(!['localhost','127.0.0.1','[::1]'].includes(base.hostname));assert.ok(!base.username&&!base.password&&!base.search&&!base.hash);
 const endpoint=p=>new URL(p,base).href;const origin='https://base-af85d.web.app';
 const health=await fetch(endpoint('/healthz'),{headers:{Origin:origin},signal:AbortSignal.timeout(90000)});const metadata=await health.json();assert.equal(health.status,200);assert.equal(metadata.project,'base-af85d');assert.equal(metadata.service,'MatchU');if(process.argv[3])assert.ok(metadata.features?.includes(process.argv[3]),'Backend pendiente de desplegar');assert.equal(health.headers.get('access-control-allow-origin'),origin);
 const preflight=await fetch(endpoint('/session'),{method:'OPTIONS',headers:{Origin:origin,'Access-Control-Request-Method':'POST','Access-Control-Request-Headers':'authorization,content-type'}});assert.equal(preflight.status,204);assert.equal(preflight.headers.get('access-control-allow-origin'),origin);
 const guest=await fetch(endpoint('/session'),{method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}'});assert.equal(guest.status,401);
 const foreign=await fetch(endpoint('/session'),{method:'OPTIONS',headers:{Origin:'https://untrusted.example','Access-Control-Request-Method':'POST'}});assert.equal(foreign.status,403);
 console.log(JSON.stringify({backend:base.origin,project:'base-af85d',health:true,hostingCors:true,guestDenied:true,foreignOriginDenied:true,authenticatedCrossDeviceTest:'pending',secretsSent:false}));
})().catch(()=>{console.error('La comprobación pública no pasó. Revisar URL, health, CORS y autenticación sin compartir secretos.');process.exitCode=1});
