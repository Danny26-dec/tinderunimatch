# MatchU · Ajuste visual según las tres referencias

15 de noviembre de 2026. Trabajo exclusivo en tinderunimatch; sin Sprint 2 ni cambios del backend.

- Acceso inicial directo a Inicia sesión, con Bienvenido, marca/corazón, lema universitario y la composición Conecta con alguien que te entienda. Registro, verificación y recuperación conservan sus acciones.
- Inicio con ilustración propia de tarjetas/corazón/birrete, Personas reales. Conexiones que cuentan., CTA y sección A tu manera. Son elementos decorativos nativos, no perfiles ni fotografías ficticias.
- Paletas originales conservadas. Contraste explícito de marca y campos, cambio de tema inmediato y selección manual persistente. Sin modo automático.
- Selectores de cuenta, módulos, roles, filtros, género y semestre de ancho ajustado al contenido; flecha a 8 px del texto. Se conservan valores, callbacks y opciones deshabilitadas.
- Cinco pestañas oficiales conservadas, incluida Chats. Actualizar permisos se mantiene como icono en la fila superior; no ocupa un pie adicional bajo la navegación.
- Sin escrituras en Firebase/Cloudinary ni cambios de roles durante esta revisión.

## Comprobación

flutter analyze sin incidencias. Nueve pruebas de las referencias a 320/1000 px, claro/oscuro, acciones visuales y selector compacto; dos de guardado y cuatro de vistas de rol: aprobadas. Dos comprobaciones de paletas/persistencia aprobadas. Tras el ajuste final de contraste se repitieron únicamente las nueve pruebas visuales afectadas: aprobadas.

Ejecución estable release en localhost:5858, CanvasKit local, Firebase Core/Auth/Firestore cargados y consola sin errores de arranque. No se repitieron las pruebas de negocio del carnet.

Capturas reales del acceso claro y oscuro en build/visual/login-light.png y login-night.png, revisadas visualmente. Se tomaron en un contexto público temporal aislado y eliminado después; no se enviaron formularios ni se modificó la preferencia de ninguna cuenta. No se afirma que esas capturas sean pruebas de autenticación o perfiles reales. El inicio autenticado se verificó como componente con las pruebas indicadas.

La instancia Web y el backend existente quedan ejecutándose. Si una pestaña anterior mantiene el diseño anterior, actualizarla carga la misma versión del puerto 5858.


## Ajuste de formulario y fondo — 15/11/2026

Perfil organizado en tarjetas de datos personales y carrera, etiquetas uniformes, columnas adaptables y fecha/género compactos. Guardar perfil queda al final, seguido de Vista previa; ambos con ancho máximo de 220 px. Las pestañas del estudiante comparten un degradado claro más intenso construido con la paleta original. Modo oscuro conservado.

Siete pruebas específicas aprobadas: disposición en 360/1000 px y ambos temas, posición/ancho de acciones, guardado de carrera y conservación del texto al actualizar visibilidad. flutter analyze sin incidencias. Son pruebas automatizadas con repositorio de prueba, no evidencia de nuevas operaciones reales en Firebase. No se modificó el backend ni se implementó Sprint 2.
