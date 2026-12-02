import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'smtp_config.dart';

Future<void> sendSmtpEmail({
  required SmtpConfig config,
  required String to,
  required String subject,
  required String htmlBody,
  String? textBody,
}) {
  final connection = _SmtpConnection(config);
  return connection.send(
    to: to,
    subject: subject,
    htmlBody: htmlBody,
    textBody: textBody,
  );
}

class _SmtpConnection {
  final SmtpConfig config;
  final Queue<String> _lines = Queue<String>();
  Completer<void>? _lineAvailable;
  StreamSubscription<String>? _subscription;
  Socket? _socket;
  bool _closed = false;

  _SmtpConnection(this.config);

  Future<void> send({
    required String to,
    required String subject,
    required String htmlBody,
    String? textBody,
  }) async {
    try {
      await _connect();
      await _expectResponse([220]);
      await _greet();
      await _authenticate();
      await _sendCommand('MAIL FROM:<${_emailAddress(config.fromEmail)}>', [
        250,
      ]);
      await _sendCommand('RCPT TO:<${_emailAddress(to)}>', [250, 251]);
      await _sendCommand('DATA', [354]);
      _socket!.write(
        _buildMimeMessage(
          to: to,
          subject: subject,
          htmlBody: htmlBody,
          textBody: textBody,
        ),
      );
      await _socket!.flush();
      await _expectResponse([250]);
      await _sendCommand('QUIT', [221]);
    } finally {
      await _subscription?.cancel();
      _socket?.destroy();
    }
  }

  Future<void> _connect() async {
    final socketFuture = config.useSsl
        ? SecureSocket.connect(config.host, config.port)
        : Socket.connect(config.host, config.port);
    _socket = await socketFuture.timeout(config.timeout);
    _startReader(_socket!);
  }

  Future<void> _greet() async {
    final response = await _sendCommandRaw('EHLO ego-app.local');
    if (!_hasCode(response, [250])) {
      await _sendCommand('HELO ego-app.local', [250]);
    }

    if (!config.useSsl && config.useStartTls) {
      await _sendCommand('STARTTLS', [220]);
      await _subscription?.cancel();
      _lines.clear();
      _closed = false;
      _socket = await SecureSocket.secure(
        _socket!,
        host: config.host,
      ).timeout(config.timeout);
      _startReader(_socket!);
      await _sendCommand('EHLO ego-app.local', [250]);
    }
  }

  Future<void> _authenticate() async {
    final auth = base64Encode(
      utf8.encode('\u0000${config.username}\u0000${config.password}'),
    );
    await _sendCommand('AUTH PLAIN $auth', [235]);
  }

  Future<String> _sendCommand(String command, List<int> expectedCodes) async {
    final response = await _sendCommandRaw(command);
    if (!_hasCode(response, expectedCodes)) {
      throw SmtpException('Respuesta SMTP inesperada para "$command": $response');
    }
    return response;
  }

  Future<String> _sendCommandRaw(String command) async {
    _socket!.write('$command\r\n');
    await _socket!.flush();
    return _expectResponse([]);
  }

  Future<String> _expectResponse(List<int> expectedCodes) async {
    final responseLines = <String>[];

    while (true) {
      final line = await _nextLine().timeout(config.timeout);
      responseLines.add(line);
      if (line.length >= 4 && line[3] == ' ') break;
    }

    final response = responseLines.join('\n');
    if (expectedCodes.isNotEmpty && !_hasCode(response, expectedCodes)) {
      throw SmtpException('Respuesta SMTP inesperada: $response');
    }
    return response;
  }

  Future<String> _nextLine() async {
    while (_lines.isEmpty) {
      if (_closed) {
        throw SmtpException('La conexion SMTP se cerro antes de responder.');
      }
      _lineAvailable ??= Completer<void>();
      await _lineAvailable!.future;
    }
    return _lines.removeFirst();
  }

  void _startReader(Socket socket) {
    _subscription = socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      _lines.add(line);
      _lineAvailable?.complete();
      _lineAvailable = null;
    }, onError: (Object error) {
      debugPrint('Error leyendo SMTP: $error');
      _closed = true;
      _lineAvailable?.complete();
      _lineAvailable = null;
    }, onDone: () {
      _closed = true;
      _lineAvailable?.complete();
      _lineAvailable = null;
    });
  }

  bool _hasCode(String response, List<int> codes) {
    if (response.length < 3) return false;
    final code = int.tryParse(response.substring(0, 3));
    return code != null && codes.contains(code);
  }

  String _buildMimeMessage({
    required String to,
    required String subject,
    required String htmlBody,
    String? textBody,
  }) {
    final boundary = 'ego_${DateTime.now().microsecondsSinceEpoch}';
    final plain = textBody ?? _stripHtml(htmlBody);
    final headers = <String>[
      'From: ${_formatAddress(config.fromName, config.fromEmail)}',
      'To: ${_formatAddress('', to)}',
      'Subject: ${_encodeHeader(subject)}',
      'Date: ${HttpDate.format(DateTime.now().toUtc())}',
      'MIME-Version: 1.0',
      'Content-Type: multipart/alternative; boundary="$boundary"',
    ].join('\r\n');

    final body = '''
$headers

--$boundary
Content-Type: text/plain; charset="utf-8"
Content-Transfer-Encoding: base64

${base64Encode(utf8.encode(plain))}
--$boundary
Content-Type: text/html; charset="utf-8"
Content-Transfer-Encoding: base64

${base64Encode(utf8.encode(htmlBody))}
--$boundary--
''';

    return '${_dotStuff(body)}\r\n.\r\n';
  }

  String _formatAddress(String name, String email) {
    final cleanEmail = _emailAddress(email);
    final cleanName = _sanitizeHeader(name).trim();
    if (cleanName.isEmpty) return '<$cleanEmail>';
    return '${_encodeHeader(cleanName)} <$cleanEmail>';
  }

  String _emailAddress(String value) {
    return value.replaceAll(RegExp(r'[\r\n<>]'), '').trim();
  }

  String _encodeHeader(String value) {
    final clean = _sanitizeHeader(value);
    if (RegExp(r'^[\x20-\x7E]+$').hasMatch(clean)) return clean;
    return '=?UTF-8?B?${base64Encode(utf8.encode(clean))}?=';
  }

  String _sanitizeHeader(String value) {
    return value.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  }

  String _dotStuff(String value) {
    return value.replaceAll(RegExp(r'^\.', multiLine: true), '..');
  }

  String _stripHtml(String value) {
    return value.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
  }
}
