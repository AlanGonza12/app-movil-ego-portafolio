import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:practica/features/orders/data/transport_api_service.dart';

void main() {
  group('HU10 - Integración API de transporte (Starken/Chilexpress)', () {
    test('Retorna un tracking_id válido basado en destino y peso', () async {
      final api = TransportApiService(
        latencia: Duration.zero,
        rng: Random(42),
      );

      final result = await api.obtenerTracking(
        destino: 'Santiago, CP 7750000',
        pesoKg: 2.5,
        courier: Courier.starken,
      );

      expect(result.trackingId, startsWith('STK-'));
      expect(result.trackingId, matches(r'^STK-\d{8}-\d{4}$'));
      expect(result.costoEnvio, greaterThan(0));
    });

    test('El tracking refleja el courier seleccionado (Chilexpress)', () async {
      final api = TransportApiService(latencia: Duration.zero);

      final result = await api.obtenerTracking(
        destino: 'Valparaíso',
        pesoKg: 1.0,
        courier: Courier.chilexpress,
      );

      expect(result.trackingId, startsWith('CHX-'));
      expect(result.courier, Courier.chilexpress);
    });

    test('El mismo destino y peso producen el mismo segmento base', () async {
      final api = TransportApiService(latencia: Duration.zero);

      final a = await api.obtenerTracking(destino: 'Temuco', pesoKg: 3.0);
      final b = await api.obtenerTracking(destino: 'Temuco', pesoKg: 3.0);

      // El segmento determinístico (basado en destino+peso) coincide.
      expect(a.trackingId.split('-')[1], b.trackingId.split('-')[1]);
    });

    test('Maneja timeouts de conexión', () async {
      // Latencia mayor que el timeout fuerza un TransportTimeoutException.
      final api = TransportApiService(
        timeout: const Duration(milliseconds: 50),
        latencia: const Duration(seconds: 2),
      );

      expect(
        () => api.obtenerTracking(destino: 'Santiago', pesoKg: 1.0),
        throwsA(isA<TransportTimeoutException>()),
      );
    });

    test('Maneja errores de red', () async {
      // failureRate = 1.0 garantiza la simulación de caída de red.
      final api = TransportApiService(
        latencia: Duration.zero,
        failureRate: 1.0,
      );

      expect(
        () => api.obtenerTracking(destino: 'Santiago', pesoKg: 1.0),
        throwsA(isA<TransportNetworkException>()),
      );
    });

    test('Rechaza datos inválidos (destino vacío y peso fuera de rango)',
        () async {
      final api = TransportApiService(latencia: Duration.zero);

      expect(
        () => api.obtenerTracking(destino: '', pesoKg: 1.0),
        throwsA(isA<TransportApiException>()),
      );
      expect(
        () => api.obtenerTracking(destino: 'Santiago', pesoKg: 0),
        throwsA(isA<TransportApiException>()),
      );
      expect(
        () => api.obtenerTracking(destino: 'Santiago', pesoKg: 999),
        throwsA(isA<TransportApiException>()),
      );
    });
  });
}
