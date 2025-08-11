import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:meve_cuentas/entradaspage.dart';
import 'package:meve_cuentas/salidaspage.dart';

void main() {
  runApp(const MiApp());
}

class MiApp extends StatelessWidget {
  const MiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Menú Lateral Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      // 🔹 Soporte para idiomas
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'), // Español
        Locale('en', 'US'), // Inglés (opcional)
      ],
      home: const PaginaPrincipal(),
    );
  }
}

class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({super.key});

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

class _PaginaPrincipalState extends State<PaginaPrincipal> {
  String _paginaActual = "Entradas";

  Widget _getPagina() {
    switch (_paginaActual) {
      case "Entradas":
        return const EntradasPage();
      case "Salidas":
        return const SalidasPage();
      case "Cuentas":
        return const Center(child: Text("Página de Cuentas", style: TextStyle(fontSize: 22)));
      default:
        return const Center(child: Text("Página no encontrada", style: TextStyle(fontSize: 22)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_paginaActual),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue),
              child: Text(
                'Menú de Opciones',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.arrow_circle_down),
              title: const Text('Entradas'),
              onTap: () {
                setState(() => _paginaActual = "Entradas");
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_circle_up),
              title: const Text('Salidas'),
              onTap: () {
                setState(() => _paginaActual = "Salidas");
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Cuentas'),
              onTap: () {
                setState(() => _paginaActual = "Cuentas");
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      body: _getPagina(),
    );
  }
}
