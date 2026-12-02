import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';

/// Resultado de generar un respaldo.
///
/// Guarda la ruta del archivo generado y algunos datos de verificación
/// para poder informar al administrador qué se incluyó en la copia.
class ResultadoRespaldo {
  final String rutaArchivo; // Ruta temporal del archivo .db generado
  final String nombreArchivo; // Nombre sugerido para guardar el archivo
  final int totalPedidos; // Cantidad de pedidos incluidos
  final int totalAuditLogs; // Cantidad de registros de auditoría incluidos
  final bool integridadOk; // true si SQLite confirma que el archivo no está corrupto

  ResultadoRespaldo({
    required this.rutaArchivo,
    required this.nombreArchivo,
    required this.totalPedidos,
    required this.totalAuditLogs,
    required this.integridadOk,
  });
}

/// Servicio encargado de generar respaldos (backups) de la base de datos local.
///
/// IMPORTANTE: en esta aplicación toda la información operativa vive dentro de
/// un único archivo SQLite (`ego_database.db`). Ese archivo contiene:
///   - Pedidos                -> tabla `pedidos`
///   - Detalle de productos   -> tabla `detalle_productos`
///   - Histórico de auditoría -> tabla `audit_logs`
///   - Comprobantes generados -> columna `documento_base64` (PDF en base64)
///
/// Por eso, con exportar este único archivo `.db` se respalda absolutamente
/// todo el negocio, incluyendo los comprobantes. (Cumple HU13)
class BackupService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Genera un respaldo completo de la base de datos local y verifica que no
  /// tenga corrupción de datos.
  ///
  /// Devuelve un [ResultadoRespaldo] con la ruta del archivo temporal creado.
  Future<ResultadoRespaldo> crearRespaldo() async {
    // 1. Aseguramos que la base esté abierta e inicializada.
    final db = await _dbHelper.database;

    // 2. Forzamos a SQLite a volcar cualquier cambio pendiente (WAL) al
    //    archivo principal, para que la copia quede completa y consistente.
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');

    // 3. Construimos un nombre con fecha y hora para no sobrescribir respaldos
    //    anteriores. Ejemplo: respaldo_ego_2026-06-08_15-30-00.db
    final fecha = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final nombreArchivo = 'respaldo_ego_$fecha.db';
    final rutaRespaldo = join(await getDatabasesPath(), nombreArchivo);

    // 4. Copiamos el archivo .db completo (incluye pedidos, audit log y comprobantes).
    await File(db.path).copy(rutaRespaldo);

    // 5. Abrimos la copia y verificamos que se pueda leer sin corrupción.
    final verificacion = await _verificarRespaldo(rutaRespaldo);

    return ResultadoRespaldo(
      rutaArchivo: rutaRespaldo,
      nombreArchivo: nombreArchivo,
      totalPedidos: verificacion.totalPedidos,
      totalAuditLogs: verificacion.totalAuditLogs,
      integridadOk: verificacion.integridadOk,
    );
  }

  /// Abre el respaldo en modo SOLO LECTURA y comprueba que el archivo sea
  /// válido (sin corrupción) leyendo además los conteos de las tablas clave.
  Future<({int totalPedidos, int totalAuditLogs, bool integridadOk})>
  _verificarRespaldo(String ruta) async {
    Database? copia;
    try {
      copia = await openDatabase(ruta, readOnly: true);

      // PRAGMA integrity_check devuelve la palabra 'ok' cuando el archivo
      // está sano. Cualquier otro valor indicaría corrupción.
      final chequeo = await copia.rawQuery('PRAGMA integrity_check');
      final integridadOk =
          chequeo.isNotEmpty && chequeo.first.values.first == 'ok';

      // Contamos registros clave para informar al administrador.
      final totalPedidos =
          Sqflite.firstIntValue(
            await copia.rawQuery('SELECT COUNT(*) FROM pedidos'),
          ) ??
          0;
      final totalAuditLogs =
          Sqflite.firstIntValue(
            await copia.rawQuery('SELECT COUNT(*) FROM audit_logs'),
          ) ??
          0;

      return (
        totalPedidos: totalPedidos,
        totalAuditLogs: totalAuditLogs,
        integridadOk: integridadOk,
      );
    } finally {
      await copia?.close();
    }
  }

  /// Ejecuta un respaldo automático silencioso (sin UI) y mantiene 
  /// solo los últimos 30 días de respaldos.
  Future<void> ejecutarRespaldoAutomatico() async {
    try {
      final dbPath = await getDatabasesPath();
      final backupDir = Directory(join(dbPath, 'backups'));
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final backupFile = File(join(backupDir.path, 'backup_$today.db'));

      // Solo hacemos 1 respaldo al día
      if (!await backupFile.exists()) {
        final db = await _dbHelper.database;
        await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
        await File(db.path).copy(backupFile.path);
        print('Respaldo automático creado: ${backupFile.path}');
      }

      // Limpieza de respaldos mayores a 30 días
      final files = backupDir.listSync();
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      for (var file in files) {
        if (file is File && file.path.endsWith('.db')) {
          final stat = file.statSync();
          if (stat.modified.isBefore(thirtyDaysAgo)) {
            await file.delete();
            print('Respaldo antiguo eliminado: ${file.path}');
          }
        }
      }
    } catch (e) {
      print('Error en respaldo automático: $e');
    }
  }
}
