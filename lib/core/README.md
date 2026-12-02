# `core/` — Código compartido

Contiene el código **transversal** que usan varias funcionalidades de la app.
No pertenece a un módulo de negocio concreto (pedidos, usuarios, etc.), sino
que ofrece servicios y utilidades de base: tema visual, base de datos local,
respaldos, registro de errores y widgets reutilizables.

## Subcarpetas

| Carpeta | Qué contiene | README |
|---|---|---|
| `error/` | Registro de errores y excepciones del sistema (modelo + servicio). Alimenta el panel técnico de errores del administrador. | [error/README.md](error/README.md) |
| `network/` | Acceso a la base de datos local SQLite (`ego_database.db`) y servicio de respaldos automáticos/manuales. | [network/README.md](network/README.md) |
| `theme/` | Tema visual de la aplicación: paleta de colores de marca EGO, tipografía y estilos de los componentes. | [theme/README.md](theme/README.md) |
| `widgets/` | Widgets y formateadores de entrada reutilizables (RUT chileno, moneda, hoja de filtros de pedidos). | [widgets/README.md](widgets/README.md) |

## Por qué existe `core/`

Separar este código evita duplicarlo entre funcionalidades y mantiene un único
lugar para las decisiones de base:

- La **base de datos** la usan pedidos, auditoría y errores → vive en `network/`.
- El **tema** lo aplica toda la app → vive en `theme/`.
- Los **formateadores** (RUT, moneda) se usan en varios formularios → viven en `widgets/`.
- El **registro de errores** lo invoca cualquier módulo que capture una excepción → vive en `error/`.
