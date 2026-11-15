## MatchU

### Enlaces
- Código: https://github.com/Danny26-dec/tinderunimatch
- Interfaz publicada: https://base-af85d.web.app
- Versión local integral: http://localhost:5858 (backend 127.0.0.1:8787 en este equipo).

### Versión estable
Commit ed4be95 conserva el Sprint 1 antes de incorporar Sprint 2. Credenciales de Cloudinary excluidas por .gitignore; comprobación de aislamiento sin filtraciones. No se cambió ningún plan ni se activó facturación.

### Sprint 1
27 historias con criterio acreditado. HU-08 validada por consulta real actual de Authentication; siguen pendientes HU-15, HU-16, HU-20, HU-27 y HU-28; motivos y evidencias individuales en SPRINT1_STATUS.md. Publicar/compilar no cierra esas validaciones.

### Sprint 2: implementación esencial inicial
- Intereses, pasatiempos, intenciones y preferencias separados del perfil. Chips eliminables, Otros abre texto personalizado; no se guarda literalmente Otros. Carreras múltiples, rango de edad, género y ciudad opcional. Persistencia privada mediante backend.
- Descubrir con paginación, filtros y exclusión de cuenta propia, perfiles no visibles/no elegibles, bloqueos y votos previos. Fotografías personales mediante lectura autenticada; nunca se entrega el carnet.
- Like, Pass y Superlike únicos. Match recíproco en transacción, identificador determinista y avisos idempotentes.
- Lista de conexiones y chat de texto con lectura en tiempo real de Firestore, hora/fecha, Unicode/emojis del teclado, validación y envío idempotente. Solo participantes y conexión activa. Bloqueo y finalización impiden nuevos mensajes; reglas bloquean lectura del chat bloqueado.

Estas funciones tienen código conectado a Firebase y pruebas en emulador; NO se declaran aprobadas de extremo a extremo con dos cuentas reales. No se inventaron perfiles, votos o chats en producción.

### Comprobaciones realizadas
- flutter analyze: sin incidencias.
- flutter build web --release --no-web-resources-cdn: compilación correcta; advertencia del análisis opcional Wasm por dependencias Web, sin impedir build JavaScript.
- 12 pruebas finales aprobadas: seguridad/transacciones sociales y regresión de reglas existentes. Exclusivamente demo-matchu en emulador; no son pruebas reales de usuarios. Java 21 existente de Android Studio; Java 8 del PATH inicial no era compatible.
- Hosting Sprint 1 publicado correctamente. Consulta pública HTTP 200; Authentication confirma localhost y base-af85d.web.app autorizados.

### Límites indispensables
El backend Node NO está alojado públicamente. Hosting sirve archivos estáticos. Se corrigió el cliente para que localhost solo se use en desarrollo: una página pública necesita MATCHU_API HTTPS explícito y no envía tokens al localhost del visitante. Mientras no haya URL del backend, las operaciones protegidas muestran indisponibilidad explícita. No se activaron Cloud Functions/Cloud Run ni planes de pago.

Se necesita un alojamiento HTTPS gratuito/autorizado para Node con variables privadas y credenciales de servidor seguras para que la aplicación funcione íntegramente por Internet. Para usar la versión local, abrir localhost:5858 y mantener el backend ejecutándose en este equipo.

Validación humana agrupada pendiente: revisar las cinco HU restantes; la segunda cuenta ya está verificada, pero todavía no tiene perfil/fotos/carnet/activación; con dos cuentas elegibles comprobar preferencias, descubrimiento real, reciprocidad y envío/recepción de chat en ambas sesiones. No es necesario repetir rechazo/aprobación ya confirmados.

El resto de las 35 HU del Sprint 2 continúa pendiente: radar completo, cumpleaños/signos, animación, denuncia, desbloqueo/lista de bloqueados, preferencias de notificaciones y herramientas administrativas no incluidas aquí. El historial muestra los últimos 100 mensajes; paginación anterior y separadores por día pendientes. No se declara cerrado Sprint 2 ni se inició Sprint 3.

Publicación registrada: Firebase confirmó reglas y Hosting correctos, versión Hosting 09e291955b87c6c9. El informe distingue explícitamente publicación estática, backend local y validaciones reales pendientes.

### Estabilización técnica

- Restauración: etiqueta remota stabilization-base-4d0f625; Sprint 1 y avance existente del Sprint 2 preservados. No se añadieron funciones del Sprint 2.
- Backend preparado para Node 24 público: 0.0.0.0/PORT, /healthz, dependencias de producción, CORS de Hosting y ADC mediante cuenta de servicio exclusiva de base-af85d. Firebase CLI queda solo en desarrollo; .env.local no se lee en producción. Valores secretos no incluidos en render.yaml.
- Error corregido: una cuenta suspendida aún podía leer chats y el personal suspendido podía conservar lecturas administrativas mediante el SDK directo. Reglas actualizadas para exigir cuenta activa, además del permiso vigente; el backend ya impedía las operaciones. Pruebas de estudiantes, terceros y personal suspendido.
- Pruebas nuevas: 4 de configuración Node, 2 de configuración Flutter y 11 en emuladores (incluyen regresión selectiva de reglas). Diez identidades de prueba independientes, seis estudiantes guardando a la vez, sesiones separadas y segunda sesión de la misma cuenta; persistencia tras reingreso y recepción de chat por SDK en tiempo real. Los perfiles/carnets/fotos de elegibilidad de estas pruebas son fixtures exclusivamente del emulador, nunca evidencia real de Cloudinary o verificaciones.
- flutter analyze sin incidencias. No se repitieron los recorridos reales de aprobación, rechazo o notificaciones confirmados por la propietaria.
- Evidencia real de solo lectura: ambas cuentas autorizadas verificadas; propietaria con dos fotos, principal/portada, perfil completo/elegible y tres vistas. La segunda cuenta mantiene únicamente Estudiante y aún no tiene perfil. Visible=false no prueba un ciclo de activación; HU-28 continúa pendiente.
- Índices: consultas actuales usan índices automáticos de campo único (__name__, status, type, recipientUid, timestamp, email, members ARRAY_CONTAINS y messages.createdAt). No se requiere índice compuesto para las consultas implementadas; consultas reales members ARRAY_CONTAINS, categorías con dos igualdades (fusión de índices), estado de solicitud y orden por documento correctas. No se desplegó un archivo vacío que eliminara índices existentes.
- Backend público y prueba entre dispositivos pendientes de la cuenta/secreto de Render. Configuración y pasos exactos en [BACKEND_PUBLICO.md](BACKEND_PUBLICO.md); no añadir método de pago. El plan gratuito sirve para demostración y puede suspenderse por inactividad/cuotas; no se declara una infraestructura de producción disponible.

Instalación aislada con npm ci --omit=dev: 178 paquetes y módulos de servidor cargados correctamente; Firebase CLI no instalado en ese entorno. Compilación release correcta y Chrome con Flutter/Firebase/CanvasKit cargados, recursos HTTP 200 y sin errores de consola observados. Una instancia Web en 5858 y un backend en 8787. Lecturas reales antes/después del reinicio con la misma huella de fotos/carrera/visibilidad, sin escrituras. Cloudinary informa plan Free; no se cambió.

Sincronización de estabilización confirmada: Hosting y reglas publicados exclusivamente en base-af85d; versión Hosting 0f9db85c74816913. La URL pública contiene el cliente que falla de forma explícita si no se configura MATCHU_API HTTPS, sin enviar tokens a localhost. El backend público sigue pendiente; no se declara comunicación entre dispositivos validada.

