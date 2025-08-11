import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db_helper.dart';

class EntradasPage extends StatefulWidget {
  const EntradasPage({super.key});

  @override
  State<EntradasPage> createState() => _EntradasPageState();
}

class _EntradasPageState extends State<EntradasPage> {
  List<Map<String, dynamic>> _dias = [];
  Map<int, List<Map<String, dynamic>>> _pedidosPorDia = {};
  DateTime _fechaSeleccionada = DateTime.now();

  @override
  void initState() {
    super.initState();
    _cargarDias();
  }

  Future<void> _cargarDias() async {
    final dias = await DBHelper().obtenerDias();
    _pedidosPorDia.clear();

    for (var dia in dias) {
      final pedidos = await DBHelper().obtenerPedidosPorDia(dia["id"]);
      _pedidosPorDia[dia["id"]] = pedidos;
    }

    setState(() {
      _dias = dias;
    });
  }

  Future<void> _agregarDia() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale("es", "ES"),
    );

    if (fecha != null) {
      final fechaStr = DateFormat("EEEE dd 'de' MMMM", "es_ES").format(fecha);
      final fechaISO = fecha.toIso8601String().substring(0, 10); // yyyy-MM-dd
      print("----------------------------------");
      print(fechaISO);
      print(fechaStr);
      print("----------------------------------");
      await DBHelper().insertarDia(fechaStr, fechaISO);
      _cargarDias();
    }
  }

  DateTime parseFechaPersonalizada(String fechaTexto) {
    final partes = fechaTexto.split(' ');

    final dia = int.tryParse(partes[1]) ?? 1;

    final meses = {
      'enero': 1,
      'febrero': 2,
      'marzo': 3,
      'abril': 4,
      'mayo': 5,
      'junio': 6,
      'julio': 7,
      'agosto': 8,
      'septiembre': 9,
      'octubre': 10,
      'noviembre': 11,
      'diciembre': 12,
    };

    final mes = meses[partes[3].toLowerCase()] ?? 1;

    // Para el año puedes poner uno fijo si no lo tienes guardado
    final anio = DateTime.now().year;

    return DateTime(anio, mes, dia);
  }

  Future<void> _agregarPedido(int diaId) async {
  final nombreCtrl = TextEditingController();
  final productoCtrl = TextEditingController();
  final domicilioCtrl = TextEditingController();
  final totalCtrl = TextEditingController();
  String pagadoEn = "Efectivo";

  await showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, setStateDialog) => AlertDialog(
        title: const Text("Agregar Pedido"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: "Nombre"),
              ),
              TextField(
                controller: productoCtrl,
                decoration: const InputDecoration(labelText: "Producto"),
              ),
              TextField(
                controller: domicilioCtrl,
                decoration: const InputDecoration(labelText: "Domicilio"),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: totalCtrl,
                decoration: const InputDecoration(labelText: "Total"),
                keyboardType: TextInputType.number,
              ),
              DropdownButton<String>(
                value: pagadoEn,
                items: ["Efectivo", "Transferencia"]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setStateDialog(() {
                      pagadoEn = v;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () async {
              await DBHelper().insertarPedido({
                "dia_id": diaId,
                "nombre": nombreCtrl.text,
                "producto": productoCtrl.text,
                "domicilio": double.tryParse(domicilioCtrl.text) ?? 0,
                "total": double.tryParse(totalCtrl.text) ?? 0,
                "pagado_en": pagadoEn,
              });
              Navigator.pop(context);
              _cargarDias();
            },
            child: const Text("Agregar"),
          ),
        ],
      ),
    ),
  );
}

  Future<void> _finalizarDia(int diaId) async {
    await DBHelper().marcarDiaFinalizado(diaId);
    _cargarDias();
  }

  double _calcularTotalDia(int diaId) {
    final pedidos = _pedidosPorDia[diaId] ?? [];
    double total = 0;
    for (var p in pedidos) {
      total += (p["total"] ?? 0) - (p["domicilio"] ?? 0);
    }
    return total;
  }

  double _calcularTotalDiaSinDomi(int diaId) {
    final pedidos = _pedidosPorDia[diaId] ?? [];
    double total = 0;
    for (var p in pedidos) {
      total += (p["total"] ?? 0);
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          ElevatedButton(
            onPressed: _agregarDia,
            child: const Text("Agregar Día"),
          ),
          for (var dia in _dias)
            Card(
              margin: const EdgeInsets.all(8),
              child: ExpansionTile(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${dia['fecha']}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Total del día: \$${_calcularTotalDia(dia['id']).toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "Total del día sin domi: \$${_calcularTotalDiaSinDomi(dia['id']).toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color.fromARGB(255, 255, 51, 0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                children: [
                  if (dia["finalizado"] == 0)
                    ElevatedButton(
                      onPressed: () => _agregarPedido(dia["id"]),
                      child: const Text("Agregar Pedido"),
                    ),
                  ...?_pedidosPorDia[dia["id"]]?.map(
                    (pedido) => ListTile(
                      title: Text(
                        "${pedido['nombre']} - ${pedido['producto']}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        "Total: \$${pedido['total']} | Domicilio: \$${pedido['domicilio']} | Pago: ${pedido['pagado_en']}",
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  if (dia["finalizado"] == 0)
                    ElevatedButton(
                      onPressed: () => _finalizarDia(dia["id"]),
                      child: const Text("Finalizar Día"),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
