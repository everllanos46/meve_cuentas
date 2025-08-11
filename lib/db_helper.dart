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
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE dias(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha TEXT,
            fechaSinFormato TEXT,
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
            fechaSinFormato TEXT,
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

        await db.execute('''
          CREATE TABLE cuentas(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            efectivo REAL,
            transferencias REAL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 5) {
          try {
            await db.execute(
              'ALTER TABLE dias ADD COLUMN fechaSinFormato TEXT;',
            );
          } catch (e) {
            print('Error agregando fechaSinFormato en dias: $e');
          }
          try {
            await db.execute(
              'ALTER TABLE salidas_dias ADD COLUMN fechaSinFormato TEXT;',
            );
          } catch (e) {
            print('Error agregando fechaSinFormato en salidas_dias: $e');
          }
        }
      },
    );
  }

  Future<int> insertarDia(String fecha, String fechaSinFormateo) async {
    final db = await database;
    return await db.insert("dias", {
      "fecha": fecha,
      "finalizado": 0,
      "fechaSinFormato": fechaSinFormateo,
    });
  }

  Future<int> insertarPedido(Map<String, dynamic> pedido) async {
    final db = await database;
    return await db.insert("pedidos", pedido);
  }

  Future<List<Map<String, dynamic>>> obtenerDias() async {
    final db = await database;
    final resultados = await db.query("dias", orderBy: "fecha DESC");
    return resultados.map((fila) {
      final fechaStr = fila['fecha'] as String;
      return {
        ...fila,
        'fecha': fechaStr,
      };
    }).toList();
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

  Future<int> insertarDiaSalida(String fecha, String fechaSinFormateo) async {
    final db = await database;
    return await db.insert("salidas_dias", {
      "fecha": fecha,
      "finalizado": 0,
      "fechaSinFormato": fechaSinFormateo,
    });
  }

  Future<int> insertarGastoSalida(
    int diaId,
    String concepto,
    double total,
  ) async {
    final db = await database;
    return await db.insert("salidas_gastos", {
      "dia_id": diaId,
      "concepto": concepto,
      "total": total,
    });
  }

  Future<List<Map<String, dynamic>>> obtenerDiasSalidas() async {
    final db = await database;
    return await db.query("salidas_dias", orderBy: "id DESC");
  }

  Future<List<Map<String, dynamic>>> obtenerGastosPorDiaSalida(
    int diaId,
  ) async {
    final db = await database;
    return await db.query(
      "salidas_gastos",
      where: "dia_id = ?",
      whereArgs: [diaId],
    );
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

  Future<void> configurarCuentas(double efectivo, double transferencias) async {
    final db = await database;
    final cuentas = await db.query("cuentas");
    if (cuentas.isEmpty) {
      await db.insert("cuentas", {
        "efectivo": efectivo,
        "transferencias": transferencias,
      });
    } else {
      await db.update(
        "cuentas",
        {"efectivo": efectivo, "transferencias": transferencias},
        where: "id = ?",
        whereArgs: [cuentas.first["id"]],
      );
    }
  }

  Future<Map<String, dynamic>?> obtenerCuentas() async {
    final db = await database;
    final cuentas = await db.query("cuentas", limit: 1);
    if (cuentas.isEmpty) return null;
    return cuentas.first;
  }

  Future<double> obtenerEfectivoActual() async {
    final cuentas = await obtenerCuentas();
    return (cuentas?["efectivo"] ?? 0).toDouble();
  }

  Future<double> obtenerTransferenciasActual() async {
    final cuentas = await obtenerCuentas();
    return (cuentas?["transferencias"] ?? 0).toDouble();
  }

  Future<double> obtenerGananciaTotal() async {
    final resumen = await obtenerResumenMensual();
    return resumen.fold<double>(
      0.0,
      (total, mes) => total + ((mes['ganancia'] ?? 0) as num).toDouble(),
    );
  }

  Future<List<Map<String, dynamic>>> obtenerCuentass() async {
    final db = await database;
    final cuentas = await db.query("cuentas");
    if (cuentas.isEmpty) return [];

    return [
      {'nombre': 'Efectivo', 'saldo': cuentas.first['efectivo'] ?? 0.0},
      {
        'nombre': 'Transferencias',
        'saldo': cuentas.first['transferencias'] ?? 0.0,
      },
    ];
  }

  Future<void> guardarEfectivoInicial(double efectivo) async {
    final db = await database;
    final cuentas = await db.query("cuentas");
    if (cuentas.isEmpty) {
      await db.insert("cuentas", {"efectivo": efectivo, "transferencias": 0});
    } else {
      await db.update(
        "cuentas",
        {"efectivo": efectivo},
        where: "id = ?",
        whereArgs: [cuentas.first["id"]],
      );
    }
  }

  Future<void> guardarTransferenciaInicial(double transferencia) async {
    final db = await database;
    final cuentas = await db.query("cuentas");
    if (cuentas.isEmpty) {
      await db.insert("cuentas", {
        "efectivo": 0,
        "transferencias": transferencia,
      });
    } else {
      await db.update(
        "cuentas",
        {"transferencias": transferencia},
        where: "id = ?",
        whereArgs: [cuentas.first["id"]],
      );
    }
  }

  Future<List<Map<String, dynamic>>> obtenerResumenMensual() async {
    final db = await database;
    final result = await db.rawQuery('''
    WITH meses AS (
      SELECT DISTINCT substr(fecha, instr(fecha, 'de ') + 3) AS mes FROM dias
      UNION
      SELECT DISTINCT substr(fecha, instr(fecha, 'de ') + 3) AS mes FROM salidas_dias
    )
    SELECT 
      meses.mes,
      COALESCE((
        SELECT SUM(p.total)
        FROM pedidos p
        JOIN dias d ON p.dia_id = d.id
        WHERE substr(d.fecha, instr(d.fecha, 'de ') + 3) = meses.mes
      ), 0) AS ventas,
      COALESCE((
        SELECT SUM(sg.total)
        FROM salidas_gastos sg
        JOIN salidas_dias sd ON sg.dia_id = sd.id
        WHERE substr(sd.fecha, instr(sd.fecha, 'de ') + 3) = meses.mes
      ), 0) AS gastos
    FROM meses
    ORDER BY 
      CASE meses.mes
        WHEN 'enero' THEN 1
        WHEN 'febrero' THEN 2
        WHEN 'marzo' THEN 3
        WHEN 'abril' THEN 4
        WHEN 'mayo' THEN 5
        WHEN 'junio' THEN 6
        WHEN 'julio' THEN 7
        WHEN 'agosto' THEN 8
        WHEN 'septiembre' THEN 9
        WHEN 'octubre' THEN 10
        WHEN 'noviembre' THEN 11
        WHEN 'diciembre' THEN 12
        ELSE 13
      END;
  ''');

    return result.map((fila) {
      final ventas = (fila['ventas'] ?? 0) as num;
      final gastos = (fila['gastos'] ?? 0) as num;
      return {
        'mes': fila['mes'] ?? 'Mes desconocido',
        'ventas': ventas.toDouble(),
        'gastos': gastos.toDouble(),
        'ganancia': (ventas - gastos).toDouble(),
      };
    }).toList();
  }

  Future<Map<String, double>> obtenerTotalesPorMetodoPagoYGastos() async {
    final db = await database;

    final resultado = await db.rawQuery('''
    SELECT 
      SUM(CASE WHEN p.pagado_en = 'Efectivo' THEN p.total ELSE 0 END) AS total_efectivo,
      SUM(CASE WHEN p.pagado_en = 'Transferencia' THEN p.total ELSE 0 END) AS total_transferencia,
      (SELECT COALESCE(SUM(sg.total), 0) FROM salidas_gastos sg) AS total_gastos
    FROM pedidos p;
  ''');

    if (resultado.isNotEmpty) {
      final fila = resultado.first;
      final ventasEfectivo = ((fila['total_efectivo'] ?? 0) as num).toDouble();
      final ventasTransferencias = ((fila['total_transferencia'] ?? 0) as num)
          .toDouble();
      final gastos = ((fila['total_gastos'] ?? 0) as num).toDouble();

      return {
        'efectivo': ventasEfectivo.toDouble(),
        'transferencia': ventasTransferencias.toDouble(),
      };
    } else {
      return {'efectivo': 0, 'transferencia': 0, 'gastos': 0};
    }
  }
}
