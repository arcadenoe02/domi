import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../config.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import '../negocio/mensaje_cliente.dart';
import '../negocio/nuevo_pedido.dart';
import '../cliente/seguimiento.dart' show minutosLlegada;
import 'estilo_suave.dart';
import 'socio_suave.dart' show temaSuave;

/// App del negocio con el estilo suave y líquido.
class NegocioSuave extends StatefulWidget {
  final RepositorioNegocio repo;
  /// Para el reloj de llegada de cada pedido en camino (usa el mismo enlace de seguimiento del cliente).
  final RepositorioSeguimiento? seguimiento;
  const NegocioSuave({super.key, required this.repo, this.seguimiento});
  @override
  State<NegocioSuave> createState() => _NegocioSuaveState();
}

class _NegocioSuaveState extends State<NegocioSuave> {
  late final Future<Negocio> _negocio = widget.repo.miNegocio();
  late final Stream<List<Pedido>> _pedidos = widget.repo.misPedidos();
  String? _abierto;

  @override
  Widget build(BuildContext context) => Theme(
        data: temaSuave(),
        child: Scaffold(
          backgroundColor: Sv.fondo,
          body: SafeArea(child: FutureBuilder<Negocio>(
            future: _negocio,
            builder: (context, sn) => StreamBuilder<List<Pedido>>(
              stream: _pedidos,
              builder: (context, sp) => _contenido(sn.data, sp.data ?? const []),
            ),
          )),
        ),
      );

  Widget _contenido(Negocio? n, List<Pedido> lista) {
    final hoy = lista.where((p) => mismoDiaColombia(p.creadoEn, DateTime.now())).toList();
    final gastado = hoy.where((p) => p.pagado).fold(0, (a, p) => a + p.tarifa);
    final enCamino = lista.where((p) => p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido).length;
    final entregados = hoy.where((p) => p.estado == EstadoPedido.entregado).length;
    final activos = lista.where((p) => p.estado != EstadoPedido.entregado && p.estado != EstadoPedido.cancelado).toList();
    final hechos = lista.where((p) => p.estado == EstadoPedido.entregado).toList();

    return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: ListView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 30), children: [
      Relieve(radio: 44, padding: const EdgeInsets.fromLTRB(22, 18, 18, 20), child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BotonRedondo(icono: Icons.arrow_back_rounded, tam: 44, ayuda: 'Volver', alTocar: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n?.nombre ?? 'Mi negocio', style: Sv.t(30, peso: 500, alto: 1.1, espacio: -0.6)),
            const SizedBox(height: 4),
            Text(n?.ubicacion.direccion ?? '', style: Sv.t(14, color: Sv.tenue), maxLines: 1, overflow: TextOverflow.ellipsis),
          ])),
        ]),
        const SizedBox(height: 18),
        Hundido(radio: 34, padding: const EdgeInsets.fromLTRB(20, 12, 8, 12), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Domicilios hoy', style: Sv.t(13, color: Sv.tenue)),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(children: [
              Text('${hoy.length}', style: Sv.t(28, peso: 700)),
              const SizedBox(width: 10),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Sv.fondo, borderRadius: BorderRadius.circular(20)),
                  child: Text('${pesos(gastado)} PAGADO', style: Sv.t(11, peso: 700, color: Sv.tenue, espacio: 0.6))),
            ])),
          ])),
          AnilloSuave(valor: hoy.isEmpty ? 0 : entregados / hoy.length, centro: '$entregados', tam: 70),
        ])),
      ])),
      const SizedBox(height: 26),
      Relieve(radio: 40, padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: n == null
            ? Hundido(alto: 64, radio: 32)
            : BotonLlenado(key: const Key('nuevo'), texto: 'Nuevo domicilio', textoLleno: 'Abriendo…',
                icono: Icons.add_rounded, alCompletar: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Theme(data: temaSuave(),
                      child: NuevoPedidoPage(repo: widget.repo, negocio: n))));
                })),
        const SizedBox(width: 14),
        Relieve(forma: BoxShape.circle, ancho: 60, alto: 60, profundidad: 6, child: Center(
            child: Text('$enCamino', style: Sv.t(22, peso: 700)))),
      ])),
      Padding(padding: const EdgeInsets.only(top: 8, right: 8), child: Align(alignment: Alignment.centerRight,
          child: Text('en camino', style: Sv.t(12, color: Sv.tenue)))),
      const SizedBox(height: 14),
      if (activos.isEmpty && hechos.isEmpty)
        Padding(padding: const EdgeInsets.all(30), child: Text('Aún no tienes domicilios.\nToca "Nuevo domicilio".',
            textAlign: TextAlign.center, style: Sv.t(16, color: Sv.tenue))),
      if (activos.isNotEmpty) _titulo('Activos'),
      for (final p in activos) _tarjeta(p),
      if (hechos.isNotEmpty) _titulo('Entregados'),
      for (final p in hechos) _tarjeta(p),
    ])));
  }

  Widget _titulo(String t) => Padding(padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
      child: Text(t, style: Sv.t(20, peso: 600)));

  Widget _tarjeta(Pedido p) {
    final abierto = _abierto == p.id;
    final enlace = '${origenWeb()}/seguir/${p.tokenSeguimiento}';
    final entregado = p.estado == EstadoPedido.entregado;
    return Padding(padding: const EdgeInsets.only(bottom: 20), child: Relieve(radio: 34, tocable: true, child: Column(children: [
      InkWell(
        borderRadius: BorderRadius.circular(34),
        onTap: () => setState(() => _abierto = abierto ? null : p.id),
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle,
              color: entregado ? Sv.hundidoFondo : (p.pagado ? Sv.naranja : Sv.hundidoFondo)),
              child: Icon(entregado ? Icons.check_rounded : Icons.electric_scooter_rounded, color: Sv.texto)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.destinatarioNombre, style: Sv.t(17, peso: 600), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(p.pagado ? textoEstado(p.estado) : 'Sin pagar', style: Sv.t(13, color: Sv.tenue)),
          ])),
          if (p.pagado && (p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido)) ...[
            RelojPedido(token: p.tokenSeguimiento,
                repo: widget.seguimiento ?? (modoDemo ? RepositorioSeguimientoDemo() : RepositorioSeguimientoSupabase())),
            const SizedBox(width: 10),
          ],
          Text(pesos(p.tarifa), style: Sv.t(19, peso: 700)),
          Icon(abierto ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: Sv.tenue),
        ])),
      ),
      if (abierto) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.destinoDireccion, style: Sv.t(15, peso: 500)),
        Text('${(p.metrosRuta / 1000).toStringAsFixed(1)} km · creado ${horaColombia(p.creadoEn)}', style: Sv.t(13, color: Sv.tenue)),
        const SizedBox(height: 14),
        if (!p.pagado) ...[
          Text('Los socios verán este domicilio cuando esté pagado.', style: Sv.t(14, color: Sv.tenue)),
          const SizedBox(height: 10),
          BotonLlenado(key: Key('pagar_${p.id}'), texto: 'Pagar ${pesos(p.tarifa)} (prueba)', textoLleno: '¡Pagado!',
              icono: Icons.credit_card_rounded, alCompletar: () async {
                try {
                  await widget.repo.pagarPrueba(p.id);
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                }
              }),
          const SizedBox(height: 14),
        ],
        FutureBuilder<String?>(
          future: widget.repo.codigoCierre(p.id),
          builder: (_, s) => Hundido(radio: 26, padding: const EdgeInsets.fromLTRB(18, 12, 18, 12), child: Row(children: [
            Expanded(child: Text('Código de entrega\npara el cliente', style: Sv.t(13, color: Sv.tenue))),
            Text(s.data ?? '····', style: Sv.t(30, peso: 700, color: Sv.naranja, espacio: 6)),
          ])),
        ),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          key: Key('mensaje_${p.id}'),
          onPressed: () async {
            final codigo = await widget.repo.codigoCierre(p.id);
            if (codigo != null && mounted) await enviarMensajeCliente(context, p, enlace, codigo);
          },
          icon: const Icon(Icons.chat_rounded), label: const Text('Enviar mensaje al cliente'),
        )),
      ])),
    ])));
  }
}


/// Reloj digital pequeño con la cuenta regresiva de llegada de un pedido en camino.
class RelojPedido extends StatefulWidget {
  final String token;
  final RepositorioSeguimiento repo;
  const RelojPedido({super.key, required this.token, required this.repo});
  @override
  State<RelojPedido> createState() => _RelojPedidoState();
}

class _RelojPedidoState extends State<RelojPedido> {
  DateTime? _meta;
  Timer? _tic, _consulta;

  @override
  void initState() {
    super.initState();
    _consultar();
    _consulta = Timer.periodic(Duration(seconds: modoDemo ? 3 : 15), (_) => _consultar());
    _tic = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() {}); });
  }

  Future<void> _consultar() async {
    try {
      final s = await widget.repo.consultar(widget.token);
      final min = s == null ? null : minutosLlegada(s);
      if (!mounted || min == null) return;
      final nueva = DateTime.now().add(Duration(minutes: min));
      if (_meta == null || nueva.difference(_meta!).inSeconds.abs() > 45) setState(() => _meta = nueva);
    } catch (_) {}
  }

  @override
  void dispose() { _tic?.cancel(); _consulta?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_meta == null) return const SizedBox.shrink();
    final r = _meta!.difference(DateTime.now()).inSeconds;
    final a = r.abs();
    final c = colorReloj(r);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Sv.oscuro, borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: c.withValues(alpha: 0.4), blurRadius: 10)]),
      child: Text('${r < 0 ? '+' : ''}${(a ~/ 60).toString().padLeft(2, '0')}:${(a % 60).toString().padLeft(2, '0')}',
          key: Key('reloj_${widget.token}'),
          style: Sv.t(16, peso: 700, color: c, espacio: 1).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
    );
  }
}
