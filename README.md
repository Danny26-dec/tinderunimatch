# MatchU

Aplicación universitaria general en Flutter Web. Firebase exclusivo: base-af85d. Cloudinary conectada y lectura privada real comprobada; regresión manual pendiente. No se ha habilitado facturación.

- [Documento oficial](docs/MatchU_Version_3.2_Web.docx)
- [Estado de las 32 historias del Sprint 1](docs/SPRINT1_STATUS.md)
- [Arranque local, seguridad y pruebas](docs/SPRINT1_TECHNICAL.md)
- [Resultados comprobados](SPRINT1_RESULTS.md)

Para desarrollo local, iniciar node server/index.cjs y flutter run -d chrome --release --no-web-resources-cdn --web-port 5858 --web-hostname localhost desde esta carpeta. El backend necesita la sesión local autorizada de Firebase CLI; no introducir claves privadas en Flutter ni publicar este servidor de desarrollo.

El Sprint 1 todavía no está cerrado. Las historias de multimedia y revisión de carnets requieren todavía el recorrido real con los medios de la responsable; las pruebas reales pendientes y límites se indican por historia. No hay funciones del Sprint 2 implementadas.
- [Checklist manual consolidado](docs/SPRINT1_MANUAL_QA.md)
- [Arranque estable en Chrome](docs/STARTUP_FIX.md)
