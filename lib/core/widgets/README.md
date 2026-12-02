# `core/widgets/` — Widgets y formateadores reutilizables

Componentes de interfaz y **formateadores de entrada** (`TextInputFormatter`)
que se reutilizan en varios formularios de la app. Aquí viven las utilidades de
UI que no pertenecen a una sola funcionalidad.

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `rut_input_formatter.dart` | Formatea y **valida el RUT chileno** mientras se escribe. |
| `currency_input_formatter.dart` | Formatea montos como **moneda chilena** (separador de miles) en tiempo real. |
| `order_filter_sheet.dart` | **Hoja inferior (bottom sheet) de búsqueda avanzada** de pedidos. |

## Detalle

### `rut_input_formatter.dart`
- `RutInputFormatter` (extiende `TextInputFormatter`): a medida que el usuario
  escribe, deja solo dígitos y la `K`, y agrega los puntos de miles y el guion
  del dígito verificador (ej. `12.345.678-9`). Limita a 9 caracteres.
- `RutInputFormatter.validateRut(rut)` (estático): valida el dígito verificador
  con el algoritmo **módulo 11**. Devuelve `true`/`false`.
- Se usa en los formularios de nuevo pedido y de gestión de usuarios.

### `currency_input_formatter.dart`
- `CurrencyInputFormatter` (extiende `TextInputFormatter`): elimina todo lo que
  no sea número y reformatea con separador de miles usando `NumberFormat` en
  configuración regional `es_CL`. Mantiene la posición del cursor al editar en
  medio del texto.
- Se usa en el campo de precio del formulario de nuevo pedido.

### `order_filter_sheet.dart`
- `OrderFilterSheet` (widget con estado): panel modal para filtrar la lista de
  pedidos por **rango de fechas**, **monto mínimo/máximo** y **estado**.
- Valida que el monto mínimo no supere al máximo y devuelve los filtros mediante
  el callback `onFilterApplied(rangoFecha, estado, montoMin, montoMax)`.
- Incluye botones para **aplicar** y **limpiar** filtros. Lo invoca la pantalla
  de lista de pedidos en
  [`features/orders`](../../features/orders/README.md).
