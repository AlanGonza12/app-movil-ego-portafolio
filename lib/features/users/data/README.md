# `users/data/` — Preferencias locales

Capa de **acceso a datos** del módulo de usuarios. Guarda en el dispositivo
(con **SharedPreferences**) la información de la **sesión activa** y las
preferencias del **perfil**.

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `user_preferences.dart` | Clase `UserPreferences` (singleton) que lee y escribe las preferencias locales. |

## Detalle de `user_preferences.dart`

`UserPreferences` es un **singleton** que envuelve a `SharedPreferences`. Debe
inicializarse al arrancar la app con `await UserPreferences().init()` (se hace
en `main.dart`).

**Datos de sesión (persistentes):**

| Propiedad | Para qué |
|---|---|
| `email` | Correo del usuario con sesión iniciada. |
| `role` | Rol (`Admin` / `Trabajador`). |
| `sessionId` | Identificador único de la sesión (para la sesión única). |

**Utilidades:**

- `isAdmin` / `isWorker` — atajos para comprobar el rol en toda la app.
- `clearSession()` — borra la sesión local (al cerrar sesión o ser expulsado).

**Preferencias de perfil (legacy):** `name`, `email`, `age`, `bio`, `theme`,
`primaryColor`, `notificationsEnabled`, etc. Las usan las pantallas de perfil y
configuración (heredadas de una versión anterior). Algunas se guardan en
SharedPreferences y otras viven solo en memoria.
