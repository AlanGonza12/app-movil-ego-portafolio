import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../../../users/data/user_preferences.dart';
import '../../../orders/presentation/pages/order_list_screen.dart';
import '../../../orders/presentation/pages/new_order_screen.dart';
import 'admin_dashboard_screen.dart';
import 'worker_dashboard_screen.dart';
import '../../../users/presentation/pages/user_management_screen.dart';
import '../../../logistics/presentation/pages/logistics_screen.dart';
import '../../../auth/presentation/pages/login_screen.dart';
import '../../../orders/data/order_repository.dart';

class MainShell extends StatefulWidget {
  final UserPreferences? preferences;
  const MainShell({super.key, this.preferences});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  StreamSubscription<DocumentSnapshot>? _sessionSubscription;

  @override
  void initState() {
    super.initState();
    _startSessionListener();
    _sincronizarDatos();
  }

  Future<void> _sincronizarDatos() async {
    // Retrasamos un poco el inicio visual para que el build se complete
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20, 
                height: 20, 
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
              ),
              SizedBox(width: 12),
              Text('Sincronizando con la nube...'),
            ],
          ),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    try {
      await OrderRepository().syncOrdersFromFirebase();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sincronización completada'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al sincronizar: $e'),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _startSessionListener() {
    final prefs = widget.preferences ?? UserPreferences();
    if (prefs.email.isNotEmpty) {
      _sessionSubscription = FirebaseFirestore.instance
          .collection('usuarios')
          .doc(prefs.email)
          .snapshots()
          .listen((snapshot) async {
        if (snapshot.exists) {
          final data = snapshot.data() as Map<String, dynamic>;
          final remoteSessionId = data['current_session_id'];
          final localSessionId = prefs.sessionId;

          if (remoteSessionId != null && remoteSessionId != localSessionId) {
            // Se inició sesión en otro dispositivo
            await _sessionSubscription?.cancel();
            await prefs.clearSession();
            await FirebaseAuth.instance.signOut();

            if (mounted) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  title: const Text('Sesión Finalizada'),
                  content: const Text(
                      'Tu cuenta ha iniciado sesión en otro dispositivo. '
                      'Por razones de seguridad, esta sesión ha sido cerrada.'),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      child: const Text('Aceptar'),
                    ),
                  ],
                ),
              );
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _sessionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = widget.preferences ?? UserPreferences();
    final isAdmin = prefs.isAdmin;

    // Pantallas dinámicas dependiendo del rol
    final List<Widget> screens = isAdmin
        ? [
            const AdminDashboardScreen(),
            const OrderListScreen(),
            NewOrderScreen(
              onOrderCreated: () {
                setState(() {
                  _currentIndex = 1; // Cambiar a pestaña Pedidos
                });
              },
            ),
            const UserManagementScreen(),
          ]
        : [
            const WorkerDashboardScreen(),
            const OrderListScreen(),
            NewOrderScreen(
              onOrderCreated: () {
                setState(() {
                  _currentIndex = 1; // Cambiar a pestaña Pedidos
                });
              },
            ),
            const LogisticsScreen(),
          ];

    final List<NavigationDestination> destinations = isAdmin
        ? const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Panel',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'Pedidos',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline),
              selectedIcon: Icon(Icons.add_circle),
              label: 'Nuevo Pedido',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Usuarios',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.view_list_outlined),
              selectedIcon: Icon(Icons.view_list),
              label: 'Activos',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'Pedidos',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline),
              selectedIcon: Icon(Icons.add_circle),
              label: 'Nuevo Pedido',
            ),
            NavigationDestination(
              icon: Icon(Icons.local_shipping_outlined),
              selectedIcon: Icon(Icons.local_shipping),
              label: 'Logística',
            ),
          ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: destinations,
      ),
    );
  }
}
