# `features/orders/` — Pedidos

Es el **módulo central** de la aplicación. Cubre todo el ciclo de vida de un
pedido: creación, edición, búsqueda, cambios de estado, notas internas,
auditoría de cambios, generación de comprobantes en PDF, envío de correos de
seguimiento e integración con la API de transporte (couriers).

Es el único módulo con las **tres capas completas**: `data`, `domain` y
`presentation` (con `pages` y `providers`).

## Estructura

```
orders/
├── data/                    ← Repositorio y servicios (SQLite + Firebase, correo, API transporte)
├── domain/
│   └── models/              ← Modelos del negocio (pedido, cliente, nota, log de auditoría)
└── presentation/
    ├── pages/               ← Pantallas (lista, nuevo/editar, PDF, vista previa)
    └── providers/           ← Estado del transporte (Riverpod)
```

| Subcarpeta | Qué contiene | README |
|---|---|---|
| `data/` | `OrderRepository` (CRUD + sincronización), auditoría, correo/SMTP y cliente de la API de transporte. | [data/README.md](data/README.md) |
| `domain/` | Capa de modelos del negocio. | [domain/README.md](domain/README.md) |
| `domain/models/` | `OrderModel`, `ClientModel`, `NoteModel`, `AuditLogModel`. | [domain/models/README.md](domain/models/README.md) |
| `presentation/` | Capa de interfaz y estado. | [presentation/README.md](presentation/README.md) |
| `presentation/pages/` | Lista de pedidos, formulario de nuevo/editar pedido, generador y visor de PDF. | [presentation/pages/README.md](presentation/pages/README.md) |
| `presentation/providers/` | Estado global del transporte con Riverpod. | [presentation/providers/README.md](presentation/providers/README.md) |

## Idea general del flujo

```
Pantalla de pedidos (presentation)
        │
        ▼
OrderRepository (data) ──► SQLite local  ──sincroniza──► Firestore
        │
        ├──► AuditService     (registra cada cambio)
        ├──► EmailService/SMTP (correo de seguimiento al despachar)
        └──► TransportApiService (obtiene el tracking del courier)
```

- Cualquier cambio en los pedidos notifica a toda la app mediante el
  `ValueNotifier` global `OrderRepository.onOrdersChanged`.
- El estado de la consulta al courier (cargando / éxito / error) se gestiona con
  **Riverpod** en `presentation/providers/`.
