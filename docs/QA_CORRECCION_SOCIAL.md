# MatchU · Corrección de persistencia y Match

16/11/2026. Causa identificada: las selecciones solo se enviaban al pulsar Guardar; abandonar Intereses descartaba cambios en memoria. Corrección: guardado automático de todos los campos, snapshots independientes, escrituras ordenadas por UID, recuperación de borradores pendientes y bloqueo de edición si la lectura inicial falla. Se mantiene Guardar como confirmación explícita; no se presenta un fallo de red como guardado exitoso. El borrador local solo protege cambios todavía no sincronizados y se elimina al confirmar Firebase; no sustituye a Firestore.

Radar animado únicamente durante peticiones reales de Descubrir. Match: dos retratos reales protegidos por pertenencia al Match, lluvia de corazones, Enviar mensaje y Seguir descubriendo. Una sola celebración por cuenta/Match; se atienden los eventos de Match recibidos y se respetan las preferencias de notificación existentes. Sin cambios de roles, reglas públicas ni planes.

Diagnóstico productivo, solo lectura: existe un Like hacia Dino, sin voto recíproco y sin Match activo. No se alteró el voto ni se fabricó reciprocidad.

QA: 25/25 Flutter (persistencia/navegación, recarga, recuperación ante fallo, 20 identidades aisladas, ambos temas y componentes afectados); 21/21 integración local (20 estudiantes, preferencias completas en Firestore, nueve pares concurrentes únicos, Pass, retratos restringidos, ocho chats bidireccionales y regresión de adjuntos/PDF/audio). Auth/Firestore demo-matchu; proveedor de archivos controlado, no evidencia de Cloudinary de chat real. Casos: social_repair_test.dart, social-repair.integration.test.cjs, sprint2_components_test.dart y sprint3.integration.test.cjs.

Pendiente: publicar y verificar API social-persistence-match-v4 y el artefacto Web correspondiente; aceptación personal real de Match, chat y carga de PDF/audio con micrófono. No se enviaron mensajes, crearon votos ni subieron archivos de prueba a producción. No se declara cierre de Sprint 2/3.


Publicación crítica acreditada: Render 2a7ec7009d21, Hosting 7a7bb58954fcc154, HTTP 200/hash coincidente/no-cache. Lectura pública autenticada de las cinco listas de ambas cuentas coincide con Firestore; rol propietario conservado. No existe todavía Match activo entre esas cuentas, por lo que no se declara comprobada la multimedia productiva ni las dos fotografías en esa celebración.

Complemento solicitado después: filtros Universidad/Ciudad/Signo zodiacal en Usuarios de Administrador y Superadministrador, con conteo sobre todas las coincidencias y paginación de 25; valores ausentes como Sin registrar, sin inferir universidad desde carnets. Universidad opcional en el perfil académico; no se cambia carrera propia, elegibilidad ni datos previos al guardar desde clientes anteriores. Signo calculado desde DOB solo en consultas administrativas autorizadas; no se devuelve la fecha completa ni se alteran preferencias públicas.

QA adicional: 3/3 casos de filtros/paginación/permisos con 30 cuentas aisladas; 1/1 regresión de búsqueda por apellido/correo. 6/6 controles Flutter de ambos roles/temas. Se corrigió un error real de etiqueta faltante en el permiso de reportes operativos de Equipo y auditoría del Superadministrador, reutilizando el traductor global de permisos. Analyze sin incidencias. Casos aislados previos afectados por la nueva estructura se actualizaron sin debilitar permisos; publicación del complemento pendiente de Render admin-user-filters-v5.
