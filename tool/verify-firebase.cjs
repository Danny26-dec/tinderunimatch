const root = 'C:/Users/lenovo/AppData/Roaming/npm/node_modules/firebase-tools/lib/';
(async () => {
 const {configstore}=require(root+'configstore');
 const token=await require(root+'auth').getAccessToken(configstore.get('tokens').refresh_token, ['https://www.googleapis.com/auth/cloud-platform','https://www.googleapis.com/auth/firebase']);
 async function get(url){const r=await fetch(url,{headers:{Authorization:'Bearer '+token.access_token}});const b=await r.json();console.log(JSON.stringify({url,status:r.status,body: url.includes('identitytoolkit') ? {name:b.name,email:b.signIn?.email,authorizedDomains:b.authorizedDomains} : b},null,2));return b;}
 const release=await get('https://firebaserules.googleapis.com/v1/projects/base-af85d/releases/cloud.firestore');
 if(release.rulesetName) await get('https://firebaserules.googleapis.com/v1/'+release.rulesetName);
 await get('https://identitytoolkit.googleapis.com/admin/v2/projects/base-af85d/config');
 const web = await get('https://firebase.googleapis.com/v1beta1/projects/base-af85d/webApps/1:514466387495:web:bed172408067575e6f2002/config');
 await get('https://firestore.googleapis.com/v1/projects/base-af85d/databases/(default)');
 // A client read against a reserved diagnostic path; never creates data.
 const response = await fetch('https://firestore.googleapis.com/v1/projects/base-af85d/databases/(default)/documents/matchuInfrastructure/connectivity?key='+web.apiKey);
 const result = await response.json();
 console.log(JSON.stringify({check:'Firestore unauthenticated client read',status:response.status,error:result.error?.status}));
 if (response.status !== 403 || result.error?.status !== 'PERMISSION_DENIED') throw new Error('Unexpected Firestore security response');
})().catch(e=>{console.error(e.message);process.exitCode=1;});

