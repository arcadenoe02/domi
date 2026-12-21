import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const verdeDomi = Color(0xFF1B8A5A);

/// Mapa de OpenStreetMap con recogida, destino y ruta. Tocar el mapa elige el destino.
class MapaPedido extends StatelessWidget {
  final LatLng recogida;
  final LatLng? destino;
  final List<LatLng> ruta;
  final ValueChanged<LatLng>? alTocar;
  const MapaPedido({super.key, required this.recogida, this.destino, this.ruta = const [], this.alTocar});

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: recogida,
        initialZoom: 15,
        onTap: alTocar == null ? null : (_, punto) => alTocar!(punto),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'co.domi.domi',
        ),
        if (ruta.length > 1)
          PolylineLayer(polylines: [Polyline(points: ruta, strokeWidth: 5, color: verdeDomi)]),
        MarkerLayer(markers: [
          Marker(point: recogida, width: 40, height: 40,
              child: const Icon(Icons.storefront, color: verdeDomi, size: 36)),
          if (destino != null)
            Marker(point: destino!, width: 40, height: 40,
                child: const Icon(Icons.location_on, color: Colors.redAccent, size: 40)),
        ]),
        SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
      ],
    );
  }
}
