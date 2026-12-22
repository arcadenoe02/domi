import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../suave/estilo_suave.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../tema.dart';
import '../negocio/mapa.dart';

/// Datos que muestra el carné (y la página pública de verificación).
class Carne {
  final String nombre;     // "Ana R." en la verificación pública; completo en el carné propio
  final int numero;
  final bool activo;
  final String estado;
  final String? fotoUrl;
  final String token;
  final DateTime? desde;
  const Carne({required this.nombre, required this.numero, required this.activo,
      required this.estado, required this.token, this.fotoUrl, this.desde});

  String get numeroTexto => 'DOMI-${numero.toString().padLeft(4, '0')}';
  String get enlace => '${origenWeb()}/carne/$token';
}

abstract class RepositorioCarne {
  Future<Carne?> miCarne();
  Future<Carne?> verificar(String token);
  Future<void> subirFoto(XFile foto);
}

class RepositorioCarneDemo implements RepositorioCarne {
  static const tokenDemo = 'demo0000000000000000000000000ana';
  static const _ana = Carne(nombre: 'Ana Rodríguez', numero: 7, activo: true, estado: 'aprobado',
      token: tokenDemo);
  @override
  Future<Carne?> miCarne() async => _ana;
  @override
  Future<Carne?> verificar(String token) async => token == tokenDemo
      ? Carne(nombre: 'Ana R.', numero: 7, activo: true, estado: 'aprobado', token: token,
          desde: DateTime(2026, 12, 1))
      : null;
  @override
  Future<void> subirFoto(XFile foto) async {}
}

class RepositorioCarneSupabase implements RepositorioCarne {
  SupabaseClient get _db => Supabase.instance.client;

  String? _foto(String token, bool tiene) => tiene
      ? '${_db.storage.from('carnes').getPublicUrl('$token.jpg')}?v=${DateTime.now().millisecondsSinceEpoch ~/ 60000}'
      : null;

  @override
  Future<Carne?> miCarne() async {
    final f = await _db.from('socios')
        .select('numero, token_carne, estado, foto_carne, aprobado_en, perfiles(nombre)')
        .eq('id', _db.auth.currentUser!.id).maybeSingle();
    if (f == null) return null;
    final token = f['token_carne'] as String;
    return Carne(
      nombre: (f['perfiles'] as Map)['nombre'] as String,
      numero: f['numero'] as int,
      estado: f['estado'] as String,
      activo: f['estado'] == 'aprobado',
      token: token,
      fotoUrl: _foto(token, f['foto_carne'] == true),
      desde: f['aprobado_en'] == null ? null : DateTime.parse(f['aprobado_en'] as String),
    );
  }

  @override
  Future<Carne?> verificar(String token) async {
    final filas = await _db.rpc('verificar_carne', params: {'p_token': token}) as List;
    if (filas.isEmpty) return null;
    final m = filas.first as Map<String, dynamic>;
    return Carne(
      nombre: m['nombre'] as String,
      numero: m['numero'] as int,
      estado: m['estado'] as String,
      activo: m['activo'] as bool,
      token: token,
      fotoUrl: _foto(token, m['foto'] == true),
      desde: m['desde'] == null ? null : DateTime.parse(m['desde'] as String),
    );
  }

  @override
  Future<void> subirFoto(XFile foto) async {
    final c = await miCarne();
    if (c == null) return;
    await _db.storage.from('carnes').uploadBinary('${c.token}.jpg', await foto.readAsBytes(),
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
    await _db.rpc('marcar_foto_carne');
  }
}

RepositorioCarne repositorioCarne() => modoDemo ? RepositorioCarneDemo() : RepositorioCarneSupabase();

String _iniciales(String nombre) =>
    nombre.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

Widget _foto(Carne c, double tam) => CircleAvatar(
      radius: tam / 2,
      backgroundColor: temaNuevoActivo ? Paleta.crema : Colors.white,
      foregroundImage: c.fotoUrl == null ? null : NetworkImage(c.fotoUrl!),
      child: Text(_iniciales(c.nombre), style: TextStyle(fontSize: tam / 3, color: temaNuevoActivo ? Paleta.nogal : verdeDomi,
          fontWeight: FontWeight.bold)),
    );

/// Carné digital del socio domiciliario.
class CarnePage extends StatefulWidget {
  final RepositorioCarne repo;
  const CarnePage({super.key, required this.repo});
  @override
  State<CarnePage> createState() => _CarnePageState();
}

class _CarnePageState extends State<CarnePage> {
  late Future<Carne?> _f = widget.repo.miCarne();

  Future<void> _cambiarFoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front, maxWidth: 800, imageQuality: 80);
    if (f == null) return;
    await widget.repo.subirFoto(f);
    setState(() => _f = widget.repo.miCarne());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: temaNuevoActivo ? null : const Color(0xFFF2F5F3),
      appBar: AppBar(title: const Text('Mi carné')),
      body: FutureBuilder<Carne?>(
        future: _f,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final c = s.data;
          if (c == null) return const Center(child: Text('Aún no tienes carné.'));
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                TarjetaCarne(carne: c),
                const SizedBox(height: 16),
                if (c.fotoUrl == null && !modoDemo)
                  FilledButton.icon(onPressed: _cambiarFoto, icon: const Icon(Icons.photo_camera),
                      label: const Text('Tomarme la foto del carné')),
                if (c.fotoUrl != null)
                  TextButton.icon(onPressed: _cambiarFoto, icon: const Icon(Icons.photo_camera),
                      label: const Text('Cambiar foto')),
                const SizedBox(height: 8),
                const SizedBox(width: 340, child: Text(
                    'Muéstralo al cliente o al negocio si te lo piden. Al escanear el código verán si '
                    'estás activo en Domi. Si tu cuenta se suspende, el carné deja de ser válido.',
                    textAlign: TextAlign.center)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// El carné en sí (también se usa en la demo).
class TarjetaCarne extends StatelessWidget {
  final Carne carne;
  const TarjetaCarne({super.key, required this.carne});

  @override
  Widget build(BuildContext context) {
    final c = carne;
    final n = temaNuevoActivo;
    if (n) return _suave(c);
    final sobreCab = n ? Paleta.nogal : Colors.white;
    final sobreCabTenue = n ? Paleta.nogal.withValues(alpha: 0.72) : Colors.white70;
    final tenue = n ? Paleta.cremaTenue : Colors.black54;
    return Container(
      width: 340,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(n ? 28 : 20),
        color: n ? Paleta.nogalPanel : Colors.white,
        border: n ? Border.all(color: const Color(0x1FFFFFFF)) : null,
        boxShadow: const [BoxShadow(blurRadius: 18, color: Color(0x22000000), offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          decoration: BoxDecoration(gradient: LinearGradient(
              colors: n ? const [Paleta.matcha, Paleta.matchaHondo] : const [Color(0xFF1B8A5A), Color(0xFF0F5E3C)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(children: [
            Row(children: [
              Icon(Icons.electric_scooter, color: sobreCab),
              SizedBox(width: 8),
              Text('Domi', style: TextStyle(color: sobreCab, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              SizedBox(width: 12),
              Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
                  child: Text('SOCIO DOMICILIARIO',
                      style: TextStyle(color: sobreCabTenue, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)))),
            ]),
            const SizedBox(height: 18),
            _foto(c, 104),
            const SizedBox(height: 12),
            Text(c.nombre, textAlign: TextAlign.center,
                style: TextStyle(color: sobreCab, fontSize: 22, fontWeight: FontWeight.w800)),
            Text(c.numeroTexto, style: TextStyle(color: sobreCabTenue, letterSpacing: 1.5, fontWeight: FontWeight.w600)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: c.activo ? (n ? Paleta.peonia : const Color(0xFFE3F4EA)) : const Color(0xFFFDE7E7),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(c.activo ? '● ACTIVO' : '● NO ACTIVO',
                  style: TextStyle(color: c.activo ? (n ? Paleta.nogal : verdeDomi) : Colors.red.shade700, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: n ? Paleta.crema : Colors.white, borderRadius: BorderRadius.circular(18)),
              child: QrImageView(data: c.enlace, size: 170, eyeStyle: QrEyeStyle(color: n ? Paleta.nogal : verdeDomi,
                eyeShape: QrEyeShape.square), dataModuleStyle: QrDataModuleStyle(color: n ? Paleta.nogal : const Color(0xFF113322),
                dataModuleShape: QrDataModuleShape.square)),
            ),
            const SizedBox(height: 6),
            Text('Escanea para verificar', style: TextStyle(fontSize: 12, color: tenue)),
            Text('San José del Guaviare', style: TextStyle(fontSize: 12, color: tenue)),
          ]),
        ),
      ]),
    );
  }
}

/// Carné con el estilo suave: pieza en relieve, foto hundida, estado en naranja y QR sobre blanco.
Widget _suave(Carne c) => Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(color: Sv.fondo, borderRadius: BorderRadius.circular(44), boxShadow: Sv.relieve(10)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Container(width: 40, height: 40, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
              child: const Icon(Icons.electric_scooter_rounded, color: Sv.texto, size: 22)),
          const SizedBox(width: 10),
          Flexible(child: Text('Domi', style: Sv.t(24, peso: 600, espacio: -0.5), overflow: TextOverflow.ellipsis)),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(shape: BoxShape.rectangle, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Sv.tenue.withValues(alpha: 0.6), width: 1.4)),
              child: Text(c.numeroTexto, style: Sv.t(12, peso: 600, espacio: 1))),
        ]),
        const SizedBox(height: 20),
        Hundido(ancho: 132, alto: 132, radio: 66, profundidad: 6, child: Center(child: _foto(c, 104))),
        const SizedBox(height: 14),
        Text(c.nombre, textAlign: TextAlign.center, style: Sv.t(24, peso: 500, espacio: -0.4)),
        Text('Socio domiciliario', style: Sv.t(14, color: Sv.tenue)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(color: c.activo ? Sv.naranja : const Color(0xFFFDE7E7), borderRadius: BorderRadius.circular(30),
              boxShadow: c.activo ? [BoxShadow(color: Sv.naranja.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))] : null),
          child: Text(c.activo ? '● ACTIVO' : '● NO ACTIVO',
              style: Sv.t(14, peso: 800, espacio: 1.2, color: c.activo ? Sv.texto : const Color(0xFFC62828))),
        ),
        const SizedBox(height: 18),
        Hundido(radio: 30, padding: const EdgeInsets.all(14), profundidad: 5, child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: QrImageView(data: c.enlace, size: 160,
              eyeStyle: const QrEyeStyle(color: Sv.texto, eyeShape: QrEyeShape.circle),
              dataModuleStyle: const QrDataModuleStyle(color: Sv.texto, dataModuleShape: QrDataModuleShape.circle)),
        )),
        const SizedBox(height: 10),
        Text('Escanea para verificar · San José del Guaviare', textAlign: TextAlign.center, style: Sv.t(12, color: Sv.tenue)),
      ]),
    );

/// Página pública que abre el QR: confirma si el socio está activo.
class VerificarCarnePage extends StatelessWidget {
  final String token;
  final RepositorioCarne repo;
  const VerificarCarnePage({super.key, required this.token, required this.repo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sv.fondo,
      body: SafeArea(child: FutureBuilder<Carne?>(
        future: repo.verificar(token),
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final c = s.data;
          final ok = c?.activo == true;
          const rojo = Color(0xFFC62828);
          return Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Relieve(radio: 44, padding: const EdgeInsets.fromLTRB(24, 24, 24, 26), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Container(width: 40, height: 40, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
                    child: const Icon(Icons.electric_scooter_rounded, color: Sv.texto, size: 22)),
                const SizedBox(width: 10),
                Flexible(child: Text('Verificación Domi', style: Sv.t(20, peso: 600), overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 22),
              Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle,
                  color: ok ? Sv.naranja : const Color(0xFFFDE7E7),
                  boxShadow: ok ? [BoxShadow(color: Sv.naranja.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 6))] : Sv.relieve(5)),
                  child: Icon(ok ? Icons.verified_rounded : Icons.gpp_bad_rounded, size: 44, color: ok ? Sv.texto : rojo)),
              const SizedBox(height: 14),
              Text(c == null ? 'Carné no válido' : ok ? 'Socio activo de Domi' : 'Este socio NO está activo',
                  key: const Key('resultado_carne'), textAlign: TextAlign.center,
                  style: Sv.t(26, peso: 600, espacio: -0.4, color: ok ? Sv.texto : rojo)),
              if (c != null) ...[
                const SizedBox(height: 18),
                Hundido(ancho: 130, alto: 130, radio: 65, profundidad: 6, child: Center(child: _foto(c, 104))),
                const SizedBox(height: 12),
                Text(c.nombre, style: Sv.t(22, peso: 500)),
                Text(c.numeroTexto, style: Sv.t(13, color: Sv.tenue, espacio: 1)),
                const SizedBox(height: 14),
                Text('Compara la foto con la persona que tienes enfrente.', textAlign: TextAlign.center, style: Sv.t(14)),
              ],
              if (!ok) ...[
                const SizedBox(height: 12),
                Text('No le entregues pedidos ni dinero. Si tienes dudas, comunícate con Domi.',
                    textAlign: TextAlign.center, style: Sv.t(14, color: rojo)),
              ],
            ])),
          )));
        },
      )),
    );
  }
}
