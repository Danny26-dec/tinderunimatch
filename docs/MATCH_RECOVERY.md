# Recuperación de Likes recíprocos y publicación

El voto conserva la primera decisión del estudiante. Dos votos compatibles crean
el Match y las dos celebraciones pendientes en una transacción. Las notificaciones
siguen respetando las preferencias de cada cuenta. Un reintento conserva el voto
original y no inicia una reparación histórica.

## Auditoría de solo lectura

Con los emuladores Auth y Firestore de `demo-matchu` en los puertos del proyecto,
ejecutar `node tool/audit-match-recovery.cjs` con `MATCHU_ENV=emulator`. Para una
revisión real de solo lectura, usar `MATCHU_ENV=production` y configurar
`GOOGLE_APPLICATION_CREDENTIALS` fuera del repositorio con credenciales autorizadas
de `base-af85d` que permitan leer Firestore y consultar cuentas de Auth.

La salida contiene conteos de estudiantes y votos escaneados y clasifica las
parejas detectadas por reciprocidad, Match existente o cerrado, historial de
bloqueo, elegibilidad y posibilidad de recuperación. La auditoría no crea
documentos ni devuelve identidades. Cada pareja se examina en orden de UID y se
vuelve a validar dentro de una transacción. Se consulta también si la pareja
tiene un documento histórico con otro identificador.

## Activación después de revisar la auditoría

Tras obtener autorización explícita para las escrituras históricas, configurar
`MATCHU_MATCH_RECOVERY=approved` en Render. El proceso recorre los votos en
páginas, guarda el avance en `maintenance/matchRecoveryV1` y se detiene al terminar.
Un reinicio retoma el último cursor confirmado. Cada admisión vuelve a validar
los dos votos, Auth, perfiles, estado de las cuentas, bloqueo y Matches previos.
Una recuperación conserva los votos y registra el evento `match_recovered`.
Por defecto el proceso está desactivado.

## Orden de publicación

1. Desplegar la revisión aprobada en Render, con recuperación desactivada,
   y confirmar `match-durable-celebration-v1` y el SHA en `/healthz`.
2. Publicar las reglas de Firestore que habilitan la lectura de la cola privada
   del estudiante. Publicar después el artefacto versionado de `build/web`.
3. Con cuentas de prueba autorizadas y sesiones separadas, comprobar registro,
   Descubrir, combinaciones de voto, una celebración al regresar a sesión, chat
   en tiempo real, moderación y panel. Registrar evidencia de ambas revisiones.
4. Ejecutar y revisar la auditoría de producción antes de activar la recuperación.
