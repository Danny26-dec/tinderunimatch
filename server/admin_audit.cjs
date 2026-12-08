const labels = {
  university_created: 'Agregó una universidad', university_updated: 'Actualizó una universidad',
  department_created: 'Agregó un departamento', department_updated: 'Actualizó un departamento',
  career_created: 'Agregó una carrera', career_updated: 'Actualizó una carrera',
  category_created: 'Agregó una categoría', category_updated: 'Actualizó una categoría',
  interest_created: 'Agregó un interés', interest_updated: 'Actualizó un interés',
  categories_seeded: 'Inicializó el catálogo de categorías', category_saved: 'Guardó una categoría',
  official_categories_seeded: 'Incorporó las categorías oficiales al catálogo',
  sprint2_categories_seeded: 'Incorporó intereses y hobbies al catálogo',
  verification_approved: 'Aprobó una solicitud de verificación',
  verification_rejected: 'Rechazó una solicitud de verificación',
  account_suspend: 'Suspendió una cuenta', account_suspended: 'Suspendió una cuenta',
  account_reactivate: 'Reactivó una cuenta', account_block: 'Bloqueó una cuenta',
  account_unblock: 'Retiró el bloqueo de una cuenta', account_deleted: 'Eliminó su cuenta',
  report_submitted: 'Envió una denuncia', report_review: 'Puso una denuncia en revisión',
  report_review_started: 'Inició la revisión de una denuncia', report_resolved: 'Resolvió una denuncia',
  report_warn: 'Emitió una advertencia', report_reject: 'Rechazó una denuncia',
  report_permanent: 'Aplicó una suspensión permanente', report_temporary: 'Aplicó una suspensión temporal',
  report_generated: 'Generó un reporte', report_exported_pdf: 'Exportó un reporte en PDF',
  student_history_viewed: 'Consultó el historial de un estudiante',
  report_evidence_access: 'Consultó evidencia de una denuncia', match_recovered: 'Recuperó un Match',
  private_card_access_authorized: 'Consultó documentación de verificación',
  profile_content_viewed: 'Consultó el contenido de un perfil', access_denied: 'Se denegó el acceso',
  preferences_saved: 'Guardó sus preferencias', profile_saved: 'Guardó su perfil',
  photo_uploaded: 'Subió una fotografía', photo_removed: 'Eliminó una fotografía',
  card_submitted: 'Envió documentación de verificación', login_verified: 'Inició sesión',
  logout_requested: 'Solicitó cerrar sesión', staff_granted: 'Concedió acceso administrativo',
  staff_grant_failed: 'No pudo conceder acceso administrativo',
  staff_revoked: 'Revocó acceso administrativo',
  suspend: 'Suspensión', reactivate: 'Reactivación', temporary: 'Suspensión temporal',
  permanent: 'Suspensión permanente', warn: 'Advertencia', block: 'Bloqueo administrativo',
  unblock: 'Retiro de bloqueo',
};
const auditLabel = key => Object.hasOwn(labels,key) ? labels[key] : 'Actividad histórica sin descripción';
const auditText = value => typeof value==='string' && !/^(null|undefined)$/i.test(value.trim())
  ? value.trim() : '';
const safeAuditDetail = (key, reason) =>
  Object.hasOwn(labels,key) ? auditText(reason) : '';
module.exports = {auditLabel,safeAuditDetail,auditText};
