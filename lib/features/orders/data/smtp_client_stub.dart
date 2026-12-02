import 'smtp_config.dart';

Future<void> sendSmtpEmail({
  required SmtpConfig config,
  required String to,
  required String subject,
  required String htmlBody,
  String? textBody,
}) {
  throw SmtpException(
    'SMTP directo no esta disponible en Web. Usa Android, iOS, Desktop o un backend de correo.',
  );
}
