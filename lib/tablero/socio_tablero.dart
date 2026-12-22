import 'package:material_ui/material_ui.dart';
import '../carne/carne.dart';
import '../contrato/contrato.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import '../socio/mapa_socio.dart';
import 'estilo.dart';

/// App del socio domiciliario con el estilo del panel de control (celular).
class SocioTablero extends StatefulWidget {
  final RepositorioSocio repo;
  final AlmacenDemo almacen; // de aquí salen las entregas de hoy en la demo
  final String socioId, nombre;
  final bool usarGps;
  const SocioTablero({super.key, required this.repo, required this.almacen, required this.socioId,
      required this.nombre, this.usarGps = false});
  @override
  State<SocioTablero> createState() => _SocioTableroState();
}

class _SocioTableroState extends State<SocioTablero> {
  int _seccion = 0;
  bool _conectada = true;
  final _codigo = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => seguirPosicionSocio(usarGps: widget.usarGps));
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _intentar(Future<void> Function() accion, {String? ok}) async {
    try {
      await accion();
      if (ok != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceFirst(RegExp(r'^.*?(Exception|StateError|Bad state): ?'), ''))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: temaTablero(),
      child: Scaffold(
        body: FondoMatcha(child: SafeArea(child: Stack(children: [
          Positioned.fill(child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: Column(children: [
              _encabezado(),
              const SizedBox(height: 14),
              Expanded(child: cambioSuave(switch (_seccion) {
                0 => _inicio(),
                1 => ListView(padding: const EdgeInsets.only(bottom: 110), children: [
                    FutureBuilder<Carne?>(future: repositorioCarne().miCarne(), builder: (_, s) =>
                        s.data == null ? const SizedBox.shrink() : Aparecer(child: Center(child: TarjetaCarne(carne: s.data!)))),
                  ]),
                _ => _contrato(),
              }, _seccion)),
            ]),
          )),
          Positioned(left: 0, right: 0, bottom: 14, child: BarraPildora(
            opciones: const [(Icons.home_rounded, 'Inicio'), (Icons.badge_rounded, 'Carné'), (Icons.description_rounded, 'Contrato')],
            actual: _seccion, alCambiar: (i) => setState(() => _seccion = i))),
        ]))),
      ),
    );
  }

  Widget _encabezado() => Vidrio(
        oscuro: true, radio: 30, padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        child: Row(children: [
          if (Navigator.of(context).canPop()) const BackButton(color: Tb.crema),
          CircleAvatar(radius: 22, backgroundColor: Tb.fondo,
              child: Text(widget.nombre.split(' ').map((p) => p[0]).take(2).join(), style: Tb.t(16, peso: 700))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hola, ${widget.nombre.split(' ').first}', style: Tb.t(18, peso: 700, color: Tb.crema)),
            Text(_conectada ? 'Conectada · recibes alertas' : 'Desconectada', style: Tb.t(12, color: Tb.crema.withValues(alpha: 0.7))),
          ])),
          Switch(key: const Key('conectada'), value: _conectada, onChanged: (v) => setState(() => _conectada = v),
              thumbColor: const WidgetStatePropertyAll(Colors.white),
              trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Tb.rosa : Tb.nogalSuave)),
        ]),
      );

  Widget _inicio() {
    final hoy = widget.almacen.pedidos.where((p) => p.socioId == widget.socioId && p.estado == EstadoPedido.entregado
        && mismoDiaColombia(widget.almacen.entregadoEn[p.id] ?? p.creadoEn, DateTime.now())).toList();
    final n = hoy.length;
    final pct = porcentajeSocio(n, 100);
    final ganado = (hoy.fold(0, (a, p) => a + p.tarifa) * pct / 100).round();
    final siguiente = n < 10 ? 10 : n < 15 ? 15 : n < 20 ? 20 : n < 25 ? 25 : null;
    final anterior = n < 10 ? 0 : n < 15 ? 10 : n < 20 ? 15 : n < 25 ? 20 : 25;
    final avance = siguiente == null ? 1.0 : (n - anterior) / (siguiente - anterior);
    return StreamBuilder<Pedido?>(
      stream: widget.repo.enCurso(),
      builder: (context, cur) => ListView(padding: const EdgeInsets.only(bottom: 110), children: [
        Row(children: [
          Expanded(child: Aparecer(child: TarjetaCifra(icono: Icons.payments_rounded, titulo: 'Ganaste hoy', valor: pesos(ganado),
              pie: 'Vas al $pct %', fondo: Tb.rosa))),
          const SizedBox(width: 10),
          Expanded(child: Aparecer(orden: 1, child: Vidrio(oscuro: true, padding: const EdgeInsets.all(12), child: Column(children: [
            MedidorCircular(valor: avance, centro: '$n', debajo: 'entregas', tam: 104, color: Tb.fondo,
                pista: Colors.white.withValues(alpha: 0.12), texto: Tb.crema),
            const SizedBox(height: 6),
            Text(siguiente == null ? 'Nivel máximo' : '${siguiente - n} más para el ${porcentajeSocio(siguiente, 100)} %',
                style: Tb.t(12, peso: 600, color: Tb.crema), textAlign: TextAlign.center),
          ])))),
        ]),
        const SizedBox(height: 16),
        if (cur.data != null) Aparecer(orden: 2, child: _enCurso(cur.data!))
        else ...[
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('Domicilios cerca', style: Tb.t(20, peso: 700))),
          if (!_conectada)
            Vidrio(child: Text('Estás desconectada. Conéctate arriba para ver domicilios.', style: Tb.t(15)))
          else StreamBuilder<List<Pedido>>(
            stream: widget.repo.disponibles(),
            builder: (context, s) {
              final lista = s.data ?? const <Pedido>[];
              if (lista.isEmpty) return Vidrio(child: Text('No hay domicilios por ahora. Te avisamos cuando salga uno.', style: Tb.t(15)));
              return Column(children: [
                for (var i = 0; i < lista.length; i++)
                  Padding(padding: const EdgeInsets.only(bottom: 12),
                      child: Aparecer(orden: 2 + i, child: _disponible(lista[i]))),
              ]);
            },
          ),
        ],
      ]),
    );
  }

  Widget _disponible(Pedido p) => Vidrio(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(height: 150, child: ClipRRect(borderRadius: BorderRadius.circular(18),
              child: MapaSocio(pedido: p, interactivo: false))),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(pesos(p.tarifa), style: Tb.t(32, peso: 700, espacio: -0.5)),
                const Spacer(),
                Pildora(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text('${(p.metrosRuta / 1000).toStringAsFixed(1)} km', style: Tb.t(14, peso: 600, color: Tb.crema))),
              ]),
              const SizedBox(height: 8),
              _lugar(Icons.storefront_rounded, p.recogidaDireccion),
              _lugar(Icons.location_on_rounded, p.destinoDireccion),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                key: Key('llevar_${p.id}'),
                onPressed: () => _intentar(() => widget.repo.aceptar(p.id)),
                icon: const Icon(Icons.electric_scooter_rounded), label: const Text('Yo lo llevo'),
              )),
            ]),
          ),
        ]),
      );

  Widget _lugar(IconData i, String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(i, size: 18, color: Tb.nogal),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: Tb.t(15))),
        ]),
      );

  Widget _enCurso(Pedido p) {
    final recogido = p.estado == EstadoPedido.recogido;
    return Vidrio(
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 260, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: MapaSocio(pedido: p))),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(recogido ? 'Llévalo al cliente' : 'Ve al negocio', style: Tb.t(22, peso: 700))),
              Pildora(color: Tb.rosa, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(pesos(p.tarifa), style: Tb.t(15, peso: 700))),
            ]),
            const SizedBox(height: 6),
            _lugar(recogido ? Icons.location_on_rounded : Icons.storefront_rounded,
                recogido ? '${p.destinatarioNombre}: ${p.destinoDireccion}' : p.recogidaDireccion),
            const SizedBox(height: 10),
            BotonesNavegar(destino: recogido ? p.destino : p.recogida, nombre: recogido ? 'al cliente' : 'al negocio'),
            const SizedBox(height: 12),
            if (!recogido)
              SizedBox(width: double.infinity, child: FilledButton.icon(
                key: const Key('recogido'),
                onPressed: () => _intentar(() => widget.repo.marcarRecogido(p.id)),
                icon: const Icon(Icons.inventory_2_rounded), label: const Text('Ya recogí el paquete'),
              ))
            else ...[
              TextField(key: const Key('codigo'), controller: _codigo, keyboardType: TextInputType.number, maxLength: 4,
                  style: Tb.t(22, peso: 700, espacio: 8), decoration: const InputDecoration(labelText: 'Código que te da el cliente')),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                key: const Key('entregar'),
                onPressed: () => _intentar(() async {
                  await widget.repo.cerrar(p.id, _codigo.text);
                  _codigo.clear();
                  setState(() {});
                }, ok: '¡Entregado! Ya sumó a tus ganancias de hoy.'),
                icon: const Icon(Icons.check_rounded), label: const Text('Entregar'),
              )),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _contrato() => FutureBuilder<List<Aceptacion>>(
        future: repositorioContrato().aceptaciones(),
        builder: (context, s) {
          final a = (s.data?.isNotEmpty ?? false) ? s.data!.first : null;
          return ListView(padding: const EdgeInsets.only(bottom: 110), children: [
            Aparecer(child: Vidrio(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(a == null ? Icons.pending_actions_rounded : Icons.verified_rounded, size: 30,
                    color: a == null ? Tb.rosa : Tb.nogal),
                const SizedBox(width: 10),
                Expanded(child: Text(a == null ? 'Aún no has firmado' : 'Contrato firmado', style: Tb.t(20, peso: 700))),
              ]),
              if (a != null) ...[
                const SizedBox(height: 6),
                Text('Versión ${a.version} · ${fechaCorta(enColombia(a.aceptadoEn))} a las ${horaColombia(a.aceptadoEn)}',
                    style: Tb.t(14)),
              ],
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Theme(data: temaTablero(),
                    child: MiContratoPage(repo: repositorioContrato(), nombre: widget.nombre)))),
                icon: const Icon(Icons.description_rounded), label: const Text('Ver y descargar'),
              )),
            ]))),
          ]);
        },
      );
}
