# Aceptación de producción: MATCH, Chat y notificaciones

Estado: preparada; no ejecutada. No crear cuentas ni usar perfiles de estudiantes que no participan.

## Participantes y sesiones

- Usar ocho cuentas existentes, verificadas y autorizadas expresamente para esta aceptación. La responsable coordina a sus titulares; no compartir contraseñas ni tokens.
- Abrir ocho sesiones independientes (una por cuenta), en cuatro pares acordados: A–B, C–D, E–F y G–H. Confirmar antes que cada perfil ya está completo, visible y con foto autorizada. No cambiar preferencias ni fotos para forzar resultados.
- No realizar interacciones en cuentas reales para las pruebas automáticas. La aceptación mutua se comprueba con perfiles sintéticos en el emulador; la revisión real queda a cargo de la usuaria desde la versión local.

## Recorrido

1. Registrar el estado previo visible de cada participante: Matches, conversaciones y notificaciones no leídas. No abrir conversaciones ajenas ni consultar perfiles de terceros.
2. En cada par, emitir los Likes desde sus dos sesiones en una ventana coordinada. No repetir solicitudes si aparece una espera; primero actualizar ambas sesiones.
3. Confirmar exactamente un Match por par, cuatro Matches en total para esta corrida, con los dos UIDs previstos y sin crear Matches entre pares distintos.
4. En cada conversación, enviar un mensaje desde cada lado de forma coordinada. Confirmar que ambos mensajes aparecen una vez, en orden temporal, en el mismo chat de su par.
5. Confirmar que cada cuenta recibe solo sus propias notificaciones de Match y Chat; leer una notificación de una cuenta no debe cambiar la otra. Reabrir las ocho sesiones para comprobar persistencia.
6. Desde una sesión Administrador autorizada, verificar que los siete módulos siguen accesibles según permisos. En el dashboard, contrastar Matches únicos, conversaciones con mensajes y mensajes con los cuatro pares y sus documentos; los conteos no deben duplicar un Match o una conversación por cada participante.
7. Revisar que ningún usuario fuera de A–H aparezca en los resultados de la corrida. Detener la aceptación ante cualquier cruce, duplicado o escritura inesperada; guardar hora, IDs de los ocho participantes y evidencia redactada sin credenciales ni contenido privado ajeno.

## Criterio de aprobación

Cuatro Matches únicos (uno por par), cuatro chats aislados, dos mensajes por chat, avisos independientes por destinatario, persistencia al reingresar y estadísticas administrativas reconciliadas sin duplicados. Los conteos previos se comparan con los posteriores para distinguir esta corrida de actividad anterior.

No ejecutar hasta que los ocho titulares hayan autorizado la prueba y el conjunto backend/Web de producción esté conciliado. Esta aceptación no autoriza publicación, cambios de reglas, modificación de perfiles/fotos ni limpieza de datos.
