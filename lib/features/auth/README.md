# `features/auth/` — Autenticación

Gestiona el **acceso de los usuarios** a la app mediante **Firebase Auth** y la
colección `usuarios` de Firestore: inicio de sesión, registro de personal
pre-autorizado y recuperación de contraseña.

Este módulo solo tiene capa de **presentación** (pantallas); no define modelos
ni repositorios propios (usa Firebase directamente y `UserPreferences` de
[`features/users`](../users/README.md)).

## Estructura

```
auth/
└── presentation/
    └── pages/        ← Pantallas de login, registro y recuperación
```

| Subcarpeta | README |
|---|---|
| `presentation/` | [presentation/README.md](presentation/README.md) |
| `presentation/pages/` | [presentation/pages/README.md](presentation/pages/README.md) |

## Conceptos clave

- **Personal pre-autorizado:** el administrador da de alta a un trabajador en la
  colección `usuarios` (correo + rol). Solo esos correos pueden crear su
  contraseña en la pantalla de registro.
- **Roles:** al iniciar sesión se lee el rol (`Admin` / `Trabajador`) desde
  Firestore y se guarda en las preferencias locales.
- **Sesión única:** al loguearse se genera un `session_id` (UUID) que se guarda
  en Firestore (`current_session_id`) y en local. Si se inicia sesión en otro
  dispositivo, la sesión anterior se cierra automáticamente (lo controla
  `MainShell` en [`features/dashboard`](../dashboard/README.md)).
- **Bloqueo por intentos:** tras 5 intentos fallidos de login, la cuenta se
  bloquea localmente 15 minutos.
- **Cuentas desactivadas:** si `activo == false`, se rechaza el acceso.

Tras autenticar correctamente, la app navega a `MainShell`.
