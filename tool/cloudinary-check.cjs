require('../server/env.cjs').loadLocalEnv();
const {cloudProvider}=require('../server/media.cjs');
(async()=>{const provider=cloudProvider();const ready=await provider.ready();console.log(JSON.stringify({provider:'Cloudinary',ready,...provider.diagnostics(),secretsPrinted:false}));if(!ready)process.exitCode=2;})().catch(()=>{console.error('Cloudinary: conexión no comprobada. No se muestran credenciales.');process.exitCode=1});
