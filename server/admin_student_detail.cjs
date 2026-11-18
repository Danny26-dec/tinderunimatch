const value = v => v===null||v===undefined||v===''?'No disponible':
 Array.isArray(v)?(v.join(', ')||'Ninguno'):typeof v==='boolean'?(v?'Sí':'No'):String(v);
const date = v => {
 const d=v?.toDate?.()??(v?new Date(v):null);
 return d&&Number.isFinite(+d)?new Intl.DateTimeFormat('es-BO',{timeZone:'America/La_Paz',
  day:'2-digit',month:'2-digit',year:'numeric',hour:'2-digit',minute:'2-digit',second:'2-digit',hour12:false}).format(d):'No disponible';
};
const states={active:'Activa',pending:'Pendiente',rejected:'Rechazada',suspended:'Suspendida',approved:'Aprobada',
 blocked:'Bloqueada',in_review:'En revisión',resolved:'Resuelta',not_submitted:'Sin solicitud'};
const state=v=>states[v]??value(v);
const actionNames={profile_saved:'Perfil guardado',login_verified:'Inicio de sesión',logout_requested:'Cierre de sesión',
 preferences_saved:'Preferencias guardadas',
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
 const photo=m=>m.photoId?m:null;
 const event=r=>row(value(other(r).name),person(other(r))+'\n'+date(r.date),photo(other(r)));
 const sent=votes.filter(r=>r.kind==='like'&&r.members[0].id===id);
 const received=votes.filter(r=>r.kind==='like'&&r.members[1].id===id);
 const superSent=votes.filter(r=>r.kind==='superlike'&&r.members[0].id===id);
 const superReceived=votes.filter(r=>r.kind==='superlike'&&r.members[1].id===id);
 const sentSignals=votes.filter(r=>['like','superlike'].includes(r.kind)&&r.members[0].id===id);
 const receivedSignals=votes.filter(r=>['like','superlike'].includes(r.kind)&&r.members[1].id===id);
 const signal=r=>row((r.kind==='superlike'?'Superlike · ':'')+value(other(r).name),person(other(r))+'\n'+date(r.date),photo(other(r)));
 const passes=votes.filter(r=>r.kind==='pass'&&r.members[0].id===id);
 const conversations=matches.filter(r=>r.messages>0||r.last);
 const blocks=source.blocks.filter(r=>r.members?.includes(id)).sort((a,b)=>(b.updatedAt?.toMillis()??0)-(a.updatedAt?.toMillis()??0))
  .map(r=>{
   const peer=source.member(r.members.find(v=>v!==id)),owners=r.blockedByUids??[r.blockedBy];
   const relation=r.active===false?(r.blockedBy===id?'Bloqueó originalmente':'Bloqueado originalmente'):
    owners.includes(id)&&owners.includes(peer.id)?'Bloqueo mutuo':owners.includes(id)?'Bloqueó':owners.includes(peer.id)?'Lo bloqueó':'No disponible';
   return row(peer.name,`${value(peer.email)} · ${relation}\nFecha del registro: ${date(r.createdAt)} · ${r.active===false?'Inactivo':'Activo'}\nDesbloqueo: ${date(r.active===false?r.updatedAt:null)}`);
  });
 const verification=ordered(source.reviews.filter(r=>r.student.id===id)).flatMap(r=>entries({
  'Estado de la solicitud':state(r.status),Solicitud:date(r.date),Decisión:date(r.reviewedAt),Administrador:r.reviewer,
  ...(r.status==='rejected'?{'Motivo del rechazo':r.reason}:{}),
 }));
 const report=r=>row(value(other(r).name),`${value(other(r).email)} · ${date(r.date)} · ${state(r.status)}\nMotivo: ${value(r.reason)}\nDescripción: ${value(r.details)}\nResolución: ${value(r.decision)} · ${date(r.resolvedAt??(['resolved','rejected'].includes(r.status)?r.history.at(-1)?.at:null))}\nAdministrador: ${value(r.reviewerName)}`);
 const activities=ordered([
  ...source.audit.filter(a=>a.actorUid===id||a.targetId===id).map(a=>({title:action(a.action),date:a.timestamp?.toDate?.().toISOString(),reason:a.reason})),
  ...source.security.filter(a=>a.actorUid===id&&a.action!=='login_verified').map(a=>({title:action(a.action),date:a.timestamp?.toDate?.().toISOString()})),
  ...source.searches.filter(a=>a.uid===id).map(a=>({title:'Búsqueda',date:a.createdAt?.toDate?.().toISOString(),reason:`${a.candidateCount??'No disponible'} resultados`})),
  ...logins.map(l=>({title:'Inicio de sesión',date:l.date})),
  ...votes.map(r=>({title:r.kind==='pass'?'Pass':r.kind==='like'?'Like':r.kind,date:r.date,reason:value(other(r).name)})),
  ...matches.map(r=>({title:'Match',date:r.date,reason:value(other(r).name)})),
  ...(pref?.updatedAt?[{title:'Última actualización de preferencias guardada',date:pref.updatedAt.toDate?.().toISOString()}]:[]),
 ]);
 const sanctionRows=[
  ...source.actions.filter(a=>a.uid===id&&['suspend','reactivate','block','unblock'].includes(a.action)),
  ...complaints.filter(r=>r.members[1].id===id).flatMap(r=>r.history.filter(h=>['warn','temporary','permanent'].includes(h.action))),
 ];
 if(u.sanction&&!sanctionRows.some(a=>a.action===u.sanction.action&&a.reason===u.sanction.reason))sanctionRows.push(u.sanction);
 const sanctions=sanctionRows.sort((a,b)=>(b.at?.toMillis?.()??0)-(a.at?.toMillis?.()??0)).map(a=>row(action(a.action),[
  value(a.reason),date(a.at),'Administrador: '+value(a.actorName),a.until?'Hasta '+date(a.until):['suspend','permanent','block'].includes(a.action)?'Indefinida':'',
  a.action==='warn'?'Emitida':a.action===u.sanction?.action&&a.reason===u.sanction?.reason?state(s.status):'Histórica',
 ].filter(Boolean).join(' · ')));
 const total=(n,rows)=>[row('Cantidad total',n),...rows];
 const section=(title,rows,empty)=>({title,rows:rows.length?rows:[row('Registro',empty??'No disponible')]});
 const messageCount=matches.reduce((n,r)=>n+r.messages,0);
 const sentMessages=matches.reduce((n,r)=>n+(r.participation.find(m=>m.id===id)?.count??0),0);
 const matched=new Set(matches.map(r=>other(r).id));
 const converted=sent.filter(r=>matched.has(other(r).id)&&matches.some(m=>other(m).id===other(r).id&&m.date&&r.date&&m.date>=r.date)).length;
 const activityDates=new Map();
 for(const event of activities)if(event.date){const day=date(event.date).slice(0,10);activityDates.set(day,(activityDates.get(day)??0)+1);}
 return [
  section('DATOS PERSONALES',[
   ...entries({Nombres:s.firstName,Apellidos:s.lastName,'Correo electrónico':s.email,
    'Fecha de nacimiento':typeof u.dob==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(u.dob)?u.dob.split('-').reverse().join('/'):null,Edad:s.age,Género:s.gender,'Signo zodiacal':s.zodiac,
    Biografía:p.bio,Registro:date(s.date),'Estado de la cuenta':state(s.status)}),
   row('Fotografía de perfil',source.member(id).photoId?'Registrada':'No disponible',source.member(id).photoId?source.member(id):null),
  ]),
  section('DATOS UNIVERSITARIOS',entries({Departamento:s.department,Universidad:s.university,Carrera:s.career,Semestre:p.semester})),
  section('INTERESES',entries({'Cantidad total':pref?.interests?.length??0,Intereses:pref?.interests??[]})),
  section('HOBBIES',entries({'Cantidad total':pref?.hobbies?.length??0,Hobbies:pref?.hobbies??[]})),
  section('PREFERENCIAS',entries({'Género que busca':pref?.gender,'Rango de edad':pref?.minAge!=null&&pref?.maxAge!=null?`${pref.minAge}–${pref.maxAge} años`:null,
   Distancia:pref?.radiusKm!=null?`${pref.radiusKm} km`:pref?.locationConsent===false?'Sin filtro de distancia':null,
   Ciudad:pref?.city,'Signos preferidos':pref?.zodiacSigns,'Intención de conexión':pref?.intentions,
   'Carreras de interés':pref?.careers,'Comparte cumpleaños':pref?.showBirthday,'Comparte signo zodiacal':pref?.showZodiac})),
  section('LIKES ENVIADOS',sentSignals.length?[row('Likes',sent.length),row('Superlikes',superSent.length),...sentSignals.map(signal)]:[],'No tiene Likes enviados.'),
  section('LIKES RECIBIDOS',receivedSignals.length?[row('Likes',received.length),row('Superlikes',superReceived.length),...receivedSignals.map(signal)]:[],'No tiene Likes recibidos.'),
  section('PASS',passes.length?total(passes.length,passes.map(event)):[],'No tiene Pass.'),
  section('MATCHES',matches.length?total(matches.length,matches.map(r=>{
   const peer=other(r),before=e=>e.date&&r.date&&e.date<=r.date&&other(e).id===peer.id;
   return row(value(peer.name),
    `${person(peer)} · Edad: ${value(peer.age)}\nLike enviado: ${date(sentSignals.find(before)?.date)} · Like recibido: ${date(receivedSignals.find(before)?.date)}\nMatch: ${date(r.date)} · ${r.active==null?'Estado no disponible':r.active?'Activo':'Inactivo'}\nConversación: ${r.messages||r.last?'Sí':'Sin registro'} · Inició: ${value(r.startedBy)} · Fin del Match: ${date(r.end)}`,photo(peer));
  })):[],'No tiene Matches.'),
  section('MENSAJES Y CONVERSACIONES',[
   ...entries({Conversaciones:conversations.length||'No tiene conversaciones.','Mensajes enviados':sentMessages,
    'Mensajes recibidos':messageCount-sentMessages,'Mensajes registrados':messageCount||'No tiene mensajes registrados.'}),
   ...[...conversations].sort((a,b)=>String(b.last??'').localeCompare(String(a.last??''))).map(r=>{
    const sent=r.participation.find(m=>m.id===id)?.count??0, received=r.messages-sent;
    const counts=r.messages?`Enviados: ${sent} · Recibidos: ${received} · Total: ${r.messages} · Participación: ${(100*sent/r.messages).toFixed(1)} % / ${(100*received/r.messages).toFixed(1)} %`:'Cantidades y participación: No disponible';
    const peer=other(r);
    return row(value(peer.name),`${person(peer)}\nInició: ${value(r.startedBy)} · Primer mensaje: ${date(r.start)}\n${counts}\nÚltimo mensaje: ${date(r.last)} · Estado del Match: ${r.active==null?'No disponible':r.active?'Activo':'Inactivo'}`,photo(peer));
   }),
  ]),
  section('DENUNCIAS REALIZADAS',complaints.filter(r=>r.members[0].id===id).map(report),'No tiene denuncias realizadas.'),
  section('DENUNCIAS RECIBIDAS',complaints.filter(r=>r.members[1].id===id).map(report),'No tiene denuncias recibidas.'),
  section('BLOQUEOS',blocks,'No tiene usuarios bloqueados registrados.'),
  section('VERIFICACIÓN',[row('Estado actual',state(p.verificationStatus)),...(verification.length?verification:[row('Historial','No disponible')])]),
  section('HISTORIAL DE ACCESOS Y ACTIVIDAD',[
   row('Registro',date(s.date)),row('Último acceso',date(logins[0]?.date)),
   ...activities.map(a=>row(a.title,[date(a.date),a.reason].filter(Boolean).join(' · '))),
  ]),
  section('SANCIONES',sanctions,'No tiene sanciones registradas.'),
  section('ESTADÍSTICAS INDIVIDUALES',[
   ...entries({'Likes enviados':sent.length,'Likes recibidos':received.length,'Superlikes enviados':superSent.length,'Superlikes recibidos':superReceived.length,Pass:passes.length,Matches:matches.length,
    'Likes enviados con Match':sent.length?`${converted} de ${sent.length} (${(100*converted/sent.length).toFixed(1)} %)`:'No disponible',
    Conversaciones:conversations.length,'Mensajes enviados':sentMessages,'Mensajes recibidos':messageCount-sentMessages,
    'Denuncias realizadas':complaints.filter(r=>r.members[0].id===id).length,'Denuncias recibidas':complaints.filter(r=>r.members[1].id===id).length,
    Bloqueos:blocks.length,Sanciones:sanctions.length}),
   ...[...activityDates].map(([day,count])=>row('Actividad del '+day,count)),
  ]),
 ];
}

module.exports={studentSections};
