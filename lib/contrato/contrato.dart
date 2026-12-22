import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import '../tema.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../negocio/mapa.dart';

class Contrato {
  final int version;
  final String titulo;
  final String texto;
  final String huella;
  const Contrato({required this.version, required this.titulo, required this.texto, required this.huella});
  /// El texto que se muestra es exactamente el que guarda la base de datos.
  bool get integro => sha256.convert(utf8.encode(texto)).toString() == huella;
}

class Aceptacion {
  final int version;
  final String huella;
  final DateTime aceptadoEn;
  final String? ip;
  final String? dispositivo;
  const Aceptacion({required this.version, required this.huella, required this.aceptadoEn, this.ip, this.dispositivo});
  factory Aceptacion.desde(Map m) => Aceptacion(
      version: m['version'] as int,
      huella: m['huella'] as String,
      aceptadoEn: m['aceptado_en'] is DateTime ? m['aceptado_en'] as DateTime : DateTime.parse(m['aceptado_en'] as String),
      ip: m['ip'] as String?,
      dispositivo: m['dispositivo'] as String?);
}

abstract class RepositorioContrato {
  Future<Contrato> vigente();
  Future<Contrato> version(int v);
  /// Aceptaciones de un socio (null = el socio de esta sesión).
  Future<List<Aceptacion>> aceptaciones([String? socioId]);
  /// Confirma con la contraseña de la cuenta y registra la aceptación.
  Future<void> aceptar(Contrato c, String clave);
  Future<bool> pendiente() async {
    final v = await vigente();
    return !(await aceptaciones()).any((a) => a.version == v.version);
  }
}

String dispositivoActual() =>
    '${kIsWeb ? 'Navegador web' : 'App'} · ${defaultTargetPlatform.name}';

class RepositorioContratoDemo extends RepositorioContrato {
  final AlmacenDemo almacen;
  final String socioId;
  RepositorioContratoDemo(this.almacen, {this.socioId = 'socio-demo'});

  @override
  Future<Contrato> vigente() async {
    final t = await rootBundle.loadString('contratos/socio_v1.md');
    return Contrato(version: 1, titulo: 'Contrato de socio domiciliario (borrador v1)', texto: t,
        huella: sha256.convert(utf8.encode(t)).toString());
  }

  @override
  Future<Contrato> version(int v) => vigente();

  @override
  Future<List<Aceptacion>> aceptaciones([String? socioId]) async {
    final m = almacen.aceptacionesContrato[socioId ?? this.socioId];
    return m == null ? [] : [Aceptacion.desde(m)];
  }

  @override
  Future<void> aceptar(Contrato c, String clave) async {
    if (clave.trim().isEmpty) throw 'Escribe tu contraseña para confirmar.';
    almacen.aceptacionesContrato[socioId] = {
      'version': c.version, 'huella': c.huella, 'aceptado_en': DateTime.now().toUtc(),
      'ip': '181.0.0.1 (demo)', 'dispositivo': dispositivoActual(),
    };
  }
}

class RepositorioContratoSupabase extends RepositorioContrato {
  SupabaseClient get _db => Supabase.instance.client;

  Contrato _de(Map m) => Contrato(version: m['version'] as int, titulo: m['titulo'] as String,
      texto: m['texto'] as String, huella: m['huella'] as String);

  @override
  Future<Contrato> vigente() async => _de(await _db.from('contratos').select()
      .order('version', ascending: false).limit(1).single());

  @override
  Future<Contrato> version(int v) async => _de(await _db.from('contratos').select().eq('version', v).single());

  @override
  Future<List<Aceptacion>> aceptaciones([String? socioId]) async {
    final filas = await _db.from('contrato_aceptaciones').select()
        .eq('socio_id', socioId ?? _db.auth.currentUser!.id).order('version', ascending: false);
    return filas.map(Aceptacion.desde).toList();
  }

  @override
  Future<void> aceptar(Contrato c, String clave) async {
    final correo = _db.auth.currentUser?.email;
    if (correo == null) throw 'Vuelve a iniciar sesión.';
    try {
      await _db.auth.signInWithPassword(email: correo, password: clave);
    } on AuthException {
      throw 'La contraseña no es correcta.';
    }
    await _db.rpc('aceptar_contrato', params: {'p_version': c.version, 'p_dispositivo': dispositivoActual()});
  }
}

RepositorioContrato repositorioContrato() =>
    modoDemo ? RepositorioContratoDemo(AlmacenDemo.instancia) : RepositorioContratoSupabase();

// ---------- Texto del contrato (Markdown sencillo) ----------

List<InlineSpan> _negritas(String linea, TextStyle base) {
  final partes = linea.split('**');
  return [
    for (var i = 0; i < partes.length; i++)
      TextSpan(text: partes[i], style: i.isOdd ? base.copyWith(fontWeight: FontWeight.bold) : base),
  ];
}

class TextoContrato extends StatelessWidget {
  final String texto;
  const TextoContrato({super.key, required this.texto});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final base = t.bodyMedium!.copyWith(height: 1.45);
    final hijos = <Widget>[];
    final tabla = <List<String>>[];
    void cerrarTabla() {
      if (tabla.isEmpty) return;
      hijos.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Table(
          border: TableBorder.all(color: ColoresDomi.de(context).borde),
          children: [
            for (var i = 0; i < tabla.length; i++)
              TableRow(
                decoration: i == 0 ? BoxDecoration(color: ColoresDomi.de(context).suave) : null,
                children: [for (final c in tabla[i])
                  Padding(padding: const EdgeInsets.all(6), child: Text(c,
                      style: i == 0 ? base.copyWith(fontWeight: FontWeight.bold) : base))],
              ),
          ],
        ),
      ));
      tabla.clear();
    }

    for (final l in texto.split('\n')) {
      if (l.startsWith('|')) {
        if (!l.contains('---')) tabla.add(l.split('|').map((c) => c.trim()).where((c) => c.isNotEmpty).toList());
        continue;
      }
      cerrarTabla();
      if (l.trim().isEmpty) {
        hijos.add(const SizedBox(height: 8));
      } else if (l.startsWith('# ')) {
        hijos.add(Text(l.substring(2), textAlign: TextAlign.center,
            style: t.titleLarge!.copyWith(fontWeight: FontWeight.bold)));
      } else if (l.startsWith('## ')) {
        hijos.add(Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(l.substring(3), style: t.titleMedium!.copyWith(color: verdeDomi, fontWeight: FontWeight.bold))));
      } else {
        final pendiente = l.contains('PENDIENTE') || l.contains('BORRADOR');
        hijos.add(Container(
          color: l.startsWith('**BORRADOR') ? ColoresDomi.de(context).aviso : null,
          padding: l.startsWith('**BORRADOR') ? const EdgeInsets.all(8) : EdgeInsets.zero,
          child: Text.rich(TextSpan(children: _negritas(l, pendiente && l.startsWith('**BORRADOR')
              ? base.copyWith(color: ColoresDomi.de(context).sobreAviso) : base))),
        ));
      }
    }
    cerrarTabla();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos);
  }
}

// ---------- Copia en PDF ----------

String _pdfSeguro(String s) => s.replaceAll('—', '-').replaceAll('≥', '>=').replaceAll('“', '"').replaceAll('”', '"');

Future<Uint8List> pdfContrato(Contrato c, Aceptacion? a, String nombre) async {
  final doc = pw.Document(title: c.titulo, author: 'Domi');
  final cuerpo = <pw.Widget>[];
  final tabla = <List<String>>[];
  void cerrarTabla() {
    if (tabla.isEmpty) return;
    cuerpo.add(pw.TableHelper.fromTextArray(data: List.of(tabla), cellStyle: const pw.TextStyle(fontSize: 9),
        headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)));
    tabla.clear();
  }

  pw.Widget parrafo(String l, double tam, {bool negrita = false}) {
    final partes = _pdfSeguro(l).split('**');
    return pw.RichText(text: pw.TextSpan(children: [
      for (var i = 0; i < partes.length; i++)
        pw.TextSpan(text: partes[i], style: pw.TextStyle(fontSize: tam,
            fontWeight: negrita || i.isOdd ? pw.FontWeight.bold : pw.FontWeight.normal)),
    ]));
  }

  for (final l in c.texto.split('\n')) {
    if (l.startsWith('|')) {
      if (!l.contains('---')) tabla.add(l.split('|').map((x) => _pdfSeguro(x.trim())).where((x) => x.isNotEmpty).toList());
      continue;
    }
    cerrarTabla();
    if (l.trim().isEmpty) {
      cuerpo.add(pw.SizedBox(height: 5));
    } else if (l.startsWith('# ')) {
      cuerpo.add(pw.Center(child: parrafo(l.substring(2), 13, negrita: true)));
    } else if (l.startsWith('## ')) {
      cuerpo.add(pw.Padding(padding: const pw.EdgeInsets.only(top: 6), child: parrafo(l.substring(3), 11, negrita: true)));
    } else {
      cuerpo.add(parrafo(l, 9.5));
    }
  }
  cerrarTabla();
  cuerpo.add(pw.SizedBox(height: 16));
  cuerpo.add(pw.Container(
    padding: const pw.EdgeInsets.all(10),
    decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.green800)),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('CONSTANCIA DE ACEPTACIÓN ELECTRÓNICA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
      pw.SizedBox(height: 4),
      if (a == null)
        pw.Text('Este contrato aún no ha sido aceptado.', style: const pw.TextStyle(fontSize: 9))
      else ...[
        pw.Text(_pdfSeguro('Aceptado por: $nombre'), style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Versión: ${a.version}', style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Fecha y hora (Colombia): ${fechaCorta(enColombia(a.aceptadoEn))} ${horaColombia(a.aceptadoEn)}',
            style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Huella SHA-256 del texto: ${a.huella}', style: const pw.TextStyle(fontSize: 8)),
        if (a.ip != null && a.ip!.isNotEmpty) pw.Text('IP: ${a.ip}', style: const pw.TextStyle(fontSize: 9)),
        if (a.dispositivo != null) pw.Text(_pdfSeguro('Dispositivo: ${a.dispositivo}'), style: const pw.TextStyle(fontSize: 9)),
        pw.Text('Confirmado con la contraseña personal de la cuenta (Ley 527 de 1999, Decreto 2364 de 2012).',
            style: const pw.TextStyle(fontSize: 8)),
      ],
    ]),
  ));
  doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.letter, margin: const pw.EdgeInsets.all(40),
      build: (_) => cuerpo,
      footer: (ctx) => pw.Align(alignment: pw.Alignment.centerRight,
          child: pw.Text('Domi · versión ${c.version} · página ${ctx.pageNumber} de ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)))));
  return doc.save();
}

Future<void> descargarCopia(Contrato c, Aceptacion? a, String nombre) async {
  final bytes = await pdfContrato(c, a, nombre);
  await Printing.sharePdf(bytes: bytes, filename: 'contrato-domi-v${c.version}.pdf');
}

// ---------- Pantallas ----------

/// El socio lee el contrato completo, marca que lo leyó y lo acepta con su contraseña.
class AceptarContratoPage extends StatefulWidget {
  final RepositorioContrato repo;
  final VoidCallback alAceptar;
  const AceptarContratoPage({super.key, required this.repo, required this.alAceptar});
  @override
  State<AceptarContratoPage> createState() => _AceptarContratoPageState();
}

class _AceptarContratoPageState extends State<AceptarContratoPage> {
  late final Future<Contrato> _f = widget.repo.vigente();
  final _scroll = ScrollController();
  bool _llegoAlFinal = false;
  bool _leido = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!_llegoAlFinal && _scroll.position.pixels >= _scroll.position.maxScrollExtent - 40) {
        setState(() => _llegoAlFinal = true);
      }
    });
  }

  Future<void> _aceptar(Contrato c) async {
    final clave = TextEditingController();
    String? error;
    var enviando = false;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) => AlertDialog(
        title: const Text('Firmar el contrato'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Escribe tu contraseña de Domi. Esa es tu firma electrónica: '
              'confirma que eres tú quien acepta.'),
          const SizedBox(height: 12),
          TextField(key: const Key('clave_contrato'), controller: clave, obscureText: true, autofocus: true,
              decoration: InputDecoration(labelText: 'Contraseña', errorText: error)),
        ]),
        actions: [
          TextButton(onPressed: enviando ? null : () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('firmar_contrato'),
            onPressed: enviando ? null : () async {
              set(() { enviando = true; error = null; });
              try {
                await widget.repo.aceptar(c, clave.text);
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                set(() { enviando = false; error = e is String ? e : 'No pudimos guardar la firma. Intenta de nuevo.'; });
              }
            },
            child: const Text('Firmar'),
          ),
        ],
      )),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contrato firmado. Puedes descargar tu copia en "Mi contrato".')));
      widget.alAceptar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tu contrato con Domi'), actions: const []),
      body: FutureBuilder<Contrato>(
        future: _f,
        builder: (context, s) {
          if (s.hasError) return Center(child: Text('No pudimos cargar el contrato.\n${s.error}', textAlign: TextAlign.center));
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final c = s.data!;
          return Column(children: [
            Container(
              width: double.infinity,
              color: ColoresDomi.de(context).suave,
              padding: const EdgeInsets.all(12),
              child: Text(_llegoAlFinal
                  ? 'Ya llegaste al final. Si estás de acuerdo, marca la casilla y firma.'
                  : 'Lee el contrato completo hasta el final para poder firmarlo.'),
            ),
            Expanded(child: Scrollbar(controller: _scroll, thumbVisibility: true, child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(18),
              child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
                  child: TextoContrato(texto: c.texto))),
            ))),
            SafeArea(top: false, child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CheckboxListTile(
                  key: const Key('leido_contrato'),
                  value: _leido,
                  onChanged: _llegoAlFinal ? (v) => setState(() => _leido = v ?? false) : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Leí todo el contrato y acepto sus condiciones'),
                ),
                SizedBox(width: double.infinity, child: FilledButton.icon(
                  key: const Key('aceptar_contrato'),
                  onPressed: _leido && c.integro ? () => _aceptar(c) : null,
                  icon: const Icon(Icons.draw),
                  label: const Text('Acepto y firmo'),
                )),
                if (!c.integro) Text('El texto no coincide con el guardado. Avisa a Domi.',
                    style: TextStyle(color: ColoresDomi.de(context).peligro)),
              ]),
            )),
          ]);
        },
      ),
    );
  }
}

/// Copia del contrato firmado (para el socio o para administración).
class MiContratoPage extends StatelessWidget {
  final RepositorioContrato repo;
  final String nombre;
  final String? socioId;
  const MiContratoPage({super.key, required this.repo, required this.nombre, this.socioId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(socioId == null ? 'Mi contrato' : 'Contrato de $nombre')),
      body: FutureBuilder<(List<Aceptacion>, Contrato)>(
        future: () async {
          final acs = await repo.aceptaciones(socioId);
          final c = acs.isEmpty ? await repo.vigente() : await repo.version(acs.first.version);
          return (acs, c);
        }(),
        builder: (context, s) {
          if (s.hasError) return Center(child: Text('No pudimos cargar el contrato.\n${s.error}'));
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final (acs, c) = s.data!;
          final a = acs.isEmpty ? null : acs.first;
          return ListView(padding: const EdgeInsets.all(18), children: [
            Card(
              color: a == null ? ColoresDomi.de(context).aviso : ColoresDomi.de(context).suave,
              child: Padding(padding: const EdgeInsets.all(14), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a == null ? 'Aún no ha firmado el contrato' : '✓ Firmado electrónicamente',
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold)),
                if (a != null) ...[
                  const SizedBox(height: 6),
                  Text('Versión ${a.version} · ${fechaCorta(enColombia(a.aceptadoEn))} a las ${horaColombia(a.aceptadoEn)}'),
                  if (a.dispositivo != null) Text('Desde: ${a.dispositivo}${a.ip == null || a.ip!.isEmpty ? '' : ' · IP ${a.ip}'}'),
                  Text('Huella: ${a.huella.length > 16 ? '${a.huella.substring(0, 16)}…' : a.huella}', style: TextStyle(fontSize: 12, color: ColoresDomi.de(context).tenue)),
                ],
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('descargar_contrato'),
                  onPressed: () => descargarCopia(c, a, nombre),
                  icon: const Icon(Icons.download),
                  label: const Text('Descargar copia en PDF'),
                ),
              ])),
            ),
            const SizedBox(height: 12),
            TextoContrato(texto: c.texto),
          ]);
        },
      ),
    );
  }
}

/// Muestra el contrato para firmar si hay una versión pendiente; si no, la pantalla normal.
class PuertaContrato extends StatefulWidget {
  final RepositorioContrato repo;
  final Widget hijo;
  const PuertaContrato({super.key, required this.repo, required this.hijo});
  @override
  State<PuertaContrato> createState() => _PuertaContratoState();
}

class _PuertaContratoState extends State<PuertaContrato> {
  late Future<bool> _f = widget.repo.pendiente();
  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _f,
        builder: (context, s) {
          if (!s.hasData && !s.hasError) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          if (s.data == true) {
            return AceptarContratoPage(repo: widget.repo, alAceptar: () => setState(() { _f = widget.repo.pendiente(); }));
          }
          return widget.hijo;
        },
      );
}
