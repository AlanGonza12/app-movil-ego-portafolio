import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'ego_database.db');
    return await openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabla Pedidos (HU12)
    await db.execute('''
      CREATE TABLE pedidos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rut_cliente TEXT,
        nombre_cliente TEXT,
        correo TEXT,
        telefono TEXT,
        direccion TEXT,
        fecha_hora TEXT,
        metodo_entrega TEXT,
        estado TEXT,
        monto_total INTEGER,
        costo_envio INTEGER,
        notas_internas TEXT,
        peso_kg REAL,
        tracking_id TEXT,
        documento_base64 TEXT,
        motivo_cancelacion TEXT
      )
    ''');

    // Tabla Detalle Productos (HU12)
    await db.execute('''
      CREATE TABLE detalle_productos (
        id_pedido INTEGER,
        nombre_producto TEXT,
        cantidad INTEGER,
        precio_unitario INTEGER,
        subtotal INTEGER,
        FOREIGN KEY (id_pedido) REFERENCES pedidos (id) ON DELETE CASCADE
      )
    ''');

    // Tabla Audit Logs (HU12 & HU2)
    await db.execute('''
      CREATE TABLE audit_logs (
        id_log INTEGER PRIMARY KEY AUTOINCREMENT,
        id_pedido INTEGER,
        usuario_responsable TEXT,
        campo_modificado TEXT,
        valor_anterior TEXT,
        valor_nuevo TEXT,
        fecha_hora TEXT
      )
    ''');

    // Tabla Logs de Errores (HU17): excepciones y fallos del sistema.
    await db.execute('''
      CREATE TABLE error_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha_hora TEXT,
        modulo TEXT,
        descripcion TEXT
      )
    ''');
  }

  // Migración: columnas de tracking (v2) y documentos (v3)
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE pedidos ADD COLUMN peso_kg REAL');
      await db.execute('ALTER TABLE pedidos ADD COLUMN tracking_id TEXT');
    }
    if (oldVersion < 4) {
      // Intentamos agregar la columna. Si ya existe (porque se creó en V3), atrapamos el error para que no falle.
      try {
        await db.execute(
          'ALTER TABLE pedidos ADD COLUMN documento_base64 TEXT',
        );
      } catch (e) {
        print('La columna documento_base64 ya existe');
      }
    }
    if (oldVersion < 5) {
      // HU17: tabla para registrar las excepciones y fallos del sistema.
      await db.execute('''
        CREATE TABLE IF NOT EXISTS error_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          fecha_hora TEXT,
          modulo TEXT,
          descripcion TEXT
        )
      ''');
    }
    if (oldVersion < 6) {
      try {
        await db.execute(
          'ALTER TABLE pedidos ADD COLUMN motivo_cancelacion TEXT',
        );
      } catch (e) {
        print('La columna motivo_cancelacion ya existe');
      }
    }
  }

  // Obtener pedidos con más de 24 horas (para revisión manual)
  Future<List<Map<String, dynamic>>> getOldOrders() async {
    final db = await database;
    final String yesterday = DateTime.now()
        .subtract(const Duration(hours: 24))
        .toIso8601String();

    return await db.query(
      'pedidos',
      where: 'fecha_hora < ?',
      whereArgs: [yesterday],
    );
  }

  // Eliminar pedidos manualmente
  Future<int> deleteOrders(List<int> ids) async {
    if (ids.isEmpty) return 0;
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(',');

    int deleted = await db.delete(
      'pedidos',
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );

    return deleted;
  }
}
