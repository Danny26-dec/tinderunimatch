const {test,before,after}=require('node:test');const assert=require('node:assert/strict');
const {Firestore,FieldValue}=require('@google-cloud/firestore');const {createSocial,pairId,preferences,publicProfile}=require('../server/social.cjs');
const db=new Firestore({projectId:'demo-matchu'});const social=createSocial({db,F:FieldValue,media:{readPhoto:async()=>Buffer.from('emulator-only')}});
const call=(uid,path,body={})=>social.route('/social/'+path,body,{uid});
const pref={interests:['Arte'],hobbies:['Lectura'],careers:['Medicina'],intentions:['Amistad'],minAge:18,maxAge:40,gender:'Todos',city:''};
before(async()=>{assert.equal(process.env.FIRESTORE_EMULATOR_HOST,'127.0.0.1:8080');for(const uid of ['social-a','social-b','social-c','social-hidden']){await db.doc('users/'+uid).set({status:'active'});await db.doc('profiles/'+uid).set({visible:uid!=='social-hidden',eligible:true,complete:true,verificationStatus:'approved',photos:[{id:'a'.repeat(32)}],age:22,career:'Medicina',displayName:uid});}});
after(async()=>db.terminate());
test('preferencias rechazan Otros, edades inválidas y eliminan duplicados',()=>{assert.throws(()=>preferences({...pref,careers:['Otros']}));assert.throws(()=>preferences({...pref,minAge:17}));assert.deepEqual(preferences({...pref,careers:['Medicina','medicina']}).careers,['medicina']);});
test('preferencias propias persisten y no exponen datos privados',async()=>{await call('social-a','preferences/save',pref);assert.equal((await call('social-a','preferences/get')).preferences.minAge,18);assert.equal(publicProfile('a',{email:'private',dob:'private',photos:[]}).email,undefined);});
test('repetir las mismas preferencias no crea actividad duplicada',async()=>{const uid='preferences-idempotent';await call(uid,'preferences/save',pref);const before=await db.collection('auditLogs').where('actorUid','==',uid).where('action','==','preferences_saved').get();await call(uid,'preferences/save',pref);await call(uid,'preferences/save',pref);const after=await db.collection('auditLogs').where('actorUid','==',uid).where('action','==','preferences_saved').get();assert.equal(before.size,1);assert.equal(after.size,1);});
test('descubrir excluye propio y ocultos; distingue vacío',async()=>{const result=await call('social-a','discover');assert.ok(result.items.some(p=>p.uid==='social-b'));assert.ok(!result.items.some(p=>['social-a','social-hidden'].includes(p.uid)));});
test('Match unilateral queda pendiente y una aceptación crea un solo Match y dos avisos',async()=>{const sent=await call('social-a','vote',{uid:'social-b',kind:'match'}),id=pairId('social-a','social-b');assert.equal(sent.pending,true);assert.equal((await db.doc('matches/'+id).get()).exists,false);assert.equal((await db.doc('notifications/interest_'+id+'_social-b_social-a').get()).get('title'),'¡Le interesas a alguien!');const accepted=await call('social-b','respond',{uid:'social-a',action:'match'});assert.equal(accepted.matched,true);await call('social-b','respond',{uid:'social-a',action:'match'});const notices=await db.collection('notifications').where('type','==','match').where('entityId','==',id).get();assert.equal(notices.size,2);});
test('un reintento ordinario no aplica la recuperación histórica sin revisión',async()=>{
 for(const uid of ['legacy-a','legacy-b']){
  await db.doc('users/'+uid).set({status:'active'});
  await db.doc('profiles/'+uid).set({visible:true,eligible:true,complete:true,verificationStatus:'approved',photos:[{id:'a'.repeat(32)}],displayName:uid});
 }
 for(const [from,to] of [['legacy-a','legacy-b'],['legacy-b','legacy-a']]){
  await db.doc('votes/'+from+'/targets/'+to).set({uid:from,targetUid:to,kind:'like',createdAt:FieldValue.serverTimestamp()});
 }
 const result=await call('legacy-a','vote',{uid:'legacy-b',kind:'match'});
 assert.deepEqual(result,{ok:true,matched:false,matchId:null,existing:true,pending:true});
 assert.equal((await db.doc('matches/'+pairId('legacy-a','legacy-b')).get()).exists,false);
});
test('chat idempotente solo para participantes; bloqueo detiene envío',async()=>{const matchId=pairId('social-a','social-b');const message={matchId,text:'Hola desde emulador',requestId:'emulator_message_0001'};await call('social-a','message',message);await call('social-a','message',message);assert.equal((await db.collection('matches/'+matchId+'/messages').get()).size,1);await assert.rejects(()=>call('social-c','message',{...message,requestId:'emulator_message_0002'}));await call('social-a','block',{uid:'social-b'});await assert.rejects(()=>call('social-b','message',{...message,requestId:'emulator_message_0003'}));assert.equal((await db.doc('matches/'+matchId).get()).data().active,false);await assert.rejects(()=>call('social-b','photo',{uid:'social-a',id:'a'.repeat(32)}));});
test('PASS persiste una vez y excluye candidato; no crea Match',async()=>{await call('social-c','vote',{uid:'social-a',kind:'pass'});await call('social-c','vote',{uid:'social-a',kind:'match'});assert.equal((await db.doc('votes/social-c/targets/social-a').get()).data().kind,'pass');assert.ok(!(await call('social-c','discover')).items.some(p=>p.uid==='social-a'));});

test('HU-38/39: Descubrir muestra coincidencias privadas sin exponer DOB ni cambiar elegibilidad',async()=>{
 for(const uid of ['birthday-a','birthday-b','birthday-c']){await db.doc('users/'+uid).set({status:'active'});await db.doc('profiles/'+uid).set({visible:true,eligible:true,complete:true,verificationStatus:'approved',photos:[{id:'a'.repeat(32)}],age:22,career:'Medicina',displayName:uid});}
 await db.doc('users/birthday-a').update({dob:'2000-05-17'});await db.doc('users/birthday-b').update({dob:'2003-05-17'});await db.doc('users/birthday-c').update({dob:'2001-05-19'});
 for(const uid of ['birthday-a','birthday-b','birthday-c'])await call(uid,'preferences/save',{...pref,showBirthday:true,showZodiac:true});
 const result=await call('birthday-a','discover');const b=result.items.find(p=>p.uid==='birthday-b'),c=result.items.find(p=>p.uid==='birthday-c');assert.ok(b&&c);assert.equal(b.sameBirthday,true);assert.equal(b.sharedZodiac,'Tauro');assert.equal(c.sameBirthday,false);assert.equal(c.sameZodiac,true);assert.equal(b.dob,undefined);assert.ok(!JSON.stringify(result).includes('2003-05-17'));
 await db.doc('users/birthday-b').update({status:'suspended'});assert.ok(!(await call('birthday-a','discover')).items.some(p=>p.uid==='birthday-b'));
});

test('privacidad academica: signo optativo, filtro consentido y edad vigente sin DOB publico',async()=>{
 await db.doc('users/birthday-b').update({status:'active'});await call('birthday-b','preferences/save',{...pref,showBirthday:false,showZodiac:false});
 let r=await call('birthday-a','discover'),b=r.items.find(p=>p.uid==='birthday-b');assert.ok(b);assert.equal(b.zodiac,undefined);assert.equal(b.birthdayDayMonth,undefined);assert.equal(b.sameBirthday,false);assert.equal(b.sameZodiac,false);assert.equal(b.age,require('../server/birth_matches.cjs').ageFromDob('2003-05-17'));
 await call('birthday-a','preferences/save',{...pref,showBirthday:true,showZodiac:true,zodiacSigns:['Tauro']});r=await call('birthday-a','discover');assert.ok(r.items.some(p=>p.uid==='birthday-c'));const privateSign=r.items.find(p=>p.uid==='birthday-b');assert.ok(privateSign);assert.equal(privateSign.zodiac,undefined);assert.ok(r.items.every(p=>p.zodiac===undefined||p.zodiac==='Tauro'));assert.ok(!JSON.stringify(r).includes('2001-05-19'));
 const birth=(await call('birthday-a','preferences/get')).birth;assert.equal(birth.zodiac,'Tauro');assert.equal(birth.dob,undefined);assert.throws(()=>preferences({...pref,zodiacSigns:['Inventado']}));assert.throws(()=>preferences({...pref,showBirthday:'yes'}));
});

test('SUP-S2: carreras academicas filtran y puntuan sin cambiar carrera propia',async()=>{
 for(const [uid,career] of [['academic-own','Arquitectura'],['academic-med','Medicina'],['academic-ing','Ingenieria']]){await db.doc('users/'+uid).set({status:'active',dob:'2000-01-01'});await db.doc('profiles/'+uid).set({visible:true,eligible:true,complete:true,verificationStatus:'approved',photos:[{id:'a'.repeat(32)}],age:25,career,displayName:uid});}
 await call('academic-own','preferences/save',{...pref,careers:['Astronomia']});
 const optional=(await call('academic-own','discover')).items;
 assert.ok(optional.some(p=>p.uid==='legacy-b'));
 assert.ok(optional.every(p=>!p.career));
 await call('academic-own','preferences/save',{...pref,careers:['Medicina','Ingenieria']});const r=await call('academic-own','discover');assert.ok(r.items.some(p=>p.uid==='academic-med'));const ing=r.items.find(p=>p.uid==='academic-ing');assert.ok(ing);assert.equal(ing.compatibility.careerMatch,true);assert.equal((await db.doc('profiles/academic-own').get()).data().career,'Arquitectura');
});
