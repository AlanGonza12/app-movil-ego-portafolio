# `features/` — Funcionalidades del negocio

Agrupa el código por **funcionalidad** (feature-first). Cada subcarpeta es un
módulo independiente del negocio y, dentro, repite la misma organización en
capas:

```
feature/
├── data/                ← Repositorios y servicios (SQLite, Firebase, SMTP, APIs)
├── domain/models/       ← Modelos del negocio (clases Dart puras)
└── presentation/
    ├── pages/           ← Pantallas (widgets)
    └── providers/       ← Estado con Riverpod (cuando aplica)
```

No todos los módulos tienen las tres capas: los más simples solo tienen
`presentation/` (pantallas), y otros añaden `data/` o `domain/` según lo
necesiten.

## Módulos

| Módulo | Qué resuelve | Capas presentes | README |
|---|---|---|---|
| `auth/` | Inicio de sesión, registro de personal autorizado y recuperación de contraseña. | presentation | [auth/README.md](auth/README.md) |
| `dashboard/` | Pantallas de inicio según el rol (panel del admin con métricas y panel del trabajador) y panel de logs de errores. Aloja el `MainShell` con la navegación. | presentation | [dashboard/README.md](dashboard/README.md) |
| `logistics/` | Gestión de despachos: asignación de courier, tracking, confirmación e impresión de etiquetas. | presentation | [logistics/README.md](logistics/README.md) |
| `orders/` | Núcleo de la app: crear/editar/buscar pedidos, estados, notas, auditoría, comprobantes PDF, correo de seguimiento e integración con la API de transporte. | data · domain · presentation (pages + providers) | [orders/README.md](orders/README.md) |
| `users/` | Gestión de usuarios (admin), preferencias locales y pantallas de perfil/configuración. | data · domain · presentation | [users/README.md](users/README.md) |

## Cómo se conectan los módulos

- **`dashboard/MainShell`** es el contenedor principal tras el login: muestra una
  barra de navegación inferior que cambia según el rol (Admin o Trabajador) y
  enlaza las pantallas de los demás módulos (pedidos, logística, usuarios).
- **`orders/`** es el módulo central: casi todos los demás leen o muestran
  pedidos a través de su repositorio (`OrderRepository`).
- **`auth/`** define el punto de entrada (login) y, tras autenticar, redirige a
  `MainShell`.
- **`users/data/UserPreferences`** guarda el rol y la sesión local, que el resto
  de la app consulta para decidir permisos.
