import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'tema.dart';
import 'datos/repositorio.dart';
import 'demo/demo_page.dart';
import 'logica/tarifa.dart';
import 'admin/acceso_admin.dart';
import 'carne/carne.dart';
import 'admin/panel.dart';
import 'cliente/seguimiento.dart';
import 'negocio/acceso.dart';
import 'suave/estilo_suave.dart';
import 'suave/negocio_suave.dart';
import 'socio/acceso_socio.dart';
import 'suave/socio_suave.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!modoDemo) await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
  runApp(const DomiApp());
}

class DomiApp extends StatelessWidget {
  const DomiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final inicio = _paginaInicial(); // decide si es la demo antes de elegir el tema
    return MaterialApp(
      title: 'Domi',
      debugShowCheckedModeBanner: false,
      theme: temaNuevo(),
      home: inicio,
    );
  }
}

/// `/demo` abre la demostración por papeles; `/seguir/TOKEN` abre el seguimiento del cliente final; cualquier otra ruta, el inicio.
Widget _paginaInicial() {
  final partes = Uri.base.pathSegments.where((p) => p.isNotEmpty).toList();
  if (partes.isNotEmpty && partes[0] == 'demo') {
    demoForzado = true; // nunca usa la base real
    return const DemoPage();
  }
  if (partes.length == 2 && partes[0] == 'carne') {
    final demo = partes[1] == RepositorioCarneDemo.tokenDemo;
    if (demo) demoForzado = true;
    return VerificarCarnePage(token: partes[1],
        repo: modoDemo ? RepositorioCarneDemo() : RepositorioCarneSupabase());
  }
  if (partes.length == 2 && partes[0] == 'seguir') {
    return SeguimientoPage(
      token: partes[1],
      repo: modoDemo ? RepositorioSeguimientoDemo() : RepositorioSeguimientoSupabase(),
    );
  }
  return const InicioPage();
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
    return Scaffold(
      backgroundColor: Sv.fondo,
      body: SafeArea(child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
            children: [
              Relieve(radio: 44, padding: const EdgeInsets.fromLTRB(22, 20, 22, 22), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 46, height: 46, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
                      child: const Icon(Icons.electric_scooter_rounded, color: Sv.texto)),
                  const SizedBox(width: 12),
                  Text('Domi', style: Sv.t(30, peso: 600, espacio: -0.6)),
                ]),
                const SizedBox(height: 16),
                Text('Domicilios eco en patineta eléctrica', style: Sv.t(28, peso: 500, alto: 1.15, espacio: -0.5)),
                const SizedBox(height: 6),
                Text('San José del Guaviare · Piloto', style: Sv.t(14, color: Sv.tenue)),
              ])),
              const SizedBox(height: 26),
              Relieve(radio: 40, padding: const EdgeInsets.fromLTRB(20, 18, 20, 20), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('¿Cuánto cuesta tu domicilio?', style: Sv.t(18, peso: 600)),
                const SizedBox(height: 8),
                Hundido(radio: 26, padding: const EdgeInsets.symmetric(horizontal: 6), child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(activeTrackColor: Sv.naranja, inactiveTrackColor: Sv.sombra.withValues(alpha: 0.4),
                      thumbColor: const Color(0xFFF1F3F2), overlayColor: Sv.naranja.withValues(alpha: 0.15), trackHeight: 8),
                  child: Slider(
                    value: metros, min: 0, max: 6000, divisions: 60,
                    label: '${metros.round()} m',
                    onChanged: (v) => setState(() => metros = v),
                  ),
                )),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Text('${metros.round()} metros', style: Sv.t(15, color: Sv.tenue))),
                  Text(pesos(tarifa), key: const Key('tarifa'), style: Sv.t(40, peso: 700, espacio: -1)),
                ]),
                Text('\$3.000 + \$0,80 por metro. Pago en línea, sin efectivo.', style: Sv.t(13, color: Sv.tenue)),
              ])),
              const SizedBox(height: 32),
              FilledButton.icon(
                key: const Key('soy_negocio'),
                icon: const Icon(Icons.storefront),
                label: Text(modoDemo ? 'Probar la app del negocio (demo)' : 'Soy negocio: pedir domicilio'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => modoDemo ? NegocioSuave(repo: RepositorioDemo()) : const AccesoNegocio(),
                )),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('soy_socio'),
                icon: const Icon(Icons.electric_scooter),
                label: Text(modoDemo ? 'Probar la app del socio (demo)' : 'Soy socio domiciliario'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => modoDemo
                      ? SocioSuave(repo: RepositorioSocioDemo(), nombre: 'Ana Rodríguez')
                      : const AccesoSocio(),
                )),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('ver_demo'),
                icon: const Icon(Icons.play_circle),
                label: const Text('Ver la demo (sin cuenta)'),
                onPressed: () => launchUrl(Uri.parse('${origenWeb()}/demo'), webOnlyWindowName: '_self'),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                key: const Key('admin'),
                icon: const Icon(Icons.admin_panel_settings),
                label: const Text('Administración'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => modoDemo ? PanelAdminPage(repo: RepositorioAdminDemo()) : const AccesoAdmin(),
                )),
              ),
              if (modoDemo) ...[
                const SizedBox(height: 16),
                Text('Modo demostración: publica un domicilio como negocio y llévalo como socio. '
                    'Los datos se borran al recargar la página.', style: Sv.t(13, color: Sv.tenue)),
              ],
            ],
          ),
        ),
      )),
    );
  }
}
