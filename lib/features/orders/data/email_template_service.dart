import 'dart:convert';

import '../domain/models/order_model.dart';

class EmailTemplateService {
  static const String trackingIdPlaceholder = '{{tracking_id}}';

  static const String trackingNotificationTemplate = '''
<!doctype html>
<html lang="es">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
      @media only screen and (max-width: 600px) {
        .container { width: 100% !important; padding: 16px !important; }
        .tracking { font-size: 22px !important; letter-spacing: 1px !important; }
        .content { padding: 20px !important; }
      }
    </style>
  </head>
  <body style="margin:0;padding:0;background:#f4f7fb;font-family:Arial,Helvetica,sans-serif;color:#172033;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background:#f4f7fb;margin:0;padding:24px 0;">
      <tr>
        <td align="center">
          <table role="presentation" class="container" width="600" cellspacing="0" cellpadding="0" style="width:600px;max-width:600px;background:#ffffff;border-radius:8px;overflow:hidden;">
            <tr>
              <td style="background:#0f766e;padding:24px;text-align:center;color:#ffffff;">
                <h1 style="margin:0;font-size:24px;line-height:32px;">Tu pedido fue despachado</h1>
              </td>
            </tr>
            <tr>
              <td class="content" style="padding:28px;">
                <p style="margin:0 0 14px;font-size:16px;line-height:24px;">Hola {{customer_name}},</p>
                <p style="margin:0 0 20px;font-size:16px;line-height:24px;">
                  Tu pedido {{order_id}} ya fue enviado. Puedes usar el siguiente codigo para hacer seguimiento del despacho:
                </p>
                <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin:20px 0;">
                  <tr>
                    <td align="center" style="background:#ecfeff;border:1px solid #99f6e4;border-radius:8px;padding:18px;">
                      <div style="margin:0 0 6px;font-size:13px;color:#0f766e;text-transform:uppercase;font-weight:bold;">Tracking ID</div>
                      <div class="tracking" style="font-size:28px;line-height:36px;font-weight:bold;letter-spacing:2px;color:#134e4a;">{{tracking_id}}</div>
                    </td>
                  </tr>
                </table>
                <p style="margin:0 0 8px;font-size:15px;line-height:22px;color:#475569;">Direccion de entrega:</p>
                <p style="margin:0 0 20px;font-size:15px;line-height:22px;color:#172033;">{{delivery_address}}</p>
                <p style="margin:0;font-size:14px;line-height:22px;color:#64748b;">
                  Si tienes dudas sobre tu despacho, responde este correo indicando tu numero de pedido.
                </p>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>
  </body>
</html>
''';

  String buildTrackingNotificationHtml({
    required OrderModel order,
    required String trackingId,
  }) {
    final replacements = <String, String>{
      trackingIdPlaceholder: _escape(trackingId),
      '{{customer_name}}': _escape(order.nombreCliente),
      '{{order_id}}': order.id == null ? '#--' : '#${order.id}',
      '{{delivery_address}}': _escape(order.direccion),
    };

    return replacements.entries.fold(
      trackingNotificationTemplate,
      (template, entry) => template.replaceAll(entry.key, entry.value),
    );
  }

  String buildTrackingNotificationText({
    required OrderModel order,
    required String trackingId,
  }) {
    final orderId = order.id == null ? '#--' : '#${order.id}';
    return '''
Hola ${order.nombreCliente},

Tu pedido $orderId ya fue enviado.
Tracking ID: $trackingId
Direccion de entrega: ${order.direccion}

Si tienes dudas sobre tu despacho, responde este correo indicando tu numero de pedido.
''';
  }

  String _escape(String value) => const HtmlEscape().convert(value);
}
