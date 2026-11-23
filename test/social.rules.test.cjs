const {test,before,after}=require('node:test');const fs=require('fs');const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');const {doc,setDoc,getDoc,collection,getDocs,query,where,limit,orderBy}=require('firebase/firestore');let env;
before(async()=>{env=await initializeTestEnvironment({projectId:'demo-matchu',firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();for(const uid of ['ra','rb','outsider'])await setDoc(doc(db,'users/'+uid),{status:'active'});await setDoc(doc(db,'matches/rules-match'),{members:['ra','rb'],active:true});await setDoc(doc(db,'matches/rules-match/messages/m'),{senderUid:'ra',text:'emulator',createdAt:new Date()});});});after(async()=>env.cleanup());
const db=uid=>env.authenticatedContext(uid,{email_verified:true}).firestore();
test('solo participantes leen matches y mensajes; nadie escribe directamente',async()=>{await assertSucceeds(getDoc(doc(db('ra'),'matches/rules-match')));await assertFails(getDoc(doc(db('outsider'),'matches/rules-match')));await assertSucceeds(getDocs(query(collection(db('ra'),'matches/rules-match/messages'),orderBy('createdAt'),limit(100))));await assertFails(getDocs(query(collection(db('outsider'),'matches/rules-match/messages'),limit(100))));await assertFails(setDoc(doc(db('ra'),'matches/rules-match/messages/forged'),{text:'forged'}));await assertSucceeds(getDocs(query(collection(db('ra'),'matches'),where('members','array-contains','ra'),limit(50))));});
test('bloqueo revoca lectura de mensajes y preferencias ajenas son privadas',async()=>{await env.withSecurityRulesDisabled(async c=>{await setDoc(doc(c.firestore(),'socialBlocks/rules-match'),{members:['ra','rb']});await setDoc(doc(c.firestore(),'preferences/ra'),{minAge:18});});await assertFails(getDocs(query(collection(db('ra'),'matches/rules-match/messages'),limit(100))));await assertSucceeds(getDoc(doc(db('ra'),'preferences/ra')));await assertFails(getDoc(doc(db('rb'),'preferences/ra')));await assertFails(setDoc(doc(db('ra'),'preferences/ra'),{minAge:1}));});
test('la cola de celebraciones es privada, acotada y solo el servidor escribe',async()=>{
 const path='matchCelebrations/ra/pending/rules-match';
 await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),path),{createdAt:new Date()}));
 await assertSucceeds(getDoc(doc(db('ra'),path)));
 await assertSucceeds(getDocs(query(collection(db('ra'),'matchCelebrations/ra/pending'),limit(25))));
 await assertFails(getDocs(collection(db('ra'),'matchCelebrations/ra/pending')));
 await assertFails(getDoc(doc(db('rb'),path)));
 await assertFails(getDocs(query(collection(db('rb'),'matchCelebrations/ra/pending'),limit(25))));
 await assertFails(setDoc(doc(db('ra'),path),{createdAt:new Date()}));
});
test('el punto de chats por destinatario solo se lee desde su propia cuenta y el servidor lo escribe',async()=>{
 const path='chatUnread/ra/conversations/rules-match';
 await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),path),{latestAt:new Date()}));
 await assertSucceeds(getDocs(query(collection(db('ra'),'chatUnread/ra/conversations'),limit(1))));
 await assertFails(getDoc(doc(db('rb'),path)));
 await assertFails(getDocs(query(collection(db('rb'),'chatUnread/ra/conversations'),limit(1))));
 await assertFails(setDoc(doc(db('ra'),path),{latestAt:new Date()}));
});
