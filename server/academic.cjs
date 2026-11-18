const {check}=require('./policy.cjs');

async function academicSelection(tx, db, body, previous) {
 const {departmentId, universityId, careerId}=body;
 if (departmentId === undefined && universityId === undefined && careerId === undefined) {
  check(!previous.universityId || (body.university === previous.university &&
   body.career === (previous.career ?? previous.careerLabel)), 'Selecciona los datos del catálogo académico.', 400);
  return {};
 }
 const valid = id => typeof id === 'string' && /^[a-z0-9-]{1,100}$/.test(id);
 check(valid(departmentId) && valid(universityId) && (careerId === null || valid(careerId)),
  'Selecciona un departamento y una universidad.', 400);
 const catalog = db.collection('academicCatalog');
 const scope = universityId+'--'+departmentId;
 const [department, university, offering] = await tx.getAll(
  catalog.doc('department--'+departmentId), catalog.doc('university--'+universityId),
  catalog.doc('offering--'+scope));
 const uni=university.data();
 check(department.data()?.enabled && uni?.enabled && Array.isArray(uni.locations?.[departmentId]),
  'La universidad no tiene una sede disponible en ese departamento.', 400);
 const offer=offering.data();
 const programs=offer?.enabled ? offer.careers ?? {} : {};
 const program=careerId === null ? null : programs[careerId];
 check(careerId === null ? Object.keys(programs).length === 0 : typeof program === 'string',
  'Selecciona una carrera de esta sede.', 400);
 const sameUniversity = previous.universityId === universityId && previous.departmentId === departmentId;
 const oldCareer=previous.career ?? previous.careerLabel;
 const career=program ?? (sameUniversity ? oldCareer ?? '' : '');
 return {departmentId, universityId, careerId, department:department.data().label,
  ...(!previous.universityId && previous.university ? {legacyUniversity:previous.university} : {}),
  ...(!previous.careerId && oldCareer && !previous.legacyCareer ? {legacyCareer:oldCareer} : {}),
  university:uni.label, career, careerLabel:career};
}

module.exports={academicSelection};
