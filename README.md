# MatchU

Aplicación universitaria general en Flutter Web. Firebase exclusivo: base-af85d. Cloudinary conectada y lectura privada real comprobada; regresión manual pendiente. No se ha habilitado facturación.

- [Documento oficial](docs/MatchU_Version_3.2_Web.docx)
- [Estado de las 32 historias del Sprint 1](docs/SPRINT1_STATUS.md)
- [Arranque local, seguridad y pruebas](docs/SPRINT1_TECHNICAL.md)
- [Resultados comprobados](SPRINT1_RESULTS.md)

Para desarrollo local, iniciar node server/index.cjs y flutter run -d chrome --release --no-web-resources-cdn --web-port 5858 --web-hostname localhost desde esta carpeta. El backend necesita la sesión local autorizada de Firebase CLI; no introducir claves privadas en Flutter ni publicar este servidor de desarrollo.

El Sprint 1 mantiene cinco historias pendientes de validación (15, 16, 20, 27, 28); el ciclo real del carnet ya fue confirmado. El avance esencial del Sprint 2 está conservado, sin ampliaciones durante la estabilización. El backend público https://tinderunimatch.onrender.com está conectado con Firebase y Cloudinary y la web publicada usa esa URL; falta acreditar el recorrido personal en un segundo dispositivo.
- [Checklist manual consolidado](docs/SPRINT1_MANUAL_QA.md)
- [Arranque estable en Chrome](docs/STARTUP_FIX.md)

- [Estado técnico actual](docs/ESTADO_PROYECTO.md)
- [Preparación y pasos del backend público](docs/BACKEND_PUBLICO.md)

Publicación de la web conectada a Render: `powershell -File tool/publish-web.ps1`. La versión de producción no necesita un servidor local.
