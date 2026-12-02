# `logistics/presentation/pages/` — Pantalla de logística

## Archivos

| Archivo | Contenido |
|---|---|
| `logistics_screen.dart` | Pantalla de logística completa: la lista de pedidos por despachar (`LogisticsScreen`) y la tarjeta de cada pedido (`LogisticsOrderCard`). |

## Detalle de `logistics_screen.dart`

### `LogisticsScreen`
- Carga todos los pedidos y **filtra** los que están en estado **"Listo para
  entrega"** o **"Enviado"**.
- **Asigna el courier** automáticamente según la dirección: si menciona
  "metropolitana", "rm" o "santiago" → **Starken**; en otro caso → **Chilexpress**.
- Genera e imprime la **etiqueta de envío** (PDF tamaño rollo 80 mm con datos
  del cliente, dirección y transporte asignado) usando el paquete `printing`.
- Incluye botón de **cerrar sesión** y se refresca con el notificador global de
  pedidos.

### `LogisticsOrderCard`
Tarjeta por pedido. Muestra el estado, los datos del cliente, la dirección y el
transporte asignado. Según el estado:

- **Si aún no está "Enviado":** ofrece un campo para ingresar el **Tracking ID**
  y un botón **"Confirmar Despacho"** que guarda el tracking, cambia el estado a
  "Enviado" y dispara el correo de seguimiento al cliente (vía
  `OrderRepository.updateTrackingIdAndStatus`).
- **Si ya está "Enviado":** muestra el Tracking ID guardado.

Siempre permite **imprimir la etiqueta**.
