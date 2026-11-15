# MatchU · Corrección crítica del carnet HU-21 a HU-25

15 de noviembre de 2026, America/La_Paz. Firebase exclusivo base-af85d. Cloudinary y reglas existentes conservados; sin cambio de plan, sin Sprint 2.

## Causa comprobada y límites del diagnóstico

La cuenta propietaria tenía un carnet en pending. Tanto los botones de la interfaz como el servidor rechazaban otra carga en ese estado: este bloqueo está confirmado en código y datos reales. Se permite ahora una sustitución explícita del pendiente; el carnet aprobado sigue protegido contra sustitución.

No se reprodujo un fallo de permisos de la propietaria en el servidor. La cuenta real está verificada, staff activo, claims/versión coinciden, conserva owner y superadministrador y tiene permiso de verificación. Su carnet privado se leyó y la validación de aprobación pasó dentro de una transacción de diagnóstico SIN aplicar la decisión. No se afirma que esa validación sea una aprobación real.

La pantalla anterior dependía de frameBuilder para habilitar Aprobar; no ofrecía reintento si fallaba la primera carga y podía conservar una prueba temporal vencida. Se eliminaron esas dependencias: se verifica la decodificación antes de habilitar controles, las acciones están fijas y visibles, hay reintento y se renueva la prueba justo antes de decidir. El texto exacto del error original de aprobación todavía no fue aportado: no se inventa una causa de Firebase o Cloudinary.

También se corrigió un defecto verificable del manejador de errores: e.code?.startsWith podía lanzar otra excepción con códigos numéricos de Firestore. Ahora responde sin romper el proceso y registra operación, código, estado y referencia, sin tokens, mensajes internos, imágenes ni identificadores personales. Los mensajes de la app incluyen la referencia para diagnosticar un eventual fallo real.

## Cambios

- Galería/cámara y confirmación previa conservadas. Los botones de carnet pendiente permiten sustituirlo; el servicio se habilita sin esperar todas las miniaturas de las fotos personales.
- Sustitución atómica: anterior pending pasa a superseded (estado interno histórico), la nueva queda pending y latestVerificationId apunta a ella. No se inventa un rechazo. Solo una pendiente activa; una prueba anterior no puede aprobar la solicitud sustituida.
- Rechazo exige motivo, reenvío crea otra solicitud y aprobación/rechazo siguen siendo transacciones únicas con notificación determinista.
- Una solicitud approved no admite otra carga. Cuenta restringida/permiso revocado siguen denegados.
- El servidor entrega permisos efectivos de superadministrador también para la vista Administrador, sin cambiar claims ni convertir usuarios normales en administradores.
- El panel obtiene el estado vigente del documento; no habilita decisiones para solicitudes ya revisadas/sustituidas. Actualización de solicitud propia reinicia el stream por su identificador.
- Las reglas deny-by-default no se relajaron y no necesitan un nuevo despliegue.

## Pruebas reales

tool/card-live-resubmit.cjs usó ÚNICAMENTE el carnet real que la propietaria ya había enviado; no imágenes generadas ni usuarios ficticios en producción.

Resultado: lectura privada correcta; archivo guardado; acceso sin firma HTTP 401; Firestore pending; latest actualizado; anterior superseded; pendingCount=1; claimsUnchanged=true; approvalApplied=false. No se imprimieron imagen, URL, UID, credenciales ni datos del carnet.

tool/card-review-diagnose.cjs volvió a comprobar la nueva solicitud: correo verificado, staff activo, role/version coincidentes, owner conservado, superadministrador, permiso explícito, imagen legible por servicio, prueba privada emitida y validación de decisión correcta. Estado final pending, sin aprobación/rechazo aplicado. El diagnóstico emite una prueba temporal interna y un evento de lectura autorizada, no es una operación completamente sin escrituras.

## Regresión agrupada

- 16 pruebas backend/reglas/medios: aprobadas, cero fallos (card-flow-results.log).
- Incluyen los dos roles, reemplazo de pendiente, solicitud vieja bloqueada, motivo, reenvío, prueba temporal, revocación, aprobación única/notificación, privacidad y tratamiento de errores numéricos.
- 16 pruebas Flutter afectadas: aprobadas, cero fallos. Incluyen cinco nuevas del flujo de carnet: galería/cámara en pendiente; protección de aprobado; Aprobar visible en 360×640; motivo; reintento y solicitud sustituida. También se ejecutaron pruebas de álbum/vista pública y vistas de rol por su posible impacto.
- flutter analyze final: sin incidencias.
- flutter build web --no-web-resources-cdn: correcto. Backend reiniciado y app de Chrome reiniciada con los cambios.
- Aislamiento de secretos: sin coincidencias en frontend/compilación ni archivos registrados; .env.local ignorado y no registrado.
- Datos/actores de emuladores y fixtures de widgets son exclusivamente pruebas aisladas. NO se presentan como aprobación real en base-af85d.

## Estado por historia

| HU | Evidencia comprobada | Falta para cierre real |
|---|---|---|
| 21 | Nueva carga real de la evidencia existente, privada y persistida; selección/confirmación probadas en widget. | Captura/selección y confirmación desde la pantalla corregida con el archivo elegido personalmente. |
| 22 | Existe una única solicitud real pendiente; listado autorizado, estados y roles probados. | Abrir la nueva pendiente en el panel corregido. |
| 23 | Permisos/prueba/transacción validados con datos reales SIN decisión; aprobación única por ambos roles probada en emulador; botón probado en widget. | Aprobar un carnet real correcto desde el panel. No se ha aplicado una aprobación ficticia. |
| 24 | Motivo, rechazo único y reenvío probados en ambos roles aislados. | Si se desea cerrar también su QA real, rechazar una vez con motivo explícito de prueba funcional antes de la aprobación definitiva. |
| 25 | Sustitución real actualiza solicitud y estado pending; reenvío/notificaciones/estado final probados aisladamente. | Ver aviso y estado después de una decisión real. |

No se declara cerrado el Sprint 1. La causa exacta del fallo original de aprobación en pantalla queda pendiente de confirmar con el resultado de la interfaz corregida o la referencia del error, si persiste.

## Único recorrido personal restante del carnet

En la misma cuenta, sin salir: Administrador → Verificaciones → Pendientes → abrir la NUEVA solicitud y, para cubrir rechazo/reenvío, rechazar con motivo «Prueba funcional autorizada de rechazo y reenvío». Estudiante → comprobar aviso/motivo → elegir tu carnet en galería o cámara, ver la previa y confirmar. Superadministrador → abrir la nueva solicitud, inspeccionarla y aprobar solo si corresponde. Estudiante → comprobar Aprobado y aviso. No repetir registro, contraseña, categorías ni pruebas de límite ya aprobadas.

Si un botón falla, informar únicamente el mensaje y la referencia; no compartir carnet, contraseña ni token.


Límite visual actual: el intento de inspeccionar Chrome devolvió The browser access host is unavailable. No se afirma haber pulsado Aprobar en producción ni visto las pantallas reales mediante ese conector. La evidencia real del proveedor, Firestore y validación de permisos es independiente de ese límite.


## Confirmación posterior de la responsable
Rechazo real desde Administrador, aprobación real desde Superadministrador y recepción de notificaciones confirmados personalmente. La consulta posterior refleja latestRequestStatus=approved y dos avisos. Las decisiones no fueron aplicadas por el diagnóstico ni simuladas. El caso real crítico queda aprobado; no repetir el ciclo para esta mejora visual.

