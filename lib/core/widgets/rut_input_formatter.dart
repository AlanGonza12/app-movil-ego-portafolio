import 'package:flutter/services.dart';

class RutInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Limpieza básica: dejamos solo números y la letra K/k y la pasamos a mayúscula
    String text = newValue.text
        .replaceAll(RegExp(r'[^0-9kK]'), '')
        .toUpperCase();

    if (text.isEmpty) return const TextEditingValue(text: '');
    if (text.length > 9) return oldValue;

    // 2. Formateo limpio con puntos y guion
    String formatted = '';
    if (text.length > 1) {
      String body = text.substring(0, text.length - 1);
      String dv = text.substring(text.length - 1);

      String bodyWithDots = '';
      int count = 0;
      for (int i = body.length - 1; i >= 0; i--) {
        bodyWithDots = body[i] + bodyWithDots;
        count++;
        if (count == 3 && i != 0) {
          bodyWithDots = '.$bodyWithDots';
          count = 0;
        }
      }
      formatted = '$bodyWithDots-$dv';
    } else {
      formatted = text;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static bool validateRut(String rut) {
    if (rut.isEmpty) return false;

    // Limpiamos y aseguramos mayúscula para la validación
    String cleanRut = rut.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();
    if (cleanRut.length < 2) return false;

    String body = cleanRut.substring(0, cleanRut.length - 1);
    String dv = cleanRut.substring(cleanRut.length - 1);

    // Si el cuerpo tiene una 'K' metida por error entre los números, es inválido
    if (!RegExp(r'^[0-9]+$').hasMatch(body)) return false;

    int sum = 0;
    int multiplier = 2;

    for (int i = body.length - 1; i >= 0; i--) {
      sum += int.parse(body[i]) * multiplier;
      multiplier = multiplier == 7 ? 2 : multiplier + 1;
    }

    int expectedDvInt = 11 - (sum % 11);
    String expectedDv = '';
    if (expectedDvInt == 11) {
      expectedDv = '0';
    } else if (expectedDvInt == 10) {
      expectedDv = 'K';
    } else {
      expectedDv = expectedDvInt.toString();
    }

    return dv == expectedDv;
  }
}
