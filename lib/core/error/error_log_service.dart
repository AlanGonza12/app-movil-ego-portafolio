import 'package:flutter/foundation.dart';
import '../network/database_helper.dart';
import 'error_log_model.dart';

/// Servicio que registra y consulta los errores críticos del sistema. (HU17)
///
/// Persiste las excepciones en la tabla local `error_logs`, para que el
/// administrador pueda revisarlas desde la app sin depender de herramientas
/// de desarrollo externas (RNF20).
class ErrorLogService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Guarda un error en la base de datos local.
  ///
  /// [modulo]: parte del sistema donde ocurrió el fallo
  ///           (ej: 'Correo', 'API Transporte').
  /// [descripcion]: detalle técnico de la excepción.
  ///
  /// El registro NUNCA interrumpe el flujo de la app: si el guardado falla,
  /// solo se informa por consola.
  Future<void> registrarError({
    required String modulo,
    required String descripcion,
  }) async {
    try {
      final db = await _dbHelper.database;
      final error = ErrorLogModel(
        fechaHora: DateTime.now(),
        modulo: modulo,
        descripcion: descripcion,
      );
      await db.insert('error_logs', error.toMap());
      debugPrint('[ERROR LOG] ($modulo) $descripcion');
    } catch (e) {
      debugPrint('No se pudo registrar el error en la base local: $e');
    }
  }

  /// Devuelve todos los errores registrados, del más reciente al más antiguo.
  Future<List<ErrorLogModel>> obtenerErrores() async {
    final db = await _dbHelper.database;
    final maps = await db.query('error_logs', orderBy: 'fecha_hora DESC');
    return maps.map((map) => ErrorLogModel.fromMap(map)).toList();
  }

  /// Borra todos los errores del log (una vez revisados por el administrador).
  Future<void> limpiarErrores() async {
    final db = await _dbHelper.database;
    await db.delete('error_logs');
  }
}
