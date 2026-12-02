import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../dashboard/presentation/pages/main_shell.dart';
import '../../../dashboard/presentation/pages/admin_dashboard_screen.dart';
import '../../../users/data/user_preferences.dart';
import 'recovery_screen.dart';
import 'register_screen.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';

class LoginScreen extends StatefulWidget {
  final bool isTesting;
  const LoginScreen({super.key, this.isTesting = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  
  int _failedAttempts = 0;
  bool _isLockedOut = false;

  Timer? _lockoutTimer;
  int _remainingLockoutSeconds = 0;

  String get _formattedTime{
    int minutes = _remainingLockoutSeconds ~/ 60;
    int seconds = _remainingLockoutSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _startLockoutTimer(){
    setState(() {
      _remainingLockoutSeconds=15*60; // 15 minutos
    });

    _lockoutTimer=Timer.periodic(const Duration(seconds:1), (timer) {
      if (_remainingLockoutSeconds>0) {
        setState(() {
          _remainingLockoutSeconds--;
        });
      } else {
        setState(() {
          _isLockedOut=false;
          _failedAttempts=0; 
        });
        timer.cancel();
      }
    });
  }
  Future<void> _login() async {
    if (_isLockedOut || !_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final UserCredential userCredential;
      if (widget.isTesting) {
        throw FirebaseAuthException(
          code: 'wrong-password',
          message: 'Error al iniciar sesión. Intento fallido de prueba.',
        );
      } else {
        // Intentamos loguearnos con Firebase Auth
        userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _usernameController.text.trim(),
          password: _passwordController.text,
        );
      }
      
      final user = userCredential.user;
      String assignedRole = 'Trabajador'; // Rol por defecto
      final sessionId = const Uuid().v4();

      if (user != null && user.email != null) {
        try {
          // Buscamos al usuario en la colección "usuarios" de Firestore
          final doc = await FirebaseFirestore.instance.collection('usuarios').doc(user.email).get();
          
          if (doc.exists && doc.data() != null) {
            final data = doc.data()!;
            if (data['activo'] == false) {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Acceso denegado: Esta cuenta ha sido desactivada.'),
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
              return;
            }
            assignedRole = data['rol'] ?? 'Trabajador';

            await FirebaseFirestore.instance.collection('usuarios').doc(user.email).update({
              'current_session_id': sessionId,
              'ultimo_acceso': FieldValue.serverTimestamp(),
            });
          } else {
            // Si es la primera vez que entra y no tiene documento en la base de datos, se lo creamos
            await FirebaseFirestore.instance.collection('usuarios').doc(user.email).set({
              'email': user.email,
              'rol': assignedRole, // Se crea como Trabajador por seguridad
              'uid': user.uid,
              'activo': true,
              'fecha_creacion': FieldValue.serverTimestamp(),
              'current_session_id': sessionId,
              'ultimo_acceso': FieldValue.serverTimestamp(),
            });
          }
        } catch (e) {
          debugPrint('Error obteniendo rol desde Firestore: $e');
        }
      }

      // Asignar rol en preferencias
      final prefs = UserPreferences();
      prefs.email = _usernameController.text.trim();
      prefs.role = assignedRole;
      prefs.sessionId = sessionId;
      
      // Reiniciar estado de la notificación de limpieza
      AdminDashboardScreen.hasPromptedOldOrders = false;
      
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _failedAttempts = 0; // Resetear intentos al tener éxito
      });
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainShell(preferences: prefs),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _failedAttempts++;
        if (_failedAttempts >= 5) {
          _isLockedOut = true;
          _startLockoutTimer();
        }
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isLockedOut 
                ? 'Cuenta bloqueada por seguridad. Espera el tiempo de bloqueo.' 
                : 'Error al iniciar sesión. Intento $_failedAttempts de 5.',
          ),
          backgroundColor: Colors.black,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _navigateToRecovery() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RecoveryScreen()),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _lockoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF7E8E2),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'EGO',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFA35A33),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sistema de Gestión de Pedidos',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                    const SizedBox(height: 40),
                    TextFormField(
                      controller: _usernameController,
                      enabled: !_isLockedOut,
                      decoration: const InputDecoration(
                        hintText: 'Nombre de Usuario',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa tu usuario';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      enabled: !_isLockedOut,
                      decoration: InputDecoration(
                        hintText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingresa tu contraseña';
                        }
                        if (value.length < 6) {
                          return 'Mínimo 6 caracteres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _navigateToRecovery,
                        child: const Text(
                          '¿Olvidaste tu contraseña?',
                          style: TextStyle(color: Color(0xFFA35A33)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const RegisterScreen()),
                          );
                        },
                        child: const Text(
                          'Crear mi contraseña (Solo personal autorizado)',
                          style: TextStyle(color: Color(0xFFA35A33), fontSize: 13, decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _isLoading
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                            onPressed: _isLockedOut ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isLockedOut ? Colors.grey : const Color(0xFFA35A33),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Iniciar Sesión'),
                          ),
                    if (_isLockedOut) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade700),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Acceso bloqueado tras 5 intentos fallidos. Intenta en $_formattedTime.',
                                style: TextStyle(color: Colors.red, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
}