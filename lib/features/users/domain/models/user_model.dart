import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String email;
  final String rol;
  final String uid;
  final bool activo;
  final String? nombre;
  final String? apellido;
  final String? rut;
  final String? telefono;
  final DateTime? fechaCreacion;

  UserModel({
    required this.email,
    required this.rol,
    required this.uid,
    required this.activo,
    this.nombre,
    this.apellido,
    this.rut,
    this.telefono,
    this.fechaCreacion,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      email: map['email'] ?? '',
      rol: map['rol'] ?? 'Trabajador',
      uid: map['uid'] ?? '',
      activo: map['activo'] ?? true,
      nombre: map['nombre'],
      apellido: map['apellido'],
      rut: map['rut'],
      telefono: map['telefono'],
      fechaCreacion: map['fecha_creacion'] != null && map['fecha_creacion'] is Timestamp
          ? (map['fecha_creacion'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'rol': rol,
      'uid': uid,
      'activo': activo,
      'nombre': nombre,
      'apellido': apellido,
      'rut': rut,
      'telefono': telefono,
    };
  }
}
