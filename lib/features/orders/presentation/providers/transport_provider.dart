import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/transport_api_service.dart';
import '../../../../core/error/error_log_service.dart';

/// Estado global del transporte (HU10). Modela explícitamente los estados de
/// carga, éxito y error que exige la historia de usuario.
sealed class TransportState {
  const TransportState();
}

/// Sin ninguna consulta en curso.
class TransportInitial extends TransportState {
  const TransportInitial();
}

/// Esperando la respuesta del courier.
class TransportLoading extends TransportState {
  final Courier courier;
  const TransportLoading(this.courier);
}

/// El courier devolvió un número de seguimiento.
class TransportSuccess extends TransportState {
  final TrackingResult result;
  const TransportSuccess(this.result);
}

/// Falló la consulta (validación, red o timeout).
class TransportError extends TransportState {
  final String message;
  const TransportError(this.message);
}

/// Instancia compartida del cliente de la API de transporte. Se expone como
/// provider para poder sustituirla en pruebas.
final transportApiServiceProvider = Provider<TransportApiService>((ref) {
  return TransportApiService();
});

/// Fuente única de verdad del estado del transporte en toda la app.
final transportProvider =
    NotifierProvider<TransportNotifier, TransportState>(TransportNotifier.new);

class TransportNotifier extends Notifier<TransportState> {
  /// Caché de resultados para no repetir llamadas a la API ante el mismo envío.
  final Map<String, TrackingResult> _cache = {};

  @override
  TransportState build() => const TransportInitial();

  String _cacheKey(String destino, double pesoKg, Courier courier) =>
      '${courier.name}|${destino.trim().toUpperCase()}|${pesoKg.toStringAsFixed(2)}';

  /// Solicita un número de seguimiento y publica el resultado en el estado
  /// global. Devuelve el [TrackingResult] en caso de éxito, o `null` si falló
  /// (el detalle del error queda en [state] como [TransportError]).
  Future<TrackingResult?> solicitarTracking({
    required String destino,
    required double pesoKg,
    Courier courier = Courier.starken,
  }) async {
    final key = _cacheKey(destino, pesoKg, courier);

    final cached = _cache[key];
    if (cached != null) {
      state = TransportSuccess(cached);
      return cached;
    }

    state = TransportLoading(courier);
    try {
      final result = await ref.read(transportApiServiceProvider).obtenerTracking(
            destino: destino,
            pesoKg: pesoKg,
            courier: courier,
          );
      _cache[key] = result;
      state = TransportSuccess(result);
      return result;
    } on TransportApiException catch (e) {
      state = TransportError(e.message);

      // HU17: registramos el fallo de la API para revisión técnica posterior.
      ErrorLogService().registrarError(
        modulo: 'API Transporte',
        descripcion: 'Error obteniendo tracking (${courier.name}): ${e.message}',
      );

      return null;
    }
  }

  /// Vuelve al estado inicial (p. ej. tras registrar el pedido).
  void reset() => state = const TransportInitial();
}
