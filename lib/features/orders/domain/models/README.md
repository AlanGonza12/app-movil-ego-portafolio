# `orders/domain/models/` — Modelos del negocio

Modelos de datos del módulo de pedidos. Son clases Dart puras con métodos
`toMap()` / `fromMap()` (y, en algún caso, JSON) para convertirse a/desde las
filas de la base de datos.

## Archivos

| Archivo | Modelo | Representa |
|---|---|---|
| `order_model.dart` | `OrderModel` | Un **pedido** completo. |
| `client_model.dart` | `ClientModel` | Los **datos de un cliente**. |
| `note_model.dart` | `NoteModel` | Una **nota interna** del pedido. |
| `audit_log_model.dart` | `AuditLogModel` | Un **registro de auditoría** (cambio en un pedido). |

## Detalle

### `order_model.dart` — `OrderModel`
Modelo principal. Incluye datos del cliente (RUT, nombre, correo, teléfono,
dirección), del pedido (fecha, método de entrega, estado, monto total, costo de
envío, notas), del transporte (peso, tracking ID) y del producto asociado
(nombre, cantidad, precio unitario, subtotal). También guarda el comprobante en
base64 y el motivo de cancelación.

- Limpia los campos de texto (recorta espacios) en el constructor.
- `parsedNotes` — getter que interpreta las notas internas: si son JSON, las
  convierte en una lista de `NoteModel`; si es texto plano antiguo, lo migra a
  una sola nota.
- Estados posibles: `Pendiente`, `En preparación`, `Listo para entrega`,
  `Enviado`, `Entregado`, `Cerrado`, `Cancelado`.

### `client_model.dart` — `ClientModel`
Modelo simple con los datos de contacto de un cliente (RUT, nombre, correo,
teléfono, dirección). Útil para reutilizar/transportar los datos del cliente.

### `note_model.dart` — `NoteModel`
Una nota interna: `id` (autogenerado), `text`, `author` y `date`. Se serializa a
JSON para guardarse dentro del campo de notas del pedido. Las notas se gestionan
desde el modal de "Notas Internas" en la lista de pedidos.

### `audit_log_model.dart` — `AuditLogModel`
Un cambio registrado sobre un pedido: `idPedido`, `usuarioResponsable`,
`campoModificado`, `valorAnterior`, `valorNuevo` y `fechaHora`. Lo produce el
`AuditService` y se muestra en el "Historial de Cambios" de cada pedido.
