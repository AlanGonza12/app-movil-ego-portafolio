# `features/dashboard/` — Inicio y paneles

Contiene el **contenedor principal de navegación** (`MainShell`) y las
**pantallas de inicio** que ve cada usuario según su rol, además del panel
técnico de logs de errores.

Solo tiene capa de **presentación**: reutiliza datos de otros módulos
(principalmente el `OrderRepository` de [`orders`](../orders/README.md) y los
servicios de [`core`](../../core/README.md)).

## Estructura

```
dashboard/
└── presentation/
    └── pages/        ← MainShell + paneles de admin y trabajador + logs de errores
```

| Subcarpeta | README |
|---|---|
| `presentation/` | [presentation/README.md](presentation/README.md) |
| `presentation/pages/` | [presentation/pages/README.md](presentation/pages/README.md) |

## Rol central: `MainShell`

`MainShell` es la pantalla que se muestra **después de iniciar sesión**. Sus
responsabilidades:

- Dibuja la **barra de navegación inferior**, que cambia según el rol:
  - **Admin:** Panel · Pedidos · Nuevo Pedido · Usuarios.
  - **Trabajador:** Activos · Pedidos · Nuevo Pedido · Logística.
- Lanza la **sincronización con la nube** (descarga de pedidos de Firestore) al entrar.
- Vigila la **sesión única**: escucha el documento del usuario en Firestore y, si
  el `current_session_id` cambia (login en otro dispositivo), cierra la sesión y
  redirige al login.

Las pantallas que enlaza pertenecen a otros módulos: pedidos y nuevo pedido
([`orders`](../orders/README.md)), usuarios ([`users`](../users/README.md)) y
logística ([`logistics`](../logistics/README.md)).
