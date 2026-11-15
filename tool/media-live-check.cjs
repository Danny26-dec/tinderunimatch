// Read-only media checks against existing, authorized uploads. No images/URLs/IDs printed.
const {services}=require('../server/firebase.cjs');
const {cloudProvider,createMediaService}=require('../server/media.cjs');
(async()=>{
 const uid=process.argv[2];if(!uid)throw new Error('UID requerido');
 const {db,FieldValue:F}=services();
 try {
  const provider=cloudProvider(),service=createMediaService({db,F,provider});
  if(!await provider.ready())throw new Error('Proveedor no disponible');
  const p=(await db.doc('profiles/'+uid).get()).data();
  if(!p)throw new Error('Perfil todavía no guardado');
  const assets=[...(p.photos??[]).map(a=>({kind:'photo',asset:a}))];
  if(p.latestVerificationId){const request=(await db.doc('verificationRequests/'+p.latestVerificationId).get()).data();if(request?.asset)assets.push({kind:'card',asset:request.asset});}
  const results=[];
  for(const {kind,asset} of assets){
   const bytes=await provider.read(asset);
   const metadata=await require('sharp')(bytes).metadata();
   const unsigned=require('cloudinary').v2.url(asset.publicId,{resource_type:'image',type:'authenticated',format:'jpg',secure:true,sign_url:false});
   const response=await fetch(unsigned,{signal:AbortSignal.timeout(15000)});
   await response.body?.cancel();
   let foreignDenied=false;
   try { if(kind==='photo')await service.readPhoto('matchu-readonly-unauthorized-check',asset.id);else await service.readCard({uid:'matchu-readonly-unauthorized-check',staff:null},p.latestVerificationId); }
   catch(e){foreignDenied=[403,404].includes(e.status);}
   results.push({kind,privateRead:bytes.length>0&&metadata.format==='jpeg',unsignedHttpStatus:response.status,unsignedDenied:[401,403,404].includes(response.status),foreignDenied});
  }
  const report={project:'base-af85d',readOnly:true,photosStored:p.photos?.length??0,mainSelectionValid:!!p.photos?.some(a=>a.id===p.mainPhotoId),coverSelectionValid:!!p.photos?.some(a=>a.id===p.coverPhotoId),verificationStatus:p.verificationStatus,visible:p.visible===true,results,privateContentPrinted:false};
  console.log(JSON.stringify(report));
  if(!results.length||results.some(r=>!r.privateRead||!r.unsignedDenied||!r.foreignDenied))process.exitCode=1;
 } finally {await db.terminate();}
})().catch(()=>{console.error('Prueba real multimedia incompleta: no se muestran contenido, URL ni credenciales.');process.exitCode=1;});
