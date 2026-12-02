import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../dashboard/presentation/pages/main_shell.dart';
import '../../../users/data/user_preferences.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim().toLowerCase();

    try {
      // 1. Validar que el correo esté pre-autorizado por el Administrador
      final doc = await FirebaseFirestore.instance.collection('usuarios').doc(email).get();
      
      if (!doc.exists) {
        throw Exception('Tu correo no ha sido autorizado por el Administrador. Contacta a soporte.');
      }
      
      final data = doc.data()!;
      if (data['activo'] == false) {
        throw Exception('Esta cuenta se encuentra desactivada.');
      }

      // 2. Crear cuenta en Firebase Auth
      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );

      final user = userCredential.user;
      if (user != null) {
        // 3. Actualizar el UID en la base de datos (por si se necesita referenciar después)
        await FirebaseFirestore.instance.collection('usuarios').doc(email).update({
          'uid': user.uid,
          'fecha_registro_auth': FieldValue.serverTimestamp(),
        });

        // 4. Iniciar sesión automáticamente
        final prefs = UserPreferences();
        prefs.email = email;
        prefs.role = data['rol'] ?? 'Trabajador';

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => MainShell(preferences: prefs)),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = 'Error al crear la cuenta.';
      if (e.code == 'email-already-in-use') {
        message = 'Esta cuenta ya tiene una contraseña registrada. Por favor inicia sesión.';
      } else if (e.code == 'weak-password') {
        message = 'La contraseña es muy débil.';
      } else if (e.code == 'invalid-email') {
        message = 'El formato del correo es inválido.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Contraseña'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFFA35A33),
      ),
      backgroundColor: const Color(0xFFF7E8E2),
      body: SafeArea(
        child: Center(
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
                    const Icon(Icons.security, size: 64, color: Color(0xFFA35A33)),
                    const SizedBox(height: 16),
                    const Text(
                      'Registro de Trabajadores',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFA35A33),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ingresa el correo que el administrador te asignó y crea tu contraseña segura.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Correo Electrónico Autorizado',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Ingresa tu correo';
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                          return 'Formato de correo inválido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        hintText: 'Contraseña Nueva',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Ingresa una contraseña';
                        
                        // Reglas de contraseña (HU6)
                        if (value.length < 8) return 'Mínimo 8 caracteres';
                        if (!value.contains(RegExp(r'[A-Z]'))) return 'Debe contener una mayúscula';
                        if (!value.contains(RegExp(r'[0-9]'))) return 'Debe contener un número';
                        if (!value.contains(RegExp(r'[!@#\$&*~]'))) return 'Debe contener un símbolo (!@#\$&*~)';
                        
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'La contraseña debe tener mínimo 8 caracteres, 1 mayúscula, 1 número y 1 símbolo especial (!@#\$&*~).',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 32),
                    _isLoading
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                            onPressed: _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFA35A33),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Registrarme e Iniciar Sesión'),
                          ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
