import 'package:latlong2/latlong.dart';

/// Llaves de Supabase. Se pasan al compilar:
/// flutter build web --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Si faltan, la app corre en modo demostración (datos en memoria).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
bool get modoDemo => supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

/// Centro de San José del Guaviare.
const centroSanJose = LatLng(2.5715, -72.6450);

/// Servidor de rutas OSRM (el público es solo para pruebas; en producción, uno propio).
const osrmBase = 'https://router.project-osrm.org';
