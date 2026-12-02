import 'dart:convert';
import 'note_model.dart';
class OrderModel {
  final int? id;
  final String rutCliente;
  final String nombreCliente;
  final String correo;
  final String telefono;
  final String direccion;
  final DateTime fechaHora;
  final String metodoEntrega; // 'Retiro' | 'Despacho'
  final String estado; // 'Pendiente' | 'En preparación' | 'Listo para entrega' | 'Enviado' | 'Entregado' | 'Cerrado' | 'Cancelado'
  final int montoTotal;
  final int costoEnvio;
  final String notasInternas;

  // Integración con API de transporte (HU10)
  final double pesoKg;
  final String? trackingId;

  // Producto asociado (Asumimos 1 producto según el requerimiento de Nuevo Pedido)
  final String nombreProducto;
  final int cantidad;
  final int precioUnitario;
  final int subtotal;
  final String? documentoBase64;
  final String? motivoCancelacion;

  OrderModel({
    this.id,
    required String rutCliente,
    required String nombreCliente,
    required String correo,
    required String telefono,
    required String direccion,
    required this.fechaHora,
    required this.metodoEntrega,
    required this.estado,
    required this.montoTotal,
    required this.costoEnvio,
    required this.notasInternas,
    this.pesoKg = 0,
    this.trackingId,
    required String nombreProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
    this.documentoBase64,
    this.motivoCancelacion,
  })  : rutCliente = rutCliente.trim(),
        nombreCliente = nombreCliente.trim(),
        correo = correo.trim(),
        telefono = telefono.trim(),
        direccion = direccion.trim(),
        nombreProducto = nombreProducto.trim();

  // Getter para parsear notas JSON o convertir notas antiguas (texto plano)
  List<NoteModel> get parsedNotes {
    if (notasInternas.trim().isEmpty) return [];
    
    // Si parece un JSON Array, intentamos parsearlo
    if (notasInternas.trim().startsWith('[')) {
      try {
        final List<dynamic> decoded = json.decode(notasInternas);
        return decoded.map((item) => NoteModel.fromMap(item)).toList();
      } catch (e) {
        // Fallback en caso de error de parseo JSON
      }
    }

    // Si es texto plano antiguo, lo convertimos a un único NoteModel
    return [
      NoteModel(
        text: notasInternas,
        author: 'Sistema (Migrado)',
        date: fechaHora,
      )
    ];
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'rut_cliente': rutCliente,
      'nombre_cliente': nombreCliente,
      'correo': correo,
      'telefono': telefono,
      'direccion': direccion,
      'fecha_hora': fechaHora.toIso8601String(),
      'metodo_entrega': metodoEntrega,
      'estado': estado,
      'monto_total': montoTotal,
      'costo_envio': costoEnvio,
      'notas_internas': notasInternas,
      'peso_kg': pesoKg,
      'tracking_id': trackingId,
      'documento_base64': documentoBase64,
      'motivo_cancelacion': motivoCancelacion,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {String nombreProducto = '', int cantidad = 1, int precioUnitario = 0, int subtotal = 0}) {
    return OrderModel(
      id: map['id'],
      rutCliente: map['rut_cliente'] ?? '',
      nombreCliente: map['nombre_cliente'] ?? '',
      correo: map['correo'] ?? '',
      telefono: map['telefono'] ?? '',
      direccion: map['direccion'] ?? '',
      fechaHora: DateTime.parse(map['fecha_hora']),
      metodoEntrega: map['metodo_entrega'] ?? '',
      estado: map['estado'] ?? '',
      montoTotal: map['monto_total'] ?? 0,
      costoEnvio: map['costo_envio'] ?? 0,
      notasInternas: map['notas_internas'] ?? '',
      pesoKg: (map['peso_kg'] as num?)?.toDouble() ?? 0,
      trackingId: map['tracking_id'],
      nombreProducto: nombreProducto,
      cantidad: cantidad,
      precioUnitario: precioUnitario,
      subtotal: subtotal,
      documentoBase64: map['documento_base64'],
      motivoCancelacion: map['motivo_cancelacion'],
    );
  }
}
