# MatchU · QA de recuperación

Fecha: 15/11/2026, America/La_Paz. Fuente: documento oficial 3.2, criterios, reglas de negocio, QA y Definition of Done completos. Extracción cotejada: 94 HU, 48 Estudiante, 23 Administrador, 23 Superadministrador; sprints 32/35/27. No se alteró el documento oficial.

| Caso / HU | Esperado | Obtenido | Entorno / evidencia |
|---|---|---|---|
| Recuperación / HU-50 | Conservar cambios y mostrar conexiones posteriores a 50 históricas | Publicación pendiente recuperada, HTTP 200 y SHA-256 iguales; commit de respaldo `23b989c` | Hosting `fa7f474639c98b5b`; `build/sprint2-published-verification.json`; caso de 51 relaciones anterior aprobado |
| QA-23 / HU-57 a 67 | 20 estudiantes, 2 admins, 1 superadmin; mínimo privilegio y sanción persistente | Dos autoridades independientes, consulta permitida, panel no concedido denegado, suspensión efectiva y reactivación sin publicación automática | Emuladores demo-matchu; `build/qa23-24-multiuser.log`, caso aprobado |
| QA-24 / HU-33 a 36, 48, 51, 52 | 20 sesiones independientes; preferencias propias, aislamiento y recepción tras reconexión | Veinte sesiones simultáneas, preferencias distintas, lectura ajena denegada, reingreso y recepción después de desconectar/reconectar | Auth + Firestore locales; mismo log, caso aprobado |
| QA-25 / restauración | Restaurar datos respaldados sin modificar otra cuenta | Preferencias sintéticas alteradas temporalmente y restauradas exactamente; segunda cuenta intacta | `build/qa25-restore.log`, caso aprobado; no es restauración de producción |
| HU-44 / eliminación | Confirmación, privacidad, recuperación y protección propietaria | Casos aislados de eliminación, fallo/reintento, retención justificada y espera de cargas aprobados | `build/deletion-final-backend-qa.log`; ver corrida selectiva final en `build/deletion-release-qa.log` |
| HU-20 a 25, 41, 51 / regresión afectada | Medios privados, límite de fotos, transacciones y acceso de participantes intactos | 13 casos aprobados, incluyendo proveedor de eliminación simulado | `build/deletion-final-backend-qa.log`; no son fotos ni aprobaciones ficticias en producción |
| Reglas / cuentas y roles | No autoasignación ni lecturas ajenas o privilegios tras suspensión | Cinco casos de reglas afectados aprobados, además de los tres primeros de eliminación | `build/account-deletion-qa.log`, 8 aprobados |
| Temas / eliminación y contraste | Validación y legibilidad en ambos temas y tres roles | 10 pruebas aprobadas | `build/deletion-ui-qa.log` |
| Flutter / regresión general | Sin incidencias y sin fallos automatizados | analyze limpio; 104 aprobadas, 1 condicional Web omitida en VM | `build/resumed-analysis.log`, `build/resumed-flutter-tests.log` |
| Compilación Web | Release HTTPS compilable | Build correcto, 73,6 s; artefacto `6b039e30a1aa9cc5` | `build/resumed-web-build.log`; no constituye publicación de este artefacto |

La prueba omitida es `test/web_infrastructure_test.dart`, marcada `skip: !kIsWeb`: inicializa SDK Web real y comprueba denegación sin sesión. Flutter VM no implementa ese entorno. Su omisión no es una prueba aprobada. Se conservan las evidencias anteriores de Chrome/Firebase/CORS; no se repitió un recorrido confirmado para inflar resultados.

Los recuentos de suites se solapan y no deben sumarse como casos independientes. Las imágenes y perfiles de emulador son fixtures; no acreditan correos, carnets, fotos o interacciones reales. Ninguna cuenta real fue eliminada, suspendida o usada para fabricar actividad de prueba.

## Única aceptación personal agrupada del Sprint 2

Después del despliegue del backend nuevo y Hosting:

1. **Estudiante, dos cuentas autorizadas en sesiones distintas:** utilizar la cuenta propietaria en vista Estudiante y la segunda cuenta ya autorizada. Solo si a esta última le faltan requisitos, completar su propio perfil/fotos/carnet y activarla voluntariamente; no repetir el carnet de la propietaria. Guardar intereses, hobbies, varias carreras (incluida una personalizada), intenciones y preferencias compatibles. Recargar: deben conservarse chips y valores. La geolocalización es optativa; si se prueba, aceptar o denegar el permiso personalmente y comprobar un mensaje correcto.
2. **Mismas dos sesiones:** comprobar perfiles elegibles y radar; Like en una dirección y Superlike en la otra. Debe aparecer un único match, animación y aviso según preferencias. Abrir chat, intercambiar texto y emoji, recargar o reconectar una sesión: historial único, ordenado y privado. No compartir contraseñas ni tokens. Pass, concurrencia, unmatch y bloqueo destructivo ya tienen QA aislado; no es necesario crear relaciones adicionales artificiales en producción para repetirlos.
3. **Propietaria, Administrador y Superadministrador:** cambiar de vista sin salir. Consultar panel, Actualizar y búsqueda/detalle de una cuenta autorizada; las fotos permitidas se muestran y el estudiante no recibe herramientas administrativas. Las sanciones, denuncias y recuperación de eliminación se revisan con sus evidencias aisladas; no sancionar ni eliminar cuentas reales para repetir QA. No repetir aprobación/rechazo del carnet o notificaciones del Sprint 1.
4. Revisar los resultados y confirmar la aceptación o indicar el error concreto. La política de eliminación está aprobada; su prueba destructiva real no se exige sobre las cuentas que se conservarán.

**El Sprint 2 sigue abierto hasta la revisión requerida por Definition of Done. El Sprint 3 no se inicia antes de ese cierre.**

Corrección detectada por QA: quedaba una sesión temporal de revisión del carnet tras eliminarlo. Se agregó limpieza por solicitud además de por revisor. Los cuatro casos de eliminación se repitieron y aprobaron en build/deletion-fixed-proof-qa.log. La comprobación del proveedor con recursos remanentes pasó en build/deletion-release-qa.log (ese intento tuvo otro caso fallido, corregido después; no se presenta como suite completa aprobada). Integración HTTP local: nuevo health feature, CORS, acceso sin sesión denegado, comprobante inválido denegado y cuenta propietaria protegida; un caso aprobado en build/deletion-http-qa.log.

Reglas revisadas publicadas exclusivamente en base-af85d: build/deletion-rules-deploy.log confirma Deploy complete. Se conservaron los indices existentes y no se desplego un archivo vacio. La ampliacion Web permanece compilada, pendiente de verificar account-deletion-v1 en Render antes de reemplazar Hosting.

Caso adicional de investigación pendiente aprobado: build/deletion-investigation-qa.log. La evidencia conserva acceso exclusivo del personal autorizado tras anonimizar la cuenta; lectura estudiantil denegada. Secretos: comprobación final con archivo privado Firebase y Cloudinary presentes, 81 archivos frontend y 157 fuentes comprobadas, cero filtraciones; .env.local ignorado y no rastreado.
