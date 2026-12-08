# Sprint 2 · Correcciones y requisitos complementarios

Fecha: 16/11/2026. Sprint 2 **abierto**. La responsable detectó el fallo de fotografías durante aceptación y pidió estos complementos. No se agregan HU a la numeración oficial: siguen siendo 94, distribuidas 32/35/27. Sprint 3 no iniciado.

| Requisito complementario | HU relacionadas | Implementación | Estado |
|---|---|---|---|
| SUP-S2-FOTOS | Regresión HU-20; requisitos de HU-21 a 25 conservados | Fotografías antes de guardar datos académicos, en borrador privado; máximo cuatro; sustitución, principal, portada y eliminación conservados. Carnet continúa exigiendo datos guardados. | Código y QA aislado aprobados; pendiente desplegar y confirmar foto real de la segunda cuenta. |
| SUP-S2-ACADEMIA | HU-33 a 37, 40, 43, 44 | Carrera propia única independiente; múltiples carreras de interés con buscador sin tildes, Otros al final, chips X y deduplicación. Filtros y afinidad del backend usados por Descubrir y Radar. | Código y QA aprobados; revisión personal pendiente. |
| SUP-S2-PRIVACIDAD | HU-38 y 39 | Edad vigente y signo derivados de DOB; filtro opcional de signos; mostrar signo y cumpleaños son decisiones privadas independientes, desactivadas por defecto. | Código y QA aprobados; revisión personal pendiente. |
| SUP-S2-GESTOS | HU-43 a 49 | Match a la derecha y Pass a la izquierda; indicadores y animación, touch/mouse, umbral contra arrastres cortos, bloqueo de pulsaciones repetidas y recuperación de error. El Match queda pendiente hasta la respuesta del destinatario. | Corrección local en revisión; aceptación personal pendiente. |

## Causa real de fotografías

Diagnóstico de solo lectura con las dos cuentas autorizadas: ambas verificadas, activas y aceptadas por el API. Cloudinary devolvió `ready=true` y `/media/photos` HTTP 200 a ambas. La segunda cuenta no tenía documento `profiles/{uid}`, fotografías ni trabajos de carga. La interfaz deshabilitaba fotos mediante `profileReady`, y el backend exigía nombre/carrera guardados antes de cualquier imagen. El bloqueo inicial impedía llegar a Cloudinary; no se observó un rechazo de permisos de almacenamiento para esa cuenta.

Se permite ahora que una cuenta activa y verificada guarde sus fotos en un borrador propio, sin inventar nombre, carrera, edad, aprobación ni datos de otra persona. Se conservan `complete=false`, `eligible=false`, `visible=false` mientras no cumpla requisitos. El backend sigue tomando el UID de la sesión, validando bytes reales JPG/PNG/WebP, 5 MB, resolución y metadatos; Cloudinary sigue siendo autenticado. El carnet requiere datos académicos guardados y no se publica nunca. No se debilitaron reglas ni se modificaron permisos de roles o credenciales.

La interfaz mantiene selección y confirmación previa de imagen; las miniaturas se solicitan en paralelo, máximo cuatro. El stream de perfil se reutiliza y el borrador sin carnet no abre una suscripción adicional de verificación. La cámara conserva permiso explícito y la galería sigue disponible como alternativa. Las pruebas de selección utilizan proveedores aislados y no acreditan permisos físicos de cámara ni una subida nueva a Cloudinary real.

## Academias y privacidad

Las preferencias nunca modifican la carrera propia. El buscador opera sobre el catálogo existente y los datos personalizados quedan en las preferencias propias, sin conceder permiso de edición de categorías. La afinidad académica y los filtros son de servidor; Radar muestra esos mismos candidatos, no una lista ficticia.

La edad se calcula con calendario America/La_Paz y DOB privado; se actualiza al guardar y se deriva al consultar candidatos y detalle administrativo. El signo es una convención tropical, sin interpretación astrológica adicional. Con consentimiento se muestra únicamente día/mes del cumpleaños, nunca el año o la fecha completa. Las coincidencias se muestran con consentimiento de ambas partes. Un filtro de signos solo incluye perfiles que autorizaron mostrarlo, evitando deducir signos ocultos mediante consultas.

## Gestos

Se requiere recorrido horizontal suficiente antes de enviar Match o Pass; el desplazamiento corto o vertical no vota. Durante el envío se bloquean gestos y botones repetidos; la tarjeta solo se retira tras respuesta exitosa del servidor. Si falla, permanece y se muestra un mensaje breve. El Match en Descubrir queda pendiente y genera una notificación con nombre real, consulta de perfil y acciones Pass/Match. Solo una respuesta Match crea una conexión; Pass no envía aviso de rechazo. Cuando se agota una página se solicita la siguiente disponible. En Descubrir, las fotos se recorren con flechas/indicadores; el carrusel táctil de otras vistas permanece intacto.

## Evidencias

| Prueba | Resultado obtenido | Evidencia / entorno |
|---|---|---|
| Fotos de 20 cuentas recién creadas, ninguna con perfil previo | Carga, borrador privado, sustitución, principal/portada compartida, eliminación y persistencia aprobadas; sin privilegios administrativos | `test/new_student_photos.integration.test.cjs`; Auth/Firestore demo-matchu y proveedor de imágenes aislado |
| Regresión de medios, formatos, EXIF, tamaños, concurrencia y carnet | 9 casos aprobados, incluyendo los tres de cuentas nuevas | `build/new-student-photos-qa.log`; ninguna foto sintética en producción |
| Calendario y privacidad | 5 casos aprobados; límites de los 12 signos, fechas inválidas y cambio de edad a medianoche de La Paz | `test/birth_matches.test.cjs` |
| Social, permisos y sesiones afectadas | 24 casos aprobados; un caso de paginación falló por reutilizar una cuenta con un match anterior | `build/academic-social-qa.log`; no se declara esa corrida completamente aprobada |
| Paginación corregida | Cuenta de prueba independiente, caso repetido aprobado; sin cambio en lógica productiva | `build/pagination-fixture-retest.log` |
| Filtros académicos y edad administrativa | 2 casos nuevos aprobados: carrera propia intacta, filtros positivos/negativos y DOB no expuesto | `build/academic-roles-qa.log` |
| Galería/cámara y gestos UI | Vista previa sin carga anticipada; cuenta sin perfil puede seleccionar; touch/mouse, flechas sin voto, umbral y error controlados | `test/new_student_photos_ui_test.dart`, `test/academic_swipe_ui_test.dart`; fixtures locales |
| Regresión Flutter final | **113 aprobadas, 1 exclusiva Web omitida en VM**; ambas paletas y tres roles conservados | `build/academic-final-flutter-tests.log` |
| Análisis y compilación | Analyze limpio; build Web release correcto (71,2 s); artefacto **07870366918513fb** | `build/academic-final-analysis.log`, `build/academic-final-web-build.log` |

Las suites se solapan; no sumar sus cifras como pruebas únicas. Los fallos de las primeras pruebas UI fueron del montaje aislado: se separó el estado «sin enviar» de la consulta Firebase y se seleccionó el menú correcto. No se usaron esos intentos como aprobaciones. No se borraron cuentas, fotos ni datos reales durante QA.

## Publicación y aceptación pendiente

El backend nuevo debe anunciar `sprint2-academic-v2`. Se solicita **un único despliegue agrupado** de Render, sin tocar secretos, permisos ni plan; después se publicará el artefacto preparado y se verificará su SHA-256. Hasta entonces Hosting conserva la versión anterior estable.

Después de publicar, único recorrido afectado:

1. **B, segunda cuenta:** en Editar perfil, antes de guardar datos si todavía faltan, elegir una foto real desde galería, revisar y confirmar. Añadir una segunda desde cámara si está disponible. Probar principal/portada, incluida una misma imagen para ambas, sustituir o quitar solamente una foto de prueba propia. Recargar y volver a entrar una vez: fotos y selección deben persistir. El borrador no debe aparecer públicamente por haber subido imágenes.
2. **A y B:** conservar una carrera propia; en preferencias buscar varias carreras, usar Otros con texto, quitar un chip y guardar. Confirmar persistencia de intereses, hobbies e intención. Para encontrarse, incluir la carrera real de la otra cuenta y usar filtros compatibles.
3. **Antes de votar:** B elige mostrar u ocultar signo y cumpleaños; A actualiza Descubrir y comprueba la decisión, sin año ni DOB completo. Probar filtro opcional del signo autorizado y retirarlo antes de continuar. No cambiar fechas reales para fabricar coincidencias.
4. **Par de prueba aislado:** probar arrastre corto que vuelve sin votar; A pulsa Match y B recibe el aviso con perfil y elige Pass o Match. Pass no crea conexión ni habilita chat. Match crea una conexión, dos avisos de confirmación y una celebración de un segundo; iniciar conversación. Probar en ambos temas. No usar cuentas reales para generar interacciones durante QA automático.

No repetir carnet, contraseña, notificaciones del Sprint 1 ni casos ya confirmados que no resultaron afectados. Los casos del checklist anterior que aún no se hayan informado siguen pendientes; no se convierten automáticamente en aprobados. Se solicita respuesta agrupada antes de cerrar Sprint 2 y comenzar Sprint 3.

## Publicacion verificada
Render f4548e1dd867 comprobado con sprint2-academic-v2. Hosting 07870366918513fb publicado: HTTP 200, SHA-256 identico al artefacto preparado y Cache-Control no-cache. Evidencia: build/published-academic-verification.json. La publicacion ya no esta pendiente; las referencias anteriores a espera de Render son historicas. Aceptacion personal pendiente; Sprint 2 abierto y Sprint 3 no iniciado. Enlace: https://base-af85d.web.app/?matchu_release=07870366918513fb
