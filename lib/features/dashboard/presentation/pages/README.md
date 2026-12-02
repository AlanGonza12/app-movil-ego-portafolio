# `dashboard/presentation/pages/` — Pantallas de inicio

Pantallas del contenedor principal y de los paneles según el rol.

## Archivos

| Archivo | Pantalla | Quién la ve |
|---|---|---|
| `main_shell.dart` | **Contenedor con navegación inferior** | Todos (tras login) |
| `admin_dashboard_screen.dart` | **Panel de Control** (métricas de negocio) | Admin |
| `worker_dashboard_screen.dart` | **Panel de seguimiento** (conteo por estado) | Trabajador |
| `error_logs_screen.dart` | **Logs de Errores** (panel técnico) | Admin |

## Detalle

### `main_shell.dart` — `MainShell`
Contenedor principal tras el login. Dibuja la barra de navegación inferior
(distinta para Admin y Trabajador) y usa un `IndexedStack` para conservar el
estado de cada pestaña. Al entrar, **sincroniza los pedidos desde Firestore** y
escucha el documento del usuario para aplicar la **sesión única** (cierra la
sesión si se inicia en otro dispositivo).

### `admin_dashboard_screen.dart` — `AdminDashboardScreen`
Panel del administrador con métricas calculadas en memoria:

- **Ingresos generados** (pedidos entregados) en el periodo seleccionado.
- Conteo de pedidos **pendientes** y **entregados**.
- **Ranking de productos más vendidos** y de **zonas geográficas** con más pedidos.
- **Filtros de fecha** (hoy, semana, mes, año, todo o rango personalizado).
- **Exportación a CSV** de todos los pedidos (con BOM UTF-8 para Excel).
- Acceso a los **logs de errores** y al **cierre de sesión**.
- Al iniciar, propone **limpiar pedidos con más de 24 horas** de la base local.
- Se refresca automáticamente cuando cambian los pedidos
  (`OrderRepository.onOrdersChanged`).

### `worker_dashboard_screen.dart` — `WorkerDashboardScreen`
Panel del trabajador: muestra una cuadrícula de tarjetas con el **conteo de
pedidos por estado** (Pendiente, En preparación, Listo para entrega, Enviado,
Entregado, Cancelado). Incluye recarga manual y "pull to refresh".

### `error_logs_screen.dart` — `ErrorLogsScreen`
Panel técnico donde el administrador revisa los errores capturados por el
sistema (módulo, fecha, hora y descripción técnica). Permite **actualizar** la
lista y **limpiar** el log tras revisarlo. Lee los datos del `ErrorLogService`
de [`core/error`](../../../../core/error/README.md).
