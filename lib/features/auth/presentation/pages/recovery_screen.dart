import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose(); // Liberamos la memoria del controlador
    super.dispose();
  }

  void _sendRecoveryEmail() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, ingresa un correo válido'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);
      
      // Enviar correo real de recuperación mediante Firebase Auth
      // (Esto gestiona los tokens y expiración automáticamente en el backend)
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Se ha enviado un enlace de recuperación a $email'),
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.pop(context); // Volvemos al Login y aquí se ejecuta el dispose() automáticamente
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      
      String message = 'Ocurrió un error al enviar el enlace.';
      if (e.code == 'user-not-found') {
        message = 'No existe ningún usuario registrado con este correo.';
      } else if (e.code == 'invalid-email') {
        message = 'El formato del correo es inválido.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar Contraseña')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_reset, size: 80, color: Color(0xFFA35A33)),
            const SizedBox(height: 24),
            const Text(
              'Ingresa tu correo electrónico para recibir un enlace de recuperación.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Correo Electrónico',
                hintText: 'ejemplo@correo.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 32),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _sendRecoveryEmail,
                    child: const Text('Enviar Enlace'),
                  ),
          ],
        ),
      ),
    );
  }
}