import '../domain/models/order_model.dart';
import 'email_template_service.dart';
import 'smtp_client.dart';
import 'smtp_config.dart';

export 'smtp_config.dart';

class EmailSendResult {
  final bool sent;
  final String message;

  const EmailSendResult._(this.sent, this.message);

  factory EmailSendResult.sent() {
    return const EmailSendResult._(true, 'Correo enviado correctamente.');
  }

  factory EmailSendResult.skipped(String reason) {
    return EmailSendResult._(false, reason);
  }
}

class EmailService {
  final SmtpConfig config;
  final EmailTemplateService templates;

  EmailService({
    SmtpConfig? config,
    EmailTemplateService? templates,
  })  : config = config ?? SmtpConfig.fromEnvironment(),
        templates = templates ?? EmailTemplateService();

  Future<EmailSendResult> sendTrackingNotification({
    required OrderModel order,
    required String trackingId,
  }) async {
    if (order.correo.trim().isEmpty) {
      return EmailSendResult.skipped('El pedido no tiene correo de cliente.');
    }
    if (!config.isConfigured) {
      return EmailSendResult.skipped(
        'SMTP no configurado. Define SMTP_HOST, SMTP_USERNAME, SMTP_PASSWORD y SMTP_FROM_EMAIL.',
      );
    }

    final html = templates.buildTrackingNotificationHtml(
      order: order,
      trackingId: trackingId,
    );
    final text = templates.buildTrackingNotificationText(
      order: order,
      trackingId: trackingId,
    );

    await sendHtmlEmail(
      to: order.correo,
      subject: 'Seguimiento de tu pedido ${order.id == null ? '' : '#${order.id}'}',
      htmlBody: html,
      textBody: text,
    );
    return EmailSendResult.sent();
  }

  Future<void> sendHtmlEmail({
    required String to,
    required String subject,
    required String htmlBody,
    String? textBody,
  }) async {
    if (!config.isConfigured) {
      throw SmtpException(
        'SMTP no configurado. Define SMTP_HOST, SMTP_USERNAME, SMTP_PASSWORD y SMTP_FROM_EMAIL.',
      );
    }

    await sendSmtpEmail(
      config: config,
      to: to,
      subject: subject,
      htmlBody: htmlBody,
      textBody: textBody,
    );
  }
}
