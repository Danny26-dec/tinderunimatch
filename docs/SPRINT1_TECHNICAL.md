# MatchU Sprint 1 · Puesta en marcha local

Todo el código y configuración corresponde a base-af85d. No usar tinderuni.

## Inicio

1. Instalar dependencias con flutter pub get y npm.cmd ci.
2. Mantener autenticada la sesión local de Firebase CLI de la responsable. No copiar sus tokens al repositorio.
3. En una terminal de esta carpeta: node server/index.cjs.
4. En otra terminal: flutter run -d chrome --no-web-resources-cdn.

El backend escucha exclusivamente en 127.0.0.1:8787. La app usa esa dirección por defecto. Esta es una entrega de desarrollo local, no un backend público desplegado. Al publicar será necesario un entorno servidor con credenciales administradas, HTTPS y configuración de origen; no exponer este proceso de desarrollo ni copiar secretos al navegador. No se ha activado facturación.

La identidad administrativa usa Admin SDK; Firestore usa el cliente oficial de Google autenticado con la sesión OAuth local. No hay archivo de clave privada. server/firebase.cjs contiene la ruta de la instalación local de Firebase CLI, que debe ajustarse si cambia el equipo.

## Seguridad

- users, perfiles estudiantiles, staff y carnets están separados.
- Los permisos administrativos requieren cuenta verificada, token válido no revocado y registro staff vigente. La versión de acceso evita usar tokens anteriores después de un cambio de permisos.
- Asignar o revocar personal solo es posible desde el backend para superadministradores vigentes. La propietaria está protegida; no hay registro público de personal.
- El campo role del documento users no concede permisos. Ningún cliente escribe staff, categorías, aprobaciones, auditoría o eventos de seguridad.
- El backend no permite acceso general a chats. Las reglas son deny-by-default.
- Cierre de sesión: se solicita registrar la salida, se ejecuta Firebase signOut y se recarga Web para vaciar memoria y listeners. Firestore tiene persistencia en disco desactivada. La preferencia del tema, que no contiene datos privados, permanece.
- Los eventos reflejan sesiones y operaciones observadas por este backend. No se afirma cobertura exhaustiva de contraseñas incorrectas, porque el acceso a Firebase Auth se hace desde su SDK.

## Pruebas aisladas

Usar Java 21 de Android Studio para los emuladores. En PowerShell:

```powershell
$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"
npx.cmd firebase emulators:exec --only auth,firestore --project demo-matchu "node --test test/media.security.test.cjs test/backend.integration.test.cjs test/backend.policy.test.cjs test/firestore.rules.test.cjs test/verification.transaction.test.cjs"
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

Las cuentas y marcadores de datos del emulador no son evidencia de usuarios o fotografías reales. No se crean esos datos en base-af85d. El modo de pruebas del backend exige ambos emuladores en loopback y siempre utiliza demo-matchu.

## Límites vigentes

Cloudinary está configurado y respondió HTTP 200. .env.local está ignorado por Git y se lee solo en el backend: tres variables normalizadas, con precedencia sobre valores heredados. Fotos y carnets son authenticated; las URL temporales quedan en el servidor y el navegador recibe bytes mediante una ruta autorizada. La prueba de revisión vence en cinco minutos, está vinculada al revisor y se consume atómicamente. Hay cuotas, reserva concurrente e idempotencia por solicitud. No se borran archivos. Se comprobaron por lectura dos fotos y un carnet reales, entrega privada y rechazo 401 sin firma. Falta la QA manual de las nuevas acciones y el ciclo de revisión; no se fabricaron aprobaciones. El aviso legal ya incluye contacto interno pendiente, carnets 30 días y auditoría 12 meses; no hay eliminación automática.

La app ofrece los ocho nombres de módulos administrativos y los diez de superadministración. Solo están activos los correspondientes al Sprint 1; los demás indican el Sprint posterior. No hay Descubrir, votos, Match ni chat implementados.

## Despliegue y reversión

Las reglas activas se despliegan exclusivamente con firebase.cmd deploy --only firestore:rules --project base-af85d, después de pasar las pruebas. No desplegar a otro proyecto ni usar un alias no revisado.

No volver a las reglas temporales vencidas. Ante una incidencia, detener el backend y utilizar reglas de denegación de escrituras hasta revisar una versión segura. No borrar ni restaurar documentos para revertir código. La configuración inicial agrega categorías y staff sin reemplazar documentos de categorías existentes. Las cuentas reales del equipo solo deben autorizarse por solicitud expresa; los ensayos de concesión y revocación se hacen en emulador.


Carrera propia: texto libre validado, diferente de categorías y preferencias S2. Las fotos se pueden sustituir con X-Replace-Id; /media/remove retira solo una foto del UID autenticado y recalcula elegibilidad. Los archivos retirados permanecen autenticados en Cloudinary, sin acceso desde las rutas del álbum; no hay purga física automática. El nuevo verificador tool/media-live-check.cjs es de lectura, no publica ni revisa solicitudes. El de aislamiento compara secretos en memoria y solo imprime booleanos/paths.

