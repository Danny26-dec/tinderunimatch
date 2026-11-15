# MatchU · Sprint 1

Referencia: `MatchU_Version_3.2_Web.docx`, leído directamente; 94 HU únicas, 32 del Sprint 1. Revisión del 15/11/2026 (America/La_Paz). Se conserva el avance existente de otros sprints, con su desarrollo pausado hasta cerrar este sprint.

**30/32 aprobadas; 2 pendientes de validación final: HU-27 y HU-28.** No se detectó un error funcional nuevo en esas dos. No se atribuyen resultados de emuladores a producción. Compilar o publicar no equivale a completar un recorrido real pendiente.

| HU | Nombre oficial | Estado | Evidencia de funcionamiento y alcance |
|---|---|---|---|
| HU-01 | Acceso propietario | Aprobada | Claims reales y tres vistas confirmadas personalmente en la web pública. Consulta actual mantiene owner=true. |
| HU-02 | Acceso administrativo | Aprobada | Acceso público confirmado; dos administradores independientes con permisos diferentes probados en emulador. |
| HU-03 | Permisos de moderación | Aprobada | Backend y reglas rechazan operaciones sin permiso; estudiante real recibe 403 en acceso administrativo. |
| HU-04 | Invitar equipo | Aprobada | Admin SDK limita concesión a cuenta existente y verificada; flujo positivo/negativo probado en emulador, sin altas administrativas reales no autorizadas. |
| HU-05 | Gestionar permisos | Aprobada | Revocación, versión de permisos, sesiones y protección de propietaria probadas en emulador. |
| HU-06 | Privacidad | Aprobada | Carnet privado real consultado; acceso de estudiante ajeno denegado; reglas deny-by-default. |
| HU-07 | Registro | Aprobada | Cuenta estudiante autorizada creada realmente, UID de Auth como documento y control de duplicado comprobados. |
| HU-08 | Verificación de correo | Aprobada | Enlace real enviado; ambas cuentas tienen emailVerified=true sin forzar ese valor mediante Admin SDK. Bloqueo de no verificado probado en emulador. |
| HU-09 | Inicio de sesión | Aprobada | Ingreso personal confirmado y credenciales incorrectas rechazadas. Sesiones técnicas posteriores se distinguen de contraseña. |
| HU-10 | Cerrar sesión | Aprobada | Salida y reingreso confirmados personalmente; limpieza de listeners/estado y memoria sensible implementada. |
| HU-11 | Recuperar contraseña | Aprobada | Envío real del enlace confirmado por API. El criterio oficial exige envío; no se atribuye al agente la apertura del buzón. |
| HU-12 | Cambiar contraseña | Aprobada | Propietaria confirmó cambio, salida e ingreso con contraseña nueva. Ojos independientes y campos ocultos por defecto probados. |
| HU-13 | Términos y condiciones | Aprobada | Consulta y condiciones aprobadas incorporadas: carnet 30 días, auditoría 12 meses; contacto interno pendiente explícito, sin correo inventado ni purgas. |
| HU-14 | Temas | Aprobada | Oscuro predeterminado, cambio manual y persistencia probados. Paletas originales y contraste semántico AA en ambos temas. |
| HU-15 | Navegación y ajustes | Aprobada | Cinco pestañas implementadas; tres vistas públicas confirmadas; campana y Configuración compactos cubiertos por pruebas anteriores. |
| HU-16 | Bienvenida | Aprobada | Responsable confirma saludo y botones Descubrir/Editar funcionando. Saludo ajustado a 24 px seminegrita y probado sin repetir su recorrido personal. |
| HU-17 | Gestionar categorías | Aprobada | 22 semillas reales; CRUD, duplicados, permiso y Otros protegido al final probados. |
| HU-18 | Completar perfil | Aprobada | Perfil real completo guardado; fecha privada, edad y validaciones de servidor comprobadas. |
| HU-19 | Información académica | Aprobada | Carrera propia única de texto libre y semestre persistidos; Guardar y recuperación del formulario probados. |
| HU-20 | Fotos personales | Aprobada | Carga pública confirmada; dos fotos reales con principal/portada persistidas. Cambiar/quitar, misma principal/portada y límite 1–4 cubiertos en pruebas aisladas. Cámara física no acreditada como prueba del agente. |
| HU-21 | Carnet universitario | Aprobada | Carga, lectura privada y ciclo posterior reales; cámara/galería y confirmación previa implementadas y probadas en componentes. |
| HU-22 | Listar verificaciones | Aprobada | Solicitudes reales utilizadas desde ambos roles; estados, vacío y paginación probados. |
| HU-23 | Aprobar carnet | Aprobada | Aprobación Superadministrador confirmada personalmente; transacción y duplicados probados. No se repitió. |
| HU-24 | Rechazar carnet | Aprobada | Rechazo Administrador y motivo confirmados; reenvío y permisos probados. No se repitió. |
| HU-25 | Estado de verificación | Aprobada | Estado real approved tras ciclo de rechazo/reenvío/aprobación; recepción de notificaciones confirmada. |
| HU-26 | Editar perfil | Aprobada | Guardado corregido y dato real persistido; formulario aislado valida carrera propia sin guardar Otros. |
| HU-27 | Vista previa | Pendiente de validación final | Cabecera y carrusel corregidos tras revisión personal: avatar pequeño, portada, datos debajo y todas las fotos restantes. Privacidad y geometría probadas; pendiente aceptación real de esta corrección. |
| HU-28 | Visibilidad | Pendiente de validación final | Guardado local diferido corregido: indicador inmediato, una petición, sin consultas extra ni recarga, restaura estado en error; cuatro casos nuevos aprobados en ambos temas. Backend conserva elegibilidad. Pendiente ciclo voluntario real tras esta corrección. |
| HU-29 | Notificaciones | Aprobada | Recepción real confirmada; punto sin leer, panel compacto, lectura/llegada/cierre/fecha/scroll e aislamiento por UID probados. |
| HU-30 | Consultar equipo | Aprobada | Acceso real confirmado a Equipo; permisos y paginación probados. |
| HU-31 | Auditoría | Aprobada | Consulta real confirmada, eventos del servidor y paginación; escritura cliente denegada. Retención informada sin borrados automáticos. |
| HU-32 | Eventos de seguridad | Aprobada | Eventos reales de sesión/denegación y consulta autorizada; cobertura delimitada, sin afirmar capturar fallos directos del SDK ajenos al backend. |

## Comprobación actual

- Render `/healthz`: HTTP 200, proyecto `base-af85d`, revisión `da5927bc3656`. Hosting publicado: versión `6dd276e9f7f1b903`, HTTP 200 y SHA-256 idéntico al artefacto local.
- Sesiones técnicas Custom Token de las dos cuentas previamente autorizadas: ambas verificadas. Dos lecturas independientes conservan fotos, principal/portada, carrera y visibilidad. Propietaria completa/elegible y privilegios intactos; segunda cuenta estudiante sin perfil. No se editaron perfiles ni se cargaron archivos.
- Nueva ruta de denuncias consultable por propietaria y denegada al estudiante (200/403), sin crear denuncias ni resoluciones de producción. No se desarrolla más Sprint 2.
- Contraste centralizado en `match_theme.dart`: selección blanco/#78356F = 8,28:1; texto #3E243C sobre superficies claras. Evidencia anterior: 24 pruebas de contraste/componentes/layout, 8 afectadas repetidas tras ajustes y revisión de ambos temas en Chrome. No se vuelven a repetir ni se afirma certificación WCAG completa.
- Cuatro pruebas nuevas `sprint1_visibility_ui_test.dart`: aprobadas. Repositorio aislado, no evidencia de escrituras reales en Firebase. Evidencia previa del backend en emulador y reglas conservada.
- Corrección del script de publicación: aviso de Flutter por stderr no debe abortar Windows PowerShell 5; se evalúa el código de salida real. Primer acceso a Google sufrió timeout; reintento de despliegue sin recompilar completado.
- Runner Web anterior: quedó inconcluso, no aprobado ni silenciado con skip. El verificador directo de SDK en Chrome sí acreditó Firebase inicializado, sesión ausente y lectura privada denegada; no sustituye el resultado del runner.

## Única intervención pendiente

Desde la cuenta propietaria: abrir Vista previa y comprobar fotos/datos públicos sin correo/carnet; activar voluntariamente Perfil visible, recargar, desactivar y recargar. Confirmar cada resultado o error. No repetir rechazo/aprobación, notificaciones, contraseñas ni cargas ya confirmadas. No se marca 32/32 hasta obtener esta evidencia o completar una comprobación real equivalente.