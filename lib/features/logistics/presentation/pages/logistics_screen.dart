import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../auth/presentation/pages/login_screen.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../orders/data/order_repository.dart';

class LogisticsScreen extends StatefulWidget {
  const LogisticsScreen({super.key});

  @override
  State<LogisticsScreen> createState() => _LogisticsScreenState();
}

class _LogisticsScreenState extends State<LogisticsScreen> {
  final OrderRepository _repo = OrderRepository();
  late Future<List<OrderModel>> _logisticsOrdersFuture;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    OrderRepository.onOrdersChanged.addListener(_onGlobalOrdersChanged);
  }

  void _onGlobalOrdersChanged() {
    if (mounted) {
      _refresh();
    }
  }

  @override
  void dispose() {
    OrderRepository.onOrdersChanged.removeListener(_onGlobalOrdersChanged);
    super.dispose();
  }

  void _loadOrders() {
    _logisticsOrdersFuture = _repo.getAllOrders().then((orders) {
      // Filtrar por estados relevantes para logística
      return orders.where((o) => o.estado == 'Listo para entrega' || o.estado == 'Enviado').toList();
    });
  }

  void _refresh() {
    setState(() {
      _loadOrders();
    });
  }

  String _assignTransport(String address) {
    final addrLower = address.toLowerCase();
    if (addrLower.contains('metropolitana') || 
        addrLower.contains('rm') || 
        addrLower.contains('santiago')) {
      return 'Starken';
    }
    return 'Chilexpress';
  }

  Future<void> _saveTrackingId(OrderModel order, String trackingId) async {
    try {
      await _repo.updateTrackingIdAndStatus(order, trackingId, 'Enviado', 'Trabajador');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tracking ID guardado y estado actualizado a Enviado')),
        );
      }
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar tracking: $e')),
        );
      }
    }
  }

  Future<void> _printLabel(OrderModel order, String transportCompany) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text('ETIQUETA DE ENVÍO', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                ),
                pw.SizedBox(height: 10),
                pw.Text('ID Pedido: #${order.id}', style: const pw.TextStyle(fontSize: 12)),
                pw.Text('Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(order.fechaHora)}', style: const pw.TextStyle(fontSize: 12)),
                pw.Divider(),
                pw.Text('Cliente: ${order.nombreCliente}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text('Teléfono: ${order.telefono}', style: const pw.TextStyle(fontSize: 12)),
                pw.Divider(),
                pw.Text('Dirección de destino:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                pw.Text(order.direccion, style: const pw.TextStyle(fontSize: 12)),
                pw.SizedBox(height: 15),
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'TRANSPORTE ASIGNADO:\n$transportCompany',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Etiqueta_Pedido_${order.id}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logística y Despachos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<List<OrderModel>>(
        future: _logisticsOrdersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'No hay pedidos listos para entrega o enviados.',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return LogisticsOrderCard(
                  order: order,
                  transportCompany: _assignTransport(order.direccion),
                  onSaveTracking: (trackingId) => _saveTrackingId(order, trackingId),
                  onPrintLabel: () => _printLabel(order, _assignTransport(order.direccion)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class LogisticsOrderCard extends StatefulWidget {
  final OrderModel order;
  final String transportCompany;
  final Function(String) onSaveTracking;
  final VoidCallback onPrintLabel;

  const LogisticsOrderCard({
    super.key,
    required this.order,
    required this.transportCompany,
    required this.onSaveTracking,
    required this.onPrintLabel,
  });

  @override
  State<LogisticsOrderCard> createState() => _LogisticsOrderCardState();
}

class _LogisticsOrderCardState extends State<LogisticsOrderCard> {
  final TextEditingController _trackingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.order.trackingId != null) {
      _trackingController.text = widget.order.trackingId!;
    }
  }

  @override
  void dispose() {
    _trackingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnviado = widget.order.estado == 'Enviado';
    final primaryColor = Theme.of(context).primaryColor;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pedido #${widget.order.id}', 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                Chip(
                  label: Text(
                    widget.order.estado, 
                    style: TextStyle(
                      fontSize: 12, 
                      color: isEnviado ? Colors.green.shade800 : primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: isEnviado ? Colors.green.shade100 : primaryColor.withOpacity(0.1),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Cliente: ${widget.order.nombreCliente}', style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 4),
            Text('Dirección: ${widget.order.direccion}', style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_shipping, color: primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Transporte Asignado:\n${widget.transportCompany}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!isEnviado) ...[
              TextField(
                controller: _trackingController,
                decoration: const InputDecoration(
                  labelText: 'Ingresar Tracking ID',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final tid = _trackingController.text.trim();
                    if (tid.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Por favor, ingresa el Tracking ID')),
                      );
                      return;
                    }
                    widget.onSaveTracking(tid);
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Confirmar Despacho'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  'Tracking ID: ${widget.order.trackingId}', 
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade800),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: widget.onPrintLabel,
                icon: const Icon(Icons.print),
                label: const Text('Imprimir Etiqueta'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
