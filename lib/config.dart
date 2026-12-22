import 'package:latlong2/latlong.dart';

/// Llaves de Supabase. Se pasan al compilar:
/// flutter build web --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Si faltan, la app corre en modo demostración (datos en memoria).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
/// En `/demo` se fuerza la demostración aunque existan llaves (nunca toca datos reales).
bool demoForzado = false;
bool get modoDemo => demoForzado || supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

/// Centro de San José del Guaviare.
const centroSanJose = LatLng(2.5715, -72.6450);

/// Servidor de rutas OSRM (el público es solo para pruebas; en producción, uno propio).
const osrmBase = 'https://router.project-osrm.org';

/// Dirección de la web (para enlaces de seguimiento). Fuera del navegador usa la oficial.
String origenWeb() {
  final b = Uri.base;
  return (b.scheme == 'http' || b.scheme == 'https') ? b.origin : 'https://domi-7d0eb.web.app';
}

/// Diseño suave y líquido (aprobado por Eme el 22-12-2026): toda la app.
bool get temaNuevoActivo => true;
