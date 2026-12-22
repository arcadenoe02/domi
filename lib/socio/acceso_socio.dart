import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../comun/ingreso.dart';
import '../datos/repositorio.dart';
import 'inicio_socio.dart';

/// Entrada del socio: ingreso, registro y espera de aprobación.
class AccesoSocio extends StatefulWidget {
  const AccesoSocio({super.key});
  @override
  State<AccesoSocio> createState() => _AccesoSocioState();
}

class _AccesoSocioState extends State<AccesoSocio> {
  int _recarga = 0;

  @override
  Widget build(BuildContext context) {
    final db = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, _) {
        final u = db.auth.currentUser;
        if (u == null) return const IngresoPage(titulo: 'Domi Socios');
        return FutureBuilder(
          key: ValueKey(_recarga),
          future: db.from('socios').select('estado').eq('id', u.id).maybeSingle(),
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            final estado = s.data?['estado'] as String?;
            if (estado == null) return _RegistroSocio(alGuardar: () => setState(() => _recarga++));
            if (estado != 'aprobado') {
              return Scaffold(
                appBar: AppBar(title: const Text('Domi Socios')),
                body: const Center(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Recibimos tu registro. Te avisamos cuando verifiquemos tus datos '
                      'y te asignemos patineta.', textAlign: TextAlign.center),
                )),
              );
            }
            return InicioSocioPage(repo: RepositorioSocioSupabase());
          },
        );
      },
    );
  }
}

class _RegistroSocio extends StatefulWidget {
  final VoidCallback alGuardar;
  const _RegistroSocio({required this.alGuardar});
  @override
  State<_RegistroSocio> createState() => _RegistroSocioState();
}

class _RegistroSocioState extends State<_RegistroSocio> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _documento = TextEditingController();
  bool _ocupado = false;

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _ocupado = true);
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      await db.from('perfiles').upsert({
        'id': uid, 'rol': 'socio', 'nombre': _nombre.text.trim(), 'telefono': _telefono.text.trim(),
      }, ignoreDuplicates: true); // el rol no se puede cambiar después
      await db.from('socios').insert({'id': uid, 'documento': _documento.text.trim()});
      widget.alGuardar();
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
      appBar: AppBar(title: const Text('Hazte socio Domi')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _nombre, validator: _req,
              decoration: const InputDecoration(labelText: 'Nombre completo')),
          TextFormField(controller: _telefono, validator: _req, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular')),
          TextFormField(controller: _documento, validator: _req, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cédula')),
          const SizedBox(height: 16),
          FilledButton(onPressed: _ocupado ? null : _guardar, child: const Text('Enviar registro')),
        ]),
      ),
    );
  }
}
