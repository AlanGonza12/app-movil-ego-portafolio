import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/models/order_model.dart';
import '../domain/models/audit_log_model.dart';
import '../../../core/network/database_helper.dart';

class AuditService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Registra un nuevo log de auditoría en la base de datos (SQLite y Cloud Firestore)
  Future<void> logChange(AuditLogModel auditLog) async {
    final db = await _dbHelper.database;
    await db.insert('audit_logs', auditLog.toMap());

    // Sincronización con Firebase Firestore en segundo plano (Fire-and-forget)
    try {
      FirebaseFirestore.instance
          .collection('audit_logs')
          .add(auditLog.toMap())
          .catchError((e) => debugPrint('Error sincronizando audit log: $e'));
    } catch (e) {
      debugPrint('Error preparando Firestore para audit log: $e');
    }
  }

  /// Compara un pedido antes y después de ser editado.
  /// Registra los cambios relevantes en el Audit Log (ej: cambio de estado).
  Future<void> compareAndLogOrder(
    OrderModel oldOrder,
    OrderModel newOrder,
    String usuario,
  ) async {
    if (oldOrder.id == null) return;

    final changes = <String, List<dynamic>>{};

    if (oldOrder.rutCliente != newOrder.rutCliente) changes['rut_cliente'] = [oldOrder.rutCliente, newOrder.rutCliente];
    if (oldOrder.nombreCliente != newOrder.nombreCliente) changes['nombre_cliente'] = [oldOrder.nombreCliente, newOrder.nombreCliente];
    if (oldOrder.correo != newOrder.correo) changes['correo'] = [oldOrder.correo, newOrder.correo];
    if (oldOrder.telefono != newOrder.telefono) changes['telefono'] = [oldOrder.telefono, newOrder.telefono];
    if (oldOrder.direccion != newOrder.direccion) changes['direccion'] = [oldOrder.direccion, newOrder.direccion];
    if (oldOrder.metodoEntrega != newOrder.metodoEntrega) changes['metodo_entrega'] = [oldOrder.metodoEntrega, newOrder.metodoEntrega];
    if (oldOrder.estado != newOrder.estado) changes['estado'] = [oldOrder.estado, newOrder.estado];
    if (oldOrder.montoTotal != newOrder.montoTotal) changes['monto_total'] = [oldOrder.montoTotal.toString(), newOrder.montoTotal.toString()];
    if (oldOrder.costoEnvio != newOrder.costoEnvio) changes['costo_envio'] = [oldOrder.costoEnvio.toString(), newOrder.costoEnvio.toString()];
    if (oldOrder.pesoKg != newOrder.pesoKg) changes['peso_kg'] = [oldOrder.pesoKg.toString(), newOrder.pesoKg.toString()];
    if (oldOrder.nombreProducto != newOrder.nombreProducto) changes['nombre_producto'] = [oldOrder.nombreProducto, newOrder.nombreProducto];
    if (oldOrder.cantidad != newOrder.cantidad) changes['cantidad'] = [oldOrder.cantidad.toString(), newOrder.cantidad.toString()];
    if (oldOrder.precioUnitario != newOrder.precioUnitario) changes['precio_unitario'] = [oldOrder.precioUnitario.toString(), newOrder.precioUnitario.toString()];
    if (oldOrder.subtotal != newOrder.subtotal) changes['subtotal'] = [oldOrder.subtotal.toString(), newOrder.subtotal.toString()];

    for (var entry in changes.entries) {
      final auditLog = AuditLogModel(
        idPedido: oldOrder.id!,
        usuarioResponsable: usuario,
        campoModificado: entry.key,
        valorAnterior: entry.value[0]?.toString() ?? 'N/A',
        valorNuevo: entry.value[1]?.toString() ?? 'N/A',
        fechaHora: DateTime.now(),
      );

      debugPrint('================ AUDIT LOG ================');
      debugPrint('Pedido ID: ${auditLog.idPedido}');
      debugPrint('Campo Modificado: ${auditLog.campoModificado}');
      debugPrint('Valor Anterior: ${auditLog.valorAnterior}');
      debugPrint('Valor Nuevo: ${auditLog.valorNuevo}');
      debugPrint('===========================================');

      await logChange(auditLog);
    }
  }

  /// Obtiene los logs de un pedido específico
  Future<List<AuditLogModel>> getLogsForOrder(int idPedido) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'audit_logs',
      where: 'id_pedido = ?',
      whereArgs: [idPedido],
      orderBy: 'fecha_hora DESC',
    );
    return maps.map((map) => AuditLogModel.fromMap(map)).toList();
  }

  /// Borra el historial de un pedido (Exclusivo para admin)
  Future<void> clearLogsForOrder(int idPedido) async {
    final db = await _dbHelper.database;
    await db.delete(
      'audit_logs',
      where: 'id_pedido = ?',
      whereArgs: [idPedido],
    );
    // Eliminar también de Firestore
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('audit_logs')
          .where('id_pedido', isEqualTo: idPedido)
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Error borrando audit logs de Firestore: $e');
    }
  }
}
