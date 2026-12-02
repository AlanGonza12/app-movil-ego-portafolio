# `users/presentation/pages/` — Pantallas de usuarios

## Archivos

| Archivo | Pantalla | Estado |
|---|---|---|
| `user_management_screen.dart` | **Gestión de usuarios** (admin) | En uso |
| `profile_screen.dart` | **Mi Perfil** | Legacy (no enlazada) |
| `settings_screen.dart` | **Configuración** | Legacy (no enlazada) |

## Detalle

### `user_management_screen.dart` — `UserManagementScreen`
Pantalla del **administrador** para gestionar al personal. En uso (es la pestaña
"Usuarios" del admin en `MainShell`).

- Lista en tiempo real los usuarios de la colección `usuarios` de Firestore
  (`StreamBuilder`), mostrando nombre, correo, rol y si están desactivados.
- **Registrar / editar** un usuario mediante un formulario modal
  (`_UserFormModal`): nombre, apellido, RUT (validado), correo, teléfono y rol.
  Dar de alta un correo lo deja **pre-autorizado** para que esa persona pueda
  crear su contraseña en la pantalla de registro.
- **Activar / desactivar** usuarios (controla el acceso sin borrar la cuenta).

### `profile_screen.dart` — `ProfileScreen` *(legacy)*
Pantalla de solo lectura que muestra el perfil del usuario (avatar con la
inicial, datos personales y preferencias visuales/de notificación) a partir de
`UserPreferences`. Proviene de una versión anterior de la app y **no está
enlazada** en la navegación actual; se conserva como referencia.

### `settings_screen.dart` — `SettingsScreen` *(legacy)*
Formulario para editar los datos básicos del perfil y las preferencias de tema,
color y notificaciones (con validaciones). Igual que la anterior, **no está
enlazada** en la navegación actual y se mantiene como referencia.

> Estas dos pantallas dependen de las propiedades "de perfil" de
> `UserPreferences` (ver [users/data](../../data/README.md)). Como el tema global
> es fijo (ver [core/theme](../../../../core/theme/README.md)), sus ajustes de
> tema/color no afectan el aspecto real de la app.
