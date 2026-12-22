import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../carne/carne.dart';
import '../comun/cuenta.dart';
import '../contrato/contrato.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/tarifa.dart';
import 'mapa_socio.dart';
import '../tema.dart';

/// Pantalla del socio: pedidos disponibles o el pedido que lleva.
class InicioSocioPage extends StatelessWidget {
  final RepositorioSocio repo;
  final bool usarGps;
  /// Nombre que aparece en la copia del contrato.
  final String nombreSocio;
  const InicioSocioPage({super.key, required this.repo, this.usarGps = true, this.nombreSocio = 'Titular de la cuenta'});

  @override
  Widget build(BuildContext context) {
    Future.microtask(() => seguirPosicionSocio(usarGps: usarGps));
    return StreamBuilder<Pedido?>(
      stream: repo.enCurso(),
      builder: (context, s) {
        final actual = s.data;
        return Scaffold(
          appBar: AppBar(title: Text(actual == null ? 'Domi Socios' : 'Pedido en curso'),
              actions: [
                IconButton(
                  key: const Key('mi_carne'),
                  tooltip: 'Mi carné',
                  icon: const Icon(Icons.badge),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => CarnePage(repo: repositorioCarne()))),
                ),
                IconButton(
                  key: const Key('mi_contrato'),
                  tooltip: 'Mi contrato',
                  icon: const Icon(Icons.description),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => MiContratoPage(repo: repositorioContrato(), nombre: nombreSocio))),
                ),
                const AccionesCuenta(),
              ]),
          body: actual == null
              ? _Disponibles(repo)
              : _EnCurso(actual, repo, usarGps: usarGps, key: ValueKey(actual.id)),
        );
      },
    );
  }
}

Future<void> _intentar(BuildContext context, Future<void> Function() accion) async {
  try {
    await accion();
  } catch (e) {
    if (context.mounted) {
      final msg = e.toString().replaceFirst(RegExp(r'^.*?(Exception|StateError|Bad state): ?'), '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}

class _Disponibles extends StatelessWidget {
  final RepositorioSocio repo;
  const _Disponibles(this.repo);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pedido>>(
      stream: repo.disponibles(),
      builder: (context, s) {
        final lista = s.data ?? const <Pedido>[];
        if (lista.isEmpty) {
          return const Center(child: Text('No hay domicilios por ahora.\nTe avisamos cuando salga uno.',
              textAlign: TextAlign.center));
        }
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final p in lista)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(height: 170, child: ClipRRect(borderRadius: BorderRadius.circular(10),
                        child: MapaSocio(pedido: p, interactivo: false))),
                    const SizedBox(height: 10),
                    Text(pesos(p.tarifa), style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: ColoresDomi.de(context).resalte, fontWeight: FontWeight.w900)),
                    Text('${(p.metrosRuta / 1000).toStringAsFixed(1)} km'),
                    const SizedBox(height: 8),
                    Text('Recoge: ${p.recogidaDireccion}'),
                    Text('Entrega: ${p.destinoDireccion}'),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: Key('llevar_${p.id}'),
                        onPressed: () => _intentar(context, () => repo.aceptar(p.id)),
                        icon: const Icon(Icons.electric_scooter),
                        label: const Text('Yo lo llevo'),
                      ),
                    ),
                  ]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _EnCurso extends StatefulWidget {
  final Pedido p;
  final RepositorioSocio repo;
  final bool usarGps;
  const _EnCurso(this.p, this.repo, {required this.usarGps, super.key});
  @override
  State<_EnCurso> createState() => _EnCursoState();
}

class _EnCursoState extends State<_EnCurso> {
  final _codigo = TextEditingController();
  Timer? _gps;

  @override
  void initState() {
    super.initState();
    if (widget.usarGps) {
      _enviarPosicion();
      _gps = Timer.periodic(const Duration(seconds: 15), (_) => _enviarPosicion());
    }
  }

  Future<void> _enviarPosicion() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      await widget.repo.enviarUbicacion(LatLng(pos.latitude, pos.longitude), pedidoId: widget.p.id);
    } catch (_) {/* sin GPS: se reintenta en el próximo ciclo */}
  }

  @override
  void dispose() {
    _gps?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final recogido = p.estado == EstadoPedido.recogido;
    return ListView(padding: const EdgeInsets.all(16), children: [
      SizedBox(
        height: 320,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: MapaSocio(pedido: p),
        ),
      ),
      const SizedBox(height: 6),
      const LeyendaMapa(),
      const SizedBox(height: 12),
      BotonesNavegar(destino: recogido ? p.destino : p.recogida,
          nombre: recogido ? 'al cliente' : 'al negocio'),
      const SizedBox(height: 12),
      Text('${pesos(p.tarifa)} · ${textoEstado(p.estado)}', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Text('Recoge: ${p.recogidaDireccion}'),
      Text('Entrega a ${p.destinatarioNombre}: ${p.destinoDireccion}'),
      if (p.nota != null) Text('Nota: ${p.nota}'),
      const SizedBox(height: 20),
      if (!recogido)
        FilledButton.icon(
          key: const Key('recogido'),
          onPressed: () => _intentar(context, () => widget.repo.marcarRecogido(p.id)),
          icon: const Icon(Icons.inventory_2), label: const Text('Ya recogí el paquete'),
        )
      else ...[
        TextField(
          key: const Key('codigo'),
          controller: _codigo,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(labelText: 'Código que te da el cliente'),
        ),
        FilledButton.icon(
          key: const Key('entregar'),
          onPressed: () => _intentar(context, () async {
            await widget.repo.cerrar(p.id, _codigo.text);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('¡Entregado! Ganaste en este pedido.')));
            }
          }),
          icon: const Icon(Icons.check), label: const Text('Entregar'),
        ),
      ],
    ]);
  }
}
