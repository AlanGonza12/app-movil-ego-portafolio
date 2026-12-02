# `core/error/` — Registro de errores del sistema

Implementa el **registro técnico de errores** de la app (HU17). Cuando ocurre
una excepción (en la interfaz, al enviar correos, al llamar a la API de
transporte, etc.), se guarda aquí para que el administrador pueda revisarla más
tarde desde la app, sin depender de herramientas de desarrollo externas.

Los errores se almacenan en la tabla local `error_logs` de la base SQLite (ver
[`core/network`](../network/README.md)).

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `error_log_model.dart` | **Modelo de un error registrado.** Clase `ErrorLogModel` con `id`, `fechaHora`, `modulo` (dónde ocurrió, p. ej. "Correo" o "API Transporte") y `descripcion` (detalle técnico). Incluye `toMap()` y `fromMap()` para convertir entre objeto y fila de SQLite. |
| `error_log_service.dart` | **Servicio de acceso a los errores.** Clase `ErrorLogService` con tres operaciones: `registrarError(...)` (guarda un error; nunca interrumpe el flujo de la app si falla), `obtenerErrores()` (lista del más reciente al más antiguo) y `limpiarErrores()` (borra todo el log). |

## Flujo típico

```
Excepción en cualquier módulo
        │
        ▼
ErrorLogService().registrarError(modulo, descripcion)
        │  inserta un
        ▼
ErrorLogModel  ──►  tabla SQLite `error_logs`
                          │
                          ▼
        Panel "Logs de Errores" (dashboard del admin)
```

El servicio lo consume, entre otros:
- `main.dart` (captura global de errores de Flutter),
- el repositorio de pedidos (fallos al enviar correos),
- el provider de transporte (fallos de la API de courier).

La pantalla que muestra estos errores es `ErrorLogsScreen`, en
[`features/dashboard`](../../features/dashboard/README.md).
