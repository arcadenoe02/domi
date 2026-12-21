import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../config.dart';

class Ruta {
  final int metros;
  final List<LatLng> puntos;
  final bool estimada; // true si no se pudo consultar el servidor de rutas
  const Ruta(this.metros, this.puntos, {this.estimada = false});
}

/// Distancia en línea recta × 1,3 (aproximación de calles) cuando no hay servidor de rutas.
Ruta rutaEstimada(LatLng a, LatLng b) {
  final metros = (const Distance().as(LengthUnit.Meter, a, b) * 1.3).round();
  return Ruta(metros, [a, b], estimada: true);
}

Future<Ruta> calcularRuta(LatLng a, LatLng b, {http.Client? cliente}) async {
  final c = cliente ?? http.Client();
  final url = Uri.parse('$osrmBase/route/v1/driving/'
      '${a.longitude},${a.latitude};${b.longitude},${b.latitude}'
      '?overview=full&geometries=geojson');
  try {
    final r = await c.get(url).timeout(const Duration(seconds: 6));
    if (r.statusCode != 200) return rutaEstimada(a, b);
    final ruta = (jsonDecode(r.body)['routes'] as List).first as Map<String, dynamic>;
    final coords = (ruta['geometry']['coordinates'] as List)
        .map((p) => LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()))
        .toList();
    return Ruta((ruta['distance'] as num).round(), coords);
  } catch (_) {
    return rutaEstimada(a, b);
  } finally {
    if (cliente == null) c.close();
  }
}
