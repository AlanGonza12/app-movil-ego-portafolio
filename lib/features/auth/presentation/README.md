# `auth/presentation/` — Capa de presentación de autenticación

Capa de **interfaz** del módulo de autenticación. Contiene las pantallas con las
que el usuario inicia sesión, se registra o recupera su contraseña.

## Estructura

```
presentation/
└── pages/        ← Pantallas (login, registro, recuperación)
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `pages/` | Las tres pantallas de autenticación. | [pages/README.md](pages/README.md) |

Este módulo no tiene `providers/`: el estado de cada pantalla se maneja
localmente con `setState` y la lógica de autenticación se resuelve llamando
directamente a **Firebase Auth** y **Firestore**.
