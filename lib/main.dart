import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/login_screen.dart';
import 'core/error/error_log_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'features/users/data/user_preferences.dart';
import 'core/network/backup_service.dart';
import 'features/dashboard/presentation/pages/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await UserPreferences().init();
  BackupService().ejecutarRespaldoAutomatico();

  // HU17: Captura global de errores no controlados de Flutter. Así cualquier
  // excepción de la interfaz queda registrada en el panel técnico de errores,
  // sin necesidad de herramientas de desarrollo externas.
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(
      details,
    ); // Mantiene el registro normal en consola.
    ErrorLogService().registrarError(
      modulo: 'Interfaz (Flutter)',
      descripcion: details.exceptionAsString(),
    );
  };

  // Limpieza automática tras 24 horas (Sprint 1 - HU12)
  // Limpieza automática desactivada. Se gestiona desde el panel de control. (Correción Sprint 4)
  //await DatabaseHelper().autoCleanup();

  // ProviderScope: raíz del estado global de la app (HU10 - Riverpod)
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final prefs = UserPreferences();

    return MaterialApp(
      title: 'EGO - Gestión de Pedidos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: (currentUser != null && prefs.sessionId.isNotEmpty)
          ? const MainShell()
          : const LoginScreen(),
    );
  }
}
