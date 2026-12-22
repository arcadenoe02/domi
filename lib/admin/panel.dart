import 'package:material_ui/material_ui.dart';
import '../tema.dart';
import '../config.dart';
import '../comun/cuenta.dart';
import 'detalle_socio.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import '../negocio/mapa.dart';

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
    return DefaultTabController(
      length: pestanas.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          actions: const [AccionesCuenta()],
          bottom: TabBar(isScrollable: true, tabs: [for (final p in pestanas) p.$1]),
        ),
        body: TabBarView(children: [for (final p in pestanas) p.$2]),
      ),
    );
  }
}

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
    final t = Theme.of(context).textTheme;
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
            return ListView(padding: const EdgeInsets.all(16), children: [
              Text('Hoy, ${fechaCorta(hoyColombia())}', style: t.titleMedium),
              const SizedBox(height: 12),
              Wrap(spacing: 12, runSpacing: 12, children: [
                _Cifra('Ventas', pesos(ventas), Icons.point_of_sale),
                _Cifra('Ganancia Domi', pesos(domi), Icons.savings, destacado: true),
                _Cifra('A pagar a socios', pesos(socioPago), Icons.electric_scooter),
                _Cifra('Entregados', '${entregados.length}', Icons.check_circle),
                _Cifra('Valor promedio', pesos(promedio), Icons.receipt_long),
                if (papel == PapelPanel.dueno) _Cifra('Socios activos', '$activos', Icons.groups),
              ]),
              if (papel == PapelPanel.dueno) ...[
                const SizedBox(height: 24),
                Text('Meta de equilibrio: $metaEquilibrio pedidos al día', style: t.titleMedium),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: avance, minHeight: 14,
                      color: verdeDomi, backgroundColor: verdeDomi.withValues(alpha: 0.12)),
                ),
                const SizedBox(height: 4),
                Text('${entregados.length} de $metaEquilibrio · ${(avance * 100).round()} %'),
                const SizedBox(height: 16),
                Card(child: ListTile(
                  leading: Icon(Icons.trending_up, color: verdeDomi),
                  title: Text('Si todos los días fueran como hoy: ${pesos(domi * 30)} al mes para Domi'),
                  subtitle: const Text('Antes de costos fijos (unos \$1,75 millones al mes).'),
                )),
              ],
              if (papel == PapelPanel.contador) ...[
                const SizedBox(height: 24),
                const Text('Vista de solo lectura. El detalle por socio está en Liquidación.'),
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
    final t = Theme.of(context).textTheme;
    final cd = ColoresDomi.de(context);
    final n = temaNuevoActivo;
    final fondo = destacado ? cd.resalte : (n ? cd.destacado : null);
    final sobre = destacado ? cd.sobreResalte : (n ? cd.sobreDestacado : null);
    return SizedBox(
      width: 170,
      child: Card(
        color: fondo,
        shape: n ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)) : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: sobre ?? verdeDomi),
            const SizedBox(height: 8),
            Text(titulo, style: t.bodySmall?.copyWith(color: sobre?.withValues(alpha: 0.78), fontWeight: n ? FontWeight.w600 : null)),
            Text(valor, style: t.titleLarge?.copyWith(
                color: sobre, fontWeight: n ? FontWeight.w900 : FontWeight.bold, fontSize: n ? 26 : null)),
          ]),
        ),
      ),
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
        return ListView(padding: const EdgeInsets.all(12), children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            _Dato('Pedidos hoy', '${deHoy.length}'),
            _Dato('En curso', '$activos'),
            _Dato('Entregados hoy', '${deHoy.where((p) => p.estado == EstadoPedido.entregado).length}'),
            _Dato('Ventas hoy', pesos(deHoy.where((p) => p.estado == EstadoPedido.entregado)
                .fold(0, (t, p) => t + p.tarifa))),
          ]),
          const SizedBox(height: 12),
          if (lista.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Sin pedidos todavía.')),
          for (final p in lista)
            Card(child: ListTile(
              leading: Icon(p.estado == EstadoPedido.entregado ? Icons.check_circle : Icons.schedule,
                  color: p.estado == EstadoPedido.entregado ? verdeDomi : Colors.orange),
              title: Text('${pesos(p.tarifa)} · ${p.recogidaDireccion} → ${p.destinoDireccion}'),
              subtitle: Text('${p.pagado ? textoEstado(p.estado) : 'Sin pagar'} · '
                  '${horaColombia(p.creadoEn)}'),
            )),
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
        width: 160,
        child: Card(child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: Theme.of(context).textTheme.bodySmall),
            Text(valor, style: Theme.of(context).textTheme.titleLarge),
          ]),
        )),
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
        if (lista.isEmpty) return const Center(child: Text('Aún no hay socios registrados.'));
        return ListView(padding: const EdgeInsets.all(12), children: [
          for (final s in lista)
            Card(child: ListTile(
              key: Key('socio_${s.id}'),
              title: Text(s.nombre),
              subtitle: Text('CC ${s.documento} · ${s.telefono}'
                  '${s.whatsappVerificado ? ' · WhatsApp ✓' : ''}'
                  '${s.documentosEnviados ? ' · Documentos enviados' : ' · Sin documentos'}'),
              trailing: Chip(label: Text(s.estado)),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => DetalleSocioPage(repo: widget.repo, socio: s)));
                setState(() { _f = widget.repo.socios(); });
              },
            )),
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
        return ListView(padding: const EdgeInsets.all(12), children: [
          const Text('Cuando te llegue a WhatsApp un mensaje con el código, revisa que venga del número '
              'registrado y toca "Recibí el código".'),
          const SizedBox(height: 8),
          if (lista.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nadie pendiente por confirmar.')),
          for (final p in lista)
            Card(child: ListTile(
              title: Text('${p.nombre} · ${p.rol}'),
              subtitle: Text('Número ${p.telefono} · código esperado ${p.codigo}'),
              trailing: FilledButton(
                key: Key('recibi_${p.id}'),
                onPressed: () async {
                  await widget.repo.confirmarWhatsapp(p.id);
                  setState(() { _f = widget.repo.whatsappPorConfirmar(); });
                },
                child: const Text('Recibí el código'),
              ),
            )),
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
    return ListView(padding: const EdgeInsets.all(12), children: [
      Row(children: [
        Text('Día: ${fechaCorta(_fecha)}'),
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
      const Text('Comisión escalonada del día: 1-9 → 50%, 10-14 → 55%, 15-19 → 60%, 20-24 → 65%, '
          '25+ → 70% (con Puntaje 80+). Día de racha: 12+ pedidos con Puntaje 80+.'),
      FutureBuilder<(List<Liquidacion>, List<SocioAdmin>)>(
        future: _f,
        builder: (context, snap) {
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
          final (liq, socios) = snap.data!;
          if (liq.isEmpty) return const Padding(padding: EdgeInsets.all(24), child: Text('Sin entregas ese día.'));
          String nombre(String id) => socios.where((s) => s.id == id).firstOrNull?.nombre ?? id;
          final totalSocios = liq.fold(0, (t, l) => t + l.pagoSocio);
          final totalDomi = liq.fold(0, (t, l) => t + l.comisionDomi);
          return Column(children: [
            for (final l in liq)
              Card(child: ListTile(
                title: Text(nombre(l.socioId)),
                subtitle: Text('${l.pedidos} pedidos · ${pesos(l.totalTarifas)} · socio ${l.porcentajeSocio}%'
                    '${l.diaCompletado ? ' · día de racha ✓' : ''}'),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Pagar ${pesos(l.pagoSocio)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Domi ${pesos(l.comisionDomi)}'),
                ]),
              )),
            ListTile(
              title: const Text('Total del día'),
              trailing: Text('Socios ${pesos(totalSocios)} · Domi ${pesos(totalDomi)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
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
    return ListView(padding: const EdgeInsets.all(12), children: [
      TextField(
        key: const Key('whatsapp_domi'),
        controller: _numero,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(
          labelText: 'WhatsApp de Domi (recibe los códigos de verificación)',
          hintText: 'Ej.: 3001234567',
        ),
      ),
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
      const Divider(),
      SwitchListTile(
        title: const Text('Modo pruebas (pago simulado)'),
        subtitle: const Text('Permite a los negocios marcar pedidos como pagados sin cobro real. '
            'Apágalo antes de lanzar con Wompi.'),
        value: _pruebas ?? false,
        onChanged: _pruebas == null ? null : (v) async {
          await widget.repo.cambiarModoPruebas(v);
          setState(() => _pruebas = v);
        },
      ),
    ]);
  }
}
