import 'package:material_ui/material_ui.dart';
import '../suave/estilo_suave.dart';
import '../suave/socio_suave.dart' show temaSuave;
import '../logica/hora.dart';
import '../contrato/contrato.dart';
import 'package:url_launcher/url_launcher.dart';
import '../comun/cuenta.dart';
import '../comun/whatsapp.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';

/// Revisión de un socio: documentos, referencias, lista de verificación y aprobación.
class DetalleSocioPage extends StatefulWidget {
  final RepositorioAdmin repo;
  final SocioAdmin socio;
  const DetalleSocioPage({super.key, required this.repo, required this.socio});
  @override
  State<DetalleSocioPage> createState() => _DetalleSocioPageState();
}

class _DetalleSocioPageState extends State<DetalleSocioPage> {
  Map<String, dynamic>? _verif;
  Map<String, dynamic> _rev = {};
  final _notas = TextEditingController();
  bool _cargado = false;
  late String _estado = widget.socio.estado;
  late bool _waOk = widget.socio.whatsappVerificado;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final v = await widget.repo.verificacion(widget.socio.id);
    final r = await widget.repo.revision(widget.socio.id);
    if (!mounted) return;
    setState(() { _verif = v; _rev = r; _notas.text = (r['notas'] as String?) ?? ''; _cargado = true; });
  }

  void _aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _marcar(String clave, bool valor) async {
    setState(() => _rev = {..._rev, clave: valor});
    await widget.repo.guardarRevision(widget.socio.id, {clave: valor});
  }

  Future<void> _cambiarEstado(String estado) async {
    try {
      await widget.repo.guardarRevision(widget.socio.id, {'notas': _notas.text.trim()});
      await widget.repo.cambiarEstadoSocio(widget.socio.id, estado);
      setState(() => _estado = estado);
      _aviso(estado == 'aprobado' ? 'Socio aprobado.' : 'Estado actualizado.');
    } catch (e) {
      _aviso(e.toString().replaceFirst(RegExp(r'^.*?(Exception|StateError|Bad state): ?'), ''));
    }
  }

  Future<void> _verFoto(String titulo, String? ruta) async {
    final url = ruta == null ? null : await widget.repo.urlDocumento(ruta);
    if (!mounted) return;
    showDialog<void>(context: context, builder: (c) => AlertDialog(
      title: Text(titulo),
      content: url == null
          ? const Text('Sin foto (modo demostración).')
          : InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.socio;
    final completo = chequeosSocio.keys.every((k) => _rev[k] == true);
    final v = _verif;
    return Scaffold(
      appBar: AppBar(title: Text(s.nombre), actions: const [AccionesCuenta()]),
      body: !_cargado ? const Center(child: CircularProgressIndicator()) : Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760), child: ListView(key: const Key('detalle_lista'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          SeccionSuave(hijos: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text('Estado: $_estado')),
              Chip(avatar: Icon(_waOk ? Icons.check : Icons.close, size: 18),
                  label: Text(_waOk ? 'WhatsApp confirmado' : 'WhatsApp sin confirmar')),
            ]),
            const SizedBox(height: 10),
            Text('Cédula ${s.documento} · Cel ${s.telefono}', style: Sv.t(16, peso: 500)),
            if (!_waOk && s.codigoWhatsapp != null)
              Row(children: [
                Expanded(child: Text('Código de WhatsApp esperado: ${s.codigoWhatsapp}', style: Sv.t(14))),
                TextButton(
                  onPressed: () async {
                    await widget.repo.confirmarWhatsapp(s.id);
                    setState(() => _waOk = true);
                  },
                  child: const Text('Recibí el código'),
                ),
              ]),
            TextButton.icon(
              onPressed: () => launchUrl(Uri.parse('https://wa.me/${numeroWa(s.telefono)}')),
              icon: const Icon(Icons.chat), label: const Text('Escribirle por WhatsApp'),
            ),
          ]),
          if (v == null)
            SeccionSuave(hijos: [Text('Todavía no ha enviado documentos.', style: Sv.t(15, color: Sv.tenue))])
          else ...[
            SeccionSuave(titulo: 'Datos', hijos: [
              Text('Nacimiento: ${v['fecha_nacimiento']}', style: Sv.t(15)),
              Text('Dirección: ${v['direccion']} · Barrio ${v['barrio']}', style: Sv.t(15)),
              Text('Autorizó tratamiento de datos: ${(v['acepta_datos_en'] as String?)?.substring(0, 10) ?? 'sí'}', style: Sv.t(15)),
            ]),
            SeccionSuave(titulo: 'Fotos', hijos: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final (k, titulo) in [('cedula_frente', 'Cédula frente'), ('cedula_reverso', 'Cédula reverso'), ('selfie', 'Selfie con cédula')])
                  OutlinedButton.icon(onPressed: () => _verFoto(titulo, v[k] as String?),
                      icon: const Icon(Icons.image), label: Text(titulo)),
              ]),
            ]),
            SeccionSuave(titulo: 'Referencias', hijos: [
              for (final r in (v['referencias'] as List).cast<Map>())
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${r['nombre']} (${r['relacion']})'),
                  subtitle: Text('${r['telefono']}'),
                  trailing: BotonRedondo(icono: Icons.call_rounded, tam: 44, ayuda: 'Llamar',
                      alTocar: () => launchUrl(Uri.parse('tel:${r['telefono']}'))),
                ),
            ]),
          ],
          SeccionSuave(titulo: 'Contrato', hijos: [
            FutureBuilder<List<Aceptacion>>(
              future: repositorioContrato().aceptaciones(widget.socio.id),
              builder: (context, s) {
                final a = (s.data?.isNotEmpty ?? false) ? s.data!.first : null;
                return ListTile(
                  key: const Key('estado_contrato'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(a == null ? Icons.pending_actions : Icons.verified,
                      color: a == null ? Sv.tenue : Sv.naranja),
                  title: Text(a == null ? 'Aún no ha firmado el contrato'
                      : 'Firmó la versión ${a.version} el ${fechaCorta(enColombia(a.aceptadoEn))} a las ${horaColombia(a.aceptadoEn)}'),
                  subtitle: const Text('Para aprobarlo debe haber firmado la versión vigente.'),
                  trailing: TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Theme(data: temaSuave(),
                        child: MiContratoPage(repo: repositorioContrato(), nombre: widget.socio.nombre, socioId: widget.socio.id)))),
                    child: const Text('Ver'),
                  ),
                );
              },
            ),
          ]),
          SeccionSuave(titulo: 'Lista de verificación', hijos: [
            for (final e in chequeosSocio.entries)
              CheckboxListTile(
                key: Key(e.key),
                contentPadding: EdgeInsets.zero,
                value: _rev[e.key] == true,
                onChanged: v == null ? null : (x) => _marcar(e.key, x ?? false),
                title: Text(e.value, style: Sv.t(15)),
              ),
            const SizedBox(height: 8),
            TextField(controller: _notas, maxLines: 3,
                decoration: const InputDecoration(hintText: 'Notas internas (no las ve el socio)')),
          ]),
          if (_estado != 'aprobado')
            FilledButton.icon(
              key: const Key('aprobar'),
              onPressed: completo ? () => _cambiarEstado('aprobado') : null,
              icon: const Icon(Icons.verified),
              label: Text(completo ? 'Aprobar y entregar patineta' : 'Completa la lista para aprobar'),
            ),
          if (_estado == 'aprobado')
            OutlinedButton(onPressed: () => _cambiarEstado('suspendido'), child: const Text('Suspender')),
        ],
      ))),
    );
  }
}
