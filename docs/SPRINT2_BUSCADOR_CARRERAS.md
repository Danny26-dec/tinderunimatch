# Sprint 2 · Buscador visible y carreras de interés

16/11/2026. La responsable confirmó la carga real de fotografías de la segunda cuenta. Se registra como aprobada y no se solicita repetirla. La solución es general por UID, con borrador privado, y ya tiene QA de 20 cuentas nuevas sin perfil previo; no depende de privilegios propietarios ni de correos específicos.

## Correcciones solicitadas

- **Administrador y Superadministrador:** buscador con lupa en la esquina superior derecha del panel, disponible desde cualquiera de sus módulos. Buscar abre Usuarios con los resultados y detalle ya existentes. No se duplica un segundo buscador dentro del módulo cuando se usa el encabezado global. Conserva 8 y 10 módulos y los permisos: el personal sin `users` ve la opción deshabilitada, sin adquirir acceso a datos.
- **Nombre, apellido o correo:** el servidor usa metadatos privados normalizados para nombres/apellidos por inicio y correo exacto; conserva paginación y límite de 25. Se prepararon los tres usuarios actuales y se verificó el índice real. Los registros futuros llevan un marcador falso de preparación; el backend deriva los metadatos al consultar, incluso antes de verificar el correo. Registrar no añade llamadas obligatorias a Render ni requiere privilegios. Las reglas solo permiten crear ese marcador como falso y prohíben al cliente cambiarlo o escribir prefijos/roles administrativos.
- **Intereses:** Carreras de interés está dentro de la sección Intereses, con flecha de desplegable, lista desplazable de selección múltiple, búsqueda conservada, Otros al final y entrada de texto personalizada existente. Puede marcar/desmarcar y quitar chips, guardar y recuperar al editar. Se reutiliza `preferences/{uid}.careers`; no se modifica ni duplica la carrera propia.

No se cambiaron los temas, credenciales, planes ni el flujo de fotografías confirmado. Los datos retirados por eliminación de cuenta no aparecen en los resultados. No se desarrolló ninguna HU del Sprint 3 dentro de este bloque; el buscador corresponde a HU-59 y no acredita todavía el buscador por ID y el historial global de HU-73/74.

## Evidencia

| Caso | Resultado | Entorno / evidencia |
|---|---|---|
| SEARCH-V3 | Nombre, apellido y correo; nueva cuenta sin verificar incluida; estudiante sin privilegios denegado | Emulador Auth/Firestore; `build/search-v3-backend-qa.log`, 1 caso aprobado |
| Reglas de registro | 6 casos aprobados; marcador falso permitido, verdadero o asignación administrativa rechazados, lecturas privadas y revocación conservadas | `build/search-v3-rules-qa.log` |
| Buscador superior | 4 casos aprobados: Admin/Superadmin × claro/oscuro; posición derecha y búsqueda transmitida al módulo Usuarios | `build/search-header-ui-qa.log` |
| Desplegable múltiple | 2 casos aprobados: búsqueda sin tildes, selección sin cerrar menú, quitar selección y Otros; ambos temas | `build/career-dropdown-ui-retest.log` |
| Regresión final afectada | 6 casos aprobados: encabezado de ambos roles y guardado de carrera propia, incluyendo rechazo de Otros en carrera propia | `build/search-v3-final-ui.log`; se solapa con los cuatro de encabezado |
| Análisis/compilación | Analyze limpio; build release correcto (69,3 s), artefacto `ea1e4e2c4a5faa6a` | `build/search-v3-final-analysis.log`, `build/search-v3-build.log` |
| Datos actuales / índice | Metadatos de búsqueda preparados en 3 cuentas, consulta de índice real correcta, sin cambiar datos de negocio | `tool/prepare-user-search.cjs`; no se muestran nombres, correos o credenciales |
| Reglas publicadas | Publicación exclusivamente en base-af85d confirmada; índices existentes conservados | `build/search-v3-rules-deploy.log` |

Se corrigió un controlador de desplazamiento compartido detectado por la primera prueba del desplegable; se repitieron los dos casos afectados y aprobaron. Un intento de filtro de pruebas con `|` no fue ejecutado por el shell de Windows; no se cuenta como caso funcional fallido ni aprobado. No se repitió la carga real de fotos ni otros recorridos personales aprobados.

## Publicación y única revisión restante

Backend requerido: `sprint2-user-search-v3`. El artefacto está preparado y se publicará al verificar ese despliegue agrupado en Render. GitHub conserva el código y la evidencia. La versión pública previa se mantiene hasta ese momento.

Después de publicar, comprobar solamente:

1. **Propietaria → Administrador y Superadministrador:** ver la lupa arriba a la derecha; buscar una cuenta conocida por apellido y por correo exacto, y abrir sus datos. No repetir autorización, carnet, cambio de contraseña o fotos.
2. **Estudiante → Editar perfil → Intereses:** abrir Carreras de interés mediante la flecha; marcar varias, usar Otros con texto, desmarcar/quitar una, guardar y reabrir. Deben persistir sin cambiar la carrera propia ni los demás intereses.

Registrar la confirmación de estas correcciones y las aceptaciones anteriores antes de cerrar Sprint 2. Hasta entonces sigue abierto; Sprint 3 no iniciado.

Publicacion confirmada: Render ebac90201672 y Hosting ea1e4e2c4a5faa6a, HTTP 200, SHA-256 identico y no-cache. La responsable realizara la revision visual y Match. Sprint 2 permanece abierto. Por instruccion expresa se autoriza adelantar Sprint 3 exclusivamente en rama/carpeta aisladas, sin sustituir esta version estable.
