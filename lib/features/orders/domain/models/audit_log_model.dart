class AuditLogModel {
  final int? id;
  final int idPedido;
  final String usuarioResponsable;
  final String campoModificado;
  final String valorAnterior;
  final String valorNuevo;
  final DateTime fechaHora;

  AuditLogModel({
    this.id,
    required this.idPedido,
    required this.usuarioResponsable,
    required this.campoModificado,
    required this.valorAnterior,
    required this.valorNuevo,
    required this.fechaHora,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id_log': id,
      'id_pedido': idPedido,
      'usuario_responsable': usuarioResponsable,
      'campo_modificado': campoModificado,
      'valor_anterior': valorAnterior,
      'valor_nuevo': valorNuevo,
      'fecha_hora': fechaHora.toIso8601String(),
    };
  }

  factory AuditLogModel.fromMap(Map<String, dynamic> map) {
    return AuditLogModel(
      id: map['id_log'] ?? map['id'],
      idPedido: map['id_pedido'],
      usuarioResponsable: map['usuario_responsable'],
      campoModificado: map['campo_modificado'],
      valorAnterior: map['valor_anterior'],
      valorNuevo: map['valor_nuevo'],
      fechaHora: DateTime.parse(map['fecha_hora']),
    );
  }
}
