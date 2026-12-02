# `users/domain/models/` — Modelo de usuario

## Archivos

| Archivo | Modelo | Representa |
|---|---|---|
| `user_model.dart` | `UserModel` | Un **usuario** del sistema tal como se almacena en Firestore. |

## Detalle de `user_model.dart`

`UserModel` describe a un usuario con:

| Campo | Descripción |
|---|---|
| `email` | Correo (es el identificador del documento en Firestore). |
| `rol` | `Admin` o `Trabajador` (por defecto `Trabajador`). |
| `uid` | Identificador de Firebase Auth. |
| `activo` | Si la cuenta está habilitada para acceder. |
| `nombre`, `apellido`, `rut`, `telefono` | Datos personales (opcionales). |
| `fechaCreacion` | Fecha de alta (convertida desde el `Timestamp` de Firestore). |

Incluye `fromMap()` (interpreta el documento de Firestore, incluida la
conversión del `Timestamp`) y `toMap()` para escribirlo. Lo usa la pantalla de
**gestión de usuarios** en [presentation/pages](../../presentation/pages/README.md).
