> Este checklist histórico fue reducido: ejecutar únicamente P1–P6 del [cierre mínimo](SPRINT1_CLOSURE.md). No repetir M01–M12 completos.

# MatchU · Comprobación manual consolidada del Sprint 1

Ejecutar sobre la versión corregida, con el backend local iniciado. Usar únicamente tus imágenes y las dos cuentas autorizadas. No enviar contraseñas, tokens, carnet ni capturas de datos privados por el chat. No se requiere conceder privilegios al estudiante de prueba ni crear más cuentas.

La carga real previa ya está comprobada por lectura: dos fotos y un carnet, todos privados; carnet pendiente. No es necesario volver a subirlo mientras siga pendiente.

| Caso / HU | Recorrido y resultado esperado |
|---|---|
| M01 · 01–16,30 | Entrar con propietaria; cambiar Estudiante → Administrador → Superadministrador sin salir. Actualizar permisos/sesión: no debe aparecer el error de setState. Abrir Equipo y auditoría. Cambiar manualmente entre ambos temas, actualizar la página y comprobar que persiste la elección. Ver cinco pestañas, campana y Ajustes; revisar en ventana estrecha y amplia. |
| M02 · 07–09 | Abrir personalmente el enlace de verificación de la cuenta estudiante autorizada y entrar. Antes de verificar debe impedirse el acceso funcional; después solo debe existir la vista Estudiante. Probar un ingreso incorrecto y un registro con correo ya existente: errores claros en español. No crear cuentas adicionales. |
| M03 · 18,19,26 | Editar perfil: nombre, apellido, fecha adulta, género, ciudad, biografía, UNA carrera escrita libremente (por ejemplo tu carrera real, aunque no esté en categorías) y semestre. No debe existir selector de carrera propia ni Otros. Guardar, actualizar y reabrir sesión; comprobar persistencia. Probar campo vacío y fecha menor de edad sin guardar esos datos como perfil válido. |
| M04 · 20 | Ver las fotos existentes. Elegir una misma foto como principal y portada; identificar ambos títulos. Cambiarla con el álbum lleno, sin superar cuatro. Agregar hasta cuatro fotos, comprobar que la quinta queda impedida. Probar cámara, cancelar y galería; una imagen inválida o mayor de 5 MB debe rechazarse. Actualizar y reingresar: imágenes y selecciones deben permanecer. |
| M05 · 20,28 | Quitar una foto secundaria; comprobar que ya no aparece al recargar. Solo si deseas comprobar el caso extremo, quitar la última: el perfil debe quedar no visible y habrá que volver a cargar tu foto. La retirada es del álbum y de las rutas de lectura de MatchU; no se ha programado depuración física automática de archivos de Cloudinary. |
| M06 · 21,25 | Abrir Consultar mi carnet y ver el documento privado ya enviado. El único estado debe ser Pendiente de revisión (sin mensaje de éxito permanente). No debe permitirse duplicar la solicitud pendiente. |
| M07 · 22,24,25,29 | En Administrador → Verificaciones, abrir la solicitud pendiente y visualizar la evidencia. Rechazar con motivo real de prueba: sin motivo debe impedirse. En Estudiante, comprobar Rechazado, motivo y notificación. Este paso modifica deliberadamente el estado de tu solicitud durante la prueba autorizada. |
| M08 · 21,25 | Después del rechazo, elegir carnet desde galería: ver vista previa, elegir otra imagen y comprobar que todavía no se envió. Confirmar solo la imagen correcta. Repetir cámara si se dispone de ella; verificar que se mantiene Fotografiar carnet. El estado debe pasar a Pendiente, y el carnet no debe aparecer entre las fotos personales. |
| M09 · 22,23,29 | Abrir la nueva solicitud en Admin o Superadmin, revisar el carnet y aprobarlo si corresponde. Intentar revisar la misma solicitud desde la otra vista/pestaña: debe impedir una segunda decisión, sin duplicar notificación. Consultar estados aprobados/rechazados y sus listas. |
| M10 · 27,28 | Abrir vista previa: tarjeta con fotos navegables, nombre, edad, carrera, ciudad, semestre y biografía. Nunca correo, fecha completa ni carnet. Mientras falte un requisito debe rechazarse activar visibilidad. Con perfil completo, fotos y carnet aprobado, activar voluntariamente, recargar, desactivar y recargar otra vez. La aprobación sola no debe publicar el perfil. |
| M11 · 06,14,15 | En ambos temas y ancho móvil/escritorio: comprobar legibilidad, botones, scroll y que no se cortan títulos/fotos. Intereses y preferencias deben figurar como futuro Sprint 2, separados de la carrera propia; no deben existir filtros o descubrimiento funcionales adelantados. |
| M12 · 10–13 | Consultar Términos (30 días de carnet, 12 meses auditoría, contacto pendiente sin correo personal). Repetir salida y reingreso; no deben quedar datos de la otra cuenta. El cambio de contraseña y salida ya fueron confirmados previamente; solo repetirlos si deseas revisar la nueva apariencia y los ojos independientes. Recuperación: abrir personalmente el enlace y confirmar el restablecimiento si aún no se comprobó. |

Para informar resultados basta indicar M01–M12: aprobado, fallido o no realizado, con el texto del error cuando exista. No se pide adjuntar archivos privados. Concesión/revocación a otras cuentas y acceso cruzado malicioso ya se prueban en emuladores; no elevar la cuenta estudiante real para completar el checklist.


