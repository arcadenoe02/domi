import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../datos/repositorio.dart';
import '../comun/cuenta.dart';
import '../comun/datos_personales.dart';
import 'mapa.dart';
import '../suave/negocio_suave.dart';

/// Entrada del negocio: si hay sesión muestra sus pedidos; si no, ingreso o registro.
class AccesoNegocio extends StatelessWidget {
  const AccesoNegocio({super.key});

  @override
  Widget build(BuildContext context) {
    return PuertaCuenta(
      rol: 'negocio',
      titulo: 'Domi Negocios',
      sinPerfil: (_) => const _RegistroNegocioPage(),
      conRol: (_) => FutureBuilder(
        future: Supabase.instance.client.from('negocios').select('id')
            .eq('id', Supabase.instance.client.auth.currentUser!.id).maybeSingle(),
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            return AvisoCuenta(titulo: 'Domi Negocios', mensaje: 'No pudimos cargar tu negocio.\n(${s.error})');
          }
          if (s.data == null) return const _RegistroNegocioPage();
          return NegocioSuave(repo: RepositorioSupabase());
        },
      ),
    );
  }
}

class _RegistroNegocioPage extends StatefulWidget {
  const _RegistroNegocioPage();
  @override
  State<_RegistroNegocioPage> createState() => _RegistroNegocioPageState();
}

class _RegistroNegocioPageState extends State<_RegistroNegocioPage> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _contacto = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _nit = TextEditingController();
  final _documento = TextEditingController();
  bool _autorizo = false;
  LatLng _punto = centroSanJose;
  bool _ocupado = false;

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    if (!_autorizo) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Debes aceptar el tratamiento de datos.')));
      return;
    }
    setState(() => _ocupado = true);
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      await db.from('perfiles').upsert({
        'id': uid, 'rol': 'negocio', 'nombre': _contacto.text.trim(), 'telefono': _telefono.text.trim(),
      }, ignoreDuplicates: true); // el rol no se puede cambiar después
      await db.from('negocios').insert({
        'id': uid, 'nombre_negocio': _nombre.text.trim(), 'direccion': _direccion.text.trim(),
        'nit': _nit.text.trim().isEmpty ? null : _nit.text.trim(),
        'lat': _punto.latitude, 'lng': _punto.longitude,
        'documento_representante': _documento.text.trim(),
        'acepta_datos': true, 'acepta_datos_en': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => NegocioSuave(repo: RepositorioSupabase())));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _ocupado = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo guardar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registra tu negocio'), actions: const [AccionesCuenta()]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, validator: _req,
              decoration: const InputDecoration(labelText: 'Nombre del negocio')),
          TextFormField(controller: _contacto, validator: _req,
              decoration: const InputDecoration(labelText: 'Tu nombre')),
          TextFormField(controller: _telefono, validator: _req, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular')),
          TextFormField(controller: _documento, validator: _req, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tu cédula (representante del negocio)')),
          TextFormField(controller: _nit, decoration: const InputDecoration(labelText: 'NIT (opcional)')),
          TextFormField(controller: _direccion, validator: _req,
              decoration: const InputDecoration(labelText: 'Dirección del negocio')),
          const SizedBox(height: 12),
          const Text('Toca en el mapa dónde queda tu negocio'),
          const SizedBox(height: 8),
          SizedBox(height: 260, child: ClipRRect(borderRadius: BorderRadius.circular(12),
              child: MapaPedido(recogida: _punto, alTocar: (p) => setState(() => _punto = p)))),
          const SizedBox(height: 16),
          CasillaAutorizacion(valor: _autorizo, alCambiar: (v) => setState(() => _autorizo = v)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _ocupado ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
