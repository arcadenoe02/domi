import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../tema.dart';

/// Verde de la marca: matcha con el tema nuevo (demo), verde clásico con el tema actual.
Color get verdeDomi => temaNuevoActivo ? Paleta.matcha : const Color(0xFF1B8A5A);

/// Mapa de OpenStreetMap con recogida, destino y ruta. Tocar el mapa elige el destino.
class MapaPedido extends StatelessWidget {
  final LatLng recogida;
  final LatLng? destino;
  final List<LatLng> ruta;
  final ValueChanged<LatLng>? alTocar;
  /// Posición del socio (punto azul) y el tramo hasta su próxima parada.
  final LatLng? yo;
  final List<LatLng> tramo;
  /// Encuadra todos los puntos al abrir.
  final bool ajustar;
  /// false: mapa fijo (para tarjetas dentro de una lista).
  final bool interactivo;
  const MapaPedido({super.key, required this.recogida, this.destino, this.ruta = const [], this.alTocar,
      this.yo, this.tramo = const [], this.ajustar = false, this.interactivo = true});

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: recogida,
        initialZoom: 15,
        initialCameraFit: ajustar && destino != null
            ? CameraFit.coordinates(
                coordinates: [recogida, destino!, ?yo, ...ruta, ...tramo],
                padding: const EdgeInsets.all(36), maxZoom: 17)
            : null,
        interactionOptions: InteractionOptions(
            flags: interactivo ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none),
        onTap: alTocar == null ? null : (_, punto) => alTocar!(punto),
      ),
      children: [
        capaMapa(),
        if (ruta.length > 1 || tramo.length > 1)
          PolylineLayer(polylines: [
            if (tramo.length > 1)
              Polyline(points: tramo, strokeWidth: 5, color: const Color(0xFF1E6FD9), pattern: StrokePattern.dashed(segments: const [10, 8])),
            if (ruta.length > 1) Polyline(points: ruta, strokeWidth: 5, color: verdeDomi),
          ]),
        MarkerLayer(markers: [
          Marker(point: recogida, width: 40, height: 40,
              child: Icon(Icons.storefront, color: verdeDomi, size: 36)),
          if (destino != null)
            Marker(point: destino!, width: 40, height: 40,
                child: const Icon(Icons.location_on, color: Colors.redAccent, size: 40)),
          if (yo != null)
            Marker(point: yo!, width: 26, height: 26,
                child: Container(decoration: BoxDecoration(color: const Color(0xFF1E6FD9), shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x55000000))]))),
        ]),
        SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
      ],
    );
  }
}


/// Mapa pintado con los colores de Domi (gris verdoso claro). Por ahora solo en la demo.
bool get mapaSuave => demoForzado;

ColorFilter _filtroSuave() {
  // Pasa la tesela a gris y la lleva al rango del fondo de la app: blanco → #E8ECEA, con más contraste para que se lean calles y agua.
  const l = [0.2126, 0.7152, 0.0722];
  List<double> fila(double a, double b) => [l[0] * a, l[1] * a, l[2] * a, 0, b];
  return ColorFilter.matrix([
    ...fila(0.88, 8), ...fila(0.88, 12), ...fila(0.88, 10), 0, 0, 0, 1, 0,
  ]);
}

/// Capa de calles de OpenStreetMap; en el estilo suave, en gris claro para que resalten la ruta y los marcadores naranja.
TileLayer capaMapa() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'co.domi.domi',
      tileBuilder: mapaSuave ? (context, tile, _) => ColorFiltered(colorFilter: _filtroSuave(), child: tile) : null,
    );
