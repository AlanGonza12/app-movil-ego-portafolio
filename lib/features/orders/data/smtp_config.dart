class SmtpConfig {
  static const bool _defaultUseSsl = bool.fromEnvironment('SMTP_USE_SSL');

  final String host;
  final int port;
  final String username;
  final String password;
  final String fromEmail;
  final String fromName;
  final bool useSsl;
  final bool useStartTls;
  final Duration timeout;

  const SmtpConfig({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    required this.fromEmail,
    this.fromName = 'EGO Postventa',
    this.useSsl = false,
    this.useStartTls = true,
    this.timeout = const Duration(seconds: 12),
  });

  factory SmtpConfig.fromEnvironment() {
    return SmtpConfig(
      host: const String.fromEnvironment('SMTP_HOST'),
      port: const int.fromEnvironment(
        'SMTP_PORT',
        defaultValue: _defaultUseSsl ? 465 : 587,
      ),
      username: const String.fromEnvironment('SMTP_USERNAME'),
      password: const String.fromEnvironment('SMTP_PASSWORD'),
      fromEmail: const String.fromEnvironment('SMTP_FROM_EMAIL'),
      fromName: const String.fromEnvironment(
        'SMTP_FROM_NAME',
        defaultValue: 'EGO Postventa',
      ),
      useSsl: _defaultUseSsl,
      useStartTls: const bool.fromEnvironment(
        'SMTP_USE_STARTTLS',
        defaultValue: true,
      ),
    );
  }

  bool get isConfigured {
    return host.trim().isNotEmpty &&
        fromEmail.trim().isNotEmpty &&
        username.trim().isNotEmpty &&
        password.isNotEmpty;
  }
}

class SmtpException implements Exception {
  final String message;

  SmtpException(this.message);

  @override
  String toString() => message;
}
