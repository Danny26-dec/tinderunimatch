require('../server/env.cjs').loadLocalEnv();
const {cloudProvider}=require('../server/media.cjs');
(async()=>{const p=cloudProvider();if(!await p.ready())throw new Error();const usage=await require('cloudinary').v2.api.usage({timeout:10000});console.log(JSON.stringify({provider:'Cloudinary',plan:typeof usage.plan==='string'?usage.plan:'not-reported',planChanged:false,secretsPrinted:false}));})().catch(()=>{console.error('No se pudo comprobar el plan de Cloudinary; no se modificó.');process.exitCode=1});
