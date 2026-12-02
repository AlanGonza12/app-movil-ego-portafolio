import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    // Solo números (RNF15)
    String cleanText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanText.isEmpty) return const TextEditingValue(text: '');

    // Formateamos solo con los puntos separadores de miles
    final formatter = NumberFormat('#,##0', 'es_CL');
    String newText = formatter.format(int.parse(cleanText));

    // Magia para que el cursor no salte de forma molesta al borrar en el medio
    int selectionIndexFromRight = newValue.text.length - newValue.selection.end;
    int newSelectionOffset = newText.length - selectionIndexFromRight;

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: newSelectionOffset.clamp(0, newText.length),
      ),
    );
  }
}
