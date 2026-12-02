# `logistics/presentation/` — Capa de presentación de logística

Capa de **interfaz** del módulo de logística. Contiene la pantalla con la lista
de pedidos por despachar y las tarjetas de despacho.

## Estructura

```
presentation/
└── pages/        ← Pantalla de logística (lista + tarjeta de despacho)
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `pages/` | La pantalla de logística. | [pages/README.md](pages/README.md) |

No tiene `providers/`: la pantalla carga los pedidos con `FutureBuilder` y se
refresca con el notificador global `OrderRepository.onOrdersChanged`.
