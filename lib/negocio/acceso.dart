import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../datos/repositorio.dart';
import 'mapa.dart';
import 'pedidos.dart';

/// Entrada del negocio: si hay sesión muestra sus pedidos; si no, ingreso o registro.
class AccesoNegocio extends StatelessWidget {
  const AccesoNegocio({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        if (auth.currentUser == null) return const _IngresoPage();
        return FutureBuilder(
          future: Supabase.instance.client.from('negocios').select('id')
              .eq('id', auth.currentUser!.id).maybeSingle(),
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (s.data == null) return const _RegistroNegocioPage();
            return PedidosNegocioPage(repo: RepositorioSupabase());
          },
        );
      },
    );
  }
}

class _IngresoPage extends StatefulWidget {
  const _IngresoPage();
  @override
  State<_IngresoPage> createState() => _IngresoPageState();
}

class _IngresoPageState extends State<_IngresoPage> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _ocupado = false;

  Future<void> _entrar({required bool crear}) async {
    setState(() => _ocupado = true);
    final auth = Supabase.instance.client.auth;
    try {
      if (crear) {
        await auth.signUp(email: _correo.text.trim(), password: _clave.text);
      } else {
        await auth.signInWithPassword(email: _correo.text.trim(), password: _clave.text);
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Domi Negocios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
            TextField(controller: _correo, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo')),
            TextField(controller: _clave, obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña (mínimo 6)')),
            const SizedBox(height: 20),
            FilledButton(onPressed: _ocupado ? null : () => _entrar(crear: false), child: const Text('Entrar')),
            TextButton(onPressed: _ocupado ? null : () => _entrar(crear: true), child: const Text('Crear cuenta')),
          ]),
        ),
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
  LatLng _punto = centroSanJose;
  bool _ocupado = false;

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _ocupado = true);
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      await db.from('perfiles').upsert({
        'id': uid, 'rol': 'negocio', 'nombre': _contacto.text.trim(), 'telefono': _telefono.text.trim(),
      });
      await db.from('negocios').insert({
        'id': uid, 'nombre_negocio': _nombre.text.trim(), 'direccion': _direccion.text.trim(),
        'nit': _nit.text.trim().isEmpty ? null : _nit.text.trim(),
        'lat': _punto.latitude, 'lng': _punto.longitude,
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => PedidosNegocioPage(repo: RepositorioSupabase())));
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
      appBar: AppBar(title: const Text('Registra tu negocio')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, validator: _req,
              decoration: const InputDecoration(labelText: 'Nombre del negocio')),
          TextFormField(controller: _contacto, validator: _req,
              decoration: const InputDecoration(labelText: 'Tu nombre')),
          TextFormField(controller: _telefono, validator: _req, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular')),
          TextFormField(controller: _nit, decoration: const InputDecoration(labelText: 'NIT (opcional)')),
          TextFormField(controller: _direccion, validator: _req,
              decoration: const InputDecoration(labelText: 'Dirección del negocio')),
          const SizedBox(height: 12),
          const Text('Toca en el mapa dónde queda tu negocio'),
          const SizedBox(height: 8),
          SizedBox(height: 260, child: ClipRRect(borderRadius: BorderRadius.circular(12),
              child: MapaPedido(recogida: _punto, alTocar: (p) => setState(() => _punto = p)))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _ocupado ? null : _guardar, child: const Text('Guardar')),
        ]),
      ),
    );
  }
}
