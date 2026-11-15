# MatchU · Corrección del arranque en Chrome

15 de noviembre de 2026. Alcance exclusivo: arranque de la aplicación en localhost:5858. No se modificaron main.dart, autenticación, notificaciones, perfiles, reglas ni Cloudinary, y no se repitieron pruebas funcionales del Sprint.

## Diagnóstico comprobado

Había dos procesos Flutter independientes usando el puerto 5858:
- ::1, con --no-web-resources-cdn y --web-hostname localhost.
- 0.0.0.0, con parámetros predeterminados de recursos CDN.

Las dos pestañas inspeccionadas cargaban bootstrap y CanvasKit con HTTP 200, pero permanecían en el arranque de desarrollo DDC: cero flutter-view y ningún módulo Firebase inicializado. El historial de la sesión del depurador también contenía errores WipError/Cannot find context. No se atribuyó el blanco a reglas ni a credenciales de Firebase.

Se detuvieron exclusivamente los dos procesos Flutter verificados en ese puerto, sin cerrar el backend ni eliminar datos. Se arrancó una sola instancia de presentación en release para prescindir del contexto de hot reload averiado.

## Ejecución estable que queda activa

flutter run -d chrome --release --no-web-resources-cdn --web-port 5858 --web-hostname localhost

URL: http://localhost:5858
Backend existente: 127.0.0.1:8787, sin reinicio ni cambio de configuración.

Para futuros arranques: tool/start-matchu-web.ps1. Comprueba primero si 5858 está ocupado y no inicia una segunda instancia. No ejecutar varios flutter run sobre el mismo puerto. En release los cambios de código requieren compilar/reiniciar; no utilizar R como hot restart de desarrollo.

## Evidencia de arranque

Se revisó únicamente la pestaña localhost:5858 a través del protocolo local de diagnóstico de Chrome porque el conector visual estaba indisponible. No se leyeron cookies, almacenamiento, contraseñas o tokens.

Nueva instancia:
- Documento completo y una vista Flutter creada.
- Firebase Core, Authentication y Firestore inicializados.
- flutter_bootstrap.js, main.dart.js, canvaskit.js, canvaskit.wasm y módulos Firebase: HTTP 200.
- Sin errores en consola.
- Captura real de la pantalla pública SIN sesión: interfaz visible y no uniforme, revisada visualmente.
- Captura local ignorada por Git: build/startup/chrome-5858.png.
- Servidor web y backend dejados ejecutándose.

Las pestañas antiguas de la misma URL se actualizaron para abandonar su contexto DDC previo. No se verificaron otra vez registro, carnet, notificaciones ni ninguna otra funcionalidad: esta evidencia acredita el arranque, no nuevas pruebas de negocio.


Tras actualizar las dos pestañas antiguas, ambas también crearon una vista Flutter y cargaron Core/Auth/Firestore y CanvasKit con HTTP 200. Se confirma un único servidor en 5858. En la pestaña nueva aparecieron posteriormente respuestas HTTP 400 de accounts:signInWithPassword durante intentos de acceso: son posteriores al arranque y no provocan el blanco. No se leyeron sus credenciales, no se repitió el inicio de sesión y no se modificó Authentication por quedar fuera del alcance solicitado.

