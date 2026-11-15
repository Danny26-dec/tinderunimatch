// Diagnose only localhost:5858. Never read cookies, storage, credentials or user data.
const safe=value=>String(value).replace(/https?:\/\/[^\s"')]+/g,url=>{try{const u=new URL(url);return u.origin+u.pathname;}catch{return '[URL]';}}).replace(/\b[A-Za-z0-9_-]{40,}\b/g,'[valor omitido]').slice(0,700);
async function inspect(port){
 const pages=await (await fetch('http://127.0.0.1:'+port+'/json/list',{signal:AbortSignal.timeout(1500)})).json();
 for(const page of pages.filter(p=>p.type==='page'&&/^http:\/\/(localhost|127\.0\.0\.1):5858\/?(?:[?#].*)?$/.test(p.url))){
  const socket=new WebSocket(page.webSocketDebuggerUrl);let seq=0;const pending=new Map(),events=[];
  socket.onmessage=event=>{const msg=JSON.parse(event.data);if(msg.id){const task=pending.get(msg.id);if(task){pending.delete(msg.id);task.resolve(msg);}}
   else if(msg.method==='Runtime.exceptionThrown')events.push({event:'exception',message:safe(msg.params.exceptionDetails.exception?.description??msg.params.exceptionDetails.text)});
   else if(msg.method==='Runtime.consoleAPICalled'&&['error','warning'].includes(msg.params.type))events.push({event:msg.params.type,message:safe(msg.params.args.map(a=>a.value??a.description??'').join(' '))});
   else if(msg.method==='Log.entryAdded'&&msg.params.entry.level==='error')events.push({event:'browser-error',message:safe(msg.params.entry.text),resource:safe(msg.params.entry.url??'')});
  };
  await new Promise((resolve,reject)=>{socket.onopen=resolve;socket.onerror=reject;setTimeout(()=>reject(Error('WS timeout')),2500);});
  const call=(method,params={})=>new Promise((resolve,reject)=>{const id=++seq;pending.set(id,{resolve});socket.send(JSON.stringify({id,method,params}));setTimeout(()=>{if(pending.delete(id))reject(Error('CDP timeout'));},3000);});
  if(process.argv.includes('--reload')){await call('Page.enable');await call('Page.reload',{ignoreCache:true});await new Promise(resolve=>setTimeout(resolve,2000));}
  await call('Runtime.enable');
  await call('Log.enable');
  const state=await call('Runtime.evaluate',{expression:"JSON.stringify({ready:document.readyState,matchuTitle:document.title==='MatchU',canvasCount:document.querySelectorAll('canvas').length,flutterViews:document.querySelectorAll('flutter-view').length,firebaseCore:typeof window.firebase_core==='object',firebaseAuth:typeof window.firebase_auth==='object',firebaseStore:typeof window.firebase_firestore==='object',flutterLoader:!!window._flutter?.loader,devEmbedder:!!window.dartDevEmbedder,scripts:[...document.scripts].map(s=>s.src).filter(s=>/main.dart.js|bootstrap|canvaskit|firebase-app/.test(s)).map(s=>new URL(s).pathname),resources:performance.getEntriesByType('resource').filter(e=>/flutter_bootstrap|main.dart.js|bootstrap|canvaskit|firebase-(app|auth|firestore)/.test(e.name)).map(e=>({path:new URL(e.name).pathname,status:e.responseStatus}))})",returnByValue:true});
  const metadata=JSON.parse(state.result?.result?.value??'{}');
  if(process.argv.includes('--capture')){
   const auth=await call('Runtime.evaluate',{expression:"Boolean(window.firebase_core&&window.firebase_auth&&window.firebase_auth.getAuth(window.firebase_core.getApp()).currentUser)",returnByValue:true});
   metadata.signedIn=auth.result?.result?.value===true;
   const capture=await call('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});
   if(capture.result?.data){const bytes=Buffer.from(capture.result.data,'base64'),sharp=require('sharp'),stats=await sharp(bytes).stats();metadata.nonBlankPixels=stats.channels.some(c=>c.stdev>5);
    if(!metadata.signedIn){const fs=require('node:fs');fs.mkdirSync('build/startup',{recursive:true});fs.writeFileSync('build/startup/chrome-5858.png',bytes);metadata.publicScreenshot='build/startup/chrome-5858.png';}
   }
  }
  console.log(JSON.stringify({debugPort:port,target:'localhost:5858',state:metadata,consoleErrors:events}));socket.close();
 }
}
Promise.allSettled(process.argv.slice(2).filter(a=>/^\d+$/.test(a)).map(Number).map(inspect)).then(results=>{const failures=results.filter(r=>r.status==='rejected').length;if(failures)console.log(JSON.stringify({unavailableDebugEndpoints:failures}));});

