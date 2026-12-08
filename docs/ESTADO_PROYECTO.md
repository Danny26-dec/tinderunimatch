## MatchU

### Estado vigente
- Roles vigentes: solo Usuario (Estudiante) y Administrador. El claim exacto administrador es requisito de acceso; las menciones en secciones anteriores son evidencia historica, no roles vigentes.
- Aceptación Sprint 2 interrumpida por fallo real de fotos de cuenta nueva. Causa: no existía perfil y se bloqueaba la carga antes de guardar datos académicos. Corrección global y complementos académicos/privacidad/gestos implementados y probados; ver SPRINT2_COMPLEMENTOS.md. Build preparado 07870366918513fb, pendiente de un despliegue agrupado de Render (sprint2-academic-v2) antes de Hosting. No se cierra Sprint 2 ni se inicia Sprint 3.
- Sprint 1: 32/32 aprobadas; cierre acreditado conservado.
- Hosting vigente: 6b039e30a1aa9cc5, HTTP 200 y SHA-256 iguales al build preparado; no-cache. Backend vigente: Render 72e1ea2de1b4, con account-deletion-v1; CORS y denegaciones comprobados sin eliminar cuentas reales.
- Sprint 2: 35 HU con implementación y QA aislado. La eliminación transversal HU-44 fue detectada, aprobada como política e implementada con recuperación de fallos; ninguna cuenta real fue eliminada. Ampliación 6b039e30a1aa9cc5 publicada y verificada con el backend nuevo.
- QA recuperado: pruebas aisladas de estudiantes y administradores, con sesiones simultaneas, reconexion, aislamiento y restauracion sintetica. Flutter analyze limpio; 104 pruebas aprobadas y una condicional Web omitida en VM.
- Sprint 2 requiere revisión personal agrupada antes de cerrarse; Sprint 3 sigue condicionado a ese cierre. Matriz de las 94 HU en HU94_ESTADO.md.
- Los apartados siguientes conservan evidencias históricas; no sustituyen este estado vigente.

### Enlaces
- Código: https://github.com/Danny26-dec/tinderunimatch
- Interfaz publicada: https://base-af85d.web.app
- Backend público: https://tinderunimatch.onrender.com
- Versión local integral: http://localhost:5858 (backend 127.0.0.1:8787 en este equipo).

### Versión estable
Commit ed4be95 conserva el Sprint 1 antes de incorporar Sprint 2. Credenciales de Cloudinary excluidas por .gitignore; comprobación de aislamiento sin filtraciones. No se cambió ningún plan ni se activó facturación.

### Sprint 1
32/32 HU aprobadas y cierre registrado en SPRINT1_STATUS.md. HU-27 confirmada por la responsable; HU-28 comprobada por API real y Firestore, restaurando su estado inicial. Avatar de 96 px publicado. Punto de restauración remoto sprint1-closed-32hu.

### Sprint 2: implementación esencial inicial
- Intereses, pasatiempos, intenciones y preferencias separados del perfil. Chips eliminables, Otros abre texto personalizado; no se guarda literalmente Otros. Carreras múltiples, rango de edad, género y ciudad opcional. Persistencia privada mediante backend.
- Descubrir con paginación, filtros y exclusión de cuenta propia, perfiles no visibles/no elegibles, bloqueos y votos previos. Fotografías personales mediante lectura autenticada; nunca se entrega el carnet.
- Acciones de Descubrir: Match y Pass. El Match enviado queda pendiente; solo la aceptación del destinatario crea una conexión y activa el chat.
- Lista de conexiones y chat de texto con lectura en tiempo real de Firestore, hora/fecha, Unicode/emojis del teclado, validación y envío idempotente. Solo participantes y conexión activa. Bloqueo y finalización impiden nuevos mensajes; reglas bloquean lectura del chat bloqueado.

Estas funciones tienen código conectado a Firebase y pruebas en emulador; NO se declaran aprobadas de extremo a extremo con dos cuentas reales. No se inventaron perfiles, votos o chats en producción.

### Comprobaciones realizadas
- flutter analyze: sin incidencias.
- flutter build web --release --no-web-resources-cdn: compilación correcta; advertencia del análisis opcional Wasm por dependencias Web, sin impedir build JavaScript.
- 12 pruebas finales aprobadas: seguridad/transacciones sociales y regresión de reglas existentes. Exclusivamente demo-matchu en emulador; no son pruebas reales de usuarios. Java 21 existente de Android Studio; Java 8 del PATH inicial no era compatible.
- Hosting Sprint 1 publicado correctamente. Consulta pública HTTP 200; Authentication confirma localhost y base-af85d.web.app autorizados.

### Límites indispensables
El backend Node está publicado en https://tinderunimatch.onrender.com y conectado realmente con Firebase base-af85d y Cloudinary. Hosting utiliza HTTPS de Render como destino de producción, también por defecto en el código; MATCHU_API permite configurarlo explícitamente y rechaza destinos privados en una página pública. Localhost se conserva únicamente para desarrollo. No se activaron Cloud Functions/Cloud Run ni planes de pago.

La versión publicada no requiere mantener el backend en este equipo. Las credenciales permanecen en el servidor/Secret Files. Render Free puede demorar su primer acceso después de inactividad. La responsable confirmó desde la web pública con Wi-Fi las tres vistas, la carga de fotos y el carnet privado; no se repiten esas comprobaciones.

Validación humana agrupada pendiente: revisar las tres HU restantes; la segunda cuenta ya está verificada, pero todavía no tiene perfil/fotos/carnet/activación; con dos cuentas elegibles comprobar preferencias, descubrimiento real, reciprocidad y envío/recepción de chat en ambas sesiones. No es necesario repetir rechazo/aprobación ya confirmados.

El resto de las 35 HU del Sprint 2 continúa pendiente: radar completo, animación, denuncia, desbloqueo/lista de bloqueados, preferencias de notificaciones y herramientas administrativas no incluidas aquí. El historial muestra los últimos 100 mensajes; paginación anterior y separadores por día pendientes. No se declara cerrado Sprint 2 ni se inició Sprint 3.

Publicación registrada: Firebase confirmó reglas y Hosting correctos, versión Hosting 09e291955b87c6c9. El informe distingue explícitamente publicación estática, backend local y validaciones reales pendientes.

### Estabilización técnica

- Restauración: etiqueta remota stabilization-base-4d0f625; Sprint 1 y avance existente del Sprint 2 preservados. No se añadieron funciones del Sprint 2.
- Backend preparado para Node 24 público: 0.0.0.0/PORT, /healthz, dependencias de producción, CORS de Hosting y ADC mediante cuenta de servicio exclusiva de base-af85d. Firebase CLI queda solo en desarrollo; .env.local no se lee en producción. Valores secretos no incluidos en render.yaml.
- Error corregido: una cuenta suspendida aún podía leer chats y el personal suspendido podía conservar lecturas administrativas mediante el SDK directo. Reglas actualizadas para exigir cuenta activa, además del permiso vigente; el backend ya impedía las operaciones. Pruebas de estudiantes, terceros y personal suspendido.
- Pruebas nuevas: 4 de configuración Node, 2 de configuración Flutter y 11 en emuladores (incluyen regresión selectiva de reglas). Diez identidades de prueba independientes, seis estudiantes guardando a la vez, sesiones separadas y segunda sesión de la misma cuenta; persistencia tras reingreso y recepción de chat por SDK en tiempo real. Los perfiles/carnets/fotos de elegibilidad de estas pruebas son fixtures exclusivamente del emulador, nunca evidencia real de Cloudinary o verificaciones.
- flutter analyze sin incidencias. No se repitieron los recorridos reales de aprobación, rechazo o notificaciones confirmados por la propietaria.
- Evidencia real de solo lectura: ambas cuentas autorizadas verificadas; propietaria con dos fotos, principal/portada, perfil completo/elegible y tres vistas. La segunda cuenta mantiene únicamente Estudiante y aún no tiene perfil. Visible=false no prueba un ciclo de activación; HU-28 continúa pendiente.
- Índices: consultas actuales usan índices automáticos de campo único (__name__, status, type, recipientUid, timestamp, email, members ARRAY_CONTAINS y messages.createdAt). No se requiere índice compuesto para las consultas implementadas; consultas reales members ARRAY_CONTAINS, categorías con dos igualdades (fusión de índices), estado de solicitud y orden por documento correctas. No se desplegó un archivo vacío que eliminara índices existentes.
- Backend público desplegado por la propietaria y comprobado por HTTPS. Configuración y mantenimiento en [BACKEND_PUBLICO.md](BACKEND_PUBLICO.md); no añadir método de pago. Se mantienen los límites de inactividad/cuotas del plan gratuito.

Instalación aislada con npm ci --omit=dev: 178 paquetes y módulos de servidor cargados correctamente; Firebase CLI no instalado en ese entorno. Compilación release correcta y Chrome con Flutter/Firebase/CanvasKit cargados, recursos HTTP 200 y sin errores de consola observados. Una instancia Web en 5858 y un backend en 8787. Lecturas reales antes/después del reinicio con la misma huella de fotos/carrera/visibilidad, sin escrituras. Cloudinary informa plan Free; no se cambió.

Sincronización anterior de estabilización: reglas publicadas en base-af85d; versión Hosting 0f9db85c74816913. La conexión pública posterior se acredita en el apartado siguiente.


### Conexión pública comprobada

- /healthz: HTTP 200, proyecto base-af85d; CORS de Hosting autorizado, origen ajeno rechazado y solicitud sin sesión denegada.
- Dos sesiones técnicas reales mediante Firebase Custom Token sobre las cuentas previamente autorizadas, sin cambiar claims: propietaria rol_historicoa/owner y estudiante sin privilegios. No son pruebas de ingreso mediante contraseña ni de un registro nuevo.
- Render consultó Firebase y Cloudinary: servicio de medios listo en ambas cuentas, dos fotos de la propietaria listadas y una fotografía real leída; carnet privado real leído y cola administrativa consultada. Estudiante: equipo y carnet ajeno denegados con 403. Consultas de notificaciones por UID autorizadas sin leer ni modificar bandejas ajenas.
- No se crearon perfiles, cargas, solicitudes, decisiones de revisión ni avisos de prueba en producción. Se generaron únicamente los eventos normales de sesión, acceso privado y denegación de las comprobaciones técnicas. No se repitió aprobación/rechazo ni se marcaron avisos como leídos.
- Chrome abrió Hosting en un contexto invitado aislado: Flutter/Firebase iniciados, petición real Hosting → Render correcta, preflight con Authorization válido, token inválido denegado, cero peticiones al API local y cero excepciones observadas. Esto es una prueba de navegador y origen público, no evidencia de un teléfono físico.
- Dos pruebas de configuración HTTPS aprobadas, flutter analyze limpio y build release correcto. Hosting sirve exactamente la compilación publicada, verificada por SHA-256, con el endpoint Render incluido.
- Registro, enlaces de correo y acceso personal por contraseña conservan sus evidencias anteriores; no se declara una nueva prueba completa de esos flujos desde un móvil. Aprobación y notificaciones conservan las confirmaciones personales existentes. No se elevó una cuenta adicional a administrador para probar: la vista Administrador de la propietaria comparte su sesión privilegiada y los administradores independientes conservan la cobertura previa en emulador.
- La responsable confirmó las tres vistas, fotos y carnet privados desde la web pública con Wi-Fi. No se exige repetirlo con datos móviles; el cierre restante corresponde únicamente a HU-27/28.
- Publicación reproducible: tool/publish-web.ps1 comprueba el backend, compila, verifica aislamiento de secretos y despliega únicamente Hosting de base-af85d; detiene la publicación ante un fallo.

Publicación pública actual confirmada: versión Hosting d9a376356f008e23, endpoint HTTPS https://tinderunimatch.onrender.com. Comprobación de aislamiento con las credenciales locales de Cloudinary y la clave privada Firebase: sin coincidencias en frontend ni archivos versionados; JSON privado excluido de Git. Sin cambios de roles, permisos, reglas ni planes en esta conexión pública.


### Confirmación de la responsable y contraste global

La responsable confirma personalmente desde la web pública con Wi-Fi: acceso a Estudiante, Administrador y rol histórico, carga de fotografías y consulta privada del carnet. Se conserva esta evidencia y no se repiten esos recorridos. Con las evidencias previas de persistencia y acciones aisladas, HU-15 y HU-20 quedan acreditadas; HU-16 confirmada posteriormente; permanecen pendientes HU-27 y HU-28.

Colores y componentes centralizados en lib/match_theme.dart. Selección #78356F con blanco (8,28:1); texto #3E243C en superficies claras y #FCECF8 en superficies oscuras. Contenedores, chips, segmentos, navegación, campos, menús, calendarios, diálogos, botones y mensajes comparten colores semánticos explícitos. Se eliminan opacidades del texto secundario que reducían la legibilidad; el texto sobre fotos tiene un fondo oscuro protegido y la hora del mensaje propio usa el color de su burbuja. Se conservan las paletas decorativas y los temas manuales/persistentes.

Pruebas de esta modificación: 24 pruebas Flutter aprobadas (contraste, componentes de los dos roles vigentes en ambos temas, disposición adaptable y privacidad de vista previa). Tras ajustar estados seleccionados/deshabilitados se repitieron solo las 8 de contraste afectadas: aprobadas. Cálculo WCAG por luminancia relativa: pares semánticos, fondos pastel, degradados muestreados y texto sobre fotos >=4,5:1. No equivale a certificar todos los criterios WCAG ajenos al contraste. Análisis sin incidencias.

Contraste publicado en Firebase Hosting (versión 1d614a5d82f03c0a), revisado visualmente en Chrome con los dos temas mediante contexto invitado aislado. Capturas locales en build/visual, sin datos de usuarios ni cambios de preferencias reales. La comprobación matemática de selección blanco/#78356F es 8,28:1. No se modifican roles, Firebase, Cloudinary ni planes.

### Sprint 2 — HU-38 y HU-39

Implementación conectada a Descubrir: coincidencia por día/mes de cumpleaños y por signo occidental convencional. Se calculan exclusivamente en el backend usando fechas privadas; la respuesta solo agrega sameBirthday, sameZodiac y el nombre del signo compartido. No publica fecha completa, año, correo o carnet, ni guarda datos derivados en los perfiles. Se mantienen todos los filtros de elegibilidad, visibilidad, bloqueos y votos.

Convención de signos por rangos de calendario: https://www.astrology.com/zodiac-signs (no es una carta astronómica con hora/lugar). La interfaz muestra chips compactos con el contraste global corregido; las fechas ausentes o inválidas no generan coincidencias.

Pruebas nuevas: 4 unitarias de fechas/límites/bisiestos/privacidad, 1 de integración real contra Firestore del emulador de Descubrir y 2 de interfaz en ambos temas: aprobadas. Solo fixtures del emulador; no se crearon perfiles de producción ni se modificaron los de las cuentas autorizadas. La comprobación de coincidencias entre dos estudiantes reales sigue pendiente de perfiles elegibles y visibles. Backend Render verificado después del despliegue manual confirmado por la responsable.

La interfaz de HU-38/39 está publicada en Hosting y comprobada por huella de compilación. Render anuncia birth-matches-v1 y revisión 1ceb62104934. Consulta real con sesión técnica autorizada: Descubrir devuelve 403 porque el perfil mantiene visible=false; se respeta la activación voluntaria. Cero candidatos comprobados: aún no se acredita una coincidencia positiva entre usuarios reales. No se modificaron perfiles ni visibilidad.

### Sprint 2 — denuncias: HU-42, HU-65 y HU-66

Código implementado para denunciar desde Descubrir o una conversación, elegir motivo y detalles, adjuntar opcionalmente evidencia privada y recibir confirmación únicamente tras guardar. Listado paginado por estado y revisión/resolución con decisión desde ambos paneles autorizados. La resolución notifica al denunciante; no aplica sanciones automáticas. No se declara cierre de estas HU hasta verificar su publicación y uso real.

Seguridad: permiso lógico reports comprobado contra el personal activo y su versión vigente; rol_historico conserva todos los permisos. Un administrador independiente necesita autorización explícita reports. No se modificaron permisos almacenados, Custom Claims ni IAM. Evidencia Cloudinary authenticated, acceso mediante backend al propietario o personal autorizado; colecciones privadas sin acceso directo del cliente. Resolución transaccional e idempotente: impide decisiones duplicadas y avisos repetidos. No se eliminaron datos ni se añadieron purgas automáticas.

Pruebas aprobadas: 7 de integración contra emuladores, 1 de rutas HTTP contra Auth/Firestore del emulador, 6 de interfaz en ambos temas y 5 de regresión de permisos. Las imágenes y usuarios de esas pruebas son fixtures controlados, no evidencia de cargas reales en Cloudinary. Se corrigió un controlador de formulario liberado antes de finalizar la animación de cierre. Compilación Web release correcta; advertencia del análisis opcional Wasm sin impedir la compilación JavaScript.

Render confirmado y comprobado en da5927bc3656; Hosting actualizado a 6dd276e9f7f1b903 y verificado por SHA-256. Consulta pública autenticada: propietaria 200 y estudiante 403 en listado, sin crear denuncias ficticias. La prueba positiva de evidencia y resolución requiere una denuncia legítima/autorizada; no se simula en producción. La versión pública anterior permanece estable mientras se prepara el despliegue.
### Prioridad actual: cierre del Sprint 1

Desarrollo de Sprint 2 y 3 pausado por instrucción de la responsable; se conservan las funciones ya implementadas. Documento oficial leído directamente: 94 HU, 32 del Sprint 1. Matriz consolidada con nombres oficiales y evidencias en [SPRINT1_STATUS.md](SPRINT1_STATUS.md). Continúan 30 aprobadas y 2 pendientes de validación final (27/28), sin convertir pruebas aisladas en evidencia de producción.

Verificación actual real de solo lectura: ambas cuentas autorizadas verificadas; dos fotografías y principal/portada persistidas, perfil propietario completo/elegible, visible=false, privilegios owner intactos. No se activó el perfil sin decisión voluntaria. Cuatro pruebas adicionales de UI de visibilidad aprobadas (ciclo, recreación de pantalla y rechazo, ambos temas), flutter analyze limpio. El contraste centralizado conserva la evidencia AA ya obtenida en ambos temas y roles.

Corregido un error del script de publicación en Windows PowerShell 5: un aviso informativo de Flutter por stderr abortaba con ErrorActionPreference=Stop. Ahora se evalúa el código de salida de compilación; el build fallido sigue impidiendo desplegar. Un timeout posterior de Google se resolvió reintentando únicamente el despliegue. Hosting finalmente confirma release completa y el artefacto servido coincide por SHA-256.
La comprobación visual autenticada adicional de bienvenida/vista previa en Chrome quedó inconclusa (instrumentación/sesión temporal); no se le atribuye aprobación ni se considera un fallo funcional confirmado de la aplicación. Se conserva la confirmación personal pendiente y la cobertura anterior de componentes. No se generaron escrituras de perfil.

### Ajustes visuales de cierre del Sprint 1

HU-16 confirmada personalmente: saludo y accesos correctos; aprobada. Saludo cambiado a 24 px y peso 600. Cabecera compartida entre edición y vista pública: portada 16:9, avatar circular pequeño superpuesto abajo a la izquierda y nombre/edad/carrera debajo. Carrusel con portada y solo fotos adicionales, flechas, indicadores y gesto táctil; sin adicionales muestra solo portada. Principal y portada pueden usar el mismo archivo. No se modificaron fotos ni documentos de producción.

El recuadro + / Añadir más fotos vive exclusivamente en edición y ofrece galería/cámara, usando las mismas rutas existentes y el límite de cuatro fotos. La vista pública mantiene una lista explícita de datos permitidos y no incluye botones de edición, correo ni carnet. Se conserva el contraste de ambos temas y la adaptación móvil/escritorio.

9 pruebas nuevas aprobadas (cabecera, geometría, carrusel/gesto, privacidad, selector/límite y saludo). Las 9 pruebas de regresión afectadas de fotos y chips también aprobaron. Se corrigió el desbordamiento descubierto en el menú; se repitieron solo las 9 pruebas nuevas, todas aprobadas. flutter analyze sin incidencias. Son pruebas de componentes con imágenes locales, no nuevas cargas reales ni validación física de cámara. Sprint 2 y 3 continúan pausados; HU-27/28 conservan la validación final pendiente.

### Corrección conjunta HU-27 y HU-28 tras revisión personal

La responsable comunicó problemas en la versión publicada; no se considera cerrado el Sprint 1. Se conservan 30 HU acreditadas y la validación real final de HU-27/28 pendiente después de esta corrección.

Causas encontradas: el recuadro Añadir más fotos estaba debajo de tarjetas altas, fuera de la zona inmediatamente visible; el carrusel excluía la foto principal además de la portada, dejando una sola imagen cuando existían dos. Ahora se presenta portada + todas las demás fotografías guardadas, sin duplicar la portada. Avatar circular de 72 px exteriores/64 px de imagen, superpuesto 36 px abajo a la izquierda; nombre, edad, carrera y semestre debajo, con separación explícita. Los identificadores guardados tienen prioridad para elegir portada y principal. No se alteraron fotografías ni documentos reales.

En edición, el recuadro + de 48 px y Añadir más fotos aparece antes de los controles; Organizar fotografías despliega las acciones existentes de cambiar/quitar/principal/portada. Cámara/galería y máximo cuatro conservan sus rutas/validaciones. Vista pública sin añadir ni editar y con la misma lista permitida de datos públicos.

La visibilidad ejecutaba el guardado y después dos lecturas de Firestore (usuario privado y perfil) mediante refreshPublic, reconstruyendo el formulario. Se eliminó esa recarga: control con estado local, indicador Guardando inmediato, bloqueo de pulsaciones duplicadas, confirmación tras respuesta satisfactoria del backend y restauración del valor anterior con error si falla. Se actualiza la copia confirmada utilizada por Vista previa sin reconstruir fotos/formulario. No se modifica el requisito de elegibilidad ni los roles. La latencia de red/arranque del servidor gratuito no se convierte en una confirmación anticipada.

15 pruebas de componentes afectados aprobadas: geometría, semestre, carrusel con todas las fotos restantes, privacidad y acceso visible a añadir; cuatro casos nuevos diferidos de éxito/fallo y ambos temas verifican una sola petición, cero lecturas adicionales y cero reconstrucciones del bloque multimedia. Son repositorios/imágenes aislados, no cargas ni cambios reales de visibilidad. flutter analyze sin incidencias. Cabeceras no-cache para JavaScript de entrada, bootstrap y service worker evitan reutilizar archivos desactualizados al recargar después del despliegue; sin cambios de reglas, backend o planes. Sprint 2 y 3 siguen pausados.

Corrección HU-27/28 publicada: Hosting 0a55a8325ef39ac2, HTTP 200, SHA-256 idéntico al build local y Cache-Control no-cache confirmado. Sin despliegue ni cambios del backend.


### Publicación pendiente y caché del arranque

Se conserva el diseño de HU-27/28 ya implementado; no se añaden funciones. El recuadro de edición usa ahora un signo + de texto de 48 px y debajo la etiqueta exacta Añadir foto, sin depender de la fuente de iconos. Cuatro pruebas específicas de ese cambio aprobaron; no se repitieron los recorridos personales anteriores. flutter analyze sin incidencias.

El arranque generado todavía registraba el service worker de caché de Flutter; los archivos servidos ya coincidían entre localhost y Hosting, pero una pestaña cargada o su caché podían conservar la presentación anterior. No se confirmó visualmente el estado de la ventana personal. Corrección: bootstrap personalizado compatible con Flutter, sin registrar otro worker de caché, que retira exclusivamente el worker flutter_service_worker.js del mismo ámbito. No accede a cookies, localStorage, IndexedDB ni cachés de datos; no borra sesiones ni preferencias. La publicación versiona por SHA-256 las direcciones del bootstrap y del entrypoint JavaScript para evitar las claves del worker antiguo; la portada raíz también exige revalidación HTTP. La versión nueva se aplica al abrir o recargar la página, sin interrumpir automáticamente formularios abiertos.

Tres pruebas aisladas del arranque aprobaron: rutas versionadas, retirada exclusivamente del worker autorizado y continuación del arranque si falla esa consulta. Guía técnica: https://docs.flutter.dev/platform-integration/web/initialization. La comprobación visual corresponde a la responsable por su instrucción; no se automatiza su ventana ni se declara el cierre real de HU-27/28 antes de esa confirmación. Sprint 2/3 pausados; sin cambios del backend, roles, medios ni planes.

Publicación de caché corregida comprobada: release 8128dde5e7bf7950, HTTP 200, bootstrap versionado y SHA-256 público idéntico al build; raíz y JavaScript con no-cache. Enlace de comprobación: https://base-af85d.web.app/?matchu_release=8128dde5e7bf7950

### Cierre oficial Sprint 1: 32/32
HU-27 confirmada personalmente. HU-28 aprobada por ciclo real autorizado mediante backend/Firebase, ambos estados persistidos y estado inicial restaurado; fotos y roles intactos. Sesión técnica, no prueba nueva de contraseña. Matriz actual en SPRINT1_STATUS.md. Único ajuste visual solicitado: imagen circular 96 px, sin modificar los demás elementos. Desarrollo de Sprint 2 reautorizado; se conservan las funciones existentes.


### Estado actual Sprint 2
Implementación de las 35 HU consolidada en SPRINT2_STATUS.md, separando pruebas aisladas de validación real. Hosting conserva el Sprint 1 estable mientras Render sigue en da5927b; el backend completo debe anunciar sprint2-complete-v1 antes de publicar su interfaz. La verificación de publicación impide hacerlo sobre rutas ausentes. No se declara cierre del Sprint 2 ni cumplimiento del plazo de las 20:00, ya transcurrido. Sprint 3 no iniciado.

### Render y Hosting: ampliación Sprint 2
Render 37b8f4889dcd validado por HTTPS: las dos cuentas acceden a sus preferencias/notificaciones/bloqueados; propietaria recibe datos administrativos y fotografía real; estudiante recibe 403 para administración y fotografía ajena. CORS correcto, cero perfiles/interacciones de producción creados para fingir resultados. Corrección de paginación de conexiones probada con 51 relaciones en emulador. Análisis sin incidencias y build release correcto; revisión de secretos sin filtraciones. La aceptación integral real del Sprint 2 sigue pendiente. Actualmente hay 3 usuarios, 1 perfil visible y 0 matches según consulta real; hacen falta al menos dos perfiles reales elegibles y activos para validar reciprocidad/chat. Sprint 1 32/32 cerrado; Sprint 3 0/27, no iniciado.

### Publicación del bloque 72e1ea2
Render confirmado Live por la responsable y verificado: revisión 72e1ea2de1b4, proyecto base-af85d y account-deletion-v1. Hosting publicado sin recompilar ni cambiar código; SHA-256 coincide con el artefacto preparado 6b039e30a1aa9cc5. CORS autorizado, origen ajeno rechazado, sesión ausente denegada, eliminación sin sesión 401 y comprobante inválido 403. Comprobación de secretos con Firebase privado y Cloudinary presentes: cero filtraciones. Aceptación personal agrupada en ACEPTACION_SPRINT2.md; Sprint 2 sigue abierto y Sprint 3 no iniciado. Este registro sustituye cualquier referencia histórica a publicación pendiente.

## Publicacion verificada
Render f4548e1dd867 comprobado con sprint2-academic-v2. Hosting 07870366918513fb publicado: HTTP 200, SHA-256 identico al artefacto preparado y Cache-Control no-cache. Evidencia: build/published-academic-verification.json. La publicacion ya no esta pendiente; las referencias anteriores a espera de Render son historicas. Aceptacion personal pendiente; Sprint 2 abierto y Sprint 3 no iniciado. Enlace: https://base-af85d.web.app/?matchu_release=07870366918513fb

## Revision personal: fotos aprobadas, buscador y carreras
La responsable confirmo la carga real de fotografias de la segunda cuenta; solucion global por UID y QA previo con 20 cuentas nuevas. Buscador superior derecho de Admin/Administrador con permisos completos y desplegable multiple Carreras de interes corregidos sin tocar carrera propia. Evidencia y dos comprobaciones pendientes en SPRINT2_BUSCADOR_CARRERAS.md. Build ea1e4e2c4a5faa6a listo; API sprint2-user-search-v3 pendiente de despliegue agrupado. Sprint 2 abierto, Sprint 3 no iniciado.

Publicacion confirmada: Render ebac90201672 y Hosting ea1e4e2c4a5faa6a, HTTP 200, SHA-256 identico y no-cache. La responsable realizara la revision visual y Match. Sprint 2 permanece abierto. Por instruccion expresa se autoriza adelantar Sprint 3 exclusivamente en rama/carpeta aisladas, sin sustituir esta version estable.


## Sprint 3 aislado autorizado

Se conserva main/Hosting ea1e4e2c4a5faa6a. Sprint 2 abierto: la responsable está comprobando carreras de interés, buscadores y Match. La rama sprint3/isolated incorpora las 27 HU de multimedia, historial, estadísticas y reportes sin sustituir la versión pública. Detalle por HU y limitaciones en [SPRINT3_STATUS.md](SPRINT3_STATUS.md). Ninguna HU nueva se declara cerrada sin aceptación y funcionamiento público acreditado.


## Integración final autorizada — 16/11/2026

Main integra por fast-forward `cfcec9d` y conserva las correcciones del Sprint 2. GitHub sincronizado. Recuperación: etiqueta remota `stable-sprint2-before-sprint3-20261116` (`709df17`), artefacto exacto `ea1e4e2c4a5faa6a` preservado localmente y en el historial de Hosting. Compilación preparada: `4f08c5b52951e591`. Se solicitó un solo despliegue agrupado en Render de cfcec9d; Hosting se mantiene hasta verificar el API nuevo. La publicación se acreditará mediante revisión/hash, no por la sola existencia del código. Sprint 1 32/32 cerrado; Sprint 2 y Sprint 3 conservan las aceptaciones personales pendientes.


## Publicación final verificada — 16/11/2026

Firebase Hosting **4f08c5b52951e591** publicado: https://base-af85d.web.app/?matchu_release=4f08c5b52951e591 . HTTP 200, SHA-256 público idéntico al artefacto preparado y Cache-Control no-cache. Render **9e30d2e89ad8**, API sprint3-media-insights-v1. Estudiante, 8 módulos administrativos y 10 de rol histórico integrados y conservados; sin cambiar roles ni permisos.

Verificación real del bloque nuevo: estadísticas Firestore conciliadas, reporte general persistido y reabierto, PDF de 4443 bytes, auditoría de exportación, estudiante sin acceso avanzado, acceso SDK directo a reportes denegado y CORS de adjuntos correcto. Sesiones técnicas autorizadas, no pruebas nuevas de contraseña. Se creó un reporte general real y sus eventos normales de auditoría; no se crearon perfiles sintéticos, votos, mensajes ni archivos de chat en producción. Conciliación histórica solo de metadatos, sin leer textos de conversaciones. Secretos ignorados y sin coincidencias en frontend/archivos versionados; planes intactos.

**Cierre:** Sprint 1 32/32 acreditado; Sprint 2 35 HU implementadas y Sprint 3 27 implementadas, ambos con aceptación personal pendiente. No se declara 94/94 aprobado. Faltan únicamente los recorridos personales no confirmados: carreras/buscadores/Match y chat, y el bloque nuevo de multimedia real, micrófono y revisión de estadísticas/reportes. No repetir carnet, notificaciones o fotos ya aprobados. Evidencia: [qa/publicacion-final-2026-11-16.json](qa/publicacion-final-2026-11-16.json). Punto previo recuperable: etiqueta stable-sprint2-before-sprint3-20261116 y artefacto ea1e4e2c4a5faa6a.


## Corrección social publicada y complemento administrativo

Hosting 7a7bb58954fcc154 con Render 2a7ec7009d21: guardado automático completo de preferencias, radar de búsqueda y celebración de Match con retratos privados. Evidencia pública en qa/correccion-social-publica-2026-11-16.json. Like hacia Dino persistido sin reciprocidad; no se creó un Match artificial. Las cinco listas de ambas cuentas coinciden con Firestore. Complemento Universidad/Ciudad/Signo con conteo global y corrección de etiqueta de permiso Administrador con permisos completos, probado y preparado para una publicación posterior. No se declara aprobación de aceptación personal pendiente.


## Versión definitiva recuperada y publicada — 16/11/2026

Enlace: https://base-af85d.web.app/?matchu_release=5e1a6069479c6c5a . Hosting confirmado HTTP 200, hash idéntico y no-cache. Frontend 3ec3cd7; Render a216dc4ae89e, sin necesidad de otro despliegue para el texto/icono final. Campo «¿En qué universidad estudias?» con graduación y texto libre; universidad opcional, carrera propia conservada. Filtros administrativos Universidad/Ciudad/Signo y conteos reconciliados con datos reales. Error de pantalla gris en rol histórico corregido mediante etiqueta global de permiso; 8 módulos de Administrador y 10 de rol histórico conservados, controles en ambos temas probados. Estadísticas/PDF reutilizan la evidencia API real previamente acreditada, sin repetir sus operaciones.

Pendiente de aceptación personal: revisión visual completa; Match recíproco, chat y adjuntos reales. Like hacia Dino acreditado sin fabricar reciprocidad. Las cinco listas de preferencias de ambas cuentas coinciden con Firestore y tienen guardado automático/recuperación probados. Universidad con valor no vacío solo validada en emulador: ningún usuario la había registrado al consultar producción. No se declara cierre falso de Sprint 2/3. Evidencia: qa/correcciones-finales-2026-11-16.json y QA_CORRECCION_SOCIAL.md.


## Diagnóstico de Descubrir y verificación de chat

Versión e35152668ce34f61 publicada y hash/HTTP 200/no-cache acreditados: https://base-af85d.web.app/?matchu_release=e35152668ce34f61 . No hay cambios de backend: Render a216dc4 sigue compatible. La inspección autorizada encontró perfiles completos, aprobados, visibles y activos; la exclusión se debe a un filtro opcional de signo incompatible y al voto ya registrado, no a privilegios administrativos. No se alteraron filtros, visibilidad ni votos. La responsable eligió ajustar personalmente su filtro y emitir el Like recíproco.

Se añadió explicación de filtros propios y de la exclusión de tarjetas votadas, y se espera cualquier guardado pendiente antes de consultar Descubrir. Cabecera de chat con fotografía privada y nombre del contacto, regreso y menú; se conservan burbujas, fechas, horas, receipts, emojis, adjuntos y bloqueo/denuncia/unmatch. No se expone fecha completa de nacimiento ni datos de perfiles no elegibles.

QA específico: 6/6 integración con 20 estudiantes, 2 administradores y 1 rol_historico, incluidas dos sesiones SDK independientes recibiendo mensajes en tiempo real, Match único, conservación del voto, retratos restringidos, imagen/PDF/audio, receipts y revocación. Archivos y usuarios exclusivamente aislados; no es evidencia de multimedia real en Cloudinary. Flutter 12/12; analyze limpio y build Web correcto. Se corrigió una constante de texto detectada al compilar y se repitieron los casos afectados antes de publicar.

La última lectura técnica de las dos cuentas reales todavía no acreditó Match activo ni mensajes/adjuntos bidireccionales: no se declara cierre personal de Sprint 2/3 ni se fabrican datos para ello. La única intervención necesaria es la elección de filtro/Like desde la cuenta y posterior recorrido real de conversación. Evidencia mínima: qa/descubrir-chat-2026-11-16.json. Se conservan las 94 HU, los 8 módulos administrativos y los 10 de rol histórico; planes y permisos intactos.
