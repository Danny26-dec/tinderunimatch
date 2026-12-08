# MatchU · Sprint 2 (35 HU)

**Aceptación abierta por observaciones de la responsable.** Corrección de fotos para cuentas nuevas y requisitos complementarios registrados en [SPRINT2_COMPLEMENTOS.md](SPRINT2_COMPLEMENTOS.md), sin alterar las 94 HU. Código y QA listos; publicación de ese bloque pendiente del API sprint2-academic-v2. Las evidencias anteriores se conservan, pero no acreditan por sí solas la resolución real de la observación.

El Sprint 1 está cerrado: 32/32 HU. Punto de restauración `sprint1-closed-32hu` (`350bb7a`); avatar de 96 px publicado con release `8a6dc68c1e156a02` y verificado por SHA-256. La responsable confirmó HU-27; HU-28 pasó por el backend real en ambos estados y conservó su estado inicial, fotos y privilegios.

## Alcance y estado de publicación

Las 35 HU siguientes tienen implementación en código. Revisión recuperada: HU-44 incorpora ahora eliminación segura de cuenta según la política aprobada, con QA aislado; backend 72e1ea2 y Hosting 6b039e30a1aa9cc5 publicados y verificados. **I/E** significa implementada con cobertura automatizada aislada; **no significa aceptación integral con estudiantes reales**. Render 37b8f48 anuncia sprint2-complete-v1 y pasó la verificación HTTPS con las dos cuentas autorizadas. La ampliación completa se publica en Hosting con la compilación verificada; la aceptación real integral de las 35 HU sigue pendiente.

El plazo de las 20:00 ya transcurrió antes de completar esta consolidación. No se afirma una entrega integral del Sprint 2 dentro de ese plazo ni se declara cierre de sus validaciones reales pendientes.

| HU | Nombre oficial | Estado | Evidencia técnica | Validación real pendiente |
|---|---|---|---|---|
| 33 | Intereses | I/E | Chips, Otros validado y deduplicación; preferencias propias persistidas en emulador. Catálogo real añadido sin reemplazar existentes. | Selección/guardado y recarga en una cuenta estudiante. |
| 34 | Hobbies | I/E | Opciones y texto libre; coincidencias de pasatiempos calculadas sin exponer todo el documento privado. | Selección y persistencia personal. |
| 35 | Carreras de interés | I/E | Desplegable múltiple, Otros al final, diálogo propio, chips eliminables y validación normalizada del servidor. | Seleccionar varias, personalizar y recuperar después de entrar. |
| 36 | Preferencias de edad y género | I/E | Rango 18–100, género y filtros de servidor; valores inválidos rechazados. | Confirmar filtros con varios candidatos elegibles. |
| 37 | Preferencias geográficas | I/E | Ciudad optativa/obligatoria al elegir filtro; distancia consentida, coordenadas privadas redondeadas y exclusión sin consentimiento. | Permiso real del navegador y resultados geográficos con otras cuentas consentidas. |
| 38 | Cumpleaños | I/E; base publicada | Fechas privadas y distintivo de día/mes; límites y privacidad probados. | Coincidencia positiva entre perfiles reales. |
| 39 | Signos | I/E; base publicada | Signo convencional y distintivo compartido; sin publicar DOB ni año. | Coincidencia positiva real. |
| 40 | Intenciones | I/E | Amistad, relación y estudio desde catálogo; guardado y afinidad por coincidencias. | Guardar y comprobar resultados reales. |
| 41 | Bloquear | I/E | Bloqueo en ambas direcciones; transacción, exclusión y revocación del envío; validación de cuentas Auth. | Bloquear una relación real autorizada en dos sesiones. |
| 42 | Denunciar | I/E; base publicada | Motivo, Otros, evidencia privada opcional, idempotencia y estado; suite previa de denuncias conservada. | Denuncia legítima/autorizada; no se fabricó una en producción. |
| 43 | Descubrir | I/E; base publicada | Exclusión de propio, votados, bloqueados, no elegibles, Auth deshabilitado/no verificado; batch de lecturas y estados vacío/error. | Resultados con varios estudiantes reales elegibles y activos. |
| 44 | Radar | I/E | Corazones de candidatos recibidos, selección y nueva búsqueda; no simula ubicación GPS ni borra votos. | Elegir perfiles reales y volver a buscar. |
| 45 | Match en Descubrir | I/E; corrección local | Solicitud pendiente y aviso al otro usuario; no crea conexión. | Aceptación real en dos sesiones, solo con autorización. |
| 46 | PASS | I/E; base publicada | Descarte persistente, exclusión y ausencia de match. | Ver exclusión después de recargar. |
| 47 | Responder interés recibido | I/E; corrección local | Pass cierra la solicitud; Match crea una única conexión en transacción. | Pass y aceptación en emulador; luego recorrido personal. |
| 48 | Match | I/E; corrección local | Solo la aceptación explícita habilita conexión y chat; avisos idempotentes para ambos. | Comprobar aceptación real en dos sesiones. |
| 49 | Animación Match | I/E | Celebración de un segundo, con Iniciar conversación o Seguir descubriendo. | Aparición tras aceptación mutua. |
| 50 | Lista de matches | I/E; base publicada | Conexiones activas separadas de conversaciones iniciadas; paginación de 50 con prueba de 51 relaciones; historial anonimizado de cuenta eliminada solo en Chats. | Contrastar listas con conexiones reales. |
| 51 | Chat texto | I/E; base publicada | Dos clientes Auth/Firestore independientes reciben texto en tiempo real; permisos, bloqueo, idempotencia y Auth vigente. | Conversación entre cuentas reales; no se enviaron mensajes artificiales en producción. |
| 52 | Historial chat | I/E | 107 mensajes paginados en dos páginas, sin duplicados; orden con nanosegundos, separadores y hora. | Persistencia/reconexión del historial real. |
| 53 | Emojis | I/E | Selector e inserción en texto; Unicode enviado por sesiones del emulador. | Emoji enviado/recibido por usuarios reales. |
| 54 | Unmatch | I/E; base publicada | Conexión inactiva y nuevos mensajes detenidos; no se borran documentos. | Finalizar una conexión real de prueba autorizada. |
| 55 | Lista de bloqueados | I/E | Lista propia y paginación; quitar solo bloqueo propio, conservar bloqueo contrario y no restaurar match. | Desbloquear una relación real autorizada. |
| 56 | Gestionar notificaciones | I/E | Avisos pendientes, Matches confirmados y mensajes; se conservan preferencias previas y se respetan al confirmar. | Comprobar recepción real. |
| 57 | Panel general | I/E | Recuentos Firestore reales por SDK comprobados: 3 usuarios, 1 perfil visible y 0 matches en esa consulta; interfaz sin ceros ficticios durante error. | Verificación HTTP del backend nuevo y visual del panel publicado. |
| 58 | Actualizar panel | I/E | Actualización explícita de contadores y actividad del equipo; prueba de dos solicitudes de refresco. | Actualizar después de un evento real. |
| 59 | Buscar usuarios | I/E | Prefijo normalizado/correo exacto, consulta acotada; tres registros reales enriquecidos solo con metadatos derivados. | Consultar desde el panel publicado. |
| 60 | Filtrar usuarios | I/E | Todos/activos/suspendidos/bloqueados administrativos; filtrado servidor y paginación sin descarga completa. | Recorrido real de filtros; no sancionar personas para generar evidencia. |
| 61 | Detalle usuario | I/E | Lectura autorizada, sin DOB completo/carnet/chat/credenciales; fotos por ruta administrativa privada. | Abrir detalle y fotografía real con personal autorizado. |
| 62 | Suspender cuenta | I/E | Motivo/responsable/fecha, protección propietaria y escritura idempotente; reintento conserva ID. | Medida real únicamente sobre cuenta autorizada para esa prueba. |
| 63 | Reactivar cuenta | I/E | Estado activo según transición; mantiene perfil oculto hasta activación voluntaria. | Restauración de una cuenta legítimamente suspendida. |
| 64 | Bloqueo administrativo | I/E | Bloquear/desbloquear, motivo, auditoría, protección del propietario y aplicación de estado. | Ciclo real autorizado; no se alteraron cuentas para simularlo. |
| 65 | Listar denuncias | I/E; base publicada | Pendientes/en revisión/resueltas, permisos, paginación y evidencia restringida. | Consultar denuncias reales cuando existan. |
| 66 | Resolver denuncias | I/E; base publicada | Decisión/responsable, aviso y resolución atómica sin duplicados. | Resolver una denuncia legítima/autorizada. |
| 67 | Moderación de perfiles | I/E | Consulta de contenido y fotos autorizadas; restringir/restaurar separado del carnet y sin publicación automática. | Revisar contenido real y aplicar solo medidas justificadas/autorizadas. |

## Evidencias y límites

- `build/sprint2-backend-retest.log`: 20 pruebas aprobadas de social, reglas y regresión de carnet. Se corrigieron interferencias entre fixtures que afectaban contadores y un caso de cumpleaños que reutilizaba un par ya bloqueado.
- `build/sprint2-session-tests.log`: 10 pruebas aprobadas; incluye dos sesiones SDK y paginación de 107 mensajes. Las pruebas anteriores se solapan: no se suman como independientes.
- `build/moderation-photo-test.log`: prueba selectiva de autorización de fotografías administrativas aprobada; proveedor falso solo en emulador.
- `build/sprint2-verified-auth-tests.log`: 12 pruebas aprobadas con Auth real del emulador; deshabilitación o correo no verificado prevalecen sobre flags antiguos. No son verificaciones de email de producción.
- `build/sprint2-ui-tests.log`: 12 pruebas nuevas aprobadas en ambos temas; `build/sprint2-final-widget-tests.log`: otras cuatro de afinidad pública y revisión fotográfica; `build/sprint2-admin-retry-test.log`: reintento administrativo aprobado. Imágenes locales únicamente como fixtures, nunca evidencia real de Cloudinary.
- 20 estudiantes y dos cuentas de equipo independientes en emuladores; no se crearon perfiles, votos, mensajes, denuncias o sanciones ficticios en producción.
- Catálogo real: 16 opciones de intereses/pasatiempos añadidas, sin reemplazar categorías existentes; auditado. Metadatos reales: tres usuarios enriquecidos para búsqueda; ningún rol, foto, estado o visibilidad alterado por esa preparación; cero contenidos de chats leídos.
- Reglas de desbloqueo publicadas exclusivamente en `base-af85d`; índices existentes conservados. No se permite acceso público ni privilegios estudiantiles administrativos.
- La foto circular de 96 px está publicada. La ampliación completa del Sprint 2 se publica después de comprobar `sprint2-complete-v1`, con URLs versionadas y sin worker de caché antiguo. Los datos y sesiones no se borran.

## Publicación y aceptación

Render 37b8f4889dcd comprobado: preferencias, avisos y bloqueados propios accesibles en ambas cuentas; panel, búsqueda y detalle administrativos disponibles a la propietaria y denegados al estudiante; fotografía personal real leída con autorización y denegada al estudiante. CORS correcto. No se crearon interacciones ficticias ni se modificaron perfiles durante la comprobación.

Para la aceptación real posterior: dos o más cuentas estudiantiles legítimas con perfil, fotos, correo y carnet completos/aprobados, y activación voluntaria. En un recorrido agrupado comprobar preferencias/radar/interacciones/match/chat y después bloqueo/unmatch. No repetir las aprobaciones de carnet ni los avisos de Sprint 1. Moderación y denuncias solo con casos autorizados; no fabricar infracciones ni verificaciones.

Sprint 3 no iniciado. Planes gratuitos conservados; credenciales exclusivamente del servidor y fuera de Git.
Comprobaciones finales: build/sprint2-verified-analysis.log limpio; build/sprint2-verified-build.log compilación release correcta (93 s), artefacto 87f6cb5636f8b10d. build/sprint2-block-privacy-test.log: caso selectivo adicional aprobado; no se obtienen nombres nuevos mediante bloqueos sin perfil activo. build/sprint2-admin-retry-test.log: reintento administrativo sin ID nuevo aprobado. tool/sprint2-index-readiness.cjs verificó agregados e índice de bloqueados en base-af85d, solo lectura; no equivale a HTTP de Render. La elegibilidad consulta Auth vigente además de Firestore, y el historial compara nanosegundos. Los catálogos reutilizan sus listeners para evitar consultas por cada chip.

Corrección final HU-50: páginas de 50 conexiones con Anterior/Siguiente y consulta en tiempo real por página, sin ocultar activas posteriores a 50 registros históricos. Prueba aislada con 51 relaciones aprobada; análisis limpio y build release correcto (64,4 s), artefacto fa7f474639c98b5b. No requiere otro despliegue de Render porque el ajuste es de interfaz.

Publicacion recuperada: Hosting fa7f474639c98b5b, HTTP 200 y SHA-256 correcto. La paginacion final esta publicada. Reauditoria del documento oficial: HU-44 incluye eliminacion de cuenta transversal; su aceptacion esta pendiente y no se considera I/E completa hasta resolverla. QA requiere expresamente 20 estudiantes, 2 administradores y 1 rol_historico.

## Recuperación y ampliación verificada

Ver [QA_RECUPERACION.md](QA_RECUPERACION.md) para resultados nuevos, población 20/2/1, reconexión, restauración y la única aceptación personal agrupada. La política de eliminación está aprobada; el flujo destructivo fue probado solo en emuladores, sin borrar cuentas reales. Build nuevo 6b039e30a1aa9cc5; analyze limpio; 104 pruebas Flutter aprobadas y una condicional Web omitida en VM. Hosting anterior fa7f474639c98b5b sigue publicado hasta verificar la característica account-deletion-v1 en Render. Sprint 2 no cerrado; Sprint 3 no iniciado.

Publicación posterior confirmada: Render 72e1ea2de1b4 y Hosting 6b039e30a1aa9cc5. La compilación preparada ya está publicada y su SHA-256 coincide. Aceptación personal pendiente exclusivamente del recorrido consolidado en [ACEPTACION_SPRINT2.md](ACEPTACION_SPRINT2.md), utilizando las evidencias aisladas para operaciones destructivas. Las referencias anteriores a despliegue pendiente son históricas.

## Publicacion verificada
Render f4548e1dd867 comprobado con sprint2-academic-v2. Hosting 07870366918513fb publicado: HTTP 200, SHA-256 identico al artefacto preparado y Cache-Control no-cache. Evidencia: build/published-academic-verification.json. La publicacion ya no esta pendiente; las referencias anteriores a espera de Render son historicas. Aceptacion personal pendiente; Sprint 2 abierto y Sprint 3 no iniciado. Enlace: https://base-af85d.web.app/?matchu_release=07870366918513fb

## Revision personal: fotos aprobadas, buscador y carreras
La responsable confirmo la carga real de fotografias de la segunda cuenta; solucion global por UID y QA previo con 20 cuentas nuevas. Buscador superior derecho de Admin/Administrador con permisos completos y desplegable multiple Carreras de interes corregidos sin tocar carrera propia. Evidencia y dos comprobaciones pendientes en SPRINT2_BUSCADOR_CARRERAS.md. Build ea1e4e2c4a5faa6a listo; API sprint2-user-search-v3 pendiente de despliegue agrupado. Sprint 2 abierto, Sprint 3 no iniciado.
