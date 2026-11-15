## MatchU

### Enlaces
- Código: https://github.com/Danny26-dec/tinderunimatch
- Interfaz publicada: https://base-af85d.web.app
- Versión local integral: http://localhost:5858 (backend 127.0.0.1:8787 en este equipo).

### Versión estable
Commit ed4be95 conserva el Sprint 1 antes de incorporar Sprint 2. Credenciales de Cloudinary excluidas por .gitignore; comprobación de aislamiento sin filtraciones. No se cambió ningún plan ni se activó facturación.

### Sprint 1
26 historias con criterio acreditado. Siguen pendientes HU-08, HU-15, HU-16, HU-20, HU-27 y HU-28; motivos y evidencias individuales en SPRINT1_STATUS.md. Publicar/compilar no cierra esas validaciones.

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
El backend Node NO está alojado públicamente. Hosting sirve archivos estáticos; el cliente conserva el endpoint local configurado y admite MATCHU_API al compilar. La web publicada requiere el backend en el mismo equipo y los permisos de red local que solicite el navegador. En otro equipo las operaciones de perfil, medios y administración no funcionarán sin un backend HTTPS publicado. No se expusieron secretos para sortear esa limitación. No se activaron Cloud Functions/Cloud Run ni planes de pago.

Se necesita un alojamiento HTTPS gratuito/autorizado para Node con variables privadas y credenciales de servidor seguras para que la aplicación funcione íntegramente por Internet. Para usar la versión local, abrir localhost:5858 y mantener el backend ejecutándose en este equipo.

Validación humana agrupada pendiente: verificar segunda cuenta y completar perfil/fotos/carnet/activación cuando corresponda; revisar las seis HU pendientes; con dos cuentas elegibles comprobar preferencias, descubrimiento real, reciprocidad y envío/recepción de chat en ambas sesiones. No es necesario repetir rechazo/aprobación ya confirmados.

El resto de las 35 HU del Sprint 2 continúa pendiente: radar completo, cumpleaños/signos, animación, denuncia, desbloqueo/lista de bloqueados, preferencias de notificaciones y herramientas administrativas no incluidas aquí. El historial muestra los últimos 100 mensajes; paginación anterior y separadores por día pendientes. No se declara cerrado Sprint 2 ni se inició Sprint 3.

Publicación registrada: Firebase confirmó reglas y Hosting correctos, versión Hosting 09e291955b87c6c9. El informe distingue explícitamente publicación estática, backend local y validaciones reales pendientes.
