import 'package:flutter/material.dart';
import 'db_helper.dart';

class PantallaCuentas extends StatefulWidget {
  const PantallaCuentas({Key? key}) : super(key: key);

  @override
  State<PantallaCuentas> createState() => _PantallaCuentasState();
}

class _PantallaCuentasState extends State<PantallaCuentas> {
  List<Map<String, dynamic>> cuentas = [];
  double efectivoActual = 0.0;
  double transferenciasActual = 0.0;
  double totalGanancia = 0.0;
  Map<String, double> totalVentas = {};

  List<Map<String, dynamic>> resumenMensual = [];

  final TextEditingController _efectivoInicialController =
      TextEditingController();
  final TextEditingController _transferenciaInicialController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final listaCuentas = await DBHelper().obtenerCuentass();
    final efectivo = await DBHelper().obtenerEfectivoActual();
    final transferencias = await DBHelper().obtenerTransferenciasActual();
    final total = await DBHelper().obtenerGananciaTotal();
    final resumen = await DBHelper()
        .obtenerResumenMensual(); 
    final totalVentasYResumen = await DBHelper()
        .obtenerTotalesPorMetodoPagoYGastos();
    setState(() {
      cuentas = listaCuentas;
      efectivoActual = efectivo;
      transferenciasActual = transferencias;
      totalGanancia = total;
      resumenMensual = resumen;
      totalVentas = totalVentasYResumen;
      _efectivoInicialController.text = efectivoActual.toStringAsFixed(2);
      _transferenciaInicialController.text = transferenciasActual
          .toStringAsFixed(2);
    });
  }

  Future<void> _guardarIniciales() async {
    final efectivo = double.tryParse(_efectivoInicialController.text) ?? 0.0;
    final transferencia =
        double.tryParse(_transferenciaInicialController.text) ?? 0.0;

    await DBHelper().guardarEfectivoInicial(efectivo);
    await DBHelper().guardarTransferenciaInicial(transferencia);

    await _cargarDatos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cuentas")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _efectivoInicialController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Efectivo Inicial",
                prefixText: "\$",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _transferenciaInicialController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Transferencia Inicial",
                prefixText: "\$",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _guardarIniciales,
              child: const Text("Guardar valores iniciales"),
            ),
            const SizedBox(height: 20),

            Text(
              "💵 Efectivo actual: \$${efectivoActual + (totalVentas['efectivo'] ?? 0)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              "🏦 Transferencias actuales: \$${transferenciasActual+ (totalVentas['transferencia'] ?? 0)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              "📈 Ganancia Total: \$${totalGanancia.toStringAsFixed(2)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Resumen mensual
            const Text(
              "Resumen mensual:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: resumenMensual.length,
                itemBuilder: (context, index) {
                  final mes = resumenMensual[index];
                  return Card(
                    child: ListTile(
                      title: Text(mes['mes'] ?? 'Mes desconocido'),
                      subtitle: Text(
                        "Vendido: \$${(mes['ventas'] ?? 0).toStringAsFixed(2)}\n"
                        "Gastado: \$${(mes['gastos'] ?? 0).toStringAsFixed(2)}\n"
                        "Ganancia: \$${(mes['ganancia'] ?? 0).toStringAsFixed(2)}",
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
