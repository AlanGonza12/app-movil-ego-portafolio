import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../../../../core/widgets/currency_input_formatter.dart';
import '../../../../core/widgets/order_filter_sheet.dart';
import '../../domain/models/order_model.dart';
import '../../data/order_repository.dart';
import '../../../users/data/user_preferences.dart';
import '../../data/audit_service.dart';
import '../../domain/models/audit_log_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../auth/presentation/pages/login_screen.dart';
import 'document_preview_screen.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'new_order_screen.dart';
import 'pdf_generator.dart';
import '../../domain/models/note_model.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => OrderListScreenState();
}

class OrderListScreenState extends State<OrderListScreen> {
  final OrderRepository _repo = OrderRepository();
  List<OrderModel> _orders = [];
  bool _isLoading = true;

  // Paginación
  final ScrollController _scrollController = ScrollController();
  int _currentOffset = 0;
  final int _limit = 20;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  // Filtros
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounce;
  String _searchQuery = '';
  int? _minMonto;
  int? _maxMonto;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String? _filterEstado;

  @override
  void initState() {
    super.initState();
    loadOrders();
    OrderRepository.onOrdersChanged.addListener(_onGlobalOrdersChanged);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        loadOrders(isRefresh: false);
      }
    }
  }

  void _onGlobalOrdersChanged() {
    if (mounted) {
      loadOrders();
    }
  }

  @override
  void dispose() {
    OrderRepository.onOrdersChanged.removeListener(_onGlobalOrdersChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> loadOrders({bool isRefresh = true}) async {
    if (isRefresh) {
      setState(() {
        _isLoading = true;
        _currentOffset = 0;
        _hasMore = true;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    final newOrders = await _repo.searchOrders(
      query: _searchQuery,
      minMonto: _minMonto,
      maxMonto: _maxMonto,
      estado: _filterEstado,
      startDate: _filterStartDate,
      endDate: _filterEndDate,
      limit: _limit,
      offset: _currentOffset,
    );

    if (!mounted) return;

    setState(() {
      if (isRefresh) {
        _orders = newOrders;
        _isLoading = false;
      } else {
        _orders.addAll(newOrders);
        _isLoadingMore = false;
      }

      if (newOrders.length < _limit) {
        _hasMore = false;
      } else {
        _currentOffset += _limit;
      }
    });
  }

  void _showOrderDetails(OrderModel order) {
    _searchFocusNode.unfocus();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _OrderDetailModal(
        order: order,
        repo: _repo,
        onStatusUpdated: loadOrders,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            'No hay pedidos para mostrar',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              decoration: InputDecoration(
                hintText: 'Buscar por ID, nombre, correo...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              onChanged: (value) {
                if (_debounce?.isActive ?? false) _debounce!.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  if (!mounted) return;
                  setState(() {
                    _searchQuery = value.trim();
                  });
                  loadOrders();
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF7E8E2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.filter_list, color: Color(0xFFA35A33)),
              onPressed: _showFilterBottomSheet,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet() {
    _searchFocusNode.unfocus();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => OrderFilterSheet(
        initialDateRange: _filterStartDate != null && _filterEndDate != null
            ? DateTimeRange(start: _filterStartDate!, end: _filterEndDate!)
            : null,
        initialStatus: _filterEstado,
        initialMinMonto: _minMonto,
        initialMaxMonto: _maxMonto,
        onFilterApplied: (dateRange, status, minMonto, maxMonto) {
          if (!mounted) return;
          setState(() {
            _filterEstado = status;
            _filterStartDate = dateRange?.start;
            _filterEndDate = dateRange?.end;
            _minMonto = minMonto;
            _maxMonto = maxMonto;
          });
          loadOrders();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7E8E2),
      appBar: AppBar(
        title: const Text(
          'Órdenes de Trabajo',
          style: TextStyle(color: Color(0xFFA35A33)),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFFA35A33)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => loadOrders(isRefresh: true),
            tooltip: 'Actualizar lista',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFA35A33),
                        ),
                      )
                    : _orders.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _orders.length + (_hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _orders.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: CircularProgressIndicator(
                                  color: Color(0xFFA35A33),
                                ),
                              ),
                            );
                          }
                          final order = _orders[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            color: const Color(0xFFF5EBE6),
                            shape: RoundedRectangleBorder(
                              side: const BorderSide(
                                color: Color(0xFFD4C2B8),
                                width: 1.2,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7E8E2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.receipt_long,
                                  color: Color(0xFFA35A33),
                                ),
                              ),
                              title: Text(
                                '[#${order.id}] ${order.nombreCliente}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  'RUT: ${order.rutCliente}\n${order.nombreProducto} (x${order.cantidad})\nTotal: \$${order.montoTotal}',
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: Colors.grey,
                              ),
                              isThreeLine: true,
                              onTap: () => _showOrderDetails(order),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetailModal extends StatelessWidget {
  final OrderModel order;
  final OrderRepository repo;
  final VoidCallback onStatusUpdated;

  const _OrderDetailModal({
    required this.order,
    required this.repo,
    required this.onStatusUpdated,
  });

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = UserPreferences();
    return Container(
      padding: EdgeInsets.only(
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            24,
        left: 24,
        right: 24,
        top: 24,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Detalle del Pedido #${order.id}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFFA35A33),
              ),
            ),
            const Divider(height: 32),
            _buildDetailRow('Cliente', order.nombreCliente),
            _buildDetailRow('RUT', order.rutCliente),
            _buildDetailRow('Correo', order.correo),
            if (order.telefono.isNotEmpty)
              _buildDetailRow('Teléfono', order.telefono),
            const SizedBox(height: 16),
            const Text(
              'Producto / Servicio',
              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(order.nombreProducto, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: _buildDetailRow('Cantidad', order.cantidad.toString()),
                ),
                Expanded(
                  child: _buildDetailRow(
                    'Precio Unit.',
                    '\$${NumberFormat('#,##0', 'es_CL').format(order.precioUnitario)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7E8E2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Monto Total',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    '\$${NumberFormat('#,##0', 'es_CL').format(order.montoTotal)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFFA35A33),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildDetailRow('Método de Entrega', order.metodoEntrega),
            _buildDetailRow('Dirección', order.direccion),
            if (order.trackingId != null) ...[
              _buildDetailRow('N° de Seguimiento', order.trackingId!),
              _buildDetailRow('Peso', '${order.pesoKg} kg'),
              _buildDetailRow(
                'Costo de Envío',
                '\$${NumberFormat('#,##0', 'es_CL').format(order.costoEnvio)}',
              ),
            ],
            _buildDetailRow(
              'Fecha',
              order.fechaHora.toLocal().toString().split('.')[0],
            ),
            const SizedBox(height: 16),
            if (order.estado == 'Cancelado' &&
                order.motivoCancelacion != null &&
                order.motivoCancelacion!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Motivo de Cancelación',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.motivoCancelacion!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Estado',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue:
                  [
                    'Pendiente',
                    'En preparación',
                    'Listo para entrega',
                    'Enviado',
                    'Entregado',
                    'Cerrado',
                    'Cancelado',
                  ].contains(order.estado)
                  ? order.estado
                  : 'Pendiente',
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items:
                  [
                    'Pendiente',
                    'En preparación',
                    'Listo para entrega',
                    'Enviado',
                    'Entregado',
                    'Cerrado',
                    if (prefs.isAdmin ||
                        order.estado == 'Pendiente' ||
                        order.estado == 'Cancelado')
                      'Cancelado',
                  ].map((String val) {
                    return DropdownMenuItem(value: val, child: Text(val));
                  }).toList(),
              onChanged: (newStatus) async {
                if (newStatus != null && newStatus != order.estado) {
                  if (newStatus == 'Cancelado') {
                    final motivoController = TextEditingController();
                    final motivo = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Motivo de Cancelación'),
                        content: TextField(
                          controller: motivoController,
                          decoration: const InputDecoration(
                            hintText: 'Ingrese el motivo (Obligatorio)',
                          ),
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Volver'),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              if (motivoController.text.trim().isNotEmpty) {
                                Navigator.pop(
                                  ctx,
                                  motivoController.text.trim(),
                                );
                              } else {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text('El motivo es obligatorio'),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Confirmar Cancelación'),
                          ),
                        ],
                      ),
                    );

                    if (motivo != null && motivo.isNotEmpty) {
                      await repo.updateOrderStatus(
                        order,
                        newStatus,
                        prefs.name,
                        motivoCancelacion: motivo,
                      );
                      if (context.mounted) {
                        Navigator.pop(context);
                        onStatusUpdated();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Estado actualizado a $newStatus'),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    } else {
                      // El usuario cerró el diálogo sin confirmar, recargamos la vista para deshacer el cambio visual
                      onStatusUpdated();
                    }
                  } else {
                    await repo.updateOrderStatus(order, newStatus, prefs.name);
                    if (context.mounted) {
                      Navigator.pop(context);
                      onStatusUpdated();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Estado actualizado a $newStatus'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  }
                }
              },
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 8),
            _buildActionButtons(context, prefs),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, UserPreferences prefs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Generando documento PDF...')),
            );

            bool isCopyOrReprint = false;
            if (order.estado == 'Entregado') {
              isCopyOrReprint = true;
            } else {
              final logs = await AuditService().getLogsForOrder(order.id!);
              isCopyOrReprint = logs.any(
                (log) => log.campoModificado == 'descarga_pdf',
              );
            }

            final pdfBytes = await PdfGenerator.generateOrderInvoice(
              order,
              isCopy: isCopyOrReprint,
            );

            final String base64Pdf = base64Encode(pdfBytes);

            // Registrar en el Audit Log
            await AuditService().logChange(
              AuditLogModel(
                idPedido: order.id!,
                usuarioResponsable: prefs.name,
                campoModificado: 'descarga_pdf',
                valorAnterior: '-',
                valorNuevo: isCopyOrReprint
                    ? 'Generación de copia/reimpresión'
                    : 'Descarga documento original',
                fechaHora: DateTime.now(),
              ),
            );

            if (context.mounted) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DocumentPreviewScreen(
                    base64Document: base64Pdf,
                    title: 'Comprobante Pedido #${order.id}',
                  ),
                ),
              );
            }
          },
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Generar Comprobante PDF'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueGrey.shade800,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),

        ElevatedButton.icon(
          onPressed: () => _showNotesModal(context, prefs),
          icon: const Icon(Icons.note_alt_outlined),
          label: const Text('Notas Internas'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _showAuditLogModal(context, prefs),
          icon: const Icon(Icons.history),
          label: const Text('Historial de Cambios'),
        ),
        if (prefs.isAdmin) ...[
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed:
                (order.estado == 'Pendiente' ||
                    order.estado == 'En preparación')
                ? () {
                    Navigator.pop(context); // Cerrar el modal actual
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewOrderScreen(
                          existingOrder: order,
                          onOrderCreated: onStatusUpdated,
                        ),
                      ),
                    );
                  }
                : null, // Deshabilitar si no cumple el estado
            icon: const Icon(Icons.edit),
            label: const Text('Editar Pedido'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA35A33),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade400,
            ),
          ),
        ],
      ],
    );
  }

  void _showNotesModal(BuildContext context, UserPreferences prefs) async {
    final latestOrder = await repo.getOrderById(order.id!) ?? order;
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _InternalNotesModal(
        order: latestOrder,
        repo: repo,
        prefs: prefs,
        onNotesUpdated: onStatusUpdated,
      ),
    );
  }

  void _showAuditLogModal(BuildContext context, UserPreferences prefs) {
    if (order.id == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Historial de Cambios'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: FutureBuilder<List<AuditLogModel>>(
            future: AuditService().getLogsForOrder(order.id!),
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No hay registros.'));
              }
              final logs = snapshot.data!;
              return ListView.builder(
                itemCount: logs.length,
                itemBuilder: (ctx, i) {
                  final log = logs[i];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${log.usuarioResponsable} cambió ${log.campoModificado}',
                    ),
                    subtitle: Text('${log.valorAnterior} ➔ ${log.valorNuevo}'),
                    trailing: Text(
                      DateFormat('dd/MM HH:mm').format(log.fechaHora),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _InternalNotesModal extends StatefulWidget {
  final OrderModel order;
  final OrderRepository repo;
  final UserPreferences prefs;
  final VoidCallback onNotesUpdated;

  const _InternalNotesModal({
    required this.order,
    required this.repo,
    required this.prefs,
    required this.onNotesUpdated,
  });

  @override
  State<_InternalNotesModal> createState() => _InternalNotesModalState();
}

class _InternalNotesModalState extends State<_InternalNotesModal> {
  final _textController = TextEditingController();
  late List<NoteModel> _notes;
  bool _isSaving = false;
  NoteModel? _editingNote;

  @override
  void initState() {
    super.initState();
    _notes = List.from(widget.order.parsedNotes);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _saveNotesToDb(String auditMessage) async {
    setState(() => _isSaving = true);
    try {
      final jsonString = json.encode(_notes.map((n) => n.toMap()).toList());
      await widget.repo.updateOrderNotes(
        widget.order,
        jsonString,
        widget.prefs.name,
      );

      await AuditService().logChange(
        AuditLogModel(
          idPedido: widget.order.id!,
          usuarioResponsable: widget.prefs.name,
          campoModificado: 'notas_internas',
          valorAnterior: '-',
          valorNuevo: auditMessage,
          fechaHora: DateTime.now(),
        ),
      );

      widget.onNotesUpdated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _addOrUpdateNote() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    if (_editingNote != null) {
      final index = _notes.indexWhere((n) => n.id == _editingNote!.id);
      if (index != -1) {
        _notes[index] = NoteModel(
          id: _editingNote!.id,
          text: text,
          author: _editingNote!.author,
          date: _editingNote!.date,
        );
        await _saveNotesToDb('Nota editada: $text');
      }
      setState(() {
        _editingNote = null;
      });
    } else {
      final newNote = NoteModel(
        text: text,
        author: widget.prefs.name,
        date: DateTime.now(),
      );
      setState(() {
        _notes.add(newNote);
      });
      await _saveNotesToDb('Nota agregada: $text');
    }
    _textController.clear();
  }

  void _deleteNote(NoteModel note) async {
    setState(() {
      _notes.removeWhere((n) => n.id == note.id);
    });
    await _saveNotesToDb('Nota eliminada: ${note.text}');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Notas Internas',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFFA35A33),
            ),
          ),
          const Divider(),
          Expanded(
            child: _notes.isEmpty
                ? const Center(child: Text('No hay notas registradas.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notes.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final note = _notes[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${note.author} - ${DateFormat('dd/MM HH:mm').format(note.date)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              if (widget.prefs.isAdmin)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        size: 18,
                                        color: Colors.blue,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () {
                                        setState(() {
                                          _editingNote = note;
                                          _textController.text = note.text;
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 12),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        size: 18,
                                        color: Colors.red,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _deleteNote(note),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(note.text, style: const TextStyle(fontSize: 14)),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 1,
                    enabled: !_isSaving,
                    decoration: InputDecoration(
                      hintText: _editingNote != null
                          ? 'Editando nota...'
                          : 'Escribe una nueva nota...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      counterText: "",
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (_editingNote != null)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _editingNote = null;
                        _textController.clear();
                      });
                    },
                  ),
                IconButton(
                  icon: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: Color(0xFFA35A33)),
                  onPressed: _isSaving ? null : _addOrUpdateNote,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
