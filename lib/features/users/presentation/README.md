# `users/presentation/` — Capa de presentación de usuarios

Capa de **interfaz** del módulo de usuarios. Contiene las pantallas de gestión
de usuarios (para el administrador) y las de perfil/configuración.

## Estructura

```
presentation/
└── pages/        ← Gestión de usuarios, perfil y configuración
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `pages/` | Las pantallas del módulo de usuarios. | [pages/README.md](pages/README.md) |

No tiene `providers/`: la gestión de usuarios usa `StreamBuilder` sobre
Firestore, y las pantallas de perfil/configuración usan `setState`.
