# MatchU · Auditoría de dependencias Node

2026-11-14. Auditoría real de npm, no del paquete Flutter ni de la configuración remota de Firebase.

Se detectaron inicialmente 19 avisos: 5 altos y 14 moderados. Se actualizó gRPC mediante un override compatible de la serie 1.x (mínimo 1.13.6) y se ejecutó npm audit fix sin forzar cambios mayores. La regresión de backend y reglas se repitió con 16 pruebas aprobadas.

Resultado posterior: 0 críticos, 0 altos, 14 moderados. Permanecen avisos transitivos relacionados con @opentelemetry/core, glob/minimatch, uuid y sus dependientes de Firebase CLI/Google Cloud. La corrección automática restante propone cambiar de forma incompatible la versión de Firebase CLI; no se aplicó esa operación a ciegas. No se declara la cadena de dependencias completamente libre de avisos.

El detalle actual se conserva en dependency-audit.json. El servidor escucha solo en loopback y no está desplegado públicamente. Antes de una entrega pública hay que resolver o revisar formalmente estos avisos y utilizar credenciales de servidor administradas.

