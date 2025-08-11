import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db_helper.dart';

class SalidasPage extends StatefulWidget {
  const SalidasPage({Key? key}) : super(key: key);

  @override
  State<SalidasPage> createState() => _SalidasPageState();
}

class _SalidasPageState extends State<SalidasPage> {
  final DBHelper _dbHelper = DBHelper();

  List<Map<String, dynamic>> dias = [];
  Map<int, List<Map<String, dynamic>>> gastosPorDia = {};

  @override
  void initState() {
    super.initState();
    _cargarDias();
  }

  Future<void> _cargarDias() async {
    final listaDias = await _dbHelper.obtenerDiasSalidas();
    final Map<int, List<Map<String, dynamic>>> gastosTemp = {};

    for (var dia in listaDias) {
      final gastos = await _dbHelper.obtenerGastosPorDiaSalida(dia["id"]);
      gastosTemp[dia["id"]] = gastos;
    }

    setState(() {
      dias = listaDias;
      gastosPorDia = gastosTemp;
    });
  }

  void _agregarDia() async {
    final DateTime? fechaSeleccionada = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale("es", "ES"),
    );

    if (fechaSeleccionada != null) {
      final fechaFormateada = DateFormat("EEEE dd 'de' MMMM", "es_ES").format(fechaSeleccionada);
      final fechaISO = fechaSeleccionada.toIso8601String().substring(0, 10); 
      await _dbHelper.insertarDiaSalida(fechaFormateada, fechaISO);
      _cargarDias();
    }
  }

  void _agregarGasto(int diaId) async {
    final conceptoController = TextEditingController();
    final totalController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Agregar Gasto"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: conceptoController,
              decoration: const InputDecoration(labelText: "Concepto"),
            ),
            TextField(
              controller: totalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Total"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () async {
              if (conceptoController.text.isNotEmpty && totalController.text.isNotEmpty) {
                final total = double.tryParse(totalController.text) ?? 0;
                await _dbHelper.insertarGastoSalida(diaId, conceptoController.text, total);
                Navigator.pop(context);
                _cargarDias();
              }
            },
            child: const Text("Guardar"),
          ),
        ],
      ),
    );
  }

  void _finalizarDia(int diaId) async {
    await _dbHelper.marcarDiaSalidaFinalizado(diaId);
    _cargarDias();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _agregarDia,
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: dias.length,
        itemBuilder: (context, index) {
          final dia = dias[index];
          final gastos = gastosPorDia[dia["id"]] ?? [];

          final totalDelDia = gastos.fold<double>(0, (sum, g) => sum + (g["total"] ?? 0));

          return Card(
            margin: const EdgeInsets.all(8),
            child: ExpansionTile(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(dia["fecha"], style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("Total: \$${totalDelDia.toStringAsFixed(2)}",
                      style: const TextStyle(color: Colors.red)),
                ],
              ),
              children: [
                ...gastos.map((g) => ListTile(
                      title: Text(g["concepto"]),
                      trailing: Text("\$${g["total"].toStringAsFixed(2)}"),
                    )),
                if (dia["finalizado"] == 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text("Agregar Gasto"),
                        onPressed: () => _agregarGasto(dia["id"]),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text("Finalizar Día"),
                        onPressed: () => _finalizarDia(dia["id"]),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
