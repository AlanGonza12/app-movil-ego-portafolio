/// Representa un error o excepción capturada por el sistema. (HU17)
///
/// Cada registro guarda cuándo ocurrió el fallo, en qué módulo y el detalle
/// técnico, para que el administrador pueda revisarlo desde la app.
class ErrorLogModel {
  final int? id;
  final DateTime fechaHora; // Fecha y hora en que ocurrió el fallo
  final String modulo; // Módulo donde ocurrió (ej: 'Correo', 'API Transporte')
  final String descripcion; // Descripción técnica del error

  ErrorLogModel({
    this.id,
    required this.fechaHora,
    required this.modulo,
    required this.descripcion,
  });

  /// Convierte el modelo a un mapa para guardarlo en SQLite.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'fecha_hora': fechaHora.toIso8601String(),
      'modulo': modulo,
      'descripcion': descripcion,
    };
  }

  /// Crea un modelo a partir de una fila de la base de datos.
  factory ErrorLogModel.fromMap(Map<String, dynamic> map) {
    return ErrorLogModel(
      id: map['id'],
      fechaHora: DateTime.parse(map['fecha_hora']),
      modulo: map['modulo'] ?? 'Desconocido',
      descripcion: map['descripcion'] ?? '',
    );
  }
}
