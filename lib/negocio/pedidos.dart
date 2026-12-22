import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../comun/cuenta.dart';
import '../config.dart';
import '../comun/whatsapp.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import 'mapa.dart';
import 'nuevo_pedido.dart';

/// Pantalla principal del negocio: sus domicilios en tiempo real.
class PedidosNegocioPage extends StatefulWidget {
  final RepositorioNegocio repo;
  const PedidosNegocioPage({super.key, required this.repo});
  @override
  State<PedidosNegocioPage> createState() => _PedidosNegocioPageState();
}

class _PedidosNegocioPageState extends State<PedidosNegocioPage> {
  late final Future<Negocio> _negocio = widget.repo.miNegocio();
  late final Stream<List<Pedido>> _pedidos = widget.repo.misPedidos();

  Future<void> _nuevo(Negocio n) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => NuevoPedidoPage(repo: widget.repo, negocio: n)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Negocio>(
      future: _negocio,
      builder: (context, snap) {
        final n = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text(n?.nombre ?? 'Domi Negocios'), actions: const [AccionesCuenta()]),
          floatingActionButton: n == null ? null : FloatingActionButton.extended(
            key: const Key('nuevo'),
            onPressed: () => _nuevo(n),
            icon: const Icon(Icons.add), label: const Text('Nuevo domicilio'),
          ),
          body: StreamBuilder<List<Pedido>>(
            stream: _pedidos,
            builder: (context, s) {
              final lista = s.data ?? const <Pedido>[];
              return ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  const TarjetaWhatsapp(),
                  if (lista.isEmpty)
                    const Padding(padding: EdgeInsets.all(32), child: Text(
                        'Aún no tienes domicilios.\nToca "Nuevo domicilio".', textAlign: TextAlign.center)),
                  for (final p in lista) _TarjetaPedido(p, widget.repo),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _TarjetaPedido extends StatelessWidget {
  final Pedido p;
  final RepositorioNegocio repo;
  const _TarjetaPedido(this.p, this.repo);

  @override
  Widget build(BuildContext context) {
    final enlace = '${origenWeb()}/seguir/${p.tokenSeguimiento}';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ExpansionTile(
        leading: Icon(p.estado == EstadoPedido.entregado ? Icons.check_circle : Icons.electric_scooter,
            color: verdeDomi),
        title: Text('${p.destinatarioNombre} · ${pesos(p.tarifa)}'),
        subtitle: Text('${p.pagado ? textoEstado(p.estado) : 'Sin pagar'} · ${p.destinoDireccion}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${p.metrosRuta} m · creado ${horaColombia(p.creadoEn)}'),
          if (!p.pagado) ...[
            const SizedBox(height: 8),
            const Text('Los socios verán este domicilio cuando esté pagado.'),
            FilledButton.icon(
              key: Key('pagar_${p.id}'),
              onPressed: () async {
                try {
                  await repo.pagarPrueba(p.id);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                  }
                }
              },
              icon: const Icon(Icons.science),
              label: Text('Pagar ${pesos(p.tarifa)} (PRUEBA, sin cobro real)'),
            ),
          ],
          const SizedBox(height: 8),
          FutureBuilder<String?>(
            future: repo.codigoCierre(p.id),
            builder: (_, s) => Text('Código de cierre para el cliente: ${s.data ?? '...'}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          const Text('Envíaselo al cliente junto con el enlace. Solo él debe dárselo al socio al recibir.'),
          TextButton.icon(
            onPressed: () async {
              final codigo = await repo.codigoCierre(p.id);
              await Clipboard.setData(ClipboardData(
                  text: 'Tu domicilio Domi va en camino. Síguelo aquí: $enlace\n'
                      'Tu código de entrega es $codigo. Dáselo al socio solo cuando recibas.'));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mensaje copiado. Pégalo en WhatsApp.')));
              }
            },
            icon: const Icon(Icons.copy), label: const Text('Copiar mensaje para el cliente'),
          ),
        ],
      ),
    );
  }
}
