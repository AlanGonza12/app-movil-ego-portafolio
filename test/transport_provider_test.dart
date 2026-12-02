import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:practica/features/orders/data/transport_api_service.dart';
import 'package:practica/features/orders/presentation/providers/transport_provider.dart';

ProviderContainer _containerConServicio(TransportApiService api) {
  final container = ProviderContainer(
    overrides: [transportApiServiceProvider.overrideWithValue(api)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('HU10 - Estado global del transporte (Riverpod)', () {
    test('Estado inicial es TransportInitial', () {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero),
      );
      expect(container.read(transportProvider), isA<TransportInitial>());
    });

    test('Caso de éxito publica TransportSuccess con el resultado', () async {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero),
      );

      final result = await container
          .read(transportProvider.notifier)
          .solicitarTracking(destino: 'Santiago', pesoKg: 2.0);

      expect(result, isNotNull);
      final state = container.read(transportProvider);
      expect(state, isA<TransportSuccess>());
      expect((state as TransportSuccess).result.trackingId, result!.trackingId);
    });

    test('Error de red publica TransportError', () async {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero, failureRate: 1.0),
      );

      final result = await container
          .read(transportProvider.notifier)
          .solicitarTracking(destino: 'Santiago', pesoKg: 2.0);

      expect(result, isNull);
      expect(container.read(transportProvider), isA<TransportError>());
    });

    test('Datos inválidos publican TransportError', () async {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero),
      );

      final result = await container
          .read(transportProvider.notifier)
          .solicitarTracking(destino: '', pesoKg: 2.0);

      expect(result, isNull);
      expect(container.read(transportProvider), isA<TransportError>());
    });

    test('La caché reutiliza el resultado y evita una nueva llamada', () async {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero),
      );
      final notifier = container.read(transportProvider.notifier);

      final primero = await notifier.solicitarTracking(
        destino: 'Concepción',
        pesoKg: 3.0,
        courier: Courier.chilexpress,
      );
      final segundo = await notifier.solicitarTracking(
        destino: 'Concepción',
        pesoKg: 3.0,
        courier: Courier.chilexpress,
      );

      // Mismo trackingId (incluido el sufijo aleatorio) prueba que no se
      // realizó una segunda llamada a la API.
      expect(segundo!.trackingId, primero!.trackingId);
    });

    test('reset() vuelve al estado inicial', () async {
      final container = _containerConServicio(
        TransportApiService(latencia: Duration.zero),
      );
      final notifier = container.read(transportProvider.notifier);

      await notifier.solicitarTracking(destino: 'Iquique', pesoKg: 1.0);
      expect(container.read(transportProvider), isA<TransportSuccess>());

      notifier.reset();
      expect(container.read(transportProvider), isA<TransportInitial>());
    });
  });
}
