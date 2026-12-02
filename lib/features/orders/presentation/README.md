# `orders/presentation/` — Capa de presentación de pedidos

Capa de **interfaz y estado** del módulo de pedidos. Contiene las pantallas con
las que se ven y editan los pedidos, y el estado global de la integración con
los couriers.

## Estructura

```
presentation/
├── pages/        ← Pantallas (lista, nuevo/editar pedido, generador y visor de PDF)
└── providers/    ← Estado del transporte (Riverpod)
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `pages/` | Lista de pedidos, formulario de nuevo/editar pedido, generador de comprobante PDF y visor de PDF. | [pages/README.md](pages/README.md) |
| `providers/` | `transportProvider`: estado global (cargando/éxito/error) de la consulta al courier. | [providers/README.md](providers/README.md) |

Este es el único módulo con `providers/`, porque la consulta al courier necesita
un estado compartido y reactivo (Riverpod). El resto de las pantallas maneja su
estado localmente con `setState`.
