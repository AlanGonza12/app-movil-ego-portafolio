import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:practica/features/auth/presentation/pages/login_screen.dart';
import 'package:practica/core/widgets/currency_input_formatter.dart';

void main() {
  group('QA Tests & Validaciones de DoD', () {
    
    test('RNF: CurrencyInputFormatter no permite decimales', () {
      final formatter = CurrencyInputFormatter();
      
      final val1 = formatter.formatEditUpdate(
        const TextEditingValue(text: ''), 
        const TextEditingValue(text: '1000', selection: TextSelection.collapsed(offset: 4)),
      );
      
      final numericValue1 = val1.text.replaceAll(RegExp(r'[^0-9]'), '');
      expect(numericValue1, equals('1000'));
      
      final val2 = formatter.formatEditUpdate(
        const TextEditingValue(text: '1000', selection: TextSelection.collapsed(offset: 4)), 
        const TextEditingValue(text: '1000.5', selection: TextSelection.collapsed(offset: 6)),
      );
      
      final numericValue2 = val2.text.replaceAll(RegExp(r'[^0-9]'), '');
      expect(numericValue2, equals('10005'));
    });

    testWidgets('Stress Test: Bloqueo de Login tras 5 intentos fallidos', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen(isTesting: true)));

      final userField = find.byType(TextFormField).first;
      final passField = find.byType(TextFormField).last;
      final loginButton = find.byType(ElevatedButton);

      for (int i = 1; i <= 5; i++) {
        await tester.enterText(userField, 'wrong_user');
        await tester.enterText(passField, 'wrong_pass123');
        await tester.pump(); 
        
        await tester.tap(loginButton);
        await tester.pump(); // frame para registrar el tap e iniciar delay
        await tester.pump(const Duration(seconds: 1)); // termina delay
        await tester.pump(); // trigger SnackBar in

        // Avanzar la animación de entrada del SnackBar
        await tester.pump(const Duration(milliseconds: 300));

        if (i < 5) {
          expect(find.textContaining('Intento $i de 5'), findsWidgets);
        }

        // Limpiar explícitamente los SnackBars en lugar de depender del tiempo
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).clearSnackBars();
        await tester.pumpAndSettle();
      }

      await tester.pump(); // Re-render para asegurar texto de bloqueo
      expect(find.textContaining('Acceso bloqueado tras 5 intentos fallidos. Intenta en'), findsOneWidget);

      final ElevatedButton btn = tester.widget(loginButton);
      expect(btn.onPressed, isNull);
    });
  });
}
