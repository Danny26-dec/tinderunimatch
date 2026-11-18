const value = v => v===null||v===undefined||v===''?'No disponible':
 Array.isArray(v)?(v.join(', ')||'Ninguno'):typeof v==='boolean'?(v?'Sí':'No'):String(v);
const date = v => {
 const d=v?.toDate?.()??(v?new Date(v):null);
 return d&&Number.isFinite(+d)?d.toLocaleString('es-BO',{timeZone:'America/La_Paz'}):'No disponible';
};
const states={active:'Activa',pending:'Pendiente',rejected:'Rechazada',suspended:'Suspendida',approved:'Aprobada',
 blocked:'Bloqueada',in_review:'En revisión',resolved:'Resuelta',not_submitted:'Sin solicitud'};
const state=v=>states[v]??value(v);
const actionNames={profile_saved:'Perfil guardado',login_verified:'Inicio de sesión',logout_requested:'Cierre de sesión',
 suspend:'Suspensión',reactivate:'Reactivación',temporary:'Suspensión temporal',permanent:'Suspensión permanente',
 warn:'Advertencia',block:'Bloqueo administrativo',unblock:'Retiro de bloqueo',card_submitted:'Carnet enviado'};
const action=v=>actionNames[v]??value(v).replaceAll('_',' ');
const row=(label,v,photo)=>({label,value:value(v),...(photo?{photo}:{})});
const entries=values=>Object.entries(values).map(([label,v])=>row(label,v));
const ordered=rows=>rows.sort((a,b)=>String(b.date??'').localeCompare(String(a.date??'')));

function studentSections(source,detail,u,p,pref){
 const {student:s,votes,matches,complaints,logins}=detail;
 const id=s.id,other=r=>r.members.find(m=>m.id!==id)??{};
 const person=m=>[m.email,m.university,m.career].map(value).join(' · ');
 const event=r=>row(value(other(r).name),person(other(r))+'\n'+date(r.date));
 const sent=votes.filter(r=>r.kind==='like'&&r.members[0].id===id);
 const received=votes.filter(r=>r.kind==='like'&&r.members[1].id===id);
 const passes=votes.filter(r=>r.kind==='pass'&&r.members[0].id===id);
 const conversations=matches.filter(r=>r.messages>0||r.last);
 const blocks=source.blocks.filter(r=>(r.blockedByUids??[r.blockedBy]).includes(id))
  .map(r=>row(source.member(r.members?.find(v=>v!==id)).name,`Fecha: ${date(r.createdAt)} · ${r.active===false?'Inactivo':'Activo'}`));
 const verification=ordered(source.reviews.filter(r=>r.student.id===id)).flatMap(r=>entries({
  'Estado de la solicitud':state(r.status),Solicitud:date(r.date),Decisión:date(r.reviewedAt),
  ...(r.status==='rejected'?{'Motivo del rechazo':r.reason}:{}),
 }));
 const report=r=>row(value(other(r).name),[r.reason,date(r.date),state(r.status),'Resolución: '+value(r.decision)].map(value).join(' · '));
 const activities=ordered([
  ...source.audit.filter(a=>a.actorUid===id||a.targetId===id).map(a=>({title:action(a.action),date:a.timestamp?.toDate?.().toISOString(),reason:a.reason})),
  ...source.security.filter(a=>a.actorUid===id&&a.action!=='login_verified').map(a=>({title:action(a.action),date:a.timestamp?.toDate?.().toISOString()})),
  ...source.searches.filter(a=>a.uid===id).map(a=>({title:'Búsqueda',date:a.createdAt?.toDate?.().toISOString(),reason:`${a.candidateCount??'No disponible'} resultados`})),
 ]);
 const sanctionRows=[
  ...source.actions.filter(a=>a.uid===id&&['suspend','reactivate','block','unblock'].includes(a.action)),
  ...complaints.filter(r=>r.members[1].id===id).flatMap(r=>r.history.filter(h=>['warn','temporary','permanent'].includes(h.action))),
 ];
 if(u.sanction&&!sanctionRows.some(a=>a.action===u.sanction.action&&a.reason===u.sanction.reason))sanctionRows.push(u.sanction);
 const sanctions=sanctionRows.map(a=>row(action(a.action),[
  value(a.reason),date(a.at),a.until?'Hasta '+date(a.until):['suspend','permanent','block'].includes(a.action)?'Indefinida':'',
  a.action==='warn'?'Emitida':a.action===u.sanction?.action&&a.reason===u.sanction?.reason?state(s.status):'Histórica',
 ].filter(Boolean).join(' · ')));
 const total=(n,rows)=>[row('Cantidad total',n),...rows];
 const section=(title,rows,empty)=>({title,rows:rows.length?rows:[row('Registro',empty??'No disponible')]});
 const messageCount=matches.reduce((n,r)=>n+r.messages,0);
 const sentMessages=matches.reduce((n,r)=>n+(r.participation.find(m=>m.id===id)?.count??0),0);
 return [
  section('DATOS PERSONALES',[
   ...entries({Nombres:s.firstName,Apellidos:s.lastName,'Correo electrónico':s.email,
    'Fecha de nacimiento':u.dob,Edad:s.age,Género:s.gender,'Signo zodiacal':s.zodiac,
    Biografía:p.bio,Registro:date(s.date),'Estado de la cuenta':state(s.status)}),
   row('Fotografía de perfil',source.member(id).photoId?'Registrada':'No disponible',source.member(id).photoId?source.member(id):null),
  ]),
  section('DATOS UNIVERSITARIOS',entries({Departamento:s.department,Universidad:s.university,Carrera:s.career,Semestre:p.semester})),
  section('INTERESES Y HOBBIES',entries({Intereses:pref?.interests??[],Hobbies:pref?.hobbies??[]})),
  section('PREFERENCIAS',entries({'Género que busca':pref?.gender,'Rango de edad':pref?.minAge!=null&&pref?.maxAge!=null?`${pref.minAge}–${pref.maxAge} años`:null,
   Distancia:pref?.radiusKm!=null?`${pref.radiusKm} km`:pref?.locationConsent===false?'Sin filtro de distancia':null,
   Ciudad:pref?.city,'Signos preferidos':pref?.zodiacSigns,'Intención de conexión':pref?.intentions,
   'Carreras de interés':pref?.careers,'Comparte cumpleaños':pref?.showBirthday,'Comparte signo zodiacal':pref?.showZodiac})),
  section('LIKES ENVIADOS',sent.length?total(sent.length,sent.map(event)):[],'No tiene Likes enviados.'),
  section('LIKES RECIBIDOS',received.length?total(received.length,received.map(event)):[],'No tiene Likes recibidos.'),
  section('PASS',passes.length?total(passes.length,passes.map(r=>row(value(other(r).name),date(r.date)))):[],'No tiene Pass.'),
  section('MATCHES',matches.length?total(matches.length,matches.map(r=>row(value(other(r).name),
   `${person(other(r))}\n${date(r.date)} · ${r.active==null?'Estado no disponible':r.active?'Activo':'Inactivo'} · ${r.messages||r.last?'Con conversación':'Sin conversación registrada'}`,other(r).photoId?other(r):null))):[],'No tiene Matches.'),
  section('MENSAJES Y CONVERSACIONES',[
   ...entries({Conversaciones:conversations.length||'No tiene conversaciones.','Mensajes enviados':sentMessages,
    'Mensajes recibidos':messageCount-sentMessages,'Mensajes registrados':messageCount||'No tiene mensajes registrados.'}),
   ...conversations.map(r=>{
    const sent=r.participation.find(m=>m.id===id)?.count??0, received=r.messages-sent;
    const counts=r.messages?`Enviados: ${sent} · Recibidos: ${received} · Total: ${r.messages} · Participación: ${(100*sent/r.messages).toFixed(1)} % / ${(100*received/r.messages).toFixed(1)} %`:'Cantidades y participación: No disponible';
    return row(value(other(r).name),`Inicio: ${date(r.start)}\n${counts}\nÚltima actividad: ${date(r.last)}`);
   }),
  ]),
  section('DENUNCIAS REALIZADAS',complaints.filter(r=>r.members[0].id===id).map(report),'No tiene denuncias realizadas.'),
  section('DENUNCIAS RECIBIDAS',complaints.filter(r=>r.members[1].id===id).map(report),'No tiene denuncias recibidas.'),
  section('BLOQUEOS',blocks,'No tiene usuarios bloqueados registrados.'),
  section('VERIFICACIÓN',[row('Estado actual',state(p.verificationStatus)),...(verification.length?verification:[row('Historial','No disponible')])]),
  section('HISTORIAL DE ACCESOS Y ACTIVIDAD',[
   row('Registro',date(s.date)),row('Último acceso',date(logins[0]?.date)),
   ...logins.map(l=>row('Inicio de sesión',date(l.date))),
   ...activities.map(a=>row(a.title,[date(a.date),a.reason].filter(Boolean).join(' · '))),
  ]),
  section('SANCIONES',sanctions,'No tiene sanciones registradas.'),
 ];
}

module.exports={studentSections};
