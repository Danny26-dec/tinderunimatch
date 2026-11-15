# MatchU · Resultados comprobados del Sprint 1

Fecha de la revisión: 14 de noviembre de 2026, America/La_Paz. Trabajo exclusivo en tinderunimatch y Firebase base-af85d. Documento oficial de 94 historias revisado; HU-01 a HU-32 corresponden a este Sprint. No se implementó Sprint 2.

## Correcciones sobre las observaciones manuales

- Perfil: secciones de datos personales, carrera propia, fotografías, carnet y publicación. Carrera propia de texto libre único, sin selector ni Otros; validación cliente/servidor. Conserva lectura de careerLabel en perfiles antiguos sin reescribirlos automáticamente. No guarda listas ni texto multilineal como carrera.
- Interfaz: tarjetas, campos con iconos, superficies y bordes redondeados, degradado de bienvenida y navegación existente. Paletas oficiales conservadas, oscuro por defecto y selección manual persistente. Referencia consultada: [Tinder en Google Play](https://play.google.com/store/apps/details?id=com.tinder), sin copiar recursos ni fotografías de terceros.
- Álbum: imágenes privadas cargadas, títulos explícitos de principal/portada/adicional, elección compartida principal=portada, cambio con álbum lleno, retirada y actualización del álbum. Reemplazo atómico de metadatos, reservas y máximo cuatro incluso con concurrencia. Al retirar la última foto se desactiva la visibilidad. La retirada elimina la referencia del álbum y bloquea su lectura por MatchU; no se ejecuta purga física automática en Cloudinary.
- Carnet: cámara y Seleccionar desde galería, vista previa antes de cualquier envío y posibilidad de elegir otra imagen. Consulta privada posterior. Sin mensaje permanente de éxito: muestra el estado real y motivo del rechazo; nuevo envío tras rechazo. Pendiente/aprobado no permiten duplicar evidencia.
- Vista previa: tarjeta con carrusel, indicadores y navegación, nombre/edad/carrera e información pública permitida. No muestra correo, fecha completa, apellido privado ni carnet. Visibilidad sigue exigiendo perfil completo, correo verificado, carnet aprobado y activación voluntaria.
- Corregido error real de Chrome al actualizar sesión administrativa: callbacks de setState devolvían un Future. Se sustituyeron por bloques síncronos, incluido el reintento de la vista previa.
- Intereses, hobbies, carreras múltiples y preferencias siguen separados conceptualmente y pendientes del Sprint 2 (HU-33–37). No se adelantaron filtros ni acciones de Descubrir, Match o Chat.

## Evidencia real actual

Consulta de base-af85d: perfil propietario guardado y adulto, dos fotos y un carnet persistidos; carnet pendiente, perfil no visible. No se modificaron sus imágenes, selecciones ni estado de revisión para probarlos.

tool/media-live-check.cjs leyó ambas fotos y el carnet reales desde Cloudinary: los tres devolvieron JPEG por la vía privada; las tres solicitudes sin firma devolvieron HTTP 401; los tres intentos ajenos fueron denegados por el servicio. Principal y portada apuntan a fotos existentes. No se mostraron imágenes, URL, UID ni contenido del carnet en los resultados. Esta es evidencia real del proveedor y del servicio de acceso; no sustituye un ataque con otra sesión del navegador.

Cloudinary ping HTTP 200. Consulta de plan: Free, sin cambios. .env.local ignorado y no registrado en Git. El verificador de aislamiento examinó 67 archivos de lib/web/build web y 15 archivos registrados, sin coincidencias de los valores de Cloudinary. Solo el backend carga las variables, sin imprimirlas.

La propietaria había confirmado acceso a las tres vistas, Equipo y auditoría, cambio de contraseña y salida/reingreso. La cuenta estudiante autorizada se conserva sin claims administrativos; su correo sigue sin verificar. Registro real y duplicado comprobados previamente. No se enviaron nuevos correos en esta revisión.

## Pruebas automatizadas de la versión corregida

| Comprobación | Resultado real |
|---|---|
| flutter analyze | Sin incidencias |
| flutter test | 20 aprobadas, una omitida en VM |
| Backend/reglas/medios en demo-matchu | 19 aprobadas, cero fallos |
| flutter build web --no-web-resources-cdn | Correcto |
| flutter run -d chrome --no-web-resources-cdn | Arranque conectado; reinicio en 5,6 s y recarga de la versión corregida |
| Cloudinary y medios existentes | Ping 200; dos fotos y carnet privados legibles; sin firma 401 |
| git diff --check y sintaxis Node | Sin errores, solo avisos de finales de línea de Git |
| Aislamiento de credenciales | Sin valores de Cloudinary en frontend/compilación o archivos registrados |
| npm audit de la revisión anterior | 0 altos/críticos, 14 moderados pendientes; no se afirma auditoría nueva en esta ejecución |

Las pruebas Flutter incluyen roles, formularios, temas, ojos independientes, aviso legal, acciones del álbum, confirmación previa de carnet y layout de la tarjeta pública a 360/1100 px en ambos temas. Se comprueba que no renderiza datos privados. Son pruebas de widgets con fixtures locales, no evidencia de fotos o usuarios reales.

Las 19 pruebas aisladas cubren permisos y revocación, protección propietaria, perfiles, carrera libre, edad de La Paz, categorías, paginación, reglas, visibilidad, foto inválida/EXIF/límites, concurrencia de cargas, reintentos, sustitución con cuatro fotos, retirada de última foto, carnet privado, rechazo/reenvío y decisión única. El proveedor multimedia falso se utiliza exclusivamente en emuladores.

## Investigación de la prueba omitida

test/web_infrastructure_test.dart exige kIsWeb: inicializa Firebase Web en una app nombrada, Auth sin persistencia y espera permission-denied al leer un perfil sin sesión. flutter test normal usa la VM; skip: !kIsWeb es deliberado por plataforma. No se quitó el skip para aparentar cobertura.

Se volvió a ejecutar flutter test --platform chrome test/web_infrastructure_test.dart. El runner quedó en loading y al detenerlo informó No tests ran. Resultado inconcluso, NO aprobado. El código Flutter del runner ya sirve CanvasKit localmente; no hay evidencia suficiente para atribuir este bloqueo a Firebase o a las credenciales. La versión de firebase_core_web inyecta módulos de gstatic; la descarga directa del SDK había respondido HTTP 200. No se alteró Firebase para eludir el problema.

El fallo anterior de descarga de CanvasKit al arrancar la app se evita sirviéndolo localmente con --no-web-resources-cdn. Eso no prueba por sí solo que todos los tests del runner Chrome funcionen. La revisión visual completa del navegador continúa pendiente.

## Estado y cierre

[32 historias, estado y evidencia](docs/SPRINT1_STATUS.md): 18 aprobadas según el criterio y evidencia indicados; 14 pendientes de recorridos reales o revisión de las correcciones. No hay un fallo funcional conocido reproducido de las observaciones que se haya dejado sin corregir, pero la prueba Web inconclusa y la QA pendiente impiden declarar cerrado el Sprint.

[Checklist manual único M01–M12](docs/SPRINT1_MANUAL_QA.md): realizarlo en una sola sesión con tus propias fotos y cuentas autorizadas. No es necesario subir imágenes aquí ni compartir claves. La revisión real del carnet debe hacerla la responsable antes de aprobar; no se modificó artificialmente su estado pending.

Términos ya incluye carnet 30 días después de finalizar verificación, auditoría 12 meses y soporte interno pendiente. Sin correo público inventado y sin eliminaciones automáticas. Backend local, sin despliegue público ni facturación. No se tocó TinderUni.


## Revisión de cierre del 15 de noviembre de 2026
Se detectó y corrigió el botón de guardado ausente y varios textos dañados. Dos nuevas pruebas de formulario aprobadas y flutter analyze limpio. Se ejecutó tool/web_readonly_smoke.dart en Chrome con resultado PASS para base-af85d, Auth sin sesión y lectura privada permission-denied, cero escrituras. No se repitieron las 20 pruebas Flutter ni las 19 de emuladores anteriores. El runner Web original sigue inconcluso, pero el criterio equivalente ya fue comprobado directamente en navegador. Ver docs/SPRINT1_CLOSURE.md: clasificación de las 14 HU y solo seis bloques personales, agrupados por cuenta/rol. Los estados reales siguen: dos fotos, carnet pendiente, visibilidad desactivada y estudiante sin correo verificado. No se modificaron para fingir aprobación.

## Corrección crítica de carnet (15 de noviembre)
Consultar docs/CARD_FLOW_RESULTS.md: bloqueo de carga pendiente corregido, sustitución segura, pantalla de decisión renovada, errores numéricos controlados, 16 pruebas backend y 16 Flutter aprobadas. Se reenvió una vez el mismo carnet real previamente autorizado: existe exactamente una pendiente, archivo privado (sin firma 401), historial conservado y claims sin cambio. No se aplicó aprobación ni rechazo real para fabricar evidencia. La validación de decisión en datos reales pasó sin consumir la prueba ni cambiar estado. Falta una decisión real desde el panel corregido antes de cerrar HU-23 y el Sprint.


## Notificaciones visuales y consolidación (15 de noviembre)
La responsable confirmó rechazo desde Administrador, aprobación desde Superadministrador y recepción de avisos. Lectura real: aprobado, dos avisos sin leer, privilegios intactos, carrera propia persistida y perfil completo/elegible/no visible. No se cambiaron esos datos. Campana con punto rojo y menú anclado compacto, lectura diferenciada, fecha/hora, scroll propio y cierre exterior/X. Se mantiene colección, destinatario y actualización readAt originales; solo se elimina el límite visual anterior para no ocultar avisos antiguos sin leer. Temas visibles Modo claro/Modo oscuro con sol/luna; paletas, selección manual y preferencias intactas. Siete pruebas nuevas del panel y dos de paletas/persistencia aprobadas; análisis limpio y compilación Web correcta. Ver matriz consolidada y checklist reducido actuales. No volver a ejecutar el flujo de carnet ya aprobado.


## Alcance global de la campana (15 de noviembre de 2026)
Comprobado sin modificar la aplicación ni sus reglas: la campana está en la cabecera común, fuera de la selección de vistas, para cualquier cuenta con correo verificado. Utiliza currentUser.uid como filtro recipientUid y como clave para recrear la suscripción al cambiar de cuenta. No hay condición owner, correo fijo ni rol en el componente de notificaciones.
Se ejecutaron exclusivamente cinco pruebas nuevas en el emulador demo-matchu (test/notifications.isolation.test.cjs): lectura/actualización propia para Estudiante, Administrador y Superadministrador; acceso/consulta/lectura ajena y alteración de contenido denegados para todos; listener continuo 1 sin leer → 0 → 1 con llegada propia; sin sesión o sin correo verificado denegado. Resultado 5/5 y salida 0. Los avisos ajenos nunca entran en el resultado de la consulta. No se crearon avisos ni se tocaron roles/cuentas en base-af85d. No se repitieron las siete pruebas visuales aprobadas. Esta evidencia es de SDK y reglas en emulador, no una nueva prueba manual de varias cuentas reales. El servidor de presentación no se reinició.


## Ajuste visual a las referencias (15 de noviembre)
Ver docs/UI_REFERENCE_UPDATE.md: acceso y portada universitaria, ilustración nativa, temas originales, selectores intrínsecos y navegación conservada. Análisis sin incidencias; pruebas visuales y regresiones afectadas aprobadas; capturas reales de acceso claro/oscuro revisadas en una sesión pública aislada. No hubo envíos de formularios, modificación de datos o roles ni avance al Sprint 2. Aplicación release actualizada en localhost:5858.

