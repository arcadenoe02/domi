import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../comun/cuenta.dart';
import '../comun/datos_personales.dart';

/// Segundo paso del registro del socio: documentos, dirección y referencias.
class DocumentosSocioPage extends StatefulWidget {
  final VoidCallback alGuardar;
  const DocumentosSocioPage({super.key, required this.alGuardar});
  @override
  State<DocumentosSocioPage> createState() => _DocumentosSocioPageState();
}

class _Referencia {
  final nombre = TextEditingController();
  final telefono = TextEditingController();
  final relacion = TextEditingController();
}

class _DocumentosSocioPageState extends State<DocumentosSocioPage> {
  final _form = GlobalKey<FormState>();
  final _direccion = TextEditingController();
  final _barrio = TextEditingController();
  DateTime? _nacimiento;
  final _fotos = <String, XFile?>{'cedula_frente': null, 'cedula_reverso': null, 'selfie': null};
  final _refs = [_Referencia(), _Referencia()];
  bool _autorizo = false;
  bool _ocupado = false;

  static const _titulosFoto = {
    'cedula_frente': 'Foto de la cédula (frente)',
    'cedula_reverso': 'Foto de la cédula (reverso)',
    'selfie': 'Selfie sosteniendo tu cédula',
  };

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  Future<void> _elegirFoto(String clave) async {
    final f = await ImagePicker().pickImage(
      source: clave == 'selfie' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600, imageQuality: 80,
      preferredCameraDevice: CameraDevice.front,
    );
    if (f != null) setState(() => _fotos[clave] = f);
  }

  Future<void> _enviar() async {
    final faltaFoto = _fotos.values.any((f) => f == null);
    if (!_form.currentState!.validate() || _nacimiento == null || faltaFoto || !_autorizo) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Completa todos los datos, las 3 fotos y la autorización.')));
      return;
    }
    setState(() => _ocupado = true);
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      final rutas = <String, String>{};
      for (final e in _fotos.entries) {
        final ruta = '$uid/${e.key}.jpg';
        await db.storage.from('documentos').uploadBinary(ruta, await e.value!.readAsBytes(),
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
        rutas[e.key] = ruta;
      }
      await db.from('verificacion_socio').insert({
        'socio_id': uid,
        'fecha_nacimiento': _nacimiento!.toIso8601String().substring(0, 10),
        'direccion': _direccion.text.trim(),
        'barrio': _barrio.text.trim(),
        ...rutas,
        'referencias': [
          for (final r in _refs)
            {'nombre': r.nombre.text.trim(), 'telefono': r.telefono.text.trim(), 'relacion': r.relacion.text.trim()},
        ],
        'acepta_datos': true,
      });
      widget.alGuardar();
    } catch (e) {
      if (mounted) {
        setState(() => _ocupado = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo enviar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tus documentos'), actions: const [AccionesCuenta()]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Como te entregaremos una patineta en comodato, necesitamos verificar tu '
              'identidad. Tus documentos solo los ve el equipo de Domi.'),
          const SizedBox(height: 16),
          Text('Tus datos', style: t.titleMedium),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_nacimiento == null ? 'Fecha de nacimiento'
                : 'Nacimiento: ${_nacimiento!.day}/${_nacimiento!.month}/${_nacimiento!.year}'),
            trailing: const Icon(Icons.calendar_month),
            onTap: () async {
              final ahora = DateTime.now();
              final f = await showDatePicker(context: context,
                  initialDate: DateTime(ahora.year - 25), firstDate: DateTime(1950),
                  lastDate: DateTime(ahora.year - 18, ahora.month, ahora.day));
              if (f != null) setState(() => _nacimiento = f);
            },
          ),
          TextFormField(controller: _direccion, validator: _req,
              decoration: const InputDecoration(labelText: 'Dirección donde vives')),
          TextFormField(controller: _barrio, validator: _req,
              decoration: const InputDecoration(labelText: 'Barrio')),
          const SizedBox(height: 20),
          Text('Fotos', style: t.titleMedium),
          for (final clave in _fotos.keys)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_fotos[clave] == null ? Icons.add_a_photo : Icons.check_circle,
                  color: _fotos[clave] == null ? null : Colors.green),
              title: Text(_titulosFoto[clave]!),
              subtitle: Text(_fotos[clave]?.name ?? 'Toca para subir'),
              onTap: () => _elegirFoto(clave),
            ),
          const SizedBox(height: 20),
          Text('Referencias personales', style: t.titleMedium),
          const Text('Dos personas que te conozcan (no familiares que vivan contigo). Las llamaremos.'),
          for (var i = 0; i < _refs.length; i++) ...[
            const SizedBox(height: 8),
            Text('Referencia ${i + 1}', style: t.labelLarge),
            TextFormField(controller: _refs[i].nombre, validator: _req,
                decoration: const InputDecoration(labelText: 'Nombre completo')),
            TextFormField(controller: _refs[i].telefono, keyboardType: TextInputType.phone,
                validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10 ? 'Celular de 10 dígitos' : null,
                decoration: const InputDecoration(labelText: 'Celular')),
            TextFormField(controller: _refs[i].relacion, validator: _req,
                decoration: const InputDecoration(labelText: '¿Qué es tuyo? (amigo, exjefe, vecino...)')),
          ],
          const SizedBox(height: 16),
          CasillaAutorizacion(valor: _autorizo, alCambiar: (v) => setState(() => _autorizo = v)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _ocupado ? null : _enviar,
              child: Text(_ocupado ? 'Enviando...' : 'Enviar documentos')),
        ]),
      ),
    );
  }
}
