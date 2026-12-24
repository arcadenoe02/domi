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
  /// Nombre y foto del socio para su marcador (cara + patineta).
  final String? nombreSocio;
  final String? fotoSocio;
  const MapaPedido({super.key, required this.recogida, this.destino, this.ruta = const [], this.alTocar,
      this.yo, this.tramo = const [], this.ajustar = false, this.interactivo = true, this.nombreSocio, this.fotoSocio});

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
              Polyline(points: tramo, strokeWidth: 5, color: colorCamino, pattern: StrokePattern.dashed(segments: const [10, 8])),
            if (ruta.length > 1) Polyline(points: ruta, strokeWidth: 6, color: verdeDomi.withValues(alpha: 0.85)),
          ]),
        MarkerLayer(markers: [
          Marker(point: recogida, width: 40, height: 40,
              child: Icon(Icons.storefront, color: verdeDomi, size: 36)),
          if (destino != null)
            Marker(point: destino!, width: 40, height: 40,
                child: const Icon(Icons.location_on, color: Colors.redAccent, size: 40)),
        ]),
        if (yo != null) CapaSocio(punto: yo!, nombre: nombreSocio ?? 'Socio', foto: fotoSocio),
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


/// Color del camino del socio hasta su próxima parada (punteado).
const colorCamino = Color(0xFF2B302E);

/// Marcador del socio: su cara (o iniciales) con una patineta, que se desliza suavemente
/// de una posición a la siguiente.
class CapaSocio extends StatefulWidget {
  final LatLng punto;
  final String nombre;
  final String? foto;
  final Duration duracion;
  const CapaSocio({super.key, required this.punto, required this.nombre, this.foto,
      this.duracion = const Duration(milliseconds: 1400)});
  @override
  State<CapaSocio> createState() => _CapaSocioState();
}

class _CapaSocioState extends State<CapaSocio> with TickerProviderStateMixin {
  late LatLng _desde = widget.punto, _hasta = widget.punto;
  late final _mov = AnimationController(vsync: this, duration: widget.duracion)..value = 1;
  late final _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  bool _haciaIzquierda = false;

  @override
  void didUpdateWidget(CapaSocio old) {
    super.didUpdateWidget(old);
    if (widget.punto != _hasta) {
      _desde = _actual();
      _hasta = widget.punto;
      if (_hasta.longitude != _desde.longitude) _haciaIzquierda = _hasta.longitude < _desde.longitude;
      _mov.forward(from: 0);
    }
  }

  LatLng _actual() {
    final t = Curves.easeInOut.transform(_mov.value);
    return LatLng(_desde.latitude + (_hasta.latitude - _desde.latitude) * t,
        _desde.longitude + (_hasta.longitude - _desde.longitude) * t);
  }

  @override
  void dispose() { _mov.dispose(); _pulso.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _mov,
        builder: (context, _) => MarkerLayer(markers: [
          Marker(point: _actual(), width: 96, height: 96, child: MarcadorSocio(
              nombre: widget.nombre, foto: widget.foto, pulso: _pulso, haciaIzquierda: _haciaIzquierda)),
        ]),
      );
}

/// Cara del socio con anillo naranja, una patineta y un pulso suave alrededor.
class MarcadorSocio extends StatelessWidget {
  final String nombre;
  final String? foto;
  final Animation<double> pulso;
  final bool haciaIzquierda;
  const MarcadorSocio({super.key, required this.nombre, this.foto, required this.pulso, this.haciaIzquierda = false});

  String get _iniciales => nombre.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

  @override
  Widget build(BuildContext context) => Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(animation: pulso, builder: (_, _) {
          final v = Curves.easeOut.transform(pulso.value);
          return Container(width: 44 + 44 * v, height: 44 + 44 * v, decoration: BoxDecoration(shape: BoxShape.circle,
              color: Paleta.matcha.withValues(alpha: 0.35 * (1 - v))));
        }),
        Container(
          width: 50, height: 50,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Paleta.crema,
              border: Border.all(color: Paleta.matcha, width: 3.5),
              boxShadow: const [BoxShadow(blurRadius: 10, color: Color(0x55000000), offset: Offset(0, 4))],
              image: foto == null ? null : DecorationImage(image: NetworkImage(foto!), fit: BoxFit.cover)),
          alignment: Alignment.center,
          child: foto != null ? null : Text(_iniciales, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800,
              color: Paleta.nogal)),
        ),
        Positioned(right: 14, bottom: 14, child: Container(
          width: 28, height: 28,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Paleta.nogal,
              border: Border.all(color: Colors.white, width: 2)),
          child: Transform.flip(flipX: haciaIzquierda,
              child: const Icon(Icons.electric_scooter_rounded, size: 17, color: Paleta.matcha)),
        )),
      ]);
}
