# MatchU

Aplicación universitaria general en Flutter Web. Firebase exclusivo: base-af85d. Cloudinary conectada y lectura privada real comprobada; regresión manual pendiente. No se ha habilitado facturación.

- [Matriz de las 94 HU](docs/HU94_ESTADO.md)
- [Buscador y carreras: últimas correcciones](docs/SPRINT2_BUSCADOR_CARRERAS.md)
- [Correcciones y complementos del Sprint 2](docs/SPRINT2_COMPLEMENTOS.md)
- [Aceptación personal del Sprint 2](docs/ACEPTACION_SPRINT2.md)
- [QA recuperado](docs/QA_RECUPERACION.md)
- [Documento oficial](docs/MatchU_Version_3.2_Web.docx)
- [Estado de las 32 historias del Sprint 1](docs/SPRINT1_STATUS.md)
- [Estado de las 35 historias del Sprint 2](docs/SPRINT2_STATUS.md)
- [Arranque local, seguridad y pruebas](docs/SPRINT1_TECHNICAL.md)
- [Resultados comprobados](SPRINT1_RESULTS.md)

Para desarrollo local, iniciar node server/index.cjs y flutter run -d chrome --release --no-web-resources-cdn --web-port 5858 --web-hostname localhost desde esta carpeta. El backend necesita la sesión local autorizada de Firebase CLI; no introducir claves privadas en Flutter ni publicar este servidor de desarrollo.

Sprint 1 cerrado: 32/32 HU acreditadas. Avatar de 96 px publicado. La ampliación de las 35 HU del Sprint 2 tiene código y pruebas aisladas; Render ya está actualizado; la ampliación está publicada en Hosting y requiere validación real posterior. Ver docs/SPRINT2_STATUS.md.
- [Checklist manual consolidado](docs/SPRINT1_MANUAL_QA.md)
- [Arranque estable en Chrome](docs/STARTUP_FIX.md)

- [Estado técnico actual](docs/ESTADO_PROYECTO.md)
- [Preparación y pasos del backend público](docs/BACKEND_PUBLICO.md)

Publicación de la web conectada a Render: `powershell -File tool/publish-web.ps1`. La versión de producción no necesita un servidor local.
# Roles vigentes

MatchU tiene exactamente dos roles: `estudiante` (Usuario) y `administrador`. Las reglas definitivas, incluido el rechazo de claims antiguos, estÃ¡n en [docs/ROLES_Y_AUTORIZACION.md](docs/ROLES_Y_AUTORIZACION.md).
