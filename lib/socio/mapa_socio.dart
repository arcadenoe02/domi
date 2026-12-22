import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../datos/modelos.dart';
import '../datos/rutas.dart';
import '../negocio/mapa.dart';

/// Posición actual del socio en el mapa.
final posicionSocio = ValueNotifier<LatLng?>(null);
StreamSubscription<Position>? _sub;

/// Empieza a seguir la posición del socio. En la demo usa un punto fijo en San José.
Future<void> seguirPosicionSocio({required bool usarGps}) async {
  if (!usarGps) {
    posicionSocio.value ??= LatLng(centroSanJose.latitude - 0.004, centroSanJose.longitude + 0.003);
    return;
  }
  if (_sub != null) return;
  try {
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
    if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) return;
    _sub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 15))
        .listen((p) => posicionSocio.value = LatLng(p.latitude, p.longitude));
  } catch (_) {/* sin GPS: el mapa se muestra sin el punto azul */}
}

final _rutas = <String, Future<Ruta>>{};
Future<Ruta> _ruta(LatLng a, LatLng b) =>
    _rutas.putIfAbsent('${a.latitude},${a.longitude};${b.latitude},${b.longitude}', () => calcularRuta(a, b));

/// Redondea la posición (~100 m) para no pedir una ruta nueva en cada movimiento.
LatLng _aprox(LatLng p) => LatLng((p.latitude * 1000).round() / 1000, (p.longitude * 1000).round() / 1000);

/// Mapa del socio: su posición, el tramo hasta la próxima parada y la ruta del negocio al cliente.
class MapaSocio extends StatelessWidget {
  final Pedido pedido;
  final bool interactivo;
  const MapaSocio({super.key, required this.pedido, this.interactivo = true});

  @override
  Widget build(BuildContext context) {
    final p = pedido;
    final haciaCliente = p.estado == EstadoPedido.recogido;
    return ValueListenableBuilder<LatLng?>(
      valueListenable: posicionSocio,
      builder: (context, yo, _) {
        final siguiente = haciaCliente ? p.destino : p.recogida;
        return FutureBuilder<List<Ruta?>>(
          future: Future.wait([
            _ruta(p.recogida, p.destino),
            if (yo != null) _ruta(_aprox(yo), siguiente),
          ]),
          builder: (context, s) {
            final entrega = s.data?.first;
            final tramo = (s.data?.length ?? 0) > 1 ? s.data![1] : null;
            return MapaPedido(
              key: ValueKey('${p.id}-${yo != null}-${s.hasData}'),
              recogida: p.recogida,
              destino: p.destino,
              ruta: entrega?.puntos ?? [p.recogida, p.destino],
              yo: yo,
              tramo: tramo == null ? const [] : [yo!, ...tramo.puntos.skip(1)],
              ajustar: true,
              interactivo: interactivo,
            );
          },
        );
      },
    );
  }
}

/// Botones para navegar con Google Maps o Waze.
class BotonesNavegar extends StatelessWidget {
  final LatLng destino;
  final String nombre; // "al negocio" / "al cliente"
  const BotonesNavegar({super.key, required this.destino, required this.nombre});

  @override
  Widget build(BuildContext context) {
    final ll = '${destino.latitude},${destino.longitude}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Cómo llegar $nombre', style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: OutlinedButton.icon(
          key: const Key('google_maps'),
          onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$ll'),
              mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.map), label: const Text('Google Maps'),
        )),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(
          key: const Key('waze'),
          onPressed: () => launchUrl(Uri.parse('https://waze.com/ul?ll=$ll&navigate=yes'),
              mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.navigation), label: const Text('Waze'),
        )),
      ]),
    ]);
  }
}

/// Leyenda de colores del mapa.
class LeyendaMapa extends StatelessWidget {
  const LeyendaMapa({super.key});
  @override
  Widget build(BuildContext context) {
    Widget item(Widget icono, String t) => Row(mainAxisSize: MainAxisSize.min, children: [icono, const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 12))]);
    return Wrap(spacing: 12, runSpacing: 4, children: [
      item(Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFF1E6FD9), shape: BoxShape.circle)), 'Tú'),
      item(const Icon(Icons.storefront, color: verdeDomi, size: 16), 'Negocio'),
      item(const Icon(Icons.location_on, color: Colors.redAccent, size: 16), 'Cliente'),
      item(Container(width: 16, height: 3, color: const Color(0xFF1E6FD9)), 'Tu camino'),
      item(Container(width: 16, height: 3, color: verdeDomi), 'Ruta de entrega'),
    ]);
  }
}
