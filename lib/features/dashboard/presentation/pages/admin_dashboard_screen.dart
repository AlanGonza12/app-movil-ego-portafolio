import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import '../../../auth/presentation/pages/login_screen.dart';
import '../../../orders/data/order_repository.dart';
import '../../../orders/domain/models/order_model.dart';
import '../../../../core/network/backup_service.dart';
import 'error_logs_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  static bool hasPromptedOldOrders = false;

  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final OrderRepository _repo = OrderRepository();
  final BackupService _backupService = BackupService();
  bool _isLoading = true;

  //VARIABLES DE FILTROS
  String _filtroActual = 'Todo el tiempo';
  String _filtroAnterior = 'Todo el tiempo';
  DateTimeRange? _selectedDateRange;

  double _totalIngresos = 0;
  int _pedidosPendientes = 0;
  int _pedidosEntregados = 0;
  List<MapEntry<String, int>> _topZonas = [];
  List<MapEntry<String, int>> _topProductos = [];

  @override
  void initState() {
    super.initState();
    _cargarMetricas().then((_) => _revisarPedidosAntiguos());
    OrderRepository.onOrdersChanged.addListener(_onGlobalOrdersChanged);
  }

  void _onGlobalOrdersChanged() {
    if (mounted) {
      _cargarMetricas();
    }
  }

  @override
  void dispose() {
    OrderRepository.onOrdersChanged.removeListener(_onGlobalOrdersChanged);
    super.dispose();
  }

  Future<void> _revisarPedidosAntiguos() async {
    if (AdminDashboardScreen.hasPromptedOldOrders) return;
    final oldOrders = await _repo.getOldOrders();
    if (oldOrders.isEmpty || !mounted) return;

    AdminDashboardScreen.hasPromptedOldOrders = true;

    final idsToDelete = await showDialog<List<int>>(
      context: context,
      builder: (ctx) {
        Set<int> selectedIds = oldOrders.map((o) => o.id!).toSet();

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Limpieza de Base de Datos'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tienes ${oldOrders.length} pedidos con más de 24 horas. Selecciona cuáles deseas eliminar de la base local:',
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: oldOrders.length,
                        itemBuilder: (context, index) {
                          final o = oldOrders[index];
                          final isSelected = selectedIds.contains(o.id);
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: isSelected,
                            onChanged: (bool? val) {
                              setState(() {
                                if (val == true) {
                                  selectedIds.add(o.id!);
                                } else {
                                  selectedIds.remove(o.id!);
                                }
                              });
                            },
                            title: Text('[#${o.id}] ${o.nombreCliente}'),
                            subtitle: Text(
                              DateFormat('dd/MM HH:mm').format(o.fechaHora),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, <int>[]),
                  child: const Text('Mantener Todo / Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: selectedIds.isEmpty
                      ? null
                      : () => Navigator.pop(ctx, selectedIds.toList()),
                  child: Text('Eliminar (${selectedIds.length})'),
                ),
              ],
            );
          },
        );
      },
    );

    if (idsToDelete != null && idsToDelete.isNotEmpty && mounted) {
      await _repo.deleteOrders(idsToDelete);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${idsToDelete.length} pedidos eliminados correctamente.',
          ),
        ),
      );
      _cargarMetricas();
    }
  }

  // Muestra un mensaje breve (SnackBar) en la parte inferior de la pantalla.
  void _mostrarMensaje(String texto, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Exporta un reporte (.csv) de todos los pedidos históricos hacia un destino
  /// elegido por el administrador.
  Future<void> _exportarReporteCSV() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.table_chart_outlined, color: Color(0xFFA35A33)),
            SizedBox(width: 8),
            Text('Exportar Reporte'),
          ],
        ),
        content: const Text(
          'Se generará un archivo Excel (.csv) con todos los datos de los pedidos registrados.\n\n'
          'Podrás guardar este archivo y abrirlo fácilmente en Microsoft Excel o Google Sheets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA35A33),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Exportar CSV'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFA35A33)),
      ),
    );

    try {
      final orders = await _repo.getAllOrders();
      final buffer = StringBuffer();
      
      // Cabeceras
      buffer.writeln('ID,Fecha,RUT Cliente,Nombre Cliente,Correo,Teléfono,Dirección,Método Entrega,Estado,Tracking ID,Costo Envío,Producto,Cantidad,Subtotal,Monto Total,Motivo Cancelación,Notas Internas');

      // Helper para escapar comas y comillas en CSV
      String escapeCsv(String value) {
        if (value.contains(',') || value.contains('"') || value.contains('\n')) {
          return '"${value.replaceAll('"', '""')}"';
        }
        return value;
      }

      for (var order in orders) {
        final row = [
          order.id.toString(),
          DateFormat('dd/MM/yyyy HH:mm').format(order.fechaHora),
          escapeCsv(order.rutCliente),
          escapeCsv(order.nombreCliente),
          escapeCsv(order.correo),
          escapeCsv(order.telefono),
          escapeCsv(order.direccion),
          escapeCsv(order.metodoEntrega),
          escapeCsv(order.estado),
          escapeCsv(order.trackingId ?? ''),
          order.costoEnvio.toString(),
          escapeCsv(order.nombreProducto),
          order.cantidad.toString(),
          order.subtotal.toString(),
          order.montoTotal.toString(),
          escapeCsv(order.motivoCancelacion ?? ''),
          escapeCsv(order.notasInternas),
        ];
        buffer.writeln(row.join(','));
      }

      // Añadimos el BOM (Byte Order Mark) de UTF-8 para que Excel detecte tildes correctamente
      final List<int> bytes = [0xEF, 0xBB, 0xBF];
      bytes.addAll(utf8.encode(buffer.toString()));

      if (!mounted) return;
      Navigator.pop(context); // Cerrar indicador de carga

      final now = DateTime.now();
      final fileName = 'Reporte_Pedidos_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv';

      final destino = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar reporte CSV',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['csv'],
        bytes: Uint8List.fromList(bytes),
      );

      if (destino == null) return; // El usuario canceló.

      final archivoFinal = File(destino);
      if (!await archivoFinal.exists() || await archivoFinal.length() == 0) {
        await archivoFinal.writeAsBytes(bytes);
      }

      if (mounted) {
        _mostrarMensaje('Reporte exportado correctamente como $fileName.', Colors.green);
      }

    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Cerrar indicador de carga si falló
        _mostrarMensaje('Error al exportar reporte: $e', Colors.red);
      }
    }
  }

  String _extraerComuna(String direccion) {
    if (direccion.trim().isEmpty) return 'Sin comuna';

    if (direccion.toLowerCase().contains('retiro')) return 'Retiro en tienda';

    final partes = direccion.split(',');

    //Si la dirección no tiene comas, devolvemos todo el texto.
    if (partes.length == 1) return direccion.trim();

    //Recorremos las partes al revés (desde el final hacia el principio pq la comuna suele estar al final) .
    for (int i = partes.length - 1; i >= 0; i--) {
      String parte = partes[i].trim();

      if (parte.isEmpty || parte.toLowerCase() == 'chile') continue;
      if (parte.toLowerCase().contains('cp') ||
          RegExp(r'^\d+$').hasMatch(parte)) {
        continue;
      }
      return parte;
    }

    // Respaldo por defecto
    return partes.last.trim();
  }

  Future<void> _cargarMetricas() async {
    setState(() => _isLoading = true);

    //Obtener pedidos filtrados por fecha.
    final List<OrderModel> orders = await _repo.searchOrders(
      startDate: _selectedDateRange?.start,
      endDate: _selectedDateRange?.end,
    );

    double ingresosTemp = 0;
    int pendientesTemp = 0;
    int entregadosTemp = 0;
    Map<String, int> zonasMap = {};
    Map<String, int> productosMap = {};

    //Procesamiento de datos en memoria (Garantiza ejecución < 3 segundos).
    for (var order in orders) {
      // Estado de pedidos
      if (order.estado == 'Entregado') {
        entregadosTemp++;
        ingresosTemp += order.montoTotal;
      } else if (order.estado == 'Pendiente') {
        pendientesTemp++;
      }

      //Ranking de Zonas Geográficas.
      final comuna = _extraerComuna(order.direccion);
      final comunaNormalizada =
          toBeginningOfSentenceCase(comuna.toLowerCase()) ?? comuna;
      zonasMap[comunaNormalizada] = (zonasMap[comunaNormalizada] ?? 0) + 1;

      final producto = order.nombreProducto;
      productosMap[producto] = (productosMap[producto] ?? 0) + order.cantidad;
    }

    //Ordenar rankings de mayor a menor y tomar el Top 5
    var zonasOrdenadas = zonasMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    var productosOrdenados = productosMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    setState(() {
      _totalIngresos = ingresosTemp;
      _pedidosPendientes = pendientesTemp;
      _pedidosEntregados = entregadosTemp;
      _topZonas = zonasOrdenadas.take(5).toList();
      _topProductos = productosOrdenados.take(5).toList();
      _isLoading = false;
    });
  }

  void _aplicarFiltroRapido(String filtro) {
    final now = DateTime.now();
    setState(() {
      _filtroActual = filtro;
      _filtroAnterior = filtro;

      switch (filtro) {
        case 'Todo el tiempo':
          _selectedDateRange = null;
          break;
        case 'Hoy':
          final today = DateTime(now.year, now.month, now.day);
          _selectedDateRange = DateTimeRange(start: today, end: today);
          break;
        case 'Esta semana':
          final startOfWeek = DateTime(
            now.year,
            now.month,
            now.day - (now.weekday - 1),
          );
          final endOfWeek = startOfWeek.add(const Duration(days: 6));
          _selectedDateRange = DateTimeRange(
            start: startOfWeek,
            end: endOfWeek,
          );
          break;
        case 'Este mes':
          final startOfMonth = DateTime(now.year, now.month, 1);
          final endOfMonth = DateTime(now.year, now.month + 1, 0);
          _selectedDateRange = DateTimeRange(
            start: startOfMonth,
            end: endOfMonth,
          );
          break;
        case 'Este año':
          final startOfYear = DateTime(now.year, 1, 1);
          final endOfYear = DateTime(now.year, 12, 31);
          _selectedDateRange = DateTimeRange(
            start: startOfYear,
            end: endOfYear,
          );
          break;
      }
    });
    _cargarMetricas();
  }

  Future<void> _seleccionarRangoFechas() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFA35A33),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _filtroActual = 'Rango personalizado...';
        _filtroAnterior = 'Rango personalizado...';
        _selectedDateRange = picked;
      });
      _cargarMetricas();
    } else {
      setState(() {
        _filtroActual = _filtroAnterior;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat('#,##0', 'es_CL');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Control'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarMetricas,
            tooltip: 'Actualizar Datos',
          ),
          IconButton(
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: _exportarReporteCSV,
            tooltip: 'Exportar reporte CSV',
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            tooltip: 'Logs de errores',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ErrorLogsScreen()),
              );
            },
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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFA35A33)),
            )
          : RefreshIndicator(
              onRefresh: _cargarMetricas,
              color: const Color(0xFFA35A33),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        //DROPDOWN DE FILTROS
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filtroActual,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFFA35A33),
                          ),
                          items:
                              [
                                'Todo el tiempo',
                                'Hoy',
                                'Esta semana',
                                'Este mes',
                                'Este año',
                                'Rango personalizado...',
                              ].map((String val) {
                                return DropdownMenuItem(
                                  value: val,
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 18,
                                        color: Color(0xFFA35A33),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        val,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue == null) return;
                            if (newValue == 'Rango personalizado...') {
                              _seleccionarRangoFechas();
                            } else {
                              _aplicarFiltroRapido(newValue);
                            }
                          },
                        ),
                      ),
                    ),

                    if (_filtroActual == 'Rango personalizado...' &&
                        _selectedDateRange != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0, left: 4.0),
                        child: Text(
                          'Selección: ${DateFormat('dd/MM/yy').format(_selectedDateRange!.start)} - ${DateFormat('dd/MM/yy').format(_selectedDateRange!.end)}',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    //TOTAL INGRESOS
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      color: const Color(0xFFA35A33),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          children: [
                            const Text(
                              'Ingresos Generados (Pedidos entregados)',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '\$${formatCurrency.format(_totalIngresos)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    //ESTADO DE PEDIDOS
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Pendientes',
                            value: _pedidosPendientes.toString(),
                            icon: Icons.pending_actions,
                            color: Colors.orange.shade700,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Entregados',
                            value: _pedidosEntregados.toString(),
                            icon: Icons.check_circle_outline,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    _buildRankingChart(
                      title: 'Productos más vendidos',
                      icon: Icons.inventory_2_outlined,
                      data: _topProductos,
                      maxValue: _topProductos.isNotEmpty
                          ? _topProductos.first.value.toDouble()
                          : 1,
                    ),
                    const SizedBox(height: 16),
                    _buildRankingChart(
                      title: 'Zonas geográficas con mayor cantidad de pedidos',
                      icon: Icons.map_outlined,
                      data: _topZonas,
                      maxValue: _topZonas.isNotEmpty
                          ? _topZonas.first.value.toDouble()
                          : 1,
                    ),
                    const SizedBox(height: 32),
                  ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankingChart({
    required String title,
    required IconData icon,
    required List<MapEntry<String, int>> data,
    required double maxValue,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFFA35A33)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            if (data.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No hay datos en este periodo.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ...data.asMap().entries.map((entry) {
                final int index = entry.key + 1;
                final item = entry.value;
                final double percent = maxValue > 0
                    ? (item.value / maxValue)
                    : 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '$index. ${item.key}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            item.value.toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFA35A33),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          color: const Color(0xFFA35A33).withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
