import 'dart:async';
import 'dart:math';

/// Couriers soportados por la integración logística (HU10).
enum Courier { starken, chilexpress }

extension CourierInfo on Courier {
  String get nombre => this == Courier.starken ? 'Starken' : 'Chilexpress';
  String get prefijo => this == Courier.starken ? 'STK' : 'CHX';
}

/// Respuesta de la API de transporte al solicitar un número de seguimiento.
class TrackingResult {
  final String trackingId;
  final Courier courier;
  final int costoEnvio;
  final DateTime fechaEstimada;

  TrackingResult({
    required this.trackingId,
    required this.courier,
    required this.costoEnvio,
    required this.fechaEstimada,
  });
}

/// Excepción base de la integración con el courier.
class TransportApiException implements Exception {
  final String message;
  TransportApiException(this.message);
  @override
  String toString() => message;
}

/// Se agotó el tiempo de espera al contactar al courier.
class TransportTimeoutException extends TransportApiException {
  TransportTimeoutException([
    String message =
        'Tiempo de espera agotado al contactar al servicio de transporte.',
  ]) : super(message);
}

/// Fallo de red al intentar conectar con el courier.
class TransportNetworkException extends TransportApiException {
  TransportNetworkException([
    String message =
        'Error de red: no se pudo conectar con el servicio de transporte.',
  ]) : super(message);
}

/// Cliente de la API de transporte (Starken / Chilexpress).
///
/// HU10: obtiene un `tracking_id` válido a partir del destino y el peso del
/// pedido. Como Starken y Chilexpress no exponen una API pública, esta clase
/// simula el consumo del endpoint (latencia, timeouts y caídas de red). El
/// límite del método público [obtenerTracking] está diseñado para que más
/// adelante pueda reemplazarse por una llamada HTTP real sin tocar a quienes
/// la consumen.
class TransportApiService {
  /// Peso máximo aceptado por el courier (kg).
  static const double maxPesoKg = 30.0;

  final Duration timeout;
  final Duration _latencia;

  /// Probabilidad [0.0 - 1.0] de simular una caída de red. Por defecto 0
  /// (desactivado) para no interrumpir el flujo normal; se eleva en pruebas.
  final double _failureRate;
  final Random _rng;

  TransportApiService({
    this.timeout = const Duration(seconds: 8),
    Duration latencia = const Duration(milliseconds: 900),
    double failureRate = 0.0,
    Random? rng,
  })  : _latencia = latencia,
        _failureRate = failureRate,
        _rng = rng ?? Random();

  /// Solicita un número de seguimiento al courier.
  ///
  /// Lanza [TransportApiException] ante datos inválidos,
  /// [TransportTimeoutException] si se agota el tiempo de espera y
  /// [TransportNetworkException] ante un fallo de conexión.
  Future<TrackingResult> obtenerTracking({
    required String destino,
    required double pesoKg,
    Courier courier = Courier.starken,
  }) async {
    if (destino.trim().isEmpty) {
      throw TransportApiException('El destino del envío no puede estar vacío.');
    }
    if (pesoKg <= 0) {
      throw TransportApiException('El peso debe ser mayor a 0 kg.');
    }
    if (pesoKg > maxPesoKg) {
      throw TransportApiException(
        'El courier no acepta envíos sobre ${maxPesoKg.toStringAsFixed(0)} kg.',
      );
    }

    try {
      return await _simularLlamada(destino, pesoKg, courier).timeout(timeout);
    } on TimeoutException {
      throw TransportTimeoutException();
    }
  }

  Future<TrackingResult> _simularLlamada(
    String destino,
    double pesoKg,
    Courier courier,
  ) async {
    await Future.delayed(_latencia);

    if (_failureRate > 0 && _rng.nextDouble() < _failureRate) {
      throw TransportNetworkException();
    }

    return TrackingResult(
      trackingId: _generarTrackingId(courier, destino, pesoKg),
      courier: courier,
      costoEnvio: _calcularCosto(pesoKg),
      fechaEstimada: DateTime.now().add(
        Duration(days: courier == Courier.starken ? 3 : 2),
      ),
    );
  }

  /// Genera un ID determinístico a partir del destino y el peso, más un sufijo
  /// aleatorio que garantiza unicidad entre envíos equivalentes.
  String _generarTrackingId(Courier courier, String destino, double pesoKg) {
    final clave = '${destino.trim().toUpperCase()}|${pesoKg.toStringAsFixed(2)}';
    final base = (clave.hashCode & 0x7fffffff)
        .toString()
        .padLeft(8, '0')
        .substring(0, 8);
    final sufijo = (_rng.nextInt(9000) + 1000).toString();
    return '${courier.prefijo}-$base-$sufijo';
  }

  int _calcularCosto(double pesoKg) {
    const tarifaBase = 2990;
    const tarifaPorKg = 850;
    return tarifaBase + (pesoKg.ceil() * tarifaPorKg);
  }
}
