# `auth/presentation/pages/` — Pantallas de autenticación

Las tres pantallas con las que el usuario entra a la app.

## Archivos

| Archivo | Pantalla | Qué hace |
|---|---|---|
| `login_screen.dart` | **Inicio de sesión** | Pantalla inicial de la app cuando no hay sesión. |
| `register_screen.dart` | **Crear contraseña** | Registro de personal pre-autorizado por el administrador. |
| `recovery_screen.dart` | **Recuperar contraseña** | Envío de enlace de recuperación por correo. |

## Detalle

### `login_screen.dart` — `LoginScreen`
- Autentica con `FirebaseAuth.signInWithEmailAndPassword`.
- Tras autenticar, lee el documento del usuario en Firestore (`usuarios/{email}`):
  - obtiene el **rol** (`Admin`/`Trabajador`),
  - rechaza el acceso si la cuenta está **desactivada** (`activo == false`),
  - si el usuario no tiene documento, lo crea como `Trabajador` por seguridad.
- Genera un `session_id` (UUID), lo guarda en Firestore (`current_session_id`) y
  en las preferencias locales (**sesión única**).
- **Bloqueo de seguridad:** tras 5 intentos fallidos bloquea el botón 15 minutos
  con un temporizador visible.
- Enlaces a recuperación de contraseña y registro. Navega a `MainShell` al éxito.
- El parámetro `isTesting` fuerza un fallo controlado para las pruebas.

### `register_screen.dart` — `RegisterScreen`
- Permite a un trabajador **crear su contraseña** solo si su correo ya fue
  pre-autorizado por el administrador (existe en `usuarios` y está activo).
- Crea la cuenta con `createUserWithEmailAndPassword`, guarda el `uid` en
  Firestore e inicia sesión automáticamente (navega a `MainShell`).
- **Reglas de contraseña:** mínimo 8 caracteres, una mayúscula, un número y un
  símbolo especial.

### `recovery_screen.dart` — `RecoveryScreen`
- Envía un enlace de recuperación con `FirebaseAuth.sendPasswordResetEmail`.
- Firebase gestiona los tokens y la expiración en su backend.
- Muestra mensajes claros según el resultado (correo inválido, usuario no encontrado, etc.).
