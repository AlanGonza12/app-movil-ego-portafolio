# `features/users/` — Usuarios y preferencias

Agrupa lo relacionado con los **usuarios**: el modelo de usuario, las
**preferencias locales** (sesión y datos del perfil) y las pantallas de gestión
de usuarios, perfil y configuración.

Tiene tres capas: `data` (preferencias locales), `domain/models` (modelo de
usuario) y `presentation/pages` (pantallas).

## Estructura

```
users/
├── data/                ← Preferencias locales (sesión + perfil) con SharedPreferences
├── domain/
│   └── models/          ← UserModel
└── presentation/
    └── pages/           ← Gestión de usuarios, perfil y configuración
```

| Subcarpeta | Qué contiene | README |
|---|---|---|
| `data/` | `UserPreferences`: sesión local (rol, correo, session_id) y preferencias del perfil. | [data/README.md](data/README.md) |
| `domain/` | Capa de modelos. | [domain/README.md](domain/README.md) |
| `domain/models/` | `UserModel` (usuario de Firestore). | [domain/models/README.md](domain/models/README.md) |
| `presentation/` | Capa de interfaz. | [presentation/README.md](presentation/README.md) |
| `presentation/pages/` | Gestión de usuarios (admin), perfil y configuración. | [presentation/pages/README.md](presentation/pages/README.md) |

## Notas

- `UserPreferences` es clave para toda la app: guarda el **rol** y la **sesión**
  que el resto de módulos consulta para decidir permisos (`isAdmin` / `isWorker`).
- La **gestión de usuarios** (alta/edición/activación) la usa el administrador y
  trabaja contra la colección `usuarios` de Firestore.
- Las pantallas de **perfil** y **configuración** provienen de una versión
  anterior de la app y **no están enlazadas** en la navegación actual
  (`MainShell`); se conservan como referencia. Ver detalle en
  [presentation/pages](presentation/pages/README.md).
