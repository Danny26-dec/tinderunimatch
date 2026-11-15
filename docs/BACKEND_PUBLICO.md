# Backend público

El backend está desplegado y comprobado en https://tinderunimatch.onrender.com. Render Free es una alternativa compatible con Node y Firebase/Cloudinary externos; es apta para demostraciones, con suspensión tras 15 minutos sin tráfico y arranque de aproximadamente un minuto. El proveedor no recomienda Free para aplicaciones de producción. Sin método de pago, los excesos de los límites gratuitos suspenden el servicio o las compilaciones en lugar de facturarlos. No añadir tarjeta ni activar planes de pago. Si la cuenta solicita tarjeta o un cargo de verificación, detenerse.

Fuentes: [Render Free](https://render.com/docs/free), [Node en Render](https://render.com/docs/deploy-node-express-app), [secretos en Render](https://render.com/docs/configure-environment-variables). Firebase Functions requiere [Blaze](https://firebase.google.com/docs/functions/get-started), por lo que no se usará bajo la restricción actual.

## Configuración de referencia (ya realizada)

1. Iniciar sesión o crear una cuenta en https://dashboard.render.com con GitHub. No compartir contraseña ni tokens por chat.
2. Crear **New → Web Service** a partir de Danny26-dec/tinderunimatch, rama main, runtime Node, plan **Free**, comando de instalación `npm ci --omit=dev`, inicio `node server/index.cjs`, health check `/healthz`. Desactivar despliegues automáticos inicialmente. El archivo render.yaml contiene los mismos parámetros, sin secretos.
3. Definir variables privadas en Render: `NODE_ENV=production`, `MATCHU_ENV=production`, `FIREBASE_PROJECT_ID=base-af85d`, `GOOGLE_APPLICATION_CREDENTIALS=/etc/secrets/firebase-service-account.json`, y las tres variables CLOUDINARY_CLOUD_NAME/API_KEY/API_SECRET ya autorizadas. Copiarlas personalmente desde .env.local; no pegarlas en el chat o GitHub.
4. Proporcionar en **Secret Files** un archivo `firebase-service-account.json` perteneciente exclusivamente a base-af85d. Debe corresponder a una cuenta de servicio dedicada del backend con los roles **Firebase Authentication Admin** y **Cloud Datastore User**; no Owner/Editor ni claves de la cuenta personal. Si no existe, debe crearse en IAM del proyecto y generar su JSON privado. Guardarlo directamente como secreto de Render; no incluirlo en lib/, web/, Git ni artefactos Flutter. Las credenciales personales de Firebase CLI no sirven como credenciales públicas y nunca se exportarán.
5. Desplegar y comunicar únicamente la URL HTTPS pública asignada (sin secretos). Con esa URL se podrá comprobar health/CORS/denegaciones, compilar con `--dart-define=MATCHU_API=https://URL-ASIGNADA`, publicar Hosting y validar comunicación autenticada. Hasta entonces no se afirma comunicación real entre dispositivos.

La autorización inicial de una cuenta de servicio requiere permisos IAM de la propietaria. No cambia el plan de Firebase. Posteriormente se creó la cuenta dedicada matchu-render-backend y se rotaron las claves expuestas por autorización expresa de la propietaria. Los JSON privados permanecen fuera de Git; no se deben recuperar claves revocadas. La clave podrá rotarse/eliminarse desde IAM cuando corresponda.

## Dependencias locales identificadas

- lib/backend.dart: endpoint local únicamente cuando la página está en localhost; en Hosting usa Render HTTPS por defecto, admite MATCHU_API HTTPS explícito y rechaza destinos privados. Una web pública ya no enviará tokens Firebase al localhost de quien la visite.
- server/index.cjs: local/emulador conservan loopback; producción usa 0.0.0.0 y PORT del proveedor. CORS público restringido a los dos dominios de Hosting.
- server/firebase.cjs: sesión Firebase CLI solo para desarrollo, resuelta desde el paquete instalado; producción usa ADC con una cuenta de servicio validada de base-af85d.
- server/env.cjs: .env.local solo para desarrollo. Producción lee variables privadas del servidor, sin sobreescribirlas con un archivo local.
- tool/start-matchu-web.ps1, herramientas de diagnóstico de Chrome y pruebas/emuladores: localhost deliberado, no son dependencias del servicio público.

## Evidencia actual y paso pendiente

Además de health 200, se comprobaron CORS desde Chrome/Hosting, ausencia de peticiones locales, sesiones técnicas autenticadas por HTTPS, lecturas reales de Firestore/Cloudinary y denegación del carnet ajeno. Falta únicamente la comprobación personal de sesión desde un segundo dispositivo para acreditar ese recorrido. No se usarán túneles temporales ni credenciales personales como sustituto de un servidor publicado.
