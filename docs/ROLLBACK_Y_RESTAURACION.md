# Rollback y restauración

## Código y publicación

- Sprint 1 cerrado: etiqueta remota `sprint1-closed-32hu`, commit `350bb7a`.
- Punto de recuperación de la publicación Sprint 2: commit `23b989c`, cuyo frontend corresponde al artefacto público verificado `fa7f474639c98b5b`; Render estable `37b8f48`.
- Conservar commits posteriores. Revertir mediante un commit nuevo o compilar el punto conocido en una carpeta aislada dentro de `build/`; no usar `reset --hard`, no reescribir historia y no sobreescribir archivos privados.
- Firebase Hosting permite restaurar una versión previa desde su historial. Identificar la publicación por la fecha y el `matchu_release` del bootstrap; el hash del artefacto no es un ID de versión de Firebase. Verificar HTTP y SHA-256 después de restaurar.
- Backend: Manual Deploy del commit compatible en Render Free; comprobar `/healthz` y características antes de publicar el frontend correspondiente. No cambiar secretos ni permisos durante rollback.
- Reglas: conservar denegación por defecto. Si un cambio debe revertirse, publicar únicamente la versión revisada con `--only firestore:rules --project base-af85d`; no desplegar un archivo de índices vacío ni reglas públicas temporales.

## Datos

No se sobrescribieron ni eliminaron datos reales para probar restauración. QA-25 respaldó preferencias sintéticas, modificó la fuente de prueba y la restauró comprobando igualdad y aislamiento de otra cuenta, exclusivamente en `demo-matchu`. No se presenta ese ensayo como un respaldo completo de producción.

Un respaldo real autorizado debe permanecer cifrado y privado, fuera de Git y Hosting. Antes de una restauración real se debe definir UID/colecciones, fecha y alcance, comprobar integridad, detener escrituras afectadas y ensayar en emulador. No restaurar toda la base para revertir código. La generación y restauración completa de un respaldo de producción aún no están acreditadas.

## Eliminaciones confirmadas

Una operación de eliminación se recupera continuando su cola privada e idempotente. No se promete recuperar datos ya eliminados por petición explícita del usuario. Un rollback de código debe mantener el rechazo de cuentas `deleting`/`deleted` y conservar la cola; no se deben devolver cuentas parcialmente eliminadas a estado activo. Si se vuelve temporalmente a un backend sin worker, la cola queda pendiente hasta desplegar una versión compatible. Las excepciones legales solo pueden establecerse mediante personal autorizado y deben estar justificadas.


## Punto estable previo a la integración Sprint 3

Etiqueta remota `stable-sprint2-before-sprint3-20261116`: main `709df17`, frontend `ea1e4e2c4a5faa6a`, backend Render `ebac902`. Copia exacta y sin secretos: `build/stable-web-ea1e4e2c4a5faa6a`. Restaurar Hosting desde su historial o el artefacto preservado y el backend compatible; no borrar datos, no resetear ni reescribir historia. La versión nueva se comprueba antes de reemplazar Hosting. Los cambios de colecciones de Sprint 3 son aditivos y siguen privados con las reglas actuales.
