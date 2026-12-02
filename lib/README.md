# `lib/` — Código fuente de la aplicación

Esta carpeta contiene todo el código Dart de la app **EGO — Sistema de Gestión
de Pedidos**. Está organizada en dos grandes bloques: `core/` (código
compartido) y `features/` (funcionalidades del negocio), más dos archivos en la
raíz.

## Archivos en esta carpeta

| Archivo | Responsabilidad |
|---|---|
| `main.dart` | **Punto de entrada de la app.** Inicializa Flutter y Firebase, activa la persistencia offline de Firestore, carga las preferencias del usuario, lanza el respaldo automático diario, instala la captura global de errores de Flutter y decide la pantalla inicial. |
| `firebase_options.dart` | Configuración de Firebase **autogenerada** por la CLI de FlutterFire (claves y IDs por plataforma). No se edita a mano. |

### Detalle de `main.dart`

1. `WidgetsFlutterBinding.ensureInitialized()` y `Firebase.initializeApp(...)`.
2. Configura Firestore con `persistenceEnabled` y caché ilimitada (soporte offline).
3. `UserPreferences().init()` carga las preferencias locales (SharedPreferences).
4. `BackupService().ejecutarRespaldoAutomatico()` crea el respaldo diario.
5. `FlutterError.onError` registra cualquier excepción de la interfaz en el
   panel técnico de errores (`ErrorLogService`).
6. `runApp(ProviderScope(child: MyApp()))` — el `ProviderScope` habilita Riverpod.
7. `MyApp` decide la pantalla inicial: si hay un usuario autenticado **y** una
   sesión local válida, abre `MainShell`; si no, abre `LoginScreen`.

## Subcarpetas

| Carpeta | Contenido | README |
|---|---|---|
| `core/` | Código transversal: tema, base de datos, respaldos, registro de errores y widgets reutilizables. | [core/README.md](core/README.md) |
| `features/` | Funcionalidades del negocio: autenticación, dashboard, logística, pedidos y usuarios. | [features/README.md](features/README.md) |

## Organización en capas

Cada funcionalidad bajo `features/` repite la misma estructura interna:

- **`data/`** — repositorios y servicios (acceso a SQLite, Firebase, SMTP, APIs).
- **`domain/models/`** — modelos del negocio (clases Dart puras).
- **`presentation/pages/`** — pantallas (widgets).
- **`presentation/providers/`** — estado con Riverpod (cuando aplica).

> Para el contexto completo del proyecto (roles, almacenamiento, ejecución,
> SMTP y pruebas) revisa el [README raíz](../README.md).
