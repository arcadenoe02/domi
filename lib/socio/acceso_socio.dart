import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../comun/cuenta.dart';
import '../contrato/contrato.dart';
import '../comun/whatsapp.dart';
import 'documentos_socio.dart';
import '../datos/repositorio.dart';
import '../suave/socio_suave.dart';

/// Entrada del socio: ingreso, registro y espera de aprobación.
class AccesoSocio extends StatelessWidget {
  const AccesoSocio({super.key});

  @override
  Widget build(BuildContext context) {
    return PuertaCuenta(
      rol: 'socio',
      titulo: 'Domi Socios',
      sinPerfil: (_) => const _EstadoSocio(),
      conRol: (_) => const _EstadoSocio(),
    );
  }
}

/// Revisa el registro del socio: sin registro → formulario; pendiente → espera; aprobado → app.
class _EstadoSocio extends StatefulWidget {
  const _EstadoSocio();
  @override
  State<_EstadoSocio> createState() => _EstadoSocioState();
}

class _EstadoSocioState extends State<_EstadoSocio> {
  int _recarga = 0;

  @override
  Widget build(BuildContext context) {
    final db = Supabase.instance.client;
    return FutureBuilder(
      key: ValueKey(_recarga),
      future: db.from('socios')
          .select('estado, verificacion_socio(socio_id), perfiles(nombre, telefono_verificado)')
          .eq('id', db.auth.currentUser!.id).maybeSingle(),
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (s.hasError) {
          return AvisoCuenta(titulo: 'Domi Socios',
              mensaje: 'No pudimos revisar tu registro.\n(${s.error})',
              alReintentar: () => setState(() => _recarga++));
        }
        final datos = s.data;
        final estado = datos?['estado'] as String?;
        if (estado == null) return _RegistroSocio(alGuardar: () => setState(() => _recarga++));
        final v = datos?['verificacion_socio'];
        final docs = v is Map || (v is List && v.isNotEmpty);
        final whatsapp = (datos?['perfiles'] as Map?)?['telefono_verificado'] == true;
        final nombre = (datos?['perfiles'] as Map?)?['nombre'] as String?;
        if (estado == 'pendiente' && !docs) {
          return DocumentosSocioPage(alGuardar: () => setState(() => _recarga++));
        }
        if (estado == 'suspendido') {
          return const AvisoCuenta(titulo: 'Domi Socios',
              mensaje: 'Tu cuenta de socio está suspendida. Comunícate con Domi.');
        }
        if (estado != 'aprobado') {
          return PuertaContrato(repo: RepositorioContratoSupabase(), hijo: AvisoCuenta(titulo: 'Domi Socios',
              mensaje: 'Recibimos tus documentos. Vamos a revisarlos, llamar a tus referencias y '
                  'agendar una cita para entregarte la patineta.'
                  '${whatsapp ? '\n\nWhatsApp confirmado ✓' : ''}',
              accion: whatsapp ? null : (
                'Confirmar mi WhatsApp',
                () async {
                  await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ConfirmarWhatsappPage()));
                  setState(() => _recarga++);
                },
              ),
              alReintentar: () => setState(() => _recarga++)));
        }
        return PuertaContrato(repo: RepositorioContratoSupabase(),
            hijo: SocioSuave(repo: RepositorioSocioSupabase(), nombre: nombre ?? 'Socio Domi', usarGps: true));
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
      appBar: AppBar(title: const Text('Hazte socio Domi'), actions: const [AccionesCuenta()]),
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
