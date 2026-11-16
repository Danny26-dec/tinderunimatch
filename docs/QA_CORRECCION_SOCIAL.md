# MatchU · Corrección de persistencia y Match

16/11/2026. Causa identificada: las selecciones solo se enviaban al pulsar Guardar; abandonar Intereses descartaba cambios en memoria. Corrección: guardado automático de todos los campos, snapshots independientes, escrituras ordenadas por UID, recuperación de borradores pendientes y bloqueo de edición si la lectura inicial falla. Se mantiene Guardar como confirmación explícita; no se presenta un fallo de red como guardado exitoso. El borrador local solo protege cambios todavía no sincronizados y se elimina al confirmar Firebase; no sustituye a Firestore.

Radar animado únicamente durante peticiones reales de Descubrir. Match: dos retratos reales protegidos por pertenencia al Match, lluvia de corazones, Enviar mensaje y Seguir descubriendo. Una sola celebración por cuenta/Match; se atienden los eventos de Match recibidos y se respetan las preferencias de notificación existentes. Sin cambios de roles, reglas públicas ni planes.

Diagnóstico productivo, solo lectura: existe un Like hacia Dino, sin voto recíproco y sin Match activo. No se alteró el voto ni se fabricó reciprocidad.

QA: 25/25 Flutter (persistencia/navegación, recarga, recuperación ante fallo, 20 identidades aisladas, ambos temas y componentes afectados); 21/21 integración local (20 estudiantes, preferencias completas en Firestore, nueve pares concurrentes únicos, Pass, retratos restringidos, ocho chats bidireccionales y regresión de adjuntos/PDF/audio). Auth/Firestore demo-matchu; proveedor de archivos controlado, no evidencia de Cloudinary de chat real. Casos: social_repair_test.dart, social-repair.integration.test.cjs, sprint2_components_test.dart y sprint3.integration.test.cjs.

Pendiente: publicar y verificar API social-persistence-match-v4 y el artefacto Web correspondiente; aceptación personal real de Match, chat y carga de PDF/audio con micrófono. No se enviaron mensajes, crearon votos ni subieron archivos de prueba a producción. No se declara cierre de Sprint 2/3.
