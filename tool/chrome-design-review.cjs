// Public visual capture in an isolated browser context. No credentials or user-account data.
const fs=require('node:fs'),crypto=require('node:crypto');
async function connect(url){
 const ws=new WebSocket(url),pending=new Map();let id=0;
 ws.onmessage=e=>{const m=JSON.parse(e.data),p=pending.get(m.id);if(p){pending.delete(m.id);clearTimeout(p.timer);p.resolve(m);}};
 await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
 return {close:()=>ws.close(),call:(method,params={},sessionId)=>new Promise((resolve,reject)=>{const n=++id;pending.set(n,{resolve,timer:setTimeout(()=>{pending.delete(n);reject(Error('Diagnostic timeout'));},10000)});ws.send(JSON.stringify({id:n,method,params,...(sessionId?{sessionId}:{})}));})};
}
const pause=ms=>new Promise(resolve=>setTimeout(resolve,ms));
(async()=>{
 const targetUrl=process.argv[3]??'http://localhost:5858';if(!['http://localhost:5858','https://base-af85d.web.app'].includes(targetUrl))throw Error('Unapproved visual target');
 const port=Number(process.argv[2]),version=await(await fetch('http://127.0.0.1:'+port+'/json/version')).json(),browser=await connect(version.webSocketDebuggerUrl);let context;
 try{
  context=(await browser.call('Target.createBrowserContext',{disposeOnDetach:true})).result?.browserContextId;if(!context)throw Error('No isolated context');
  const target=(await browser.call('Target.createTarget',{url:targetUrl,browserContextId:context})).result.targetId;
  const sessionId=(await browser.call('Target.attachToTarget',{targetId:target,flatten:true})).result.sessionId;
  const call=(m,p)=>browser.call(m,p,sessionId); await call('Page.enable'); await call('Page.bringToFront');
  const evaluate=async expression=>(await call('Runtime.evaluate',{expression,returnByValue:true})).result?.result?.value;
  const ready=async(mode)=>{for(let n=0;n<40;n++){if(await evaluate("Boolean(window.firebase_core&&window.firebase_auth&&document.querySelector('flutter-view'))"+(mode?"&&window.__matchuVisualMode==="+JSON.stringify(mode):''))){await pause(700);return;}await pause(250);}throw Error('Page did not initialize');};
  await ready();
  if(await evaluate("Boolean(window.firebase_auth.getAuth(window.firebase_core.getApp()).currentUser)"))throw Error('Expected public context');
  const hashes=[],preferenceChecks=[];
  fs.mkdirSync('build/visual',{recursive:true});
  for(const mode of ['light','night']){
   // Only the display preference of this temporary context; never touch account storage.
   const preparation=await call('Page.addScriptToEvaluateOnNewDocument',{source:"localStorage.setItem('flutter.darkTheme',"+JSON.stringify(mode==='night'?'true':'false')+");window.__matchuVisualMode="+JSON.stringify(mode)+";"});
   await call('Page.reload',{ignoreCache:true});await ready(mode);
   preferenceChecks.push({mode,stored:await evaluate("localStorage.getItem('flutter.darkTheme')")});
   const capture=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
   if(!capture.result?.data)throw Error('Capture failed');
   const bytes=Buffer.from(capture.result.data,'base64');fs.writeFileSync('build/visual/login-'+mode+'.png',bytes);hashes.push(crypto.createHash('sha256').update(bytes).digest('hex'));
   await call('Page.removeScriptToEvaluateOnNewDocument',{identifier:preparation.result.identifier});
  }
  if(hashes[0]===hashes[1])throw Error('Theme captures are identical');
  console.log(JSON.stringify({target:new URL(targetUrl).origin,publicOnly:true,isolatedContext:true,lightAndDarkCaptured:true,distinctThemes:true,preferenceChecks,formsSubmitted:0,accountPreferencesChanged:false}));
 }finally{if(context)await browser.call('Target.disposeBrowserContext',{browserContextId:context});browser.close();}
})().catch(error=>{console.error('Public visual review incomplete: '+error.message);process.exitCode=1;});



