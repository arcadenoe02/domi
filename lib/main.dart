import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'datos/repositorio.dart';
import 'logica/tarifa.dart';
import 'negocio/acceso.dart';
import 'negocio/mapa.dart';
import 'negocio/pedidos.dart';
import 'socio/acceso_socio.dart';
import 'socio/inicio_socio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!modoDemo) await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const DomiApp());
}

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
              const SizedBox(height: 32),
              FilledButton.icon(
                key: const Key('soy_negocio'),
                icon: const Icon(Icons.storefront),
                label: Text(modoDemo ? 'Probar la app del negocio (demo)' : 'Soy negocio: pedir domicilio'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => modoDemo ? PedidosNegocioPage(repo: RepositorioDemo()) : const AccesoNegocio(),
                )),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('soy_socio'),
                icon: const Icon(Icons.electric_scooter),
                label: Text(modoDemo ? 'Probar la app del socio (demo)' : 'Soy socio domiciliario'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => modoDemo
                      ? InicioSocioPage(repo: RepositorioSocioDemo(), usarGps: false)
                      : const AccesoSocio(),
                )),
              ),
              if (modoDemo) ...[
                const SizedBox(height: 16),
                Text('Modo demostración: publica un domicilio como negocio y llévalo como socio. '
                    'Los datos se borran al recargar la página.', style: t.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
