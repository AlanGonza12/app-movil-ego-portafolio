# `dashboard/presentation/` — Capa de presentación del dashboard

Capa de **interfaz** del módulo de inicio. Contiene el contenedor de navegación
y las pantallas de panel que ve cada rol.

## Estructura

```
presentation/
└── pages/        ← MainShell, panel del admin, panel del trabajador y logs de errores
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `pages/` | Las pantallas del dashboard. | [pages/README.md](pages/README.md) |

No tiene `providers/`: las pantallas cargan datos con `FutureBuilder` /
`StreamBuilder` y se refrescan reaccionando al notificador global
`OrderRepository.onOrdersChanged`.
