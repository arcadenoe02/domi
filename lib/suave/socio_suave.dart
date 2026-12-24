import 'dart:async';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../negocio/mapa.dart';
import 'package:url_launcher/url_launcher.dart';
import '../carne/carne.dart';
import '../contrato/contrato.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/tarifa.dart';
import '../socio/mapa_socio.dart';
import '../tema.dart';
import 'estilo_suave.dart';

/// Tema claro para las pantallas que se abren desde la app del socio (contrato, diálogos).
ThemeData temaSuave() {
  final base = ThemeData(useMaterial3: true, fontFamily: 'Outfit', colorScheme: const ColorScheme.light(
      primary: Sv.texto, onPrimary: Sv.fondo, secondary: Sv.naranja, surface: Sv.fondo, onSurface: Sv.texto,
      onSurfaceVariant: Sv.tenue, surfaceContainer: Sv.hundidoFondo));
  final pill = WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)));
  return base.copyWith(
    scaffoldBackgroundColor: Sv.fondo,
    extensions: const [ColoresDomi.nuevo],
    cardTheme: CardThemeData(color: const Color(0xFFE6EAE8), elevation: 6, shadowColor: Sv.sombra.withValues(alpha: 0.5),
        margin: const EdgeInsets.symmetric(vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    tabBarTheme: TabBarThemeData(labelColor: Sv.texto, unselectedLabelColor: Sv.tenue, indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent, tabAlignment: TabAlignment.start, labelStyle: Sv.t(15, peso: 700),
        indicator: BoxDecoration(color: Sv.naranja, borderRadius: BorderRadius.circular(30))),
    switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Color(0xFFF1F3F2)),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Sv.naranja : Sv.hundidoFondo),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: Sv.naranja, foregroundColor: Sv.texto,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Sv.naranja, linearTrackColor: Sv.hundidoFondo),
    chipTheme: ChipThemeData(backgroundColor: Sv.hundidoFondo, side: BorderSide.none, labelStyle: Sv.t(13, peso: 600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    listTileTheme: ListTileThemeData(iconColor: Sv.texto, titleTextStyle: Sv.t(16, peso: 600), subtitleTextStyle: Sv.t(13, color: Sv.tenue)),
    navigationRailTheme: NavigationRailThemeData(backgroundColor: Sv.fondo, indicatorColor: Sv.naranja,
        selectedIconTheme: const IconThemeData(color: Sv.texto), unselectedIconTheme: const IconThemeData(color: Sv.tenue)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: Sv.fondo, indicatorColor: Sv.naranja),
    appBarTheme: AppBarTheme(backgroundColor: Sv.fondo, foregroundColor: Sv.texto, elevation: 0,
        scrolledUnderElevation: 0, titleTextStyle: Sv.t(21, peso: 700)),
    filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(shape: pill,
      minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? Sv.hundidoFondo : Sv.naranja),
      foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? Sv.tenue : Sv.texto),
      textStyle: WidgetStatePropertyAll(Sv.t(17, peso: 700)), elevation: const WidgetStatePropertyAll(0))),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(foregroundColor: const WidgetStatePropertyAll(Color(0xFFC2410C)),
        textStyle: WidgetStatePropertyAll(Sv.t(15, peso: 600)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(shape: pill,
        minimumSize: const WidgetStatePropertyAll(Size(64, 54)), foregroundColor: const WidgetStatePropertyAll(Sv.texto),
        backgroundColor: const WidgetStatePropertyAll(Color(0xFFE6EAE8)), side: const WidgetStatePropertyAll(BorderSide(color: colorTocable, width: 1.8)),
        elevation: const WidgetStatePropertyAll(5), shadowColor: WidgetStatePropertyAll(Sv.sombra.withValues(alpha: 0.6)),
        textStyle: WidgetStatePropertyAll(Sv.t(16, peso: 600)))),
    checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((s) =>
        s.contains(WidgetState.selected) ? Sv.naranja : null), checkColor: const WidgetStatePropertyAll(Sv.texto)),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Sv.hundidoFondo,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none)),
    dialogTheme: DialogThemeData(backgroundColor: Sv.fondo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
    snackBarTheme: SnackBarThemeData(backgroundColor: Sv.oscuro, behavior: SnackBarBehavior.floating,
        contentTextStyle: Sv.t(15, color: Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
  );
}

/// App del socio con el estilo suave y líquido.
class SocioSuave extends StatefulWidget {
  final RepositorioSocio repo;
  final AlmacenDemo? almacen;
  final String socioId, nombre;
  final int numero;
  final bool usarGps;
  final bool animarEntrada;
  const SocioSuave({super.key, required this.repo, this.almacen, this.socioId = '', required this.nombre,
      this.numero = 7, this.usarGps = false, this.animarEntrada = true});
  @override
  State<SocioSuave> createState() => _SocioSuaveState();
}

class _SocioSuaveState extends State<SocioSuave> with TickerProviderStateMixin {
  late final _entrada = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  late final _salida = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  final _llaves = List.generate(6, (_) => GlobalKey());
  final _pila = GlobalKey();
  List<RRect> _destinos = const [];
  bool _disponible = true;
  int _indice = 0;
  final _codigo = TextEditingController();
  late final Stream<List<Pedido>> _entregas = widget.repo.entregadosHoy();
  Timer? _envio;
  String? _pedidoEnCurso;
  late final Future<Carne?> _carne = repositorioCarne().miCarne().catchError((_) => null);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => seguirPosicionSocio(usarGps: widget.usarGps));
    // Cada 15 s, si lleva un pedido, envía su posición para que el cliente lo vea moverse en el mapa.
    _envio = Timer.periodic(const Duration(seconds: 15), (_) {
      final pos = posicionSocio.value;
      final id = _pedidoEnCurso;
      if (pos != null && id != null) widget.repo.enviarUbicacion(pos, pedidoId: id).catchError((_) {});
    });
    if (widget.animarEntrada) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _medir();
        _entrada.forward();
      });
    } else {
      _entrada.value = 1;
    }
  }

  void _medir() {
    final pila = _pila.currentContext?.findRenderObject() as RenderBox?;
    if (pila == null) return;
    final radios = [44.0, 40.0, 40.0, 40.0, 30.0, 30.0];
    setState(() => _destinos = [
      for (var i = 0; i < _llaves.length; i++)
        if (_llaves[i].currentContext?.findRenderObject() case final RenderBox b)
          RRect.fromRectAndRadius(b.localToGlobal(Offset.zero, ancestor: pila) & b.size, Radius.circular(radios[i])),
    ]);
  }

  @override
  void dispose() {
    _envio?.cancel();
    _entrada.dispose();
    _salida.dispose();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _volver() async {
    await _salida.forward();
    if (mounted) Navigator.of(context).maybePop();
  }

  void _aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _intentar(Future<void> Function() accion, {String? ok}) async {
    try {
      await accion();
      if (ok != null && mounted) _aviso(ok);
    } catch (e) {
      if (mounted) _aviso(e.toString().replaceFirst(RegExp(r'^.*?(Exception|StateError|Bad state): ?'), ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: temaSuave(),
      child: PopScope(
        canPop: _salida.isCompleted,
        onPopInvokedWithResult: (hecho, _) { if (!hecho) _volver(); },
        child: Scaffold(
          backgroundColor: Sv.fondo,
          body: AnimatedBuilder(
            animation: _salida,
            builder: (context, hijo) => _salida.value == 0 ? hijo! : ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: _salida.value * 14, sigmaY: _salida.value * 14),
              child: Opacity(opacity: 1 - _salida.value * 0.6, child: hijo),
            ),
            child: SafeArea(child: Stack(key: _pila, children: [
              AnimatedBuilder(
                animation: _entrada,
                builder: (context, hijo) => Opacity(
                    opacity: Curves.easeOut.transform(((_entrada.value - 0.8) / 0.2).clamp(0.0, 1.0)), child: hijo),
                child: StreamBuilder<Pedido?>(
                  stream: widget.repo.enCurso(),
                  builder: (context, cur) => StreamBuilder<List<Pedido>>(
                    stream: widget.repo.disponibles(),
                    builder: (context, disp) => StreamBuilder<List<Pedido>>(
                      stream: _entregas,
                      builder: (context, ent) => _contenido(cur.data, disp.data ?? const [], ent.data ?? const []),
                    ),
                  ),
                ),
              ),
              if (_entrada.value < 1 || _entrada.isAnimating)
                IgnorePointer(child: AnimatedBuilder(animation: _entrada, builder: (_, _) =>
                    CustomPaint(size: Size.infinite, painter: _Gota(_entrada.value, _destinos)))),
            ])),
          ),
        ),
      ),
    );
  }

  Widget _contenido(Pedido? actual, List<Pedido> lista, List<Pedido> hoy) {
    _pedidoEnCurso = actual?.id;
    final n = hoy.length;
    final pct = porcentajeSocio(n, 100);
    final ganado = (hoy.fold(0, (a, p) => a + p.tarifa) * pct / 100).round();
    final siguiente = n < 10 ? 10 : n < 15 ? 15 : n < 20 ? 20 : n < 25 ? 25 : null;
    if (_indice >= lista.length) _indice = 0;
    final pedido = actual ?? (lista.isEmpty || !_disponible ? null : lista[_indice]);
    final enCurso = actual != null;
    final recogido = actual?.estado == EstadoPedido.recogido;
    final destino = pedido == null ? null : (recogido ? pedido.destino : pedido.recogida);
    final segundos = pedido == null ? 0 : (enCurso
        ? ((const Distance().as(LengthUnit.Meter, posicionSocio.value ?? pedido.recogida, destino!) * 1.3) / 250 * 60).round() + 60
        : ((pedido.metrosRuta / 250).ceil() + 2) * 60);

    final bloques = <Widget>[
      // ---- Tarjeta grande ----
      Relieve(key: _llaves[0], radio: 44, padding: const EdgeInsets.fromLTRB(22, 18, 18, 20), child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BotonRedondo(icono: Icons.arrow_back_rounded, tam: 44, alTocar: _volver, ayuda: 'Volver'),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                child: Text('Hola, ${widget.nombre.split(' ').first}', style: Sv.t(33, peso: 500, alto: 1.1, espacio: -0.6))),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                child: Text('${pesos(ganado)} hoy', style: Sv.t(33, peso: 500, alto: 1.15, espacio: -0.6))),
          ])),
          _circuloLinea(widget.nombre.split(' ').map((p) => p[0]).take(2).join()),
          const SizedBox(width: 6),
          FutureBuilder<Carne?>(future: _carne, builder: (_, c) =>
              _circuloLinea((c.data?.numero ?? widget.numero).toString().padLeft(2, '0'))),
        ]),
        const SizedBox(height: 18),
        Hundido(radio: 34, padding: const EdgeInsets.fromLTRB(20, 10, 8, 10), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Nivel de hoy', style: Sv.t(13, color: Sv.tenue)),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(children: [
              Text('$pct %', style: Sv.t(28, peso: 700)),
              const SizedBox(width: 10),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Sv.fondo, borderRadius: BorderRadius.circular(20)),
                  child: Text('$n ENTREGAS', style: Sv.t(11, peso: 700, color: Sv.tenue, espacio: 0.6))),
            ])),
          ])),
          BotonRedondo(icono: Icons.badge_outlined, ayuda: 'Mi carné', alTocar: _verCarne),
          const SizedBox(width: 10),
          BotonRedondo(icono: Icons.description_outlined, ayuda: 'Mi contrato', alTocar: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => Theme(data: temaSuave(),
                  child: MiContratoPage(repo: repositorioContrato(), nombre: widget.nombre))))),
        ])),
        const SizedBox(height: 22),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          RelojDigital(segundos: segundos, tam: 172, enMarcha: enCurso,
              debajo: pedido == null ? 'sin pedido' : enCurso ? (recogido ? 'al cliente' : 'al negocio') : 'de recorrido'),
          const SizedBox(width: 16),
          Expanded(child: Column(children: [
            TarjetaLiquida(tam: 136, child: pedido == null ? null : Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Align(alignment: Alignment.topRight, child: Container(width: 26, height: 26,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.water_drop_rounded, size: 15, color: Sv.naranja))),
                  const Spacer(),
                  Text(pesos(pedido.tarifa), style: Sv.t(26, peso: 800, color: Colors.white, espacio: -0.5)),
                ]),
              )),
            const SizedBox(height: 10),
            Text(pedido == null ? (_disponible ? 'Esperando pedidos' : 'No disponible')
                : (recogido ? pedido.destinoDireccion : enCurso ? pedido.recogidaDireccion
                    : '${(pedido.metrosRuta / 1000).toStringAsFixed(1)} km · ${pedido.destinoDireccion}'),
                style: Sv.t(14, peso: 600), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            if (enCurso)
              _pildoraDoble(Icons.map_outlined, 'Google Maps', () => _navegar(destino!, false),
                  Icons.navigation_outlined, 'Waze', () => _navegar(destino!, true))
            else if (lista.length > 1 && _disponible)
              _pildoraDoble(Icons.chevron_left_rounded, 'Anterior', () => setState(() => _indice = (_indice - 1) % lista.length),
                  Icons.chevron_right_rounded, 'Siguiente', () => setState(() => _indice = (_indice + 1) % lista.length)),
          ])),
        ]),
      ])),
      const SizedBox(height: 26),
      // ---- Barra con el botón que se llena ----
      Relieve(key: _llaves[1], radio: 40, padding: const EdgeInsets.all(14), child: Column(children: [
        if (recogido) ...[
          Hundido(radio: 26, padding: const EdgeInsets.symmetric(horizontal: 18), alto: 58, child: Center(child: TextField(
            key: const Key('codigo'), controller: _codigo, keyboardType: TextInputType.number, maxLength: 4,
            textAlign: TextAlign.center, style: Sv.t(26, peso: 700, espacio: 10),
            decoration: InputDecoration(border: InputBorder.none, filled: false, counterText: '',
                hintText: 'Código del cliente', hintStyle: Sv.t(16, color: Sv.tenue)),
          ))),
          const SizedBox(height: 12),
        ],
        Row(children: [
          Expanded(child: pedido == null
              ? Hundido(alto: 64, radio: 32, child: Center(child: Text(_disponible ? 'Te avisamos cuando salga uno' : 'Activa "Disponible"',
                  style: Sv.t(16, peso: 600, color: Sv.tenue))))
              : BotonLlenado(
                  key: ValueKey('${pedido.id}-${pedido.estado}'),
                  texto: !enCurso ? 'Yo lo llevo' : recogido ? 'Entregar' : 'Ya recogí el paquete',
                  textoLleno: !enCurso ? '¡Es tuyo!' : recogido ? 'Entregando…' : '¡Listo!',
                  icono: !enCurso ? Icons.electric_scooter_rounded : recogido ? Icons.check_rounded : Icons.inventory_2_outlined,
                  alCompletar: () => _intentar(() async {
                    if (!enCurso) {
                      await widget.repo.aceptar(pedido.id);
                    } else if (!recogido) {
                      await widget.repo.marcarRecogido(pedido.id);
                    } else {
                      await widget.repo.cerrar(pedido.id, _codigo.text);
                      _codigo.clear();
                    }
                  }, ok: recogido ? '¡Entregado! Ya sumó a tus ganancias.' : null),
                )),
          const SizedBox(width: 14),
          BotonRedondo(icono: Icons.add_rounded, tam: 60, ayuda: 'Ver detalle', alTocar: pedido == null ? null : () => _detalle(pedido)),
        ]),
      ])),
      const SizedBox(height: 26),
      // ---- Niveles y metas del día ----
      _Niveles(entregas: n, totalTarifas: hoy.fold(0, (a, p) => a + p.tarifa)),
      const SizedBox(height: 26),
      // ---- Fila de piezas ----
      SizedBox(height: 300, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Relieve(key: _llaves[2], radio: 40, padding: const EdgeInsets.fromLTRB(8, 16, 8, 16), child: Column(children: [
          const Icon(Icons.flag_outlined, size: 20, color: Sv.texto),
          const SizedBox(height: 4),
          Text(siguiente == null ? 'Máx.' : '$n/$siguiente', style: Sv.t(24, peso: 700)),
          Text('meta del día', style: Sv.t(12, color: Sv.tenue), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Expanded(child: BarraLiquida(valor: siguiente == null ? 1 : n / siguiente, ancho: 54, alto: double.infinity)),
        ]))),
        const SizedBox(width: 16),
        Expanded(child: Relieve(key: _llaves[3], radio: 40, padding: const EdgeInsets.fromLTRB(8, 16, 8, 16), child: Column(children: [
          Text(_disponible ? 'Buscando' : 'En pausa', style: Sv.t(17, peso: 700)),
          Text(_disponible ? 'pedidos cerca' : 'sin alertas', style: Sv.t(12, color: Sv.tenue)),
          const Spacer(),
          Pulso(activo: _disponible, tam: 104),
          const Spacer(),
          Text(lista.isEmpty ? 'ninguno ahora' : '${lista.length} cerca', style: Sv.t(15, peso: 700)),
        ]))),
        const SizedBox(width: 16),
        Expanded(child: Column(children: [
          Expanded(child: Relieve(key: _llaves[4], radio: 30, padding: const EdgeInsets.fromLTRB(12, 14, 12, 12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text('Disponible', style: Sv.t(16, peso: 700))),
            FittedBox(fit: BoxFit.scaleDown, child: Text(_disponible ? 'recibes alertas' : 'apagado', style: Sv.t(12, color: Sv.tenue))),
            const Spacer(),
            Center(child: FittedBox(child: InterruptorSuave(key: const Key('disponible'), valor: _disponible,
                alCambiar: (v) => setState(() => _disponible = v)))),
          ]))),
          const SizedBox(height: 16),
          Expanded(child: Relieve(key: _llaves[5], radio: 30, padding: const EdgeInsets.all(8), child: Column(children: [
            Expanded(child: FittedBox(child: AnilloSuave(valor: (n / 12).clamp(0, 1), centro: '$n'))),
            Text(n >= 12 ? 'día completado' : '${12 - n} para el día', style: Sv.t(11, peso: 600, color: Sv.tenue)),
          ]))),
        ])),
      ])),
    ];
    final mapa = _mapaFondo(pedido);
    return LayoutBuilder(builder: (context, c) {
      // Computador: pantalla dividida, mapa a la izquierda a todo el alto.
      if (c.maxWidth >= 900) {
        return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(22, 22, 4, 22), child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(44), boxShadow: Sv.relieve(10)),
              clipBehavior: Clip.antiAlias, child: mapa))),
          SizedBox(width: 480, child: ListView(padding: const EdgeInsets.fromLTRB(22, 14, 26, 30), children: bloques)),
        ]);
      }
      // Celular: mapa a pantalla completa y el panel encima, deslizable.
      return Stack(children: [
        Positioned.fill(child: mapa),
        DraggableScrollableSheet(
          initialChildSize: 0.62, minChildSize: 0.2, maxChildSize: 0.97, snap: true, snapSizes: const [0.2, 0.62, 0.97],
          builder: (context, ctl) => Container(
            decoration: BoxDecoration(color: Sv.fondo, borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, -4))]),
            clipBehavior: Clip.antiAlias,
            child: ListView(controller: ctl, padding: const EdgeInsets.fromLTRB(22, 10, 22, 30), children: [
              Center(child: Container(width: 52, height: 6, margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: Sv.sombra, borderRadius: BorderRadius.circular(3)))),
              ...bloques,
            ]),
          ),
        ),
      ]);
    });
  }

  /// Mapa de fondo: el pedido en curso o el que se está mirando; si no hay, la posición del socio.
  Widget _mapaFondo(Pedido? p) {
    if (p != null) return MapaSocio(key: ValueKey('mapa-${p.id}-${p.estado}'), pedido: p, nombreSocio: widget.nombre);
    return ValueListenableBuilder<LatLng?>(
      valueListenable: posicionSocio,
      builder: (_, yo, _) => FlutterMap(
        options: MapOptions(initialCenter: yo ?? centroSanJose, initialZoom: 15),
        children: [
          capaMapa(),
          if (yo != null) CapaSocio(punto: yo, nombre: widget.nombre),
          SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
        ],
      ),
    );
  }

  Widget _circuloLinea(String t) => Container(width: 40, height: 40, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Sv.tenue.withValues(alpha: 0.6), width: 1.4)),
      child: Text(t, style: Sv.t(13, peso: 600)));

  Widget _pildoraDoble(IconData a, String ta, VoidCallback fa, IconData b, String tb, VoidCallback fb) => Relieve(
        radio: 26, profundidad: 5, alto: 52, tocable: true,
        child: Row(children: [
          Expanded(child: InkWell(onTap: fa, borderRadius: BorderRadius.circular(26),
              child: Tooltip(message: ta, child: Icon(a, color: Sv.texto)))),
          Container(width: 1, height: 22, color: Sv.sombra.withValues(alpha: 0.6)),
          Expanded(child: InkWell(onTap: fb, borderRadius: BorderRadius.circular(26),
              child: Tooltip(message: tb, child: Icon(b, color: Sv.texto)))),
        ]),
      );

  Future<void> _navegar(LatLng d, bool waze) => launchUrl(Uri.parse(waze
      ? 'https://waze.com/ul?ll=${d.latitude},${d.longitude}&navigate=yes'
      : 'https://www.google.com/maps/dir/?api=1&destination=${d.latitude},${d.longitude}'), mode: LaunchMode.externalApplication);

  Future<void> _verCarne() async {
    final c = await repositorioCarne().miCarne();
    if (c == null || !mounted) return;
    await showDialog(context: context, builder: (_) => Dialog(backgroundColor: Colors.transparent,
        child: TarjetaCarne(carne: c)));
  }

  void _detalle(Pedido p) => showModalBottomSheet(context: context, backgroundColor: Sv.fondo, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
      builder: (_) => Theme(data: temaSuave(), child: Padding(padding: const EdgeInsets.fromLTRB(22, 18, 22, 30), child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 48, height: 5, decoration: BoxDecoration(color: Sv.sombra, borderRadius: BorderRadius.circular(3)))),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(pesos(p.tarifa), style: Sv.t(36, peso: 800))),
          Text('${(p.metrosRuta / 1000).toStringAsFixed(1)} km', style: Sv.t(17, peso: 600, color: Sv.tenue)),
        ]),
        const SizedBox(height: 12),
        Container(height: 220, decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: Sv.relieve(7)),
            clipBehavior: Clip.antiAlias, child: MapaSocio(pedido: p, nombreSocio: widget.nombre)),
        const SizedBox(height: 16),
        Text('Recoge', style: Sv.t(13, color: Sv.tenue)),
        Text(p.recogidaDireccion, style: Sv.t(17, peso: 600)),
        const SizedBox(height: 8),
        Text('Entrega a ${p.destinatarioNombre}', style: Sv.t(13, color: Sv.tenue)),
        Text(p.destinoDireccion, style: Sv.t(17, peso: 600)),
        if (p.nota != null) ...[const SizedBox(height: 8), Text('Nota: ${p.nota}', style: Sv.t(15))],
      ]))));
}

/// Entrada líquida: una gota crece y se divide hasta formar las tarjetas.
class _Gota extends CustomPainter {
  final double t;
  final List<RRect> destinos;
  _Gota(this.t, this.destinos);

  @override
  void paint(Canvas c, Size s) {
    if (destinos.isEmpty || t >= 1) return;
    final fundido = 1 - ((t - 0.86) / 0.14).clamp(0.0, 1.0); // se desvanece al final
    final primero = destinos.first;
    final origen = Offset(primero.center.dx, primero.top + 120);
    // Gota inicial que crece (0 – 0.25)
    final crece = Curves.easeOutBack.transform((t / 0.25).clamp(0.0, 1.0));
    final formas = <RRect>[RRect.fromRectAndRadius(Rect.fromCircle(center: origen, radius: 46 * crece), const Radius.circular(60))];
    for (var i = 0; i < destinos.length; i++) {
      final inicio = 0.15 + i * 0.06;
      final v = Curves.easeInOutCubic.transform(((t - inicio) / 0.38).clamp(0.0, 1.0));
      if (v <= 0) continue;
      final d = destinos[i];
      final desde = Rect.fromCircle(center: i == 0 ? origen : Offset(destinos[i - 1].center.dx, destinos[i - 1].bottom - 30), radius: 36);
      final r = Rect.lerp(desde, d.outerRect, v)!;
      formas.add(RRect.fromRectAndRadius(r, Radius.circular(ui.lerpDouble(36, d.tlRadiusX, v)!)));
    }
    final capa = formas.map((f) => f.outerRect).reduce((a, b) => a.expandToInclude(b)).inflate(40).intersect(Offset.zero & s);
    // Sombras suaves de las formas
    c.saveLayer(capa, Paint()..color = Colors.white.withValues(alpha: fundido));
    for (final f in formas) {
      c.drawRRect(f.shift(const Offset(9, 9)), Paint()..color = Sv.sombra.withValues(alpha: 0.7)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
      c.drawRRect(f.shift(const Offset(-9, -9)), Paint()..color = Sv.luz..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    }
    // Formas fundidas como líquido (desenfoque + umbral)
    c.saveLayer(capa, Paint()..colorFilter = const ColorFilter.matrix([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 22, -2400]));
    c.saveLayer(capa, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12));
    for (final f in formas) {
      c.drawRRect(f, Paint()..color = Sv.fondo);
    }
    c.restore();
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_Gota o) => o.t != t || o.destinos != destinos;
}


/// Niveles de comisión del día: dónde está el socio, cuál es la próxima meta y cuánto gana al llegar.
class _Niveles extends StatelessWidget {
  final int entregas, totalTarifas;
  const _Niveles({required this.entregas, required this.totalTarifas});

  static const niveles = [(1, 50), (10, 55), (15, 60), (20, 65), (25, 70)];

  @override
  Widget build(BuildContext context) {
    final n = entregas;
    final actual = niveles.lastIndexWhere((l) => n >= l.$1).clamp(0, niveles.length - 1);
    final prox = actual + 1 < niveles.length ? niveles[actual + 1] : null;
    final pct = niveles[actual].$2;
    final faltan = prox == null ? 0 : prox.$1 - n;
    final extra = prox == null ? 0 : (totalTarifas * (prox.$2 - pct) / 100).round();
    return Relieve(radio: 40, padding: const EdgeInsets.fromLTRB(18, 18, 18, 18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Tu nivel de hoy', style: Sv.t(13, color: Sv.tenue)),
          Text(n == 0 ? 'Aún sin entregas' : 'Nivel ${actual + 1} · ganas el $pct %', style: Sv.t(22, peso: 600, espacio: -0.3)),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Sv.hundidoFondo, borderRadius: BorderRadius.circular(20)),
            child: Text('$n hoy', style: Sv.t(13, peso: 700))),
      ]),
      const SizedBox(height: 16),
      // Escalera de niveles
      Row(children: [
        for (var i = 0; i < niveles.length; i++) ...[
          if (i > 0) Expanded(child: Container(height: 4, margin: const EdgeInsets.only(bottom: 22),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(2),
                  color: n >= niveles[i].$1 ? Sv.naranja : Sv.sombra.withValues(alpha: 0.5)))),
          Column(children: [
            n >= niveles[i].$1
                ? Container(width: i == actual ? 50 : 40, height: i == actual ? 50 : 40, alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Sv.naranja,
                        boxShadow: i == actual ? [BoxShadow(color: Sv.naranja.withValues(alpha: 0.5), blurRadius: 14, offset: const Offset(0, 4))] : null),
                    child: Text('${niveles[i].$2}', style: Sv.t(i == actual ? 16 : 13, peso: 800)))
                : Hundido(ancho: 40, alto: 40, radio: 20, profundidad: 3, child: Center(
                    child: Text('${niveles[i].$2}', style: Sv.t(13, peso: 700, color: Sv.tenue)))),
            const SizedBox(height: 6),
            Text(i == niveles.length - 1 ? '25+' : '${niveles[i].$1}', style: Sv.t(12, peso: 600, color: Sv.tenue)),
          ]),
        ],
      ]),
      const SizedBox(height: 4),
      Text('% que ganas · pedidos del día', style: Sv.t(11, color: Sv.tenue)),
      const SizedBox(height: 14),
      Hundido(radio: 26, padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Row(children: [
        Container(width: 40, height: 40, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.oscuro),
            child: const Icon(Icons.flag_rounded, color: Sv.naranja, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: prox == null
            ? Text('¡Nivel máximo! Ganas el 70 % de todo el día (con Puntaje 80 o más).', style: Sv.t(14, peso: 500))
            : RichText(text: TextSpan(style: Sv.t(14), children: [
                TextSpan(text: 'Próxima meta: ${prox.$1} pedidos. ', style: Sv.t(14, peso: 700)),
                TextSpan(text: 'Te ${faltan == 1 ? 'falta 1' : 'faltan $faltan'} para el ${prox.$2} %'),
                if (extra > 0) TextSpan(text: ' y ganas ${pesos(extra)} más por lo que ya hiciste hoy'),
                TextSpan(text: prox.$1 == 25 ? ' (requiere Puntaje 80+).' : '.'),
              ]))),
      ])),
      const SizedBox(height: 10),
      Text('Al subir de nivel, el nuevo % se aplica a TODOS tus pedidos del día. '
          'Con 12 pedidos completas el día para tu racha.', style: Sv.t(12, color: Sv.tenue)),
    ]));
  }
}
