# Auditoría de intereses históricos y publicación

Los registros antiguos de Like/Superlike se conservan para no alterar el historial,
pero nunca se convierten automáticamente en conexión. Una solicitud actual solo
crea un Match cuando la persona destinataria responde con Match. Pass cierra la
solicitud sin conectar ni notificar un rechazo. Un reintento no duplica la respuesta,
la conexión, las celebraciones ni los avisos.

## Auditoría de solo lectura

Con los emuladores Auth y Firestore de `demo-matchu` en los puertos del proyecto,
ejecutar `node tool/audit-match-recovery.cjs` con `MATCHU_ENV=emulator`. Para una
revisión real de solo lectura, usar `MATCHU_ENV=production` y configurar
`GOOGLE_APPLICATION_CREDENTIALS` fuera del repositorio con credenciales autorizadas
de `base-af85d` que permitan leer Firestore y consultar cuentas de Auth.

La salida contiene conteos de estudiantes y votos escaneados y clasifica las
parejas detectadas por reciprocidad histórica, Match existente o cerrado,
bloqueo, elegibilidad o respuesta actual pendiente. La auditoría no crea
conexiones ni devuelve identidades. Cada pareja se examina en orden de UID y se
vuelve a validar dentro de una transacción. Se consulta también si la pareja
tiene una conexión histórica con otro identificador.

## Sin promoción automática de datos históricos

Los votos recíprocos antiguos no bastan para probar una aceptación vigente y no se
promueven a Matches. Se conservan íntegros; las nuevas conexiones requieren que
el destinatario acepte desde su notificación.

## Orden de publicación

1. Desplegar la revisión aprobada en Render, con recuperación desactivada,
   y confirmar `match-durable-celebration-v1` y el SHA en `/healthz`.
2. Publicar las reglas de Firestore que habilitan la lectura de la cola privada
   del estudiante. Publicar después el artefacto versionado de `build/web`.
3. Con cuentas de prueba autorizadas y sesiones separadas, comprobar registro,
   Descubrir, combinaciones de voto, una celebración al regresar a sesión, chat
   en tiempo real, moderación y panel. Registrar evidencia de ambas revisiones.
4. Ejecutar la auditoría de solo lectura si hace falta revisar el historial; no activar una recuperación automática.
