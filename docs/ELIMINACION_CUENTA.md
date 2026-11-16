# Eliminación de cuenta · HU-44

Política aprobada por la responsable el 15/11/2026. Implementación Web y backend; no se eliminaron cuentas reales durante QA.

Desde Ajustes → Eliminar mi cuenta se exige contraseña mediante reautenticación de Firebase y la frase exacta `ELIMINAR MI CUENTA`. El servidor exige autenticación reciente, vuelve a comprobar la cuenta y protege a la propietaria mediante claims y registro vigente de personal. El cliente no puede elegir el UID afectado ni conceder excepciones de conservación.

La confirmación retira inmediatamente la visibilidad y el acceso mediante el estado `deleting`; revoca sesiones y deshabilita Authentication. Las reglas rechazan también tokens almacenados previamente. Una operación privada confirmada permite completar la limpieza tras reinicios o fallos de red. El comprobante aleatorio solo permite consultar el estado y no devuelve identidad, credenciales ni documentos.

La operación elimina Authentication, perfil, preferencias, fotografías y archivos personales, carnet, reservas de medios, búsquedas y notificaciones propias. Cloudinary utiliza exclusivamente el prefijo derivado del UID y recursos autenticados; comprueba que no queden recursos en cada carpeta eliminada. Espera a que finalicen las cargas en curso antes de limpiar posibles archivos huérfanos. No modifica recursos de otra cuenta.

Se conserva únicamente un tombstone sin nombre, correo ni fecha de nacimiento para impedir accesos con tokens antiguos. Las conexiones quedan inactivas; el otro participante conserva su historial legítimo en modo lectura con el nombre «Cuenta eliminada». No hay acceso administrativo general al texto de conversaciones. Se minimizan las identidades en auditoría, seguridad y medidas administrativas. La auditoría mínima se conserva 12 meses; no se ha habilitado depuración automática por vencimiento.

El carnet se elimina al cerrar la cuenta. Solo se conserva si existe una obligación legal o investigación justificada en un registro privado `retentionHolds/{uid}`, con estado activo, motivo, expediente y vigencia. El cliente no puede crear ese registro. La evidencia de denuncias pendientes permanece restringida para la investigación documentada. Las decisiones de conservación se fijan en la operación para que un reintento no elimine evidencia retenida tras anonimizar sus referencias. La liberación posterior de una retención requiere intervención autorizada; no hay borrado automático por plazo.

## Recuperación

El servidor procesa únicamente solicitudes previamente confirmadas; no busca cuentas para eliminarlas por antigüedad. Usa exclusión mediante lease, lotes acotados y operaciones repetibles. Una caída o error deja estado `retry`, nunca una confirmación falsa de finalización. Al reiniciar Render se recupera la cola. Render Free puede suspender el proceso en inactividad: la limpieza continúa cuando el servicio vuelve a estar activo. Una eliminación confirmada se recupera continuando la operación; no se promete restaurar archivos ya eliminados.

Si se pierde la respuesta inicial, el cliente conserva el comprobante generado antes de enviar y consulta si el servidor aceptó la operación. Si se cierra esa pestaña, el servidor continúa; el comprobante no se publica ni se incluye en logs. No se deben enviar contraseñas, tokens ni comprobantes por chat.

## Evidencia y límites

- `test/account_deletion.integration.test.cjs`: reautenticación reciente, confirmación, protección propietaria, tokens anteriores sin acceso, fallo parcial, reintento concurrente, anonimización, historial del otro participante, carnet con retención justificada y cargas en curso.
- `test/account_deletion_provider.test.cjs`: SDK sustituido exclusivamente para QA; verifica prefijos, privacidad, carpetas conservadas y detección de recursos remanentes. **No acredita una eliminación real de Cloudinary.**
- `test/account_deletion_ui_test.dart`: contraseña oculta y confirmación obligatoria en ambos temas.
- No se debe eliminar la cuenta propietaria ni las cuentas reales conservadas para pruebas futuras. No se declara una eliminación real de producción: las pruebas destructivas son exclusivamente aisladas.
- La ruta pública requiere la característica `account-deletion-v1` del backend antes de publicar esta ampliación de interfaz.
