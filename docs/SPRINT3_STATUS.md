# MatchU`r`n`r`n**Documento de una version anterior.** El producto vigente conserva Usuario/Estudiante y Administrador, con siete modulos administrativos. Las cifras de modulos y modos descritas debajo son historicas, no accesos disponibles. · Sprint 3 integrado

Fecha: 16/11/2026. Fuente: [MatchU_Version_3.2_Web.docx](MatchU_Version_3.2_Web.docx), backlog HU-68–HU-94, QA y Definition of Done.

**Integrado y publicado: código `cfcec9d`, Render `9e30d2e89ad8`, Hosting `4f08c5b52951e591`. No está cerrado: aceptación personal pendiente.** El punto previo es `stable-sprint2-before-sprint3-20261116` (`709df17`), Hosting `ea1e4e2c4a5faa6a`, Render `ebac902`. El Sprint 2 permanece abierto por aceptación personal. No se han modificado cuentas, permisos ni datos productivos para este QA. Se conservan 8 módulos de Administrador, 10 de rol histórico y las tres vistas propietarias.

Las 27 HU tienen implementación integrada; implementación no equivale a aprobación. Las pruebas aisladas no acreditan carga real de adjuntos de chat en Cloudinary, permisos reales del micrófono ni revisión de la versión pública de Sprint 3. HU-72 reutiliza la confirmación personal existente, respetando la instrucción posterior sobre la cuenta propietaria.

| HU | Rol | Nombre oficial | Estado y evidencia técnica |
|---|---|---|---|
| HU-68 | Usuario | Imágenes chat | Implementada e integrada; aceptación pendiente. Carga privada /chat/upload, envío idempotente y lectura de participantes; rechazo de terceros/equipo ajeno. |
| HU-69 | Usuario | Archivos chat | Implementada e integrada; aceptación pendiente. PDF validado en worker, TXT/CSV UTF-8; ejecutables/HTML/PDF activo rechazados; tamaño limitado. |
| HU-70 | Usuario | Audio chat | Implementada e integrada; aceptación pendiente. Captura Web con permiso, vista previa y límite 120 s; WAV validado y API privada. Falta micrófono real en Chrome. |
| HU-71 | Usuario | Estados de lectura | Implementada e integrada; aceptación pendiente. Receipts propios y monotónicos; ticks enviados/entregados/leídos; lectura solo con conversación visible. |
| HU-72 | Administrador con permisos completos | Cambiar modo Usuario | Implementada e integrada; aceptación pendiente. Se reutilizan las tres vistas aprobadas personalmente. La autorización posterior permite operaciones estudiantiles propias; no impersonación. |
| HU-73 | Administrador con permisos completos | Buscador global | Implementada e integrada; aceptación pendiente. Búsqueda por nombre, apellido, correo o UID; consulta exclusiva de rol histórico. |
| HU-74 | Administrador con permisos completos | Historial individual | Implementada e integrada; aceptación pendiente. Historial paginado, fecha/hora America/La_Paz y acciones autorizadas; no textos privados. |
| HU-75 | Administrador con permisos completos | Detalle de matches | Implementada e integrada; aceptación pendiente. Miembros y fechas de conexiones, estado actual; no se consultan cuerpos de chat. |
| HU-76 | Administrador con permisos completos | Detalle de actividad | Implementada e integrada; aceptación pendiente. Cantidades de mensajes enviados/recibidos, accesos, búsquedas e interacciones por período. |
| HU-77 | Administrador con permisos completos | Estadísticas generales | Implementada e integrada; aceptación pendiente. Indicadores Firestore conciliados con documentos/eventos del emulador. |
| HU-78 | Administrador con permisos completos | Estadísticas por ciudad | Implementada e integrada; aceptación pendiente. Registros y matches por ciudad; se explica que un match puede pertenecer a dos ciudades. |
| HU-79 | Administrador con permisos completos | Estadísticas demográficas | Implementada e integrada; aceptación pendiente. Distribuciones de edad derivada y género; no se devuelve DOB. |
| HU-80 | Administrador con permisos completos | Estadísticas académicas | Implementada e integrada; aceptación pendiente. Carrera propia y carreras de interés separadas, agregadas desde preferencias persistidas. |
| HU-81 | Administrador con permisos completos | Estadísticas de intereses | Implementada e integrada; aceptación pendiente. Intereses, hobbies e intenciones; compatibilidad actual calculada con la fórmula existente. |
| HU-82 | Administrador con permisos completos | Estadísticas de búsquedas | Implementada e integrada; aceptación pendiente. Eventos de búsqueda con filtros no precisos, resultados y período; conciliación histórica explícita. |
| HU-83 | Administrador con permisos completos | Estadísticas de interacciones | Implementada e integrada; aceptación pendiente. Eventos de Match/Pass y pares de Match; fechas y filtros. |
| HU-84 | Administrador con permisos completos | Estadísticas de mensajería | Implementada e integrada; aceptación pendiente. Tipos texto/imagen/archivo/audio contados mediante metadatos; sin seleccionar texto de mensajes. |
| HU-85 | Administrador con permisos completos | Estadísticas operativas | Implementada e integrada; aceptación pendiente. Verificaciones, denuncias, bloqueos, seguridad y auditoría agregados. |
| HU-86 | Admin | Reportes administrativos | Implementada e integrada; aceptación pendiente. Permiso operativo explícito; generar, leer y listar reportes propios; sin elevación automática. |
| HU-87 | Admin | Búsqueda de reportes | Implementada e integrada; aceptación pendiente. Búsqueda de historial por responsable/nombre/correo/tipo y paginación. |
| HU-88 | Admin | Filtros de reportes | Implementada e integrada; aceptación pendiente. Período, ciudad, carrera, categoría, tipo y estado; validación de fechas. |
| HU-89 | Administrador con permisos completos | Reportes avanzados | Implementada e integrada; aceptación pendiente. Reportes avanzados/individuales exclusivos de rol histórico; autorización fresca antes y después. |
| HU-90 | Administrador con permisos completos | Vista previa | Implementada e integrada; aceptación pendiente. Vista previa con tabla de indicadores y gráficos; no exporta automáticamente. |
| HU-91 | Administrador con permisos completos | Exportar PDF general | Implementada e integrada; aceptación pendiente. PDF general privado con período, responsable, fecha, tabla/gráficos y evento de auditoría. |
| HU-92 | Administrador con permisos completos | Exportar PDF individual | Implementada e integrada; aceptación pendiente. PDF individual con historial permitido y conexiones; sin carnets ni textos privados. |
| HU-93 | Administrador con permisos completos | Historial de reportes | Implementada e integrada; aceptación pendiente. Tipo/período/autor/fecha/resultado; snapshots privados por fragmentos; idempotencia y retiro por privacidad. |
| HU-94 | Administrador con permisos completos | Auditoría completa | Implementada e integrada; aceptación pendiente. Se conserva Equipo y auditoría y se registran generación/exportación de reportes; permisos revocados efectivos. |

## Protección y publicación

- Firestore mantiene denegación por defecto. ChatMedia, eventos, reportes y snapshots solo se acceden mediante backend autenticado. No se cambian reglas productivas. El personal no obtiene acceso a chats ajenos por su rol.
- Cloudinary: adjuntos authenticated, bytes desde el backend, enlaces internos de 60 s, EXIF eliminado de imágenes. Imágenes 5 MB; archivos/audio 10 MB; audio 120 s. PDF cifrado/activo/complejo rechazado con worker de memoria/tiempo limitados. TXT/CSV sin ejecución. No se exige un plan de pago.
- Históricos: `tool/reconcile-sprint3-events.cjs` usa proyecciones sin texto. Por defecto solo lectura; `--apply --project=base-af85d` es aditivo/idempotente. NO ejecutado en producción. Mientras falte conciliación, la interfaz declara cobertura parcial. Filtros históricos no registrados previamente no se inventan.
- Reportes individuales retirados al eliminar explícitamente una cuenta participante; snapshots purgados, auditoría minimizada; se conserva el historial legítimo del otro usuario. QA destructivo únicamente en demo-matchu.
- La publicación posterior requiere integrar el bloque verificado, desplegar una sola revisión en Render, comprobar `sprint3-media-insights-v1`, conciliar metadatos y publicar el artefacto correspondiente. No apuntar el Hosting estable a un API que todavía no tenga las rutas nuevas.
- Rollback: mantener main/Hosting ea1e4e2c4a5faa6a y backend sprint2-user-search-v3 como conjunto estable. Las colecciones nuevas son aditivas y privadas; rollback no requiere borrar datos. Ver ROLLBACK_Y_RESTAURACION.md.

## Aceptación personal posterior, agrupada

No repetir el carnet, notificaciones ni fotografías de perfil ya confirmados. Cuando se autorice y publique Sprint 3:

1. Dos estudiantes con un Match real: enviar imagen, PDF/TXT y audio; abrir/descargar desde el otro dispositivo. Grabar audio aceptando el permiso; cancelar y probar micrófono denegado. Verificar mensajes, ticks y persistencia tras recargar. Un tercer estudiante no debe abrir esa conversación.
2. Administrador autorizado: Reportes → categoría/período → generar vista previa; buscar, filtrar y reabrir reporte. Comprobar ausencia de exportación avanzada y conversaciones privadas. El permiso operativo se concede explícitamente desde Equipo; no se agrega automáticamente a cuentas.
3. rol histórico: Estadísticas → actualizar/filtros; buscar estudiante e historial; Reportes avanzados/Informes PDF → general e individual, comprobar tabla, gráfico, período/responsable y evento en auditoría. Conservar las tres vistas de la misma cuenta.

No eliminar cuentas reales para aceptación. La eliminación y fallos parciales se comprueban exclusivamente en emuladores. Android no forma parte de esta entrega Web.

## QA técnico obtenido

- 21/21 integración/reglas/HTTP: `test/sprint3.integration.test.cjs`, `sprint3.rules.test.cjs`, `reports.http.test.cjs`. 20 estudiantes + 2 administradores + 1 rol_historico; cuentas auxiliares adicionales para eliminación y HTTP, todas aisladas.
- 3/3 validación PDF/contrato de purga Cloudinary: `test/sprint3.pdf.test.cjs`.
- 35/35 Flutter de módulos afectados: 6 casos nuevos en ambos temas, más componentes sociales, roles y contraste. Después de agregar la tabla de vista previa se repitieron solo sus 6 casos: 6/6.
- `flutter analyze`: sin incidencias. `flutter build web --release --no-web-resources-cdn --dart-define=MATCHU_API=https://tinderunimatch.onrender.com`: correcto. Advertencia informativa del dry-run opcional Wasm; el artefacto JavaScript se generó correctamente.
- Artefacto aislado `4f08c5b52951e591`, publicado posteriormente tras verificar Render. `npm audit --omit=dev`: cero vulnerabilidades informadas al consultar.
- PDF del emulador renderizado e inspeccionado: encabezado, responsable, fecha local, tabla y gráfico legibles. No se usó información real.
- Regresión de eliminación existente: casos aprobados en el QA agrupado previo; no se eliminó ninguna cuenta real.
- Evidencia resumida y comandos reproducibles: [qa/sprint3-2026-11-16.txt](qa/sprint3-2026-11-16.txt). Los fallos intermedios de expectativas de tests fueron corregidos y sus casos repetidos; los resultados finales no contienen fallos.

Comandos: `npx firebase emulators:exec --only auth,firestore --project demo-matchu "node --test --test-concurrency=1 test/sprint3.integration.test.cjs test/sprint3.rules.test.cjs test/reports.http.test.cjs"`; Java 21 existente de Android Studio. `flutter test test/sprint3_components_test.dart test/sprint2_components_test.dart test/account_views_test.dart test/contrast_test.dart`; `node --test test/sprint3.pdf.test.cjs`.

Seguridad de compilación: revisión de valores reales de Cloudinary y del JSON privado protegido, solo en memoria y sin mostrarlos; sin coincidencias en frontend. Archivos de secretos continúan ignorados y sus permisos no se modificaron. El estado main permanece limpio en 709df17.


## Publicación final verificada — 16/11/2026

Firebase Hosting **4f08c5b52951e591** publicado: https://base-af85d.web.app/?matchu_release=4f08c5b52951e591 . HTTP 200, SHA-256 público idéntico al artefacto preparado y Cache-Control no-cache. Render **9e30d2e89ad8**, API sprint3-media-insights-v1. Estudiante, 8 módulos administrativos y 10 de rol histórico integrados y conservados; sin cambiar roles ni permisos.

Verificación real del bloque nuevo: estadísticas Firestore conciliadas, reporte general persistido y reabierto, PDF de 4443 bytes, auditoría de exportación, estudiante sin acceso avanzado, acceso SDK directo a reportes denegado y CORS de adjuntos correcto. Sesiones técnicas autorizadas, no pruebas nuevas de contraseña. Se creó un reporte general real y sus eventos normales de auditoría; no se crearon perfiles sintéticos, votos, mensajes ni archivos de chat en producción. Conciliación histórica solo de metadatos, sin leer textos de conversaciones. Secretos ignorados y sin coincidencias en frontend/archivos versionados; planes intactos.

**Cierre:** Sprint 1 32/32 acreditado; Sprint 2 35 HU implementadas y Sprint 3 27 implementadas, ambos con aceptación personal pendiente. No se declara 94/94 aprobado. Faltan únicamente los recorridos personales no confirmados: carreras/buscadores/Match y chat, y el bloque nuevo de multimedia real, micrófono y revisión de estadísticas/reportes. No repetir carnet, notificaciones o fotos ya aprobados. Evidencia: [qa/publicacion-final-2026-11-16.json](qa/publicacion-final-2026-11-16.json). Punto previo recuperable: etiqueta stable-sprint2-before-sprint3-20261116 y artefacto ea1e4e2c4a5faa6a.
