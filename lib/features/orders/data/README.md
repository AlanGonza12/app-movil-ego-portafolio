# `orders/data/` — Acceso a datos de pedidos

Capa de **acceso a datos** del módulo de pedidos. Concentra la persistencia
(SQLite + sincronización con Firestore), la auditoría de cambios, el envío de
correos por SMTP y la integración con la API de transporte (couriers).

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `order_repository.dart` | **Repositorio principal de pedidos.** CRUD, búsqueda, sincronización con Firestore, cambios de estado y orquestación de auditoría y correos. |
| `audit_service.dart` | **Servicio de auditoría.** Registra el historial de cambios de cada pedido en SQLite y Firestore. |
| `email_service.dart` | **Servicio de correo de alto nivel.** Decide si se envía la notificación de seguimiento y arma el mensaje. |
| `email_template_service.dart` | **Plantillas de correo.** Genera el HTML responsivo y la versión en texto plano del correo de seguimiento. |
| `smtp_config.dart` | **Configuración SMTP.** Lee las credenciales desde variables de entorno (`--dart-define`). |
| `smtp_client.dart` | **Selector de cliente SMTP** según la plataforma (condicional). |
| `smtp_client_io.dart` | **Cliente SMTP real** (Android/iOS/Desktop): habla el protocolo SMTP por socket. |
| `smtp_client_stub.dart` | **Sustituto para Web**, donde no hay sockets: lanza un error explicativo. |
| `transport_api_service.dart` | **Cliente de la API de transporte** (Starken / Chilexpress): obtiene el número de seguimiento. |

## Detalle

### `order_repository.dart` — `OrderRepository`
Punto único de acceso a los pedidos. Funciones principales:

- `saveOrder` / `updateOrderComplete` — guardar y editar un pedido (con su
  detalle de producto), sincronizando en segundo plano con Firestore.
- `updateOrderStatus` — cambiar el estado (con motivo de cancelación opcional);
  si pasa a despacho, dispara el correo de seguimiento.
- `updateTrackingIdAndStatus` — guardar el tracking y marcar "Enviado" (lo usa
  logística), enviando también el correo.
- `updateOrderNotes` — actualizar las notas internas (en formato JSON).
- `searchOrders` — **búsqueda con filtros y paginación** por texto, ID, monto,
  estado y rango de fechas (con post-filtrado para no confundir el código postal).
- `getAllOrders` / `getOrderById` / `getOldOrders` / `deleteOrders` — consultas y limpieza.
- `syncOrdersFromFirebase` — descarga los pedidos de Firestore al SQLite local.
- `uploadOrderDocument` — adjunta el comprobante PDF (en base64) al pedido.
- Expone el `ValueNotifier` estático `onOrdersChanged` para avisar a la UI.

### `audit_service.dart` — `AuditService`
- `compareAndLogOrder` — compara el pedido antes/después y registra **solo los
  campos que cambiaron** (quién, campo, valor anterior y nuevo, fecha).
- `logChange` — inserta un registro de auditoría (SQLite + Firestore).
- `getLogsForOrder` / `clearLogsForOrder` — consultar y borrar el historial.

### Correo (`email_service.dart`, `email_template_service.dart`, `smtp_*`)
- `EmailService.sendTrackingNotification` arma y envía el correo de seguimiento;
  si no hay correo del cliente o SMTP no está configurado, lo **omite** sin fallar.
- `EmailTemplateService` rellena la plantilla HTML (placeholders como
  `{{tracking_id}}`, `{{customer_name}}`) escapando el contenido.
- `SmtpConfig.fromEnvironment` lee `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`,
  `SMTP_PASSWORD`, `SMTP_FROM_EMAIL`, etc.
- La implementación real (`smtp_client_io.dart`) maneja el handshake SMTP
  (EHLO, STARTTLS, AUTH PLAIN) y construye el mensaje MIME multiparte. En **Web**
  se usa el stub que avisa que no está soportado.

> Cómo configurar SMTP en ejecución: ver el [README raíz](../../../../README.md#8-configuración-de-correo-smtp).

### `transport_api_service.dart` — `TransportApiService`
- `obtenerTracking` devuelve un `TrackingResult` (tracking, courier, costo de
  envío, fecha estimada) a partir del destino y el peso.
- Soporta los couriers **Starken** y **Chilexpress** (`enum Courier`).
- Valida el peso (máx. 30 kg) y simula la llamada de red con latencia, timeouts
  y posibles fallos; está diseñado para reemplazarse por una API real sin tocar
  a quienes lo consumen.
