import 'package:flutter_test/flutter_test.dart';
import 'package:practica/features/orders/data/email_service.dart';
import 'package:practica/features/orders/data/email_template_service.dart';
import 'package:practica/features/orders/domain/models/order_model.dart';

OrderModel _order({
  String nombreCliente = 'Cliente Demo',
  String direccion = 'Av. Siempre Viva 742',
}) {
  return OrderModel(
    id: 15,
    rutCliente: '12.345.678-5',
    nombreCliente: nombreCliente,
    correo: 'cliente@correo.com',
    telefono: '+56912345678',
    direccion: direccion,
    fechaHora: DateTime(2026, 6, 3),
    metodoEntrega: 'Despacho a domicilio',
    estado: 'Enviado',
    montoTotal: 25000,
    costoEnvio: 3990,
    notasInternas: '',
    pesoKg: 2.0,
    trackingId: 'STK-12345678-9999',
    nombreProducto: 'Producto Demo',
    cantidad: 1,
    precioUnitario: 25000,
    subtotal: 25000,
  );
}

void main() {
  group('HU11 - Plantillas de correo', () {
    test('La plantilla fuente incluye el placeholder tracking_id', () {
      expect(
        EmailTemplateService.trackingNotificationTemplate,
        contains(EmailTemplateService.trackingIdPlaceholder),
      );
    });

    test('Renderiza HTML responsivo con tracking_id dinámico', () {
      final html = EmailTemplateService().buildTrackingNotificationHtml(
        order: _order(),
        trackingId: 'CHX-87654321-1234',
      );

      expect(html, contains('<meta name="viewport"'));
      expect(html, contains('@media only screen'));
      expect(html, contains('CHX-87654321-1234'));
      expect(html, isNot(contains(EmailTemplateService.trackingIdPlaceholder)));
    });

    test('Escapa datos dinámicos antes de insertarlos en HTML', () {
      final html = EmailTemplateService().buildTrackingNotificationHtml(
        order: _order(
          nombreCliente: '<script>alert(1)</script>',
          direccion: 'Calle <b>Falsa</b>',
        ),
        trackingId: 'STK-<123>',
      );

      expect(html, contains('&lt;script&gt;alert(1)'));
      expect(html, contains('STK-&lt;123&gt;'));
      expect(html, isNot(contains('<script>alert(1)</script>')));
      expect(html, isNot(contains('Calle <b>Falsa</b>')));
    });
  });

  group('HU11 - Configuracion SMTP', () {
    test('Detecta configuracion completa', () {
      const config = SmtpConfig(
        host: 'smtp.example.com',
        port: 587,
        username: 'user',
        password: 'secret',
        fromEmail: 'postventa@example.com',
      );

      expect(config.isConfigured, isTrue);
    });

    test('Detecta configuracion incompleta', () {
      const config = SmtpConfig(
        host: '',
        port: 587,
        username: 'user',
        password: 'secret',
        fromEmail: 'postventa@example.com',
      );

      expect(config.isConfigured, isFalse);
    });
  });
}
