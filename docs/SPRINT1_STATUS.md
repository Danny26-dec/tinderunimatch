# MatchU · Consolidación del Sprint 1

15 de noviembre de 2026, America/La_Paz. Referencia oficial: MatchU_Version_3.2_Web.docx, 94 historias repartidas 32/35/27. Esta matriz sustituye los estados históricos anteriores. Sprint 2 iniciado posteriormente por autorización expresa; ver ESTADO_PROYECTO.md.

27 historias con criterio comprobado; 5 conservan evidencia final pendiente (15,16,20,27,28). HU-08 cerrada por consulta real de Authentication durante la estabilización. No son cinco errores conocidos de código: incluyen validación personal/visual no acreditada. No se repiten casos ya realizados; basta confirmar resultados previos. Se mantienen separados los tests de emuladores/widgets y las evidencias reales.

La responsable confirmó rechazo desde Administrador, aprobación desde Superadministrador y recepción de avisos. La lectura real posterior confirma carnet aprobado, dos notificaciones (dos sin leer en esa consulta), cuenta propietaria verificada/privilegios intactos, carrera libre guardada y perfil completo/elegible, visible=false en la consulta actual. La consulta real de estabilización confirma emailVerified=true en la segunda cuenta autorizada, sin privilegios administrativos.

| HU | Historia | Estado | Evidencia | Pendiente o límite |
|---|---|---|---|---|
| 01 | Acceso propietario | Aprobada | Claims reales; propietaria confirmó tres vistas sin salir; protección en emulador. | M01: regresión visual tras corrección de refresco. |
| 02 | Acceso administrativo | Aprobada | Acceso real de propietaria y dos administradores aislados con permisos distintos. | M01 complementario; no se elevó la cuenta estudiante real. |
| 03 | Permisos por operación | Aprobada | Reglas/backend niegan privilegios al estudiante y operaciones sin permiso; regresión 19/19. | Combinaciones adicionales solo en emuladores. |
| 04 | Invitar equipo | Aprobada | Concesión únicamente a cuenta existente verificada, probada en emulador; servidor Admin SDK. | Sin invitación real adicional ni correos no autorizados. |
| 05 | Gestionar permisos | Aprobada | Revocación/versionado/protección propietaria probados en emulador. Corregido refresco setState/Future. | No se cambió el rol del estudiante real. |
| 06 | Privacidad | Aprobada | Dos fotos y carnet reales: lectura privada correcta, sin firma 401 y acceso ajeno denegado; reglas deny-by-default. | Prueba real de proveedor/servicio por lectura, no sesión de atacante en navegador. |
| 07 | Registro | Aprobada | Cuenta autorizada creada realmente; UID, ingreso y duplicado comprobados; sin claims administrativos. | M02: repetir mensaje visual si se desea. |
| 08 | Verificación de correo | Aprobada | Enlace real enviado previamente; consulta real actual confirma emailVerified=true en ambas cuentas y rol exclusivamente estudiante en la segunda. No se cambió ese estado mediante Admin SDK. | No repetir el enlace; bloqueo de cuenta sin verificar comprobado con una identidad independiente del emulador. |
| 09 | Inicio de sesión | Aprobada | Ingreso real confirmado por propietaria y contraseña incorrecta rechazada; validaciones probadas. | M02 complementario para segunda cuenta verificada. |
| 10 | Cerrar sesión | Aprobada | Propietaria confirmó salida/reingreso; limpieza de memoria/listeners y persistencia sensible desactivada. | M12: regresión entre ambas cuentas. |
| 11 | Recuperar contraseña | Aprobada | Envío real HTTP 200; cumple criterio de envío de enlace. | M12: apertura/restablecimiento personal completo sin confirmación específica todavía. |
| 12 | Cambiar contraseña | Aprobada | Cambio y acceso con contraseña nueva confirmados personalmente; ojos independientes probados en ambos temas. | M12 complementario; no compartir contraseñas. |
| 13 | Términos y privacidad | Aprobada | Condiciones aprobadas incorporadas y probadas: carnet 30 días, auditoría 12 meses. | Formulario de soporte y eliminación pendientes explícitos; sin simulación ni borrados automáticos. |
| 14 | Temas | Aprobada | Paletas oficiales, oscuro inicial y elección manual persistente probados. Formularios/redondeados actualizados. | M01/M11: aceptación visual de cambios. |
| 15 | Navegación y ajustes | Pendiente | Cinco pestañas, campana y Ajustes conservados; corregido refresco administrativo. | M01/M11: recorrido de la interfaz corregida en tres vistas. |
| 16 | Bienvenida | Pendiente | Saludo personal y accesos conservados; nueva tarjeta de bienvenida con degradado. | M01: revisión visual de la versión nueva. |
| 17 | Categorías | Aprobada | 22 semillas reales; CRUD, Otros protegido, duplicados, permisos e históricos probados. | Carreras de interés S2; categorías ya no limitan la carrera propia. |
| 18 | Datos personales | Aprobada | Perfil real guardado/adulto; separación privada de fecha y validaciones de backend. | M03: regresión manual con nueva organización. |
| 19 | Carrera y semestre | Aprobada | Carrera propia de texto libre validada; regresión del botón Guardar aprobada y campo career real persistido, consultado sin mostrarlo. | No repetir guardado ya acreditado. |
| 20 | Fotografías personales | Pendiente | Dos fotos reales persistidas y lectura privada comprobada. Cambiar/quitar, principal=portada, límite concurrente y reintento probados aisladamente. | M04/M05: comprobar nuevas acciones y persistencia visual; retirada no realiza purga física automática de Cloudinary. |
| 21 | Carnet universitario | Aprobada | Carga real privada, sustitución segura y proceso real posterior de revisión; confirmación de la responsable y estado approved en base-af85d. | No se afirma prueba física de cámara si no fue confirmada; bastará confirmar ese caso junto a HU-20. |
| 22 | Listar verificaciones | Aprobada | Solicitudes utilizadas realmente para rechazo desde Administrador y aprobación desde Superadministrador. | No repetir el recorrido. |
| 23 | Aprobar carnet | Aprobada | La responsable confirmó aprobación desde Superadministrador; Firestore latestRequestStatus=approved. Atomicidad/duplicados probados. | No aplicar otra aprobación de prueba. |
| 24 | Rechazar carnet | Aprobada | Rechazo desde Administrador confirmado personalmente; motivo, reenvío y ambos roles cubiertos por regresión aislada. | No repetir el rechazo ni reenviar el carnet aprobado. |
| 25 | Estado y reenvío | Aprobada | Ciclo real de revisión culminado en approved; actualización de estado, historial conservado y avisos existentes. | Sin bloqueos conocidos. |
| 26 | Editar perfil | Aprobada | Botón Guardar restaurado; dos pruebas nuevas del formulario aprobadas; consulta real confirma carrera libre persistida y perfil completo. | No repetir una edición ya acreditada. |
| 27 | Vista previa | Pendiente | Nueva tarjeta con carrusel, nombre/edad/carrera e información pública permitida; tests de privacidad y layout en dos anchos/temas. | M10/M11: apariencia con fotos reales; no hay email, fecha completa ni carnet. |
| 28 | Visibilidad | Pendiente | Solo completo+aprobado+correo verificado+activación voluntaria. Retirar última foto desactiva; positivos/negativos probados. | M10: activación/desactivación reales después de aprobar carnet. |
| 29 | Notificaciones | Aprobada | Recepción real confirmada; dos avisos existentes. Panel compacto nuevo: 7 pruebas aprobadas de lectura/no lectura, llegada, cierre, fecha y scroll; readAt sin cambios de lógica. | Solo inspección rápida del panel nuevo en la sesión real; no generar avisos ficticios. |
| 30 | Consultar equipo | Aprobada | Acceso real confirmado por propietaria; permisos y paginación probados. | M01 complementario. |
| 31 | Auditoría | Aprobada | Eventos reales, escritura servidor y consulta paginada sin edición cliente; acceso real previo confirmado. | Retención 12 meses informada; eliminación pendiente según instrucción. |
| 32 | Eventos de seguridad | Aprobada | Eventos reales de sesión y pruebas de denegación/salida; consulta autorizada y cobertura explícita. | No se afirma capturar todos los fallos directos del SDK de Authentication. |

## Estabilización técnica actual

Punto de restauración stabilization-base-4d0f625 en GitHub. Consulta real de solo lectura: dos fotografías, principal/portada guardadas, perfil propietario completo/elegible y tres vistas intactas; lecturas independientes consistentes. No se cambió la visibilidad real para fabricar evidencia de HU-28. Las 32 filas anteriores se revisaron contra las evidencias existentes; se mantiene su alcance y no se repiten aprobación/rechazo ni notificaciones reales.

Se corrigieron configuración de producción del backend, dependencia de rutas personales, separación de secretos, destino local involuntario del cliente público y lectura de chats por cuentas suspendidas. Hosting público integral sigue bloqueado por falta de un backend HTTPS y sus credenciales privadas configuradas. Esa dependencia transversal no queda resuelta por los tests del emulador. Las HU-15/16/20/27/28 siguen pendientes de aceptación o recorrido real específico; no se describen como errores de código ya detectados.

## Pruebas consolidadas, sin repetir suites innecesarias

- Infraestructura Firebase/Cloudinary real y privacidad del carnet: comprobadas previamente; no se vuelven a cargar archivos.
- Carnet corregido: 16 pruebas backend/reglas y 16 Flutter afectadas aprobadas; decisión real luego confirmada por la responsable.
- Guardado de perfil: 2 pruebas específicas aprobadas y dato real persistido.
- Nuevo panel visual: 7 pruebas aprobadas; 2 pruebas de paletas/persistencia aprobadas. flutter analyze sin incidencias y build web correcto.
- SDK Web: verificador directo en Chrome PASS (proyecto, Auth sin sesión, lectura privada denegada y cero escrituras). El runner original quedó inconcluso: no se le atribuye ese PASS.
- Las suites se solapan: no se suman como si fueran pruebas independientes. El proveedor falso y los fixtures solo se usaron en pruebas aisladas.

Ver [únicamente lo indispensable para cerrar](SPRINT1_CLOSURE.md). La purga física automática y el formulario de contacto siguen pendientes; el avance existente del Sprint 2 se conserva según ESTADO_PROYECTO.md. No se ha simulado su funcionamiento.


## Estado operativo

Sprint 1 conserva cinco historias pendientes de validación: HU-15 (recorrido de navegación), HU-16 (bienvenida), HU-20 (acciones de fotos/persistencia visual), HU-27 (vista previa con fotos reales) y HU-28 (activación/desactivación real). No se consideran aprobadas por publicar o compilar.

Hosting publica la interfaz estática en base-af85d. El backend Node de operaciones protegidas y Cloudinary sigue siendo local (127.0.0.1:8787); su alojamiento público HTTPS está pendiente. No se habilitan Cloud Functions/Cloud Run ni facturación. La URL pública no constituye evidencia de funcionamiento integral remoto.

La propietaria autoriza iniciar el Sprint 2 antes del cierre formal del primero. Se preserva la matriz de evidencias del Sprint 1.
