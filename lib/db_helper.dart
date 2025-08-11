import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'entradas.db');

    return await openDatabase(
      path,
      version: 2, 
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE dias(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT,
            finalizado INTEGER DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE pedidos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dia_id INTEGER,
            nombre TEXT,
            producto TEXT,
            domicilio REAL,
            total REAL,
            pagado_en TEXT,
            FOREIGN KEY(dia_id) REFERENCES dias(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE salidas_dias(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT,
            finalizado INTEGER DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE salidas_gastos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dia_id INTEGER,
            concepto TEXT,
            total REAL,
            FOREIGN KEY(dia_id) REFERENCES salidas_dias(id)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS salidas_dias(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              fecha TEXT,
              finalizado INTEGER DEFAULT 0
            )
          ''');

          await db.execute('''
            CREATE TABLE IF NOT EXISTS salidas_gastos(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              dia_id INTEGER,
              concepto TEXT,
              total REAL,
              FOREIGN KEY(dia_id) REFERENCES salidas_dias(id)
            )
          ''');
        }
      },
    );
  }

  Future<int> insertarDia(String fecha) async {
    final db = await database;
    return await db.insert("dias", {"fecha": fecha, "finalizado": 0});
  }

  Future<int> insertarPedido(Map<String, dynamic> pedido) async {
    final db = await database;
    return await db.insert("pedidos", pedido);
  }

  Future<List<Map<String, dynamic>>> obtenerDias() async {
    final db = await database;
    return await db.query("dias", orderBy: "id DESC");
  }

  Future<List<Map<String, dynamic>>> obtenerPedidosPorDia(int diaId) async {
    final db = await database;
    return await db.query("pedidos", where: "dia_id = ?", whereArgs: [diaId]);
  }

  Future<void> marcarDiaFinalizado(int diaId) async {
    final db = await database;
    await db.update(
      "dias",
      {"finalizado": 1},
      where: "id = ?",
      whereArgs: [diaId],
    );
  }

  Future<int> insertarDiaSalida(String fecha) async {
    final db = await database;
    return await db.insert("salidas_dias", {"fecha": fecha, "finalizado": 0});
  }

  Future<int> insertarGastoSalida(int diaId, String concepto, double total) async {
    final db = await database;
    return await db.insert("salidas_gastos", {
      "dia_id": diaId,
      "concepto": concepto,
      "total": total
    });
  }

  Future<List<Map<String, dynamic>>> obtenerDiasSalidas() async {
    final db = await database;
    return await db.query("salidas_dias", orderBy: "id DESC");
  }

  Future<List<Map<String, dynamic>>> obtenerGastosPorDiaSalida(int diaId) async {
    final db = await database;
    return await db.query("salidas_gastos", where: "dia_id = ?", whereArgs: [diaId]);
  }

  Future<void> marcarDiaSalidaFinalizado(int diaId) async {
    final db = await database;
    await db.update(
      "salidas_dias",
      {"finalizado": 1},
      where: "id = ?",
      whereArgs: [diaId],
    );
  }
}
