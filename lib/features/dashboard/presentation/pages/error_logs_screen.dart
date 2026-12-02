import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/error/error_log_model.dart';
import '../../../../core/error/error_log_service.dart';

/// Panel técnico donde el administrador revisa los errores críticos
/// capturados por el sistema. (HU17)
///
/// Muestra cada fallo con su Fecha, Hora, Módulo y Descripción técnica, y
/// permite limpiar el log una vez revisado.
class ErrorLogsScreen extends StatefulWidget {
  const ErrorLogsScreen({super.key});

  @override
  State<ErrorLogsScreen> createState() => _ErrorLogsScreenState();
}

class _ErrorLogsScreenState extends State<ErrorLogsScreen> {
  final ErrorLogService _service = ErrorLogService();

  // Color principal de la app (marrón EGO).
  static const Color _colorPrincipal = Color(0xFFA35A33);

  // Lista de errores que se está mostrando.
  late Future<List<ErrorLogModel>> _erroresFuture;

  @override
  void initState() {
    super.initState();
    _cargarErrores();
  }

  // Vuelve a leer los errores desde la base de datos local.
  void _cargarErrores() {
    setState(() {
      _erroresFuture = _service.obtenerErrores();
    });
  }

  /// Pide confirmación y borra todos los errores del log.
  Future<void> _limpiarLog() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpiar log de errores'),
        content: const Text(
          '¿Seguro que deseas borrar todos los errores registrados?\n\n'
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await _service.limpiarErrores();
    if (!mounted) return;
    _cargarErrores();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Log de errores limpiado.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logs de Errores'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _cargarErrores,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Limpiar log',
            onPressed: _limpiarLog,
          ),
        ],
      ),
      body: FutureBuilder<List<ErrorLogModel>>(
        future: _erroresFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _colorPrincipal),
            );
          }

          final errores = snapshot.data ?? [];
          if (errores.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: errores.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _buildErrorCard(errores[index]),
          );
        },
      ),
    );
  }

  // Mensaje cuando no hay ningún error registrado.
  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
          SizedBox(height: 16),
          Text(
            'No hay errores registrados.',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // Tarjeta que muestra un error: Módulo, Fecha, Hora y Descripción técnica.
  Widget _buildErrorCard(ErrorLogModel error) {
    final fecha = DateFormat('dd/MM/yyyy').format(error.fechaHora);
    final hora = DateFormat('HH:mm:ss').format(error.fechaHora);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado: ícono de error + módulo del fallo.
            Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error.modulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Fecha y hora del error.
            Row(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(fecha,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                const SizedBox(width: 16),
                Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(hora,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
              ],
            ),
            const Divider(height: 20),

            // Descripción técnica del error.
            Text(error.descripcion, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
