# `core/network/` — Base de datos local y respaldos

Gestiona el **almacenamiento local con SQLite** y los **respaldos** de ese
almacenamiento. Toda la operación offline de la app vive en un único archivo de
base de datos (`ego_database.db`).

> El nombre "network" es histórico: en la práctica esta carpeta concentra la
> capa de persistencia local, no la comunicación de red.

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `database_helper.dart` | **Acceso central a SQLite.** Clase `DatabaseHelper` (singleton) que abre/crea la base `ego_database.db`, define el esquema, aplica migraciones de versión y ofrece utilidades de limpieza de pedidos antiguos. |
| `backup_service.dart` | **Servicio de respaldos.** Clase `BackupService` que copia el archivo `.db` completo, verifica su integridad y ejecuta respaldos automáticos diarios conservando los últimos 30 días. |

## Esquema de la base de datos (`database_helper.dart`)

La base está en la **versión 6** e incluye estas tablas:

| Tabla | Para qué |
|---|---|
| `pedidos` | Datos del pedido: cliente, dirección, estado, montos, tracking, comprobante PDF (en base64), motivo de cancelación, etc. |
| `detalle_productos` | Producto(s) asociado(s) a cada pedido (FK a `pedidos`, con borrado en cascada). |
| `audit_logs` | Historial de cambios de cada pedido (quién, qué campo, valor anterior y nuevo, cuándo). |
| `error_logs` | Errores técnicos del sistema (ver [`core/error`](../error/README.md)). |

Puntos clave del `DatabaseHelper`:

- Es un **singleton**: una única instancia y conexión compartida en toda la app.
- Activa `PRAGMA foreign_keys = ON` para respetar las claves foráneas.
- `_onCreate` crea el esquema completo; `_onUpgrade` migra bases antiguas
  agregando columnas/tablas según la versión (peso y tracking, documento en
  base64, tabla de errores, motivo de cancelación), de forma tolerante a fallos.
- `getOldOrders()` devuelve pedidos con más de 24 horas (para revisión manual);
  `deleteOrders(ids)` elimina pedidos por lista de IDs.

## Servicio de respaldos (`backup_service.dart`)

- `crearRespaldo()` — copia manual: fuerza el volcado del WAL, copia el `.db`
  con nombre fechado y **verifica integridad** abriéndolo en solo lectura
  (`PRAGMA integrity_check`). Devuelve un `ResultadoRespaldo` con la ruta,
  conteos de pedidos/auditoría y si la integridad está OK.
- `ejecutarRespaldoAutomatico()` — copia silenciosa **una vez al día** en la
  carpeta `backups/`, y borra automáticamente los respaldos con más de 30 días.
  Se invoca al arrancar la app desde `main.dart`.

Como todo (incluidos los comprobantes PDF) está dentro del único `.db`,
respaldar ese archivo respalda el negocio completo.
