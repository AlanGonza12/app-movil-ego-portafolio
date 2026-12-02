import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

import 'package:flutter/foundation.dart';
import '../../../core/network/database_helper.dart';
import '../../../core/error/error_log_service.dart';
import '../domain/models/order_model.dart';
import 'audit_service.dart';
import 'email_service.dart';
import '../domain/models/audit_log_model.dart';

class OrderRepository {
  static final ValueNotifier<int> onOrdersChanged = ValueNotifier<int>(0);
  static void notifyChange() => onOrdersChanged.value++;

  final DatabaseHelper _dbHelper = DatabaseHelper();
  final EmailService _emailService;

  OrderRepository({EmailService? emailService})
      : _emailService = emailService ?? EmailService();

  Future<int> saveOrder(OrderModel order) async {
    final db = await _dbHelper.database;
    return await db.transaction((txn) async {
      int id = await txn.insert('pedidos', order.toMap());
      await txn.insert('detalle_productos', {
        'id_pedido': id,
        'nombre_producto': order.nombreProducto,
        'cantidad': order.cantidad,
        'precio_unitario': order.precioUnitario,
        'subtotal': order.subtotal,
      });

      // Sincronización con Firebase Firestore (Fire-and-forget para no bloquear offline)
      try {
        final firestoreData = order.toMap();
        firestoreData['id_sqlite'] = id;
        firestoreData['nombre_producto'] = order.nombreProducto;
        firestoreData['cantidad'] = order.cantidad;
        firestoreData['precio_unitario'] = order.precioUnitario;
        firestoreData['subtotal'] = order.subtotal;

        // No usamos await aquí para que se suba en segundo plano
        FirebaseFirestore.instance
            .collection('pedidos')
            .doc(id.toString())
            .set(firestoreData)
            .catchError((e) => print('Error sincronizando con Firestore: $e'));
      } catch (e) {
        print('Error preparando Firestore: $e');
      }

      OrderRepository.notifyChange();
      return id;
    });
  }

  // Descarga e inserta/reemplaza pedidos desde Firebase hacia SQLite local
  Future<void> syncOrdersFromFirebase() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('pedidos').get();
      if (snapshot.docs.isEmpty) return;

      final db = await _dbHelper.database;
      
      await db.transaction((txn) async {
        for (var doc in snapshot.docs) {
          final data = doc.data();
          
          // Asegurar que el id esté presente
          final localId = data['id_sqlite'] ?? data['id'] ?? int.tryParse(doc.id);
          if (localId == null) continue;
          
          // Construir mapa para la tabla `pedidos` (asegurarse de que coincide con toMap)
          final orderMap = {
            'id': localId,
            'rut_cliente': data['rut_cliente'] ?? '',
            'nombre_cliente': data['nombre_cliente'] ?? '',
            'correo': data['correo'] ?? '',
            'telefono': data['telefono'] ?? '',
            'direccion': data['direccion'] ?? '',
            'fecha_hora': data['fecha_hora'] ?? DateTime.now().toIso8601String(),
            'metodo_entrega': data['metodo_entrega'] ?? '',
            'estado': data['estado'] ?? '',
            'monto_total': data['monto_total'] ?? 0,
            'costo_envio': data['costo_envio'] ?? 0,
            'notas_internas': data['notas_internas'] ?? '',
            'peso_kg': data['peso_kg'] ?? 0.0,
            'tracking_id': data['tracking_id'],
            'documento_base64': data['documento_base64'],
            'motivo_cancelacion': data['motivo_cancelacion'],
          };

          // Construir mapa para la tabla `detalle_productos`
          final productMap = {
            'id_pedido': localId,
            'nombre_producto': data['nombre_producto'] ?? 'Producto Desconocido',
            'cantidad': data['cantidad'] ?? 1,
            'precio_unitario': data['precio_unitario'] ?? 0,
            'subtotal': data['subtotal'] ?? 0,
          };

          await txn.insert(
            'pedidos', 
            orderMap, 
            conflictAlgorithm: ConflictAlgorithm.replace
          );
          
          // Eliminar el detalle anterior si existe, y luego insertarlo
          await txn.delete('detalle_productos', where: 'id_pedido = ?', whereArgs: [localId]);
          await txn.insert('detalle_productos', productMap);
        }
      });
      
      OrderRepository.notifyChange();
    } catch (e) {
      print('Error al sincronizar desde Firebase: $e');
    }
  }

  Future<void> updateOrderComplete(OrderModel oldOrder, OrderModel newOrder, String usuario) async {
    final db = await _dbHelper.database;
    
    await db.update(
      'pedidos',
      newOrder.toMap(),
      where: 'id = ?',
      whereArgs: [oldOrder.id],
    );
    
    await db.update(
      'detalle_productos',
      {
        'nombre_producto': newOrder.nombreProducto,
        'cantidad': newOrder.cantidad,
        'precio_unitario': newOrder.precioUnitario,
        'subtotal': newOrder.subtotal,
      },
      where: 'id_pedido = ?',
      whereArgs: [oldOrder.id],
    );

    try {
      final firestoreData = newOrder.toMap();
      firestoreData['id_sqlite'] = oldOrder.id;
      firestoreData['nombre_producto'] = newOrder.nombreProducto;
      firestoreData['cantidad'] = newOrder.cantidad;
      firestoreData['precio_unitario'] = newOrder.precioUnitario;
      firestoreData['subtotal'] = newOrder.subtotal;

      FirebaseFirestore.instance
          .collection('pedidos')
          .doc(oldOrder.id.toString())
          .update(firestoreData)
          .catchError((e) => print('Error sincronizando actualización con Firestore: $e'));
    } catch (e) {
      print('Error preparando Firestore para update: $e');
    }

    await AuditService().compareAndLogOrder(oldOrder, newOrder, usuario);
  }

  // Validación de campos (HU1)
  bool validateFields(OrderModel order) {
    if (order.metodoEntrega == 'Despacho' && order.direccion.trim().isEmpty) {
      return false;
    }
    return true;
  }

  // Comparación de estado para auditoría (HU2) - Usando AuditService de Simonne
  Future<void> updateOrderStatus(OrderModel oldOrder, String newStatus, String usuario, {String? motivoCancelacion}) async {
    if (oldOrder.estado != newStatus) {
      final db = await _dbHelper.database;
      
      Map<String, dynamic> updateData = {'estado': newStatus};
      if (motivoCancelacion != null) {
        updateData['motivo_cancelacion'] = motivoCancelacion;
      }

      // Actualizamos el pedido en SQLite
      await db.update(
        'pedidos',
        updateData,
        where: 'id = ?',
        whereArgs: [oldOrder.id],
      );

      // Sincronizamos actualización con Firebase Firestore (Segundo plano)
      try {
        Map<String, dynamic> fsUpdate = {'estado': newStatus};
        if (motivoCancelacion != null) {
          fsUpdate['motivo_cancelacion'] = motivoCancelacion;
        }
        FirebaseFirestore.instance
            .collection('pedidos')
            .doc(oldOrder.id.toString())
            .update(fsUpdate)
            .catchError((e) => print('Error actualizando estado en Firestore: $e'));
      } catch (e) {
        print('Error preparando Firestore: $e');
      }

      // Usamos el AuditService para registrar el cambio
      final newOrder = OrderModel(
        id: oldOrder.id,
        rutCliente: oldOrder.rutCliente,
        nombreCliente: oldOrder.nombreCliente,
        correo: oldOrder.correo,
        telefono: oldOrder.telefono,
        direccion: oldOrder.direccion,
        fechaHora: oldOrder.fechaHora,
        metodoEntrega: oldOrder.metodoEntrega,
        estado: newStatus,
        montoTotal: oldOrder.montoTotal,
        costoEnvio: oldOrder.costoEnvio,
        notasInternas: oldOrder.notasInternas,
        pesoKg: oldOrder.pesoKg,
        trackingId: oldOrder.trackingId,
        nombreProducto: oldOrder.nombreProducto,
        cantidad: oldOrder.cantidad,
        precioUnitario: oldOrder.precioUnitario,
        subtotal: oldOrder.subtotal,
        documentoBase64: oldOrder.documentoBase64,
        motivoCancelacion: motivoCancelacion ?? oldOrder.motivoCancelacion,
      );
      
      await AuditService().compareAndLogOrder(oldOrder, newOrder, usuario);

      // Disparador (Trigger) de la HU11: Enviar correo automáticamente si pasa a "Despachado"
      if (newStatus == 'Despachado') {
        // Obtenemos el trackingId si existe, sino lo mandamos vacío o genérico
        final trackingId = oldOrder.trackingId ?? 'Pendiente de asignación';
        unawaited(_sendTrackingEmail(newOrder, trackingId));
      }
      
      OrderRepository.notifyChange();
    }
  }

  // Actualizar notas internas del pedido (RF14)
  Future<void> updateOrderNotes(OrderModel order, String newNotes, String usuario) async {
    final db = await _dbHelper.database;
    await db.update(
      'pedidos',
      {'notas_internas': newNotes},
      where: 'id = ?',
      whereArgs: [order.id],
    );

    try {
      FirebaseFirestore.instance
          .collection('pedidos')
          .doc(order.id.toString())
          .update({'notas_internas': newNotes})
          .catchError((e) => print('Error actualizando notas en Firestore: $e'));
    } catch (e) {
      print('Error preparando Firestore: $e');
    }
    OrderRepository.notifyChange();
  }

  // Actualizar Tracking ID y Estado (Logística)
  Future<void> updateTrackingIdAndStatus(OrderModel oldOrder, String trackingId, String newStatus, String usuario) async {
    final db = await _dbHelper.database;
    
    // Actualizamos el pedido en SQLite
    await db.update(
      'pedidos',
      {'tracking_id': trackingId, 'estado': newStatus},
      where: 'id = ?',
      whereArgs: [oldOrder.id],
    );

    // Sincronizamos actualización con Firebase Firestore
    try {
      FirebaseFirestore.instance
          .collection('pedidos')
          .doc(oldOrder.id.toString())
          .update({'tracking_id': trackingId, 'estado': newStatus})
          .catchError((e) => print('Error actualizando tracking en Firestore: $e'));
    } catch (e) {
      print('Error preparando Firestore: $e');
    }

    // Registrar en auditoría
    final newOrder = OrderModel(
      id: oldOrder.id,
      rutCliente: oldOrder.rutCliente,
      nombreCliente: oldOrder.nombreCliente,
      correo: oldOrder.correo,
      telefono: oldOrder.telefono,
      direccion: oldOrder.direccion,
      fechaHora: oldOrder.fechaHora,
      metodoEntrega: oldOrder.metodoEntrega,
      estado: newStatus,
      montoTotal: oldOrder.montoTotal,
      costoEnvio: oldOrder.costoEnvio,
      notasInternas: oldOrder.notasInternas,
      pesoKg: oldOrder.pesoKg,
      trackingId: trackingId,
      nombreProducto: oldOrder.nombreProducto,
      cantidad: oldOrder.cantidad,
      precioUnitario: oldOrder.precioUnitario,
      subtotal: oldOrder.subtotal,
      documentoBase64: oldOrder.documentoBase64,
    );
    await AuditService().compareAndLogOrder(oldOrder, newOrder, usuario);

    // Enviar el correo en segundo plano para no bloquear el flujo logistico.
    unawaited(_sendTrackingEmail(newOrder, trackingId));
    OrderRepository.notifyChange();
  }

  Future<void> _sendTrackingEmail(OrderModel order, String trackingId) async {
    try {
      final result = await _emailService.sendTrackingNotification(
        order: order,
        trackingId: trackingId,
      );
      
      // HU11: Registrar éxito o fallo en auditoría
      final auditLog = AuditLogModel(
        idPedido: order.id!,
        usuarioResponsable: 'Sistema Automático',
        campoModificado: 'Notificación Email',
        valorAnterior: 'N/A',
        valorNuevo: result.sent ? 'Enviado con éxito' : 'Omitido: ${result.message}',
        fechaHora: DateTime.now(),
      );
      await AuditService().logChange(auditLog);

      if (!result.sent) {
        print('Correo de tracking omitido: ${result.message}');
      }
    } catch (e) {
      // HU11: Registrar fallo crítico en auditoría
      final auditLog = AuditLogModel(
        idPedido: order.id!,
        usuarioResponsable: 'Sistema Automático',
        campoModificado: 'Notificación Email',
        valorAnterior: 'N/A',
        valorNuevo: 'Error Crítico: ${e.toString()}',
        fechaHora: DateTime.now(),
      );
      await AuditService().logChange(auditLog);

      // HU17: dejamos el fallo en el log de errores técnico para soporte.
      await ErrorLogService().registrarError(
        modulo: 'Correo',
        descripcion: 'Fallo al enviar notificación del pedido #${order.id}: $e',
      );

      print('Error enviando correo de tracking: $e');
    }
  }

  Future<OrderModel?> getOrderById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> orderMaps = await db.query('pedidos', where: 'id = ?', whereArgs: [id]);
    if (orderMaps.isEmpty) return null;
    
    final orderMap = orderMaps.first;
    final List<Map<String, dynamic>> productMaps = await db.query(
      'detalle_productos',
      where: 'id_pedido = ?',
      whereArgs: [id],
    );
    
    String nombreProducto = '';
    int cantidad = 1;
    int precioUnitario = 0;
    int subtotal = 0;
    
    if (productMaps.isNotEmpty) {
      final prod = productMaps.first;
      nombreProducto = prod['nombre_producto'] ?? '';
      cantidad = prod['cantidad'] ?? 1;
      precioUnitario = prod['precio_unitario'] ?? 0;
      subtotal = prod['subtotal'] ?? 0;
    }
    
    return OrderModel.fromMap(
      orderMap, 
      nombreProducto: nombreProducto,
      cantidad: cantidad,
      precioUnitario: precioUnitario,
      subtotal: subtotal,
    );
  }

  Future<List<OrderModel>> getAllOrders() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> orderMaps = await db.query('pedidos', orderBy: 'fecha_hora DESC');
    
    List<OrderModel> orders = [];
    for (var orderMap in orderMaps) {
      final id = orderMap['id'] as int;
      final List<Map<String, dynamic>> productMaps = await db.query(
        'detalle_productos',
        where: 'id_pedido = ?',
        whereArgs: [id],
      );
      
      String nombreProducto = '';
      int cantidad = 1;
      int precioUnitario = 0;
      int subtotal = 0;
      
      if (productMaps.isNotEmpty) {
        final prod = productMaps.first;
        nombreProducto = prod['nombre_producto'] ?? '';
        cantidad = prod['cantidad'] ?? 1;
        precioUnitario = prod['precio_unitario'] ?? 0;
        subtotal = prod['subtotal'] ?? 0;
      }
      
      orders.add(OrderModel.fromMap(
        orderMap, 
        nombreProducto: nombreProducto,
        cantidad: cantidad,
        precioUnitario: precioUnitario,
        subtotal: subtotal,
      ));
    }
    
    return orders;
  }
  
  Future<void> uploadOrderDocument(OrderModel order, File pdfFile, String usuario) async {
    try {
      List<int> pdfBytes = await pdfFile.readAsBytes();
      
      String base64String = base64Encode(pdfBytes);

      if (base64String.length > 1000000) {
        throw Exception('El PDF es demasiado grande. Máximo permitido: ~750KB');
      }

      final db = await _dbHelper.database;
      await db.update(
        'pedidos',
        {'documento_base64': base64String},
        where: 'id = ?',
        whereArgs: [order.id],
      );

      await FirebaseFirestore.instance
          .collection('pedidos')
          .doc(order.id.toString())
          .update({'documento_base64': base64String});

      final newOrder = OrderModel(
        id: order.id,
        rutCliente: order.rutCliente,
        nombreCliente: order.nombreCliente,
        correo: order.correo,
        telefono: order.telefono,
        direccion: order.direccion,
        fechaHora: order.fechaHora,
        metodoEntrega: order.metodoEntrega,
        estado: order.estado,
        montoTotal: order.montoTotal,
        costoEnvio: order.costoEnvio,
        notasInternas: order.notasInternas,
        pesoKg: order.pesoKg,
        trackingId: order.trackingId,
        nombreProducto: order.nombreProducto,
        cantidad: order.cantidad,
        precioUnitario: order.precioUnitario,
        subtotal: order.subtotal,
        documentoBase64: base64String,
      );
      await AuditService().compareAndLogOrder(order, newOrder, usuario);

    } catch (e) {
      print('Error al guardar el documento: $e');
      throw Exception('No se pudo procesar el archivo: $e');
    }
  }

// HU3: Búsqueda multiflujo en SQLite
  Future<List<OrderModel>> searchOrders({
    String? query,
    int? minMonto,
    int? maxMonto,
    String? estado,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (query != null && query.trim().isNotEmpty) {
      final q = '%${query.trim()}%';
      final qRut = '${query.trim()}%';
      
      // Intentamos extraer un ID numérico de la consulta (ej: "Pedido 1" o "#1" -> 1)
      final numericMatch = RegExp(r'\d+').firstMatch(query);
      int? numericId;
      if (numericMatch != null) {
        numericId = int.tryParse(numericMatch.group(0)!);
      }

      if (numericId != null) {
        // Buscar por ID exacto además de los campos de texto
        whereClause += ' AND (id = ? OR rut_cliente LIKE ? OR nombre_cliente LIKE ? OR correo LIKE ? OR direccion LIKE ? OR date(fecha_hora) LIKE ?)';
        whereArgs.addAll([numericId, qRut, q, q, q, q]);
      } else {
        // Buscar solo en campos de texto
        whereClause += ' AND (rut_cliente LIKE ? OR nombre_cliente LIKE ? OR correo LIKE ? OR direccion LIKE ? OR date(fecha_hora) LIKE ?)';
        whereArgs.addAll([qRut, q, q, q, q]);
      }
    }

    if (minMonto != null) {
      whereClause += ' AND monto_total >= ?';
      whereArgs.add(minMonto);
    }

    if (maxMonto != null) {
      whereClause += ' AND monto_total <= ?';
      whereArgs.add(maxMonto);
    }

    if (estado != null && estado.isNotEmpty) {
      whereClause += ' AND estado = ?';
      whereArgs.add(estado);
    }

    if (startDate != null) {
      whereClause += ' AND fecha_hora >= ?';
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      whereClause += ' AND fecha_hora <= ?';
      // Sumamos 23h 59m 59s para incluir todo el día final en la búsqueda
      whereArgs.add(endDate.add(const Duration(hours: 23, minutes: 59, seconds: 59)).toIso8601String());
    }

    final List<Map<String, dynamic>> orderMaps = await db.query(
      'pedidos',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'fecha_hora DESC',
      limit: limit,
      offset: offset,
    );

    List<OrderModel> orders = [];
    for (var orderMap in orderMaps) {
      final id = orderMap['id'] as int;
      final List<Map<String, dynamic>> productMaps = await db.query(
        'detalle_productos',
        where: 'id_pedido = ?',
        whereArgs: [id],
      );
      
      String nombreProducto = '';
      int cantidad = 1;
      int precioUnitario = 0;
      int subtotal = 0;
      
      if (productMaps.isNotEmpty) {
        final prod = productMaps.first;
        nombreProducto = prod['nombre_producto'] ?? '';
        cantidad = prod['cantidad'] ?? 1;
        precioUnitario = prod['precio_unitario'] ?? 0;
        subtotal = prod['subtotal'] ?? 0;
      }
      final order = OrderModel.fromMap(
        orderMap, 
        nombreProducto: nombreProducto,
        cantidad: cantidad,
        precioUnitario: precioUnitario,
        subtotal: subtotal,
      );

      // Post-filtrado para excluir coincidencias que solo ocurren por el Código Postal
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        
        bool matchesOther = false;
        if (order.id.toString() == q) matchesOther = true;
        if (order.rutCliente.toLowerCase().startsWith(q)) matchesOther = true;
        if (order.nombreCliente.toLowerCase().contains(q)) matchesOther = true;
        if (order.correo.toLowerCase().contains(q)) matchesOther = true;
        if (order.fechaHora.toIso8601String().substring(0, 10).contains(q)) matchesOther = true;
        
        // Extraer la dirección SIN el CP
        // Formato típico: "Calle 123, CP: 12345, Santiago"
        final dirSinCP = order.direccion.replaceAll(RegExp(r'CP:\s*\d+'), '').toLowerCase();
        if (dirSinCP.contains(q)) matchesOther = true;
        
        if (!matchesOther) {
          // Si no coincide con nada más, entonces la única razón por la que SQL lo retornó 
          // fue porque la búsqueda coincidió con el código postal. Lo ignoramos.
          continue;
        }
      }

      orders.add(order);
    }
    
    return orders;
  }

  // Métodos para la limpieza de pedidos antiguos (revisión manual)
  Future<List<OrderModel>> getOldOrders() async {
    final oldOrderMaps = await _dbHelper.getOldOrders();
    final db = await _dbHelper.database;
    List<OrderModel> orders = [];
    
    for (var orderMap in oldOrderMaps) {
      final id = orderMap['id'] as int;
      final List<Map<String, dynamic>> productMaps = await db.query(
        'detalle_productos',
        where: 'id_pedido = ?',
        whereArgs: [id],
      );
      
      String nombreProducto = '';
      int cantidad = 1;
      int precioUnitario = 0;
      int subtotal = 0;
      
      if (productMaps.isNotEmpty) {
        final prod = productMaps.first;
        nombreProducto = prod['nombre_producto'] ?? '';
        cantidad = prod['cantidad'] ?? 1;
        precioUnitario = prod['precio_unitario'] ?? 0;
        subtotal = prod['subtotal'] ?? 0;
      }
      
      orders.add(OrderModel.fromMap(
        orderMap, 
        nombreProducto: nombreProducto,
        cantidad: cantidad,
        precioUnitario: precioUnitario,
        subtotal: subtotal,
      ));
    }
    return orders;
  }

  Future<void> deleteOrders(List<int> ids) async {
    await _dbHelper.deleteOrders(ids);
    OrderRepository.notifyChange();
  }
}
