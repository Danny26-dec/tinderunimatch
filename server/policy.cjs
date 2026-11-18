const crypto=require('node:crypto');
const careers=['Medicina','Arquitectura','Filosofía','Derecho','Psicología','Ingeniería de Sistemas','Ingeniería Civil','Ingeniería Industrial','Enfermería','Odontología','Bioquímica y Farmacia','Administración','Veterinaria','Nutrición','Fisioterapia','Otros'];
const permissions=['categories','verifications','team','audit','security','reports','users','dashboard','operationalReports'];
function check(ok,message='Operación no autorizada',status=403){if(!ok){const e=new Error(message);e.status=status;throw e;}}
function staffRole(role){return role==='superadministrador'?'administrador':role;}
function fullAdministration(staff){return staff?.active===true && staffRole(staff.role)==='administrador' && (staff.owner===true||staff.fullAdministration===true||staff.role==='superadministrador');}
function can(staff,permission){return staff?.active===true && staffRole(staff.role)==='administrador' && (fullAdministration(staff)||staff.permissions?.includes(permission));}
function staffInput(body){check(body.role==='administrador','Rol inválido',400);check(Array.isArray(body.permissions)&&body.permissions.every(p=>permissions.includes(p)),'Permisos inválidos',400);return {role:body.role,permissions:[...new Set(body.permissions)]};}
function categoryId(type,label){return type+'_'+crypto.createHash('sha256').update(label.normalize('NFKD').replace(/[\u0300-\u036f]/g,'').trim().toLowerCase()).digest('hex').slice(0,24);}
function profileInput(b,now=new Date()){
 const text=(key,min,max)=>{check(typeof b[key]==='string'&&b[key].trim().length>=min&&b[key].trim().length<=max,'Revisa '+({firstName:'el nombre',lastName:'el apellido',city:'la ciudad',bio:'la biografía'}[key]??key),400);return b[key].trim();};
 const firstName=text('firstName',2,60),lastName=text('lastName',2,80),bio=text('bio',1,1000);
 const location=b.city===undefined?{}:{city:text('city',2,100)};
 check(/^\d{4}-\d{2}-\d{2}$/.test(b.dob),'Fecha inválida',400);const dob=new Date(b.dob+'T00:00:00Z');check(!Number.isNaN(+dob)&&dob.toISOString().slice(0,10)===b.dob,'Fecha inválida',400);
 const local=Object.fromEntries(new Intl.DateTimeFormat('en-CA',{timeZone:'America/La_Paz',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(now).map(p=>[p.type,p.value]));const year=Number(local.year),month=Number(local.month)-1,day=Number(local.day);let age=year-dob.getUTCFullYear();if(month<dob.getUTCMonth()||(month===dob.getUTCMonth()&&day<dob.getUTCDate()))age--;
 check(age>=18,'Debes tener al menos 18 años',400);check(['Mujer','Hombre','Prefiero no decirlo'].includes(b.gender),'Género inválido',400);
 check(Number.isInteger(b.semester)&&b.semester>=1&&b.semester<=20,'Semestre inválido',400);
 if(b.university!==undefined)check(typeof b.university==='string'&&b.university.trim().length<=120,'Universidad inválida.',400);
 if(b.departmentId!==undefined)return {firstName,lastName,...location,bio,dob:b.dob,age,gender:b.gender,semester:b.semester};
 const career=text('career',2,100).replace(/\s+/g,' ');check(career.toLocaleLowerCase('es')!=='otros'&&!/[\r\n]/.test(b.career),'Escribe una sola carrera propia, sin utilizar Otros',400);
 return {firstName,lastName,...location,bio,dob:b.dob,age,gender:b.gender,semester:b.semester,career,careerLabel:career,...(b.university===undefined?{}:{university:b.university.trim()})};
}
module.exports={check,can,fullAdministration,staffRole,staffInput,categoryId,profileInput,careers,permissions};


