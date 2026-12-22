import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../config.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../negocio/mapa.dart';
import '../suave/estilo_suave.dart';
import '../suave/socio_suave.dart' show temaSuave;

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
    if (temaNuevoActivo) return Theme(data: temaSuave(), child: _suave(context));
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

extension on _SeguimientoPageState {
  Widget _suave(BuildContext context) {
    final s = _s;
    final min = s == null ? null : minutosLlegada(s);
    const pasos = [
      (EstadoPedido.buscandoSocio, 'Buscando socio', Icons.search_rounded),
      (EstadoPedido.asignado, 'Va al negocio', Icons.storefront_rounded),
      (EstadoPedido.recogido, 'En camino', Icons.electric_scooter_rounded),
      (EstadoPedido.entregado, 'Entregado', Icons.check_rounded),
    ];
    final actual = s == null ? -1 : pasos.indexWhere((p) => p.$1 == s.estado);
    return Scaffold(
      backgroundColor: Sv.fondo,
      body: SafeArea(child: !_cargado
          ? const Center(child: CircularProgressIndicator())
          : s == null
              ? Center(child: Text('No encontramos este domicilio.', style: Sv.t(17)))
              : Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 30), children: [
                  Relieve(radio: 44, padding: const EdgeInsets.fromLTRB(22, 18, 18, 22), child: Column(children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (Navigator.of(context).canPop()) ...[
                        BotonRedondo(icono: Icons.arrow_back_rounded, tam: 44, ayuda: 'Volver', alTocar: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 14),
                      ],
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Tu domicilio', style: Sv.t(16, color: Sv.tenue)),
                        Text(s.estado == EstadoPedido.entregado ? '¡Entregado!' : s.estado == EstadoPedido.cancelado
                            ? 'Cancelado' : (min != null ? 'Llega en $min min' : 'Buscando socio'),
                            key: min != null ? const Key('eta') : null, style: Sv.t(32, peso: 500, alto: 1.1, espacio: -0.6)),
                      ])),
                    ]),
                    const SizedBox(height: 20),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      RelojLlegada(minutos: min ?? 0, tam: 150, debajo: s.estado == EstadoPedido.entregado ? 'listo' : 'aprox.'),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const SizedBox(height: 6),
                        Text(s.socioNombre == null ? 'Aún sin socio' : '${s.socioNombre}', style: Sv.t(19, peso: 600)),
                        Text(s.socioNombre == null ? 'te avisamos al asignarlo' : 'en patineta eléctrica', style: Sv.t(13, color: Sv.tenue)),
                        const SizedBox(height: 14),
                        Text('Entrega en', style: Sv.t(13, color: Sv.tenue)),
                        Text(s.destino, style: Sv.t(15, peso: 600), maxLines: 3, overflow: TextOverflow.ellipsis),
                      ])),
                    ]),
                  ])),
                  const SizedBox(height: 26),
                  Relieve(radio: 40, padding: const EdgeInsets.fromLTRB(10, 16, 10, 14), child: Row(children: [
                    for (var i = 0; i < pasos.length; i++) Expanded(child: Column(children: [
                      i <= actual
                          ? Container(width: 46, height: 46, decoration: BoxDecoration(shape: BoxShape.circle, color: Sv.naranja,
                              boxShadow: [BoxShadow(color: Sv.naranja.withValues(alpha: 0.45), blurRadius: 12, offset: const Offset(0, 4))]),
                              child: Icon(pasos[i].$3, color: Sv.texto, size: 22))
                          : Hundido(ancho: 46, alto: 46, radio: 23, profundidad: 4, child: Icon(pasos[i].$3, color: Sv.tenue, size: 22)),
                      const SizedBox(height: 8),
                      Text(pasos[i].$2, textAlign: TextAlign.center, style: Sv.t(12, peso: i == actual ? 700 : 400,
                          color: i <= actual ? Sv.texto : Sv.tenue)),
                    ])),
                  ])),
                  const SizedBox(height: 26),
                  Container(height: 300, decoration: BoxDecoration(borderRadius: BorderRadius.circular(36), boxShadow: Sv.relieve(9)),
                    clipBehavior: Clip.antiAlias,
                    child: FlutterMap(
                      options: MapOptions(initialCenter: s.socio ?? s.puntoDestino, initialZoom: 15),
                      children: [
                        TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'co.domi.domi'),
                        MarkerLayer(markers: [
                          Marker(point: s.puntoDestino, width: 44, height: 44, child: Container(
                              decoration: BoxDecoration(shape: BoxShape.circle, color: Sv.fondo, boxShadow: Sv.relieve(3)),
                              child: const Icon(Icons.home_rounded, color: Sv.texto, size: 24))),
                          if (s.socio != null)
                            Marker(point: s.socio!, width: 48, height: 48, child: Container(
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
                                child: const Icon(Icons.electric_scooter_rounded, color: Sv.texto, size: 26))),
                        ]),
                        SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Relieve(radio: 34, padding: const EdgeInsets.all(18), child: Row(children: [
                    Container(width: 50, height: 50, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.oscuro),
                        child: const Icon(Icons.lock_outline_rounded, color: Sv.naranja)),
                    const SizedBox(width: 14),
                    Expanded(child: Text('Cuando recibas, dale al socio el código de 4 dígitos que te enviaron. No lo compartas antes.',
                        style: Sv.t(14, peso: 500))),
                  ])),
                ])))),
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
