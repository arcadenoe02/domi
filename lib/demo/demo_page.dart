import 'package:material_ui/material_ui.dart';
import '../tema.dart';
import '../config.dart';
import '../admin/panel.dart';
import '../tablero/dueno_tablero.dart';
import '../tablero/estilo.dart';
import '../tablero/socio_tablero.dart';
import '../contrato/contrato.dart';
import '../cliente/seguimiento.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/tarifa.dart';
import '../negocio/mapa.dart';
import '../negocio/pedidos.dart';
import 'sembrar.dart';

/// Demostración: se entra con un toque a cada papel, con datos de ejemplo.
/// Todo vive en el navegador; no usa cuentas ni toca la base de datos real.
class DemoPage extends StatefulWidget {
  const DemoPage({super.key});
  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _almacen = AlmacenDemo.instancia;

  @override
  void initState() {
    super.initState();
    sembrarDemo(_almacen);
  }

  void _abrir(Widget pagina) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _ConBanda(child: pagina)));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final papeles = [
      (Icons.workspace_premium, 'Dueño', 'Ganancias de Domi, resumen del día, comisiones y ajustes.',
          () => _abrir(DuenoTablero(repo: RepositorioAdminDemo(_almacen)))),
      (Icons.admin_panel_settings, 'Administrador', 'Pedidos en vivo, verificación de socios y WhatsApp.',
          () => _abrir(PanelAdminPage(repo: RepositorioAdminDemo(_almacen), papel: PapelPanel.admin))),
      (Icons.calculate, 'Contador', 'Ventas, liquidación diaria y pagos a socios. Solo lectura.',
          () => _abrir(PanelAdminPage(repo: RepositorioAdminDemo(_almacen), papel: PapelPanel.contador))),
      (Icons.electric_scooter, 'Socio domiciliario', 'Ana: firma su contrato, toca "Yo lo llevo", entrega con código y muestra su carné.',
          () => _abrir(Theme(data: temaTablero(), child: PuertaContrato(repo: RepositorioContratoDemo(_almacen),
              hijo: SocioTablero(repo: RepositorioSocioDemo(_almacen), almacen: _almacen,
                  socioId: RepositorioSocioDemo.yo, nombre: 'Ana Rodríguez'))))),
      (Icons.storefront, 'Socio negocio', 'Asadero El Llanero: publica y paga domicilios.',
          () => _abrir(PedidosNegocioPage(repo: RepositorioDemo(_almacen)))),
      (Icons.person_pin_circle, 'Cliente', 'Sigue su domicilio en el mapa con el reloj de llegada.',
          () => _abrir(_ElegirPedidoCliente(_almacen))),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Domi · Demostración')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text('¿Cómo quieres entrar?', style: t.headlineSmall),
            const SizedBox(height: 4),
            const Text('Datos de ejemplo de San José del Guaviare. Lo que hagas en un papel se ve en los '
                'demás: publica como negocio, llévalo como socio y míralo como cliente.'),
            const SizedBox(height: 20),
            LayoutBuilder(builder: (context, c) {
              final columnas = c.maxWidth > 640 ? 3 : (c.maxWidth > 420 ? 2 : 1);
              final ancho = (c.maxWidth - (columnas - 1) * 12) / columnas;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                for (final (icono, titulo, texto, accion) in papeles)
                  SizedBox(
                    width: ancho,
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('papel_$titulo'),
                        onTap: accion,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            CircleAvatar(radius: 24,
                                backgroundColor: temaNuevoActivo ? Paleta.matcha : verdeDomi.withValues(alpha: 0.12),
                                child: Icon(icono, color: temaNuevoActivo ? Paleta.nogal : verdeDomi)),
                            const SizedBox(height: 12),
                            Text(titulo, style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(texto, style: t.bodySmall),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ]);
            }),
            const SizedBox(height: 20),
            Center(child: TextButton.icon(
              onPressed: () {
                sembrarDemo(_almacen);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Demo reiniciada con los datos de ejemplo.')));
              },
              icon: const Icon(Icons.restart_alt), label: const Text('Reiniciar la demo'),
            )),
          ]),
        ),
      ),
    );
  }
}

/// Franja "DEMOSTRACIÓN" encima de cada pantalla de la demo.
class _ConBanda extends StatelessWidget {
  final Widget child;
  const _ConBanda({required this.child});
  @override
  Widget build(BuildContext context) => Banner(
        message: 'DEMO', location: BannerLocation.topEnd, color: Paleta.peonia,
        child: child,
      );
}

/// El cliente elige cuál de sus domicilios ver (en la vida real abre el enlace que le llega).
class _ElegirPedidoCliente extends StatelessWidget {
  final AlmacenDemo almacen;
  const _ElegirPedidoCliente(this.almacen);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis domicilios')),
      body: StreamBuilder<List<Pedido>>(
        stream: RepositorioDemo(almacen).misPedidos(),
        builder: (context, s) {
          final lista = (s.data ?? const <Pedido>[]).where((p) => p.pagado).toList()
            ..sort((a, b) => a.estado == EstadoPedido.entregado ? 1 : (b.estado == EstadoPedido.entregado ? -1 : 0));
          return ListView(padding: const EdgeInsets.all(12), children: [
            const Text('En la vida real el cliente no necesita la app: le llega un enlace por WhatsApp.'),
            const SizedBox(height: 8),
            for (final p in lista.take(8))
              Card(child: ListTile(
                leading: Icon(p.estado == EstadoPedido.entregado ? Icons.check_circle : Icons.electric_scooter,
                    color: verdeDomi),
                title: Text('${p.destinatarioNombre} · ${pesos(p.tarifa)}'),
                subtitle: Text('${textoEstado(p.estado)} · ${p.destinoDireccion}'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SeguimientoPage(
                    token: p.tokenSeguimiento, repo: RepositorioSeguimientoDemo(almacen)))),
              )),
          ]);
        },
      ),
    );
  }
}
