import 'package:material_ui/material_ui.dart';
import '../tema.dart';
import '../comun/cuenta.dart';
import 'detalle_socio.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import '../suave/estilo_suave.dart';

/// Papel de quien usa el panel.
/// Dueño: todo. Administrador: la operación. Contador: solo finanzas, sin cambiar nada.
enum PapelPanel { dueno, admin, contador }

/// Panel de administración de Domi.
class PanelAdminPage extends StatelessWidget {
  final RepositorioAdmin repo;
  final PapelPanel papel;
  const PanelAdminPage({super.key, required this.repo, this.papel = PapelPanel.dueno});

  @override
  Widget build(BuildContext context) {
    final pestanas = <(Tab, Widget)>[
      if (papel != PapelPanel.admin)
        (const Tab(icon: Icon(Icons.insights), text: 'Resumen'), _Resumen(repo, papel)),
      if (papel != PapelPanel.contador) ...[
        (const Tab(icon: Icon(Icons.list_alt), text: 'Pedidos'), _Pedidos(repo)),
        (const Tab(icon: Icon(Icons.electric_scooter), text: 'Socios'), _Socios(repo)),
        (const Tab(icon: Icon(Icons.chat), text: 'WhatsApp'), _Whatsapp(repo)),
      ],
      if (papel != PapelPanel.admin)
        (const Tab(icon: Icon(Icons.payments), text: 'Liquidación'), _Liquidacion(repo)),
      if (papel != PapelPanel.contador)
        (const Tab(icon: Icon(Icons.settings), text: 'Ajustes'), _Ajustes(repo)),
    ];
    final titulo = switch (papel) {
      PapelPanel.dueno => 'Domi · Dueño',
      PapelPanel.admin => 'Domi · Administración',
      PapelPanel.contador => 'Domi · Contabilidad',
    };
    return Theme(data: temaSuave(), child: DefaultTabController(
      length: pestanas.length,
      child: Scaffold(
        backgroundColor: Sv.fondo,
        body: SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 8), child: Row(children: [
            if (Navigator.of(context).canPop()) ...[
              BotonRedondo(icono: Icons.arrow_back_rounded, tam: 46, ayuda: 'Volver',
                  alTocar: () => Navigator.of(context).maybePop()),
              const SizedBox(width: 14),
            ],
            Expanded(child: Text(titulo, style: Sv.t(26, peso: 500, espacio: -0.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const AccionesCuenta(),
          ])),
          Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 6), child: Relieve(radio: 34, profundidad: 6,
            padding: const EdgeInsets.all(6),
            child: TabBar(isScrollable: true, labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                splashBorderRadius: BorderRadius.circular(30),
                tabs: [for (final p in pestanas) Tab(height: 46, child: Row(mainAxisSize: MainAxisSize.min, children: [
                  p.$1.icon!, const SizedBox(width: 8), Text(p.$1.text!)]))]),
          )),
          Expanded(child: TabBarView(children: [for (final p in pestanas) p.$2])),
        ])),
      ),
    ));
  }
}

/// Lista centrada con espacio para las sombras.
Widget _lista(List<Widget> hijos) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000),
    child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 30), children: hijos)));

/// Fila en relieve (pedidos, socios, liquidación).
class _Fila extends StatelessWidget {
  final Widget? icono;
  final bool lleno;
  final String titulo;
  final String? sub;
  final Widget? fin;
  final VoidCallback? alTocar;
  const _Fila({super.key, this.icono, this.lleno = false, required this.titulo, this.sub, this.fin, this.alTocar});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Relieve(radio: 30, profundidad: 7, tocable: true, child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: alTocar,
          child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 16, 12), child: Row(children: [
            if (icono != null) ...[
              lleno
                  ? Container(width: 46, height: 46, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
                      child: Center(child: icono))
                  : Hundido(ancho: 46, alto: 46, radio: 23, profundidad: 4, child: Center(child: icono)),
              const SizedBox(width: 14),
            ],
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: Sv.t(16, peso: 600), maxLines: 2, overflow: TextOverflow.ellipsis),
              if (sub != null) Text(sub!, style: Sv.t(13, color: Sv.tenue), maxLines: 2, overflow: TextOverflow.ellipsis),
            ])),
            if (fin != null) ...[const SizedBox(width: 10), fin!],
          ])),
        )),
      );
}

Widget _etiqueta(String t, {bool naranja = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: naranja ? Sv.naranja : Sv.hundidoFondo, borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: Sv.t(12, peso: 700, espacio: 0.4)));

/// Resumen del día: ventas, ganancia de Domi y pagos a socios.
/// El dueño ve además la proyección y la meta de equilibrio.
class _Resumen extends StatelessWidget {
  final RepositorioAdmin repo;
  final PapelPanel papel;
  const _Resumen(this.repo, this.papel);

  static const metaEquilibrio = 43; // pedidos/día (documento del proyecto)

  Future<(List<Liquidacion>, List<SocioAdmin>)> _datos() async =>
      (await repo.liquidaciones(hoyColombia()), await repo.socios());

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pedido>>(
      stream: repo.todosLosPedidos(),
      builder: (context, s) {
        final ahora = DateTime.now();
        final hoy = (s.data ?? const <Pedido>[]).where((p) => mismoDiaColombia(p.creadoEn, ahora)).toList();
        return FutureBuilder<(List<Liquidacion>, List<SocioAdmin>)>(
          future: _datos(),
          builder: (context, f) {
            final (liq, socios) = f.data ?? (const <Liquidacion>[], const <SocioAdmin>[]);
            final entregados = hoy.where((p) => p.estado == EstadoPedido.entregado).toList();
            final ventas = liq.fold(0, (a, l) => a + l.totalTarifas);
            final domi = liq.fold(0, (a, l) => a + l.comisionDomi);
            final socioPago = liq.fold(0, (a, l) => a + l.pagoSocio);
            final promedio = entregados.isEmpty ? 0 : (ventas / entregados.length).round();
            final activos = socios.where((x) => x.estado == 'aprobado').length;
            final avance = (entregados.length / metaEquilibrio).clamp(0.0, 1.0);
            return _lista([
              Text('Hoy, ${fechaCorta(hoyColombia())}', style: Sv.t(15, color: Sv.tenue)),
              const SizedBox(height: 14),
              Wrap(spacing: 20, runSpacing: 20, children: [
                _Cifra('Ventas', pesos(ventas), Icons.point_of_sale),
                _Cifra('Ganancia Domi', pesos(domi), Icons.savings, destacado: true),
                _Cifra('A pagar a socios', pesos(socioPago), Icons.electric_scooter),
                _Cifra('Entregados', '${entregados.length}', Icons.check_circle),
                _Cifra('Valor promedio', pesos(promedio), Icons.receipt_long),
                if (papel == PapelPanel.dueno) _Cifra('Socios activos', '$activos', Icons.groups),
              ]),
              if (papel == PapelPanel.dueno) ...[
                const SizedBox(height: 26),
                Relieve(radio: 36, padding: const EdgeInsets.all(20), child: Row(children: [
                  AnilloSuave(valor: avance, centro: '${(avance * 100).round()}%', tam: 96),
                  const SizedBox(width: 18),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Meta de equilibrio: $metaEquilibrio pedidos al día', style: Sv.t(17, peso: 600)),
                    Text('${entregados.length} de $metaEquilibrio hoy', style: Sv.t(14, color: Sv.tenue)),
                    const SizedBox(height: 10),
                    Text('Si todos los días fueran como hoy: ${pesos(domi * 30)} al mes para Domi', style: Sv.t(14, peso: 500)),
                    Text('Antes de costos fijos (unos \$1,75 millones al mes).', style: Sv.t(12, color: Sv.tenue)),
                  ])),
                ])),
              ],
              if (papel == PapelPanel.contador) ...[
                const SizedBox(height: 24),
                Text('Vista de solo lectura. El detalle por socio está en Liquidación.', style: Sv.t(14, color: Sv.tenue)),
              ],
            ]);
          },
        );
      },
    );
  }
}

class _Cifra extends StatelessWidget {
  final String titulo, valor;
  final IconData icono;
  final bool destacado;
  const _Cifra(this.titulo, this.valor, this.icono, {this.destacado = false});

  @override
  Widget build(BuildContext context) {
    final contenido = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icono, size: 18, color: destacado ? Colors.white : Sv.texto),
        const SizedBox(width: 8),
        Flexible(child: Text(titulo, style: Sv.t(13, peso: 500, color: destacado ? Colors.white70 : Sv.tenue),
            maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
      const SizedBox(height: 10),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(valor, style: Sv.t(28, peso: 700, espacio: -0.5, color: destacado ? Sv.naranja : Sv.texto))),
    ]);
    final ancho = MediaQuery.sizeOf(context).width;
    return SizedBox(
      width: ancho < 600 ? (ancho - 60) / 2 : 200,
      child: destacado
          ? Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(borderRadius: BorderRadius.circular(30),
              gradient: const RadialGradient(center: Alignment(-0.5, -0.6), radius: 1.3, colors: [Color(0xFF4A524F), Sv.oscuro]),
              boxShadow: Sv.relieve(7)), child: contenido)
          : Relieve(radio: 30, profundidad: 7, padding: const EdgeInsets.all(18), child: contenido),
    );
  }
}

class _Pedidos extends StatelessWidget {
  final RepositorioAdmin repo;
  const _Pedidos(this.repo);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pedido>>(
      stream: repo.todosLosPedidos(),
      builder: (context, s) {
        final lista = (s.data ?? const <Pedido>[]).reversed.toList();
        final ahora = DateTime.now();
        final deHoy = lista.where((p) => mismoDiaColombia(p.creadoEn, ahora));
        final activos = lista.where((p) =>
            p.estado != EstadoPedido.entregado && p.estado != EstadoPedido.cancelado).length;
        return _lista([
          Wrap(spacing: 20, runSpacing: 20, children: [
            _Dato('Pedidos hoy', '${deHoy.length}'),
            _Dato('En curso', '$activos'),
            _Dato('Entregados hoy', '${deHoy.where((p) => p.estado == EstadoPedido.entregado).length}'),
            _Dato('Ventas hoy', pesos(deHoy.where((p) => p.estado == EstadoPedido.entregado)
                .fold(0, (t, p) => t + p.tarifa))),
          ]),
          const SizedBox(height: 26),
          if (lista.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Sin pedidos todavía.', style: Sv.t(15, color: Sv.tenue))),
          for (final p in lista)
            _Fila(
              lleno: p.estado != EstadoPedido.entregado,
              icono: Icon(p.estado == EstadoPedido.entregado ? Icons.check_rounded : Icons.electric_scooter_rounded,
                  color: p.estado == EstadoPedido.entregado ? Sv.tenue : Sv.texto, size: 22),
              titulo: '${p.recogidaDireccion} → ${p.destinoDireccion}',
              sub: '${p.pagado ? textoEstado(p.estado) : 'Sin pagar'} · ${horaColombia(p.creadoEn)}',
              fin: Text(pesos(p.tarifa), style: Sv.t(18, peso: 700)),
            ),
        ]);
      },
    );
  }
}

class _Dato extends StatelessWidget {
  final String titulo, valor;
  const _Dato(this.titulo, this.valor);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: MediaQuery.sizeOf(context).width < 600 ? (MediaQuery.sizeOf(context).width - 60) / 2 : 170,
        child: Relieve(radio: 30, profundidad: 7, padding: const EdgeInsets.fromLTRB(18, 14, 18, 16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: Sv.t(13, color: Sv.tenue)),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(valor, style: Sv.t(30, peso: 700, espacio: -0.5))),
        ])),
      );
}

class _Socios extends StatefulWidget {
  final RepositorioAdmin repo;
  const _Socios(this.repo);
  @override
  State<_Socios> createState() => _SociosState();
}

class _SociosState extends State<_Socios> {
  late Future<List<SocioAdmin>> _f = widget.repo.socios();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SocioAdmin>>(
      future: _f,
      builder: (context, snap) {
        final lista = snap.data ?? const <SocioAdmin>[];
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (lista.isEmpty) return Center(child: Text('Aún no hay socios registrados.', style: Sv.t(15, color: Sv.tenue)));
        return _lista([
          for (final s in lista)
            _Fila(
              key: Key('socio_${s.id}'),
              lleno: s.estado == 'aprobado',
              icono: Text(s.nombre.split(' ').where((x) => x.isNotEmpty).take(2).map((x) => x[0]).join(),
                  style: Sv.t(15, peso: 700)),
              titulo: s.nombre,
              sub: 'CC ${s.documento} · ${s.telefono}'
                  '${s.whatsappVerificado ? ' · WhatsApp ✓' : ''}'
                  '${s.documentosEnviados ? ' · Documentos enviados' : ' · Sin documentos'}',
              fin: _etiqueta(s.estado.toUpperCase(), naranja: s.estado == 'aprobado'),
              alTocar: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => Theme(data: temaSuave(), child: DetalleSocioPage(repo: widget.repo, socio: s))));
                setState(() { _f = widget.repo.socios(); });
              },
            ),
        ]);
      },
    );
  }
}

class _Whatsapp extends StatefulWidget {
  final RepositorioAdmin repo;
  const _Whatsapp(this.repo);
  @override
  State<_Whatsapp> createState() => _WhatsappState();
}

class _WhatsappState extends State<_Whatsapp> {
  late Future<List<PorConfirmar>> _f = widget.repo.whatsappPorConfirmar();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PorConfirmar>>(
      future: _f,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final lista = snap.data!;
        return _lista([
          Text('Cuando te llegue a WhatsApp un mensaje con el código, revisa que venga del número '
              'registrado y toca "Recibí el código".', style: Sv.t(14, color: Sv.tenue)),
          const SizedBox(height: 20),
          if (lista.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Nadie pendiente por confirmar.', style: Sv.t(15, color: Sv.tenue))),
          for (final p in lista)
            _Fila(
              icono: const Icon(Icons.chat_rounded, color: Sv.texto, size: 22),
              titulo: '${p.nombre} · ${p.rol}',
              sub: 'Número ${p.telefono} · código esperado ${p.codigo}',
              fin: FilledButton(
                key: Key('recibi_${p.id}'),
                onPressed: () async {
                  await widget.repo.confirmarWhatsapp(p.id);
                  setState(() { _f = widget.repo.whatsappPorConfirmar(); });
                },
                child: const Text('Recibí el código'),
              ),
            ),
        ]);
      },
    );
  }
}

class _Liquidacion extends StatefulWidget {
  final RepositorioAdmin repo;
  const _Liquidacion(this.repo);
  @override
  State<_Liquidacion> createState() => _LiquidacionState();
}

class _LiquidacionState extends State<_Liquidacion> {
  DateTime _fecha = hoyColombia();
  late Future<(List<Liquidacion>, List<SocioAdmin>)> _f = _cargar();

  Future<(List<Liquidacion>, List<SocioAdmin>)> _cargar() async =>
      (await widget.repo.liquidaciones(_fecha), await widget.repo.socios());

  @override
  Widget build(BuildContext context) {
    return _lista([
      Row(children: [
        Text('Día: ${fechaCorta(_fecha)}', style: Sv.t(17, peso: 600)),
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: () async {
            final f = await showDatePicker(context: context, initialDate: _fecha,
                firstDate: DateTime(2026), lastDate: hoyColombia());
            if (f != null) setState(() { _fecha = f; _f = _cargar(); });
          },
          child: const Text('Cambiar día'),
        ),
        IconButton(onPressed: () => setState(() { _f = _cargar(); }), icon: const Icon(Icons.refresh)),
      ]),
      const SizedBox(height: 8),
      Text('Comisión escalonada del día: 1-9 → 50%, 10-14 → 55%, 15-19 → 60%, 20-24 → 65%, '
          '25+ → 70% (con Puntaje 80+). Día de racha: 12+ pedidos con Puntaje 80+.', style: Sv.t(13, color: Sv.tenue)),
      const SizedBox(height: 20),
      FutureBuilder<(List<Liquidacion>, List<SocioAdmin>)>(
        future: _f,
        builder: (context, snap) {
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
          final (liq, socios) = snap.data!;
          if (liq.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: Text('Sin entregas ese día.', style: Sv.t(15, color: Sv.tenue)));
          String nombre(String id) => socios.where((s) => s.id == id).firstOrNull?.nombre ?? id;
          final totalSocios = liq.fold(0, (t, l) => t + l.pagoSocio);
          final totalDomi = liq.fold(0, (t, l) => t + l.comisionDomi);
          return Column(children: [
            for (final l in liq)
              _Fila(
                icono: Text('${l.porcentajeSocio}%', style: Sv.t(13, peso: 700)),
                lleno: l.diaCompletado,
                titulo: nombre(l.socioId),
                sub: '${l.pedidos} pedidos · ${pesos(l.totalTarifas)}${l.diaCompletado ? ' · día de racha ✓' : ''}',
                fin: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Pagar ${pesos(l.pagoSocio)}', style: Sv.t(16, peso: 700)),
                  Text('Domi ${pesos(l.comisionDomi)}', style: Sv.t(13, color: Sv.tenue)),
                ]),
              ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: Sv.relieve(7),
                  gradient: const RadialGradient(center: Alignment(-0.5, -0.6), radius: 1.6, colors: [Color(0xFF4A524F), Sv.oscuro])),
              child: Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 8, children: [
                Text('Total del día', style: Sv.t(17, peso: 600, color: Colors.white)),
                Text('Socios ${pesos(totalSocios)} · Domi ${pesos(totalDomi)}', style: Sv.t(17, peso: 700, color: Sv.naranja)),
              ]),
            ),
          ]);
        },
      ),
    ]);
  }
}

class _Ajustes extends StatefulWidget {
  final RepositorioAdmin repo;
  const _Ajustes(this.repo);
  @override
  State<_Ajustes> createState() => _AjustesState();
}

class _AjustesState extends State<_Ajustes> {
  bool? _pruebas;
  final _numero = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.repo.modoPruebas().then((v) { if (mounted) setState(() => _pruebas = v); });
    widget.repo.whatsappDomi().then((v) { if (mounted) _numero.text = v; });
  }

  @override
  Widget build(BuildContext context) {
    return _lista([
      Relieve(radio: 34, padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('WhatsApp de Domi', style: Sv.t(18, peso: 600)),
      Text('Recibe los códigos de verificación de negocios y socios.', style: Sv.t(13, color: Sv.tenue)),
      const SizedBox(height: 14),
      TextField(
        key: const Key('whatsapp_domi'),
        controller: _numero,
        keyboardType: TextInputType.phone,
        style: Sv.t(18, peso: 600),
        decoration: const InputDecoration(hintText: 'Ej.: 3001234567'),
      ),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () async {
            await widget.repo.cambiarWhatsappDomi(_numero.text.trim());
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Número guardado.')));
            }
          },
          child: const Text('Guardar número'),
        ),
      ),
      ])),
      const SizedBox(height: 24),
      Relieve(radio: 34, padding: const EdgeInsets.all(20), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Modo pruebas (pago simulado)', style: Sv.t(18, peso: 600)),
          Text('Permite a los negocios marcar pedidos como pagados sin cobro real. Apágalo antes de lanzar con Wompi.',
              style: Sv.t(13, color: Sv.tenue)),
        ])),
        const SizedBox(width: 12),
        InterruptorSuave(key: const Key('modo_pruebas'), valor: _pruebas ?? false, alCambiar: (v) async {
          if (_pruebas == null) return;
          await widget.repo.cambiarModoPruebas(v);
          setState(() => _pruebas = v);
        }),
      ])),
    ]);
  }
}
