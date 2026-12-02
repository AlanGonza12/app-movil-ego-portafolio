import 'package:flutter/material.dart';
import '../../../orders/data/order_repository.dart';
import '../../../orders/domain/models/order_model.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  final OrderRepository _repo = OrderRepository();
  late Future<List<OrderModel>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _repo.getAllOrders();
  }

  void _refreshDashboard() {
    setState(() {
      _ordersFuture = _repo.getAllOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de seguimiento'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshDashboard,
          ),
        ],
      ),
      body: FutureBuilder<List<OrderModel>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error al cargar dashboard: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final orders = snapshot.data ?? [];

          // Inicializamos los contadores con los estados requeridos
          final Map<String, int> statusCounts = {
            'Pendiente': 0,
            'En preparación': 0,
            'Listo para entrega': 0,
            'Enviado': 0,
            'Entregado': 0,
            'Cancelado': 0,
          };

          for (var order in orders) {
            if (statusCounts.containsKey(order.estado)) {
              statusCounts[order.estado] = statusCounts[order.estado]! + 1;
            }
          }

          return RefreshIndicator(
            onRefresh: () async {
              _refreshDashboard();
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resumen General de Pedidos',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1.1,
                          ),
                      itemCount: statusCounts.keys.length,
                      itemBuilder: (context, index) {
                        final status = statusCounts.keys.elementAt(index);
                        final count = statusCounts[status]!;
                        return _buildStatusCard(context, status, count);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, String status, int count) {
    Color getStatusColor(String status) {
      return Theme.of(context).primaryColor;
    }

    IconData getStatusIcon(String status) {
      switch (status) {
        case 'Pendiente':
          return Icons.pending_actions;
        case 'En preparación':
          return Icons.inventory_2_outlined;
        case 'Listo para entrega':
          return Icons.check_box_outlined;
        case 'Enviado':
          return Icons.local_shipping_outlined;
        case 'Entregado':
          return Icons.done_all;
        case 'Cancelado':
          return Icons.cancel_outlined;
        default:
          return Icons.info_outline;
      }
    }

    final color = getStatusColor(status);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.05), color.withOpacity(0.2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(getStatusIcon(status), size: 36, color: color),
            const SizedBox(height: 12),
            Text(
              status,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
