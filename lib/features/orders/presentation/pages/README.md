# `orders/presentation/pages/` — Pantallas de pedidos

Pantallas para listar, crear/editar y documentar pedidos.

## Archivos

| Archivo | Pantalla / componente | Qué hace |
|---|---|---|
| `order_list_screen.dart` | **Lista de pedidos** | Buscar, filtrar, paginar y abrir el detalle de cada pedido. |
| `new_order_screen.dart` | **Nuevo / Editar pedido** | Formulario para registrar o editar un pedido. |
| `pdf_generator.dart` | **Generador de comprobante** | Construye el PDF del pedido (utilidad, no es una pantalla). |
| `document_preview_screen.dart` | **Visor de PDF** | Muestra y descarga un PDF guardado en base64. |

## Detalle

### `order_list_screen.dart`
Pantalla principal de pedidos (`OrderListScreen`) más sus modales internos:

- **Búsqueda** con barra de texto (con _debounce_) y **filtros avanzados**
  (`OrderFilterSheet`) por fecha, monto y estado.
- **Paginación infinita**: carga de a 20 pedidos al hacer scroll.
- Cada pedido abre un **detalle** (`_OrderDetailModal`) con: datos del cliente,
  producto, montos, dirección y tracking; **cambio de estado** (con motivo
  obligatorio al cancelar); generación del **comprobante PDF**; **notas internas**
  (`_InternalNotesModal`, con permiso de edición/borrado solo para admin) e
  **historial de cambios** (auditoría). El admin además puede **editar** el pedido.
- Se refresca con el notificador global `OrderRepository.onOrdersChanged`.

### `new_order_screen.dart` — `NewOrderScreen`
Formulario para **registrar** un pedido nuevo o **editar** uno existente
(`existingOrder`). Secciones: datos del cliente (con validación de RUT, nombre,
correo y teléfono), detalle del producto (cálculo automático del monto total) y
método de entrega.

- Si el método es **"Despacho a domicilio"**, pide la dirección, el courier y el
  peso, y al guardar **solicita el tracking** a la API de transporte a través de
  Riverpod (`transportProvider`), mostrando en tiempo real el estado
  cargando/éxito/error.
- Avisa de **cambios sin guardar** al intentar salir (`PopScope`).
- Es un `ConsumerStatefulWidget` (usa Riverpod).

### `pdf_generator.dart` — `PdfGenerator`
Utilidad que genera el **comprobante del pedido** en PDF (tamaño A4) con los
datos del cliente, el detalle del producto y el total. Si es una reimpresión,
agrega una **marca de agua "COPIA / REIMPRESIÓN"**. Devuelve los bytes del PDF.

### `document_preview_screen.dart` — `DocumentPreviewScreen`
Pantalla que recibe un PDF en **base64**, lo decodifica y lo muestra con el
visor de Syncfusion. Permite **descargar/guardar** el archivo con `file_picker`.
