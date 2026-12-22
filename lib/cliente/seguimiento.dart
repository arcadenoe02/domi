import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../config.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../negocio/mapa.dart';

/// Velocidad promedio de una patineta en ciudad: 15 km/h = 250 m por minuto.
const metrosPorMinuto = 250.0;

/// Minutos estimados de llegada. Si el socio aún no recoge, suma el tramo al negocio.
int? minutosLlegada(Seguimiento s) {
  if (s.socio == null) return null;
  const d = Distance();
  double metros;
  if (s.estado == EstadoPedido.asignado) {
    metros = d.as(LengthUnit.Meter, s.socio!, s.puntoRecogida) +
        d.as(LengthUnit.Meter, s.puntoRecogida, s.puntoDestino);
  } else if (s.estado == EstadoPedido.recogido) {
    metros = d.as(LengthUnit.Meter, s.socio!, s.puntoDestino);
  } else {
    return null;
  }
  return (metros * 1.3 / metrosPorMinuto).ceil() + 1;
}

/// Página pública del cliente final: `domi-7d0eb.web.app/seguir/TOKEN`
class SeguimientoPage extends StatefulWidget {
  final String token;
  final RepositorioSeguimiento repo;
  const SeguimientoPage({super.key, required this.token, required this.repo});
  @override
  State<SeguimientoPage> createState() => _SeguimientoPageState();
}

class _SeguimientoPageState extends State<SeguimientoPage> {
  Seguimiento? _s;
  bool _cargado = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _consultar();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _consultar());
  }

  Future<void> _consultar() async {
    try {
      final s = await widget.repo.consultar(widget.token);
      if (mounted) setState(() { _s = s; _cargado = true; });
    } catch (_) {
      if (mounted) setState(() => _cargado = true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = _s;
    return Scaffold(
      appBar: AppBar(title: const Text('Tu domicilio Domi'), backgroundColor: temaNuevoActivo ? null : verdeDomi, foregroundColor: temaNuevoActivo ? null : Colors.white),
      body: !_cargado
          ? const Center(child: CircularProgressIndicator())
          : s == null
              ? const Center(child: Text('No encontramos este domicilio.'))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  _Pasos(s.estado),
                  const SizedBox(height: 12),
                  if (minutosLlegada(s) case final min?)
                    Text('Llega en ~$min min', key: const Key('eta'),
                        style: t.headlineMedium?.copyWith(color: verdeDomi)),
                  if (s.estado == EstadoPedido.entregado)
                    Text('¡Entregado! Gracias por usar Domi.', style: t.headlineSmall),
                  if (s.socioNombre != null && s.estado != EstadoPedido.entregado)
                    Text('${s.socioNombre} lleva tu pedido en patineta eléctrica.'),
                  Text('Entrega en: ${s.destino}'),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 320,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FlutterMap(
                        options: MapOptions(initialCenter: s.socio ?? s.puntoDestino, initialZoom: 15),
                        children: [
                          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'co.domi.domi'),
                          MarkerLayer(markers: [
                            Marker(point: s.puntoDestino, width: 40, height: 40,
                                child: const Icon(Icons.home, color: Colors.redAccent, size: 36)),
                            if (s.socio != null)
                              Marker(point: s.socio!, width: 44, height: 44,
                                  child: Icon(Icons.electric_scooter, color: verdeDomi, size: 40)),
                          ]),
                          SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Cuando recibas, dale al socio el código de 4 dígitos que te enviaron. '
                      'No lo compartas antes.'),
                ]),
    );
  }
}

class _Pasos extends StatelessWidget {
  final EstadoPedido estado;
  const _Pasos(this.estado);

  @override
  Widget build(BuildContext context) {
    const pasos = [
      (EstadoPedido.buscandoSocio, 'Buscando socio'),
      (EstadoPedido.asignado, 'Socio va al negocio'),
      (EstadoPedido.recogido, 'En camino'),
      (EstadoPedido.entregado, 'Entregado'),
    ];
    if (estado == EstadoPedido.cancelado) return const Text('Este domicilio fue cancelado.');
    final actual = pasos.indexWhere((p) => p.$1 == estado);
    return Row(children: [
      for (var i = 0; i < pasos.length; i++)
        Expanded(
          child: Column(children: [
            Icon(i <= actual ? Icons.check_circle : Icons.radio_button_unchecked,
                color: i <= actual ? verdeDomi : Colors.grey),
            Text(pasos[i].$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ]),
        ),
    ]);
  }
}
