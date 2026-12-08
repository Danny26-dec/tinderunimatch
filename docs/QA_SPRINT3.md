# MatchU · QA Sprint 3 aislado

16/11/2026. Proyecto demo-matchu: Auth 9099 y Firestore 8080. Se usan cuentas sintéticas y un proveedor de almacenamiento controlado; no se escriben perfiles ni archivos sintéticos en producción. Resultado técnico no equivale a aceptación pública.

| Caso / HU | Precondición y pasos | Esperado | Obtenido | Evidencia |
|---|---|---|---|---|
| Q3-01 / 68–70 | 20 estudiantes, pares propios; cargar/confirmar/enviar imagen, texto y WAV; repetir mismo ID | Bytes privados, mensajes únicos y persistencia | Aprobado en emulador; cámara/micrófono/Cloudinary reales pendientes | sprint3.integration.test.cjs |
| Q3-02 / 68–71 | Tercero, Admin y Administrador con permisos completos ajenos; bloqueo, sanción, disabled y unmatch | Denegación; nadie escribe receipts por SDK | Aprobado | sprint3.integration.test.cjs; sprint3.rules.test.cjs |
| Q3-03 / 69–70 | PDF activo/escapado/ejecutable, UTF-8 inválido, tamaño y duración excedidos | Rechazo; reserva recuperable y limpieza por tipo | Aprobado | sprint3.pdf.test.cjs; sprint3.integration.test.cjs |
| Q3-04 / 71 | Confirmar entrega, lectura, duplicados y mensaje inexistente | Timestamps propios monotónicos; no fecha inventada | Aprobado | sprint3.integration.test.cjs |
| Q3-05 / 73–85 | Historial y estadísticas sobre fixtures conocidos; conciliación histórica dos veces | 23 cuentas del grupo; 10 pares y 10 mensajes iniciales; distribuciones exactas; cero textos privados; segunda conciliación no duplica | Aprobado, valores comparados con Firestore | sprint3.integration.test.cjs |
| Q3-06 / 86–94 | Tokens reales del emulador: estudiante/Admin/Administrador con permisos completos; generar, buscar, filtrar, reabrir y exportar PDF; revocar permiso | Operativo solo autorizado y propio; avanzado/PDF solo Administrador con permisos completos; CORS restringido; auditoría | Aprobado; PDF renderizado legible | reports.http.test.cjs; sprint3.integration.test.cjs |
| Q3-07 / 68–71, 92–93 y regresión 44 | Eliminar cuenta sintética confirmada con adjuntos y reporte individual | Purga invocada; snapshot retirado; identidad anonimizada; archivo legítimo del otro conservado | Aprobado; ninguna cuenta real eliminada | sprint3.integration.test.cjs; account_deletion.integration.test.cjs |
| Q3-08 / interfaz y regresión | Widgets en ambos temas, roles y componentes sociales afectados; analizar y compilar Web | Sin errores; tabla y filtros visibles; ningún contador ficticio | 35/35 Flutter; 6/6 repetidos tras tabla; analyze limpio; build correcto | sprint3_components_test.dart; sprint2_components_test.dart; account_views_test.dart; contrast_test.dart |
| Q3-09 / 72 | Reutilizar tres vistas propietarias y conservar permisos | Sin cerrar sesión ni perder rol protegido | Confirmación personal previa conservada; regresión de vistas aprobada | account_views_test.dart y confirmación de la responsable |

Totales de la ejecución final: 21/21 integración/reglas/HTTP y 3/3 PDF/contrato de limpieza; 35/35 regresión Flutter. Dependencias productivas: npm audit informa 0 vulnerabilidades. Evidencia compacta: [qa/sprint3-2026-11-16.txt](qa/sprint3-2026-11-16.txt).

Pendiente indispensable: publicación agrupada y aceptación real descritas en [SPRINT3_STATUS.md](SPRINT3_STATUS.md). La versión pública de Sprint 2 no se reemplazó. No se ha ejecutado la conciliación histórica en producción. No se controló Chrome por instrucción de la responsable.
