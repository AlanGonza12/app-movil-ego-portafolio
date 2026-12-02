# `orders/presentation/providers/` — Estado del transporte (Riverpod)

Contiene el **estado global** de la integración con la API de transporte
(couriers), gestionado con **Riverpod**. Es la "fuente única de verdad" del
resultado de la consulta de seguimiento, para que la interfaz reaccione en
tiempo real (cargando → éxito / error).

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `transport_provider.dart` | Define los estados, los providers y el `TransportNotifier` que solicita el tracking al courier. |

## Detalle de `transport_provider.dart`

**Estados (`sealed class TransportState`):**

| Estado | Significado |
|---|---|
| `TransportInitial` | Sin consultas en curso. |
| `TransportLoading` | Esperando la respuesta del courier. |
| `TransportSuccess` | El courier devolvió un `TrackingResult`. |
| `TransportError` | Falló la consulta (validación, red o timeout). |

**Providers:**

- `transportApiServiceProvider` — expone una instancia de `TransportApiService`
  (se puede sustituir en pruebas).
- `transportProvider` — `NotifierProvider` que publica el `TransportState`
  actual a la interfaz.

**`TransportNotifier`:**

- `solicitarTracking(...)` — pide el número de seguimiento; publica
  `loading`/`success`/`error` y **cachea** los resultados para no repetir
  llamadas idénticas. Ante un error, lo registra en el log técnico
  (`ErrorLogService` de [`core/error`](../../../../core/error/README.md)).
- `reset()` — vuelve al estado inicial (p. ej. tras registrar el pedido).

Lo consume el formulario de nuevo pedido (`new_order_screen.dart`), que muestra
un banner con el estado en vivo. La API subyacente vive en
[`orders/data`](../../data/README.md) (`transport_api_service.dart`).
