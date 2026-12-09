import 'package:flutter/material.dart';
import 'logica/tarifa.dart';

void main() => runApp(const DomiApp());

const verdeDomi = Color(0xFF1B8A5A);

class DomiApp extends StatelessWidget {
  const DomiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Domi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: verdeDomi, useMaterial3: true),
      home: const InicioPage(),
    );
  }
}

class InicioPage extends StatefulWidget {
  const InicioPage({super.key});
  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  double metros = 1500;

  @override
  Widget build(BuildContext context) {
    final tarifa = calcularTarifa(metros.round());
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Domi'), backgroundColor: verdeDomi, foregroundColor: Colors.white),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text('Domicilios eco en patineta eléctrica', style: t.headlineSmall),
              const SizedBox(height: 8),
              Text('San José del Guaviare · Piloto', style: t.bodyMedium),
              const SizedBox(height: 32),
              Text('¿Cuánto cuesta tu domicilio?', style: t.titleMedium),
              Slider(
                value: metros, min: 0, max: 6000, divisions: 60,
                label: '${metros.round()} m',
                onChanged: (v) => setState(() => metros = v),
              ),
              Text('Distancia: ${metros.round()} metros', style: t.bodyLarge),
              const SizedBox(height: 8),
              Text(pesos(tarifa), key: const Key('tarifa'), style: t.displaySmall?.copyWith(color: verdeDomi)),
              const SizedBox(height: 8),
              Text('\$3.000 + \$0,80 por metro. Pago en línea, sin efectivo.', style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
