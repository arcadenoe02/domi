import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

/// Estilo "suave y líquido" (referencia de Eme): un solo fondo gris verdoso claro, piezas que
/// sobresalen o se hunden con sombra suave, texto casi negro y un único acento naranja coral.
abstract final class Sv {
  static const fondo = Color(0xFFDCE0DE);
  static const sombra = Color(0xFFA7AFAB);
  static const luz = Color(0xFFFFFFFF);
  static const hundidoFondo = Color(0xFFD3D8D5);
  static const texto = Color(0xFF1B1D1C);
  static const tenue = Color(0xFF5F6663);
  static const naranja = Color(0xFFFF7340);
  static const naranjaClaro = Color(0xFFFFB08A);
  static const oscuro = Color(0xFF2B302E);

  static TextStyle t(double tam, {double peso = 400, Color color = texto, double? alto, double espacio = 0}) =>
      TextStyle(fontFamily: 'Outfit', fontSize: tam, color: color, height: alto, letterSpacing: espacio,
          fontWeight: FontWeight.values[((peso / 100).round() - 1).clamp(0, 8)],
          fontVariations: [ui.FontVariation('wght', peso)]);

  static List<BoxShadow> relieve([double d = 9]) => [
        BoxShadow(color: sombra.withValues(alpha: 0.75), offset: Offset(d, d), blurRadius: d * 2.4),
        BoxShadow(color: luz.withValues(alpha: 0.95), offset: Offset(-d, -d), blurRadius: d * 2.4),
      ];
}

/// Pieza que sobresale del fondo.
/// Color del detalle que marca todo lo que se puede tocar.
const colorTocable = Color(0xFF8E9692);

/// Borde naranja que llevan todas las piezas que se pueden tocar (lo informativo no lo lleva).
Border bordeTocable({bool encima = false}) =>
    Border.all(color: encima ? const Color(0xFF5F6663) : colorTocable, width: encima ? 2.2 : 1.6);

/// Pieza en relieve. Con `tocable: true` lleva el borde naranja, la mano del mouse y se eleva al pasar encima.
class Relieve extends StatefulWidget {
  final Widget? child;
  final double radio, profundidad;
  final EdgeInsetsGeometry padding;
  final double? ancho, alto;
  final BoxShape forma;
  final bool tocable;
  const Relieve({super.key, this.child, this.radio = 36, this.profundidad = 9, this.padding = EdgeInsets.zero,
      this.ancho, this.alto, this.forma = BoxShape.rectangle, this.tocable = false});
  @override
  State<Relieve> createState() => _RelieveState();
}

class _RelieveState extends State<Relieve> {
  bool _encima = false;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final caja = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: w.ancho, height: w.alto, padding: w.padding,
      decoration: BoxDecoration(color: Sv.fondo, shape: w.forma,
          borderRadius: w.forma == BoxShape.circle ? null : BorderRadius.circular(w.radio),
          border: w.tocable ? bordeTocable(encima: _encima) : null,
          boxShadow: Sv.relieve(_encima ? w.profundidad * 1.35 : w.profundidad)),
      child: w.child == null ? null : Material(type: MaterialType.transparency, child: w.child),
    );
    if (!w.tocable) return caja;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: caja,
    );
  }
}

/// Pieza hundida en el fondo (sombra interior).
class Hundido extends StatelessWidget {
  final Widget? child;
  final double radio, profundidad;
  final EdgeInsetsGeometry padding;
  final double? ancho, alto;
  const Hundido({super.key, this.child, this.radio = 30, this.profundidad = 6, this.padding = EdgeInsets.zero,
      this.ancho, this.alto});
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _SombraInterior(radio, profundidad),
        child: SizedBox(width: ancho, height: alto, child: Padding(padding: padding, child: child)),
      );
}

class _SombraInterior extends CustomPainter {
  final double radio, d;
  _SombraInterior(this.radio, this.d);
  @override
  void paint(Canvas c, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(math.min(radio, s.shortestSide / 2)));
    c.save();
    c.clipRRect(r);
    c.drawRRect(r, Paint()..color = Sv.hundidoFondo);
    final marco = Path()..fillType = PathFillType.evenOdd..addRect((Offset.zero & s).inflate(d * 6))..addRRect(r);
    c.drawPath(marco.shift(Offset(d, d)), Paint()..color = Sv.sombra..maskFilter = MaskFilter.blur(BlurStyle.normal, d * 1.4));
    c.drawPath(marco.shift(Offset(-d, -d)), Paint()..color = Sv.luz..maskFilter = MaskFilter.blur(BlurStyle.normal, d * 1.4));
    c.restore();
  }
  @override
  bool shouldRepaint(_SombraInterior o) => o.radio != radio || o.d != d;
}

/// Botón redondo que sobresale y se hunde al tocarlo.
class BotonRedondo extends StatefulWidget {
  final IconData icono;
  final VoidCallback? alTocar;
  final double tam;
  final String? ayuda;
  const BotonRedondo({super.key, required this.icono, this.alTocar, this.tam = 54, this.ayuda});
  @override
  State<BotonRedondo> createState() => _BotonRedondoState();
}

class _BotonRedondoState extends State<BotonRedondo> {
  bool _abajo = false, _encima = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true, label: widget.ayuda,
        child: MouseRegion(cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _encima = true), onExit: (_) => setState(() => _encima = false),
          child: GestureDetector(
          onTapDown: (_) => setState(() => _abajo = true),
          onTapCancel: () => setState(() => _abajo = false),
          onTapUp: (_) { setState(() => _abajo = false); widget.alTocar?.call(); },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: widget.tam, height: widget.tam,
            decoration: BoxDecoration(color: Sv.fondo, shape: BoxShape.circle, border: bordeTocable(encima: _encima),
                boxShadow: _abajo ? Sv.relieve(2) : Sv.relieve(_encima ? 9 : 6)),
            child: Icon(widget.icono, size: widget.tam * 0.4, color: Sv.texto),
          ),
          ),
        ),
      );
}

/// Reloj de aguja con arco naranja (tiempo estimado de llegada).
class RelojLlegada extends StatelessWidget {
  final int minutos;
  final int maximo;
  final String debajo;
  final double tam;
  const RelojLlegada({super.key, required this.minutos, this.maximo = 30, required this.debajo, this.tam = 180});
  @override
  Widget build(BuildContext context) => Relieve(
        forma: BoxShape.circle, ancho: tam, alto: tam, profundidad: 10,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (minutos / maximo).clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 1100), curve: Curves.easeOutCubic,
          builder: (context, v, _) => CustomPaint(
            painter: _Esfera(v),
            child: Align(alignment: const Alignment(0, 0.6), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$minutos min', style: Sv.t(tam * 0.13, peso: 700)),
              Text(debajo, style: Sv.t(tam * 0.068, color: Sv.tenue)),
            ])),
          ),
        ),
      );
}

/// Reloj digital de cuenta regresiva (mm:ss) que cambia de color según el tiempo que queda:
/// verde con tiempo de sobra, naranja cuando queda poco y rojo si ya se pasó.
/// Si `enMarcha` es false muestra el tiempo estimado quieto, en gris oscuro.
class RelojDigital extends StatefulWidget {
  final int segundos;
  final String debajo;
  final double tam;
  final bool enMarcha;
  final int maximo;
  const RelojDigital({super.key, required this.segundos, required this.debajo, this.tam = 172,
      this.enMarcha = true, this.maximo = 30 * 60});
  @override
  State<RelojDigital> createState() => _RelojDigitalState();
}

const verdeReloj = Color(0xFF2E9E5B);
const rojoReloj = Color(0xFFE5383B);

Color colorReloj(int restantes) =>
    restantes < 0 ? rojoReloj : restantes <= 120 ? Sv.naranja : restantes <= 300 ? const Color(0xFFE8A317) : verdeReloj;

class _RelojDigitalState extends State<RelojDigital> {
  late DateTime _meta = DateTime.now().add(Duration(seconds: widget.segundos));
  Timer? _tic;

  @override
  void initState() {
    super.initState();
    _tic = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted && widget.enMarcha) setState(() {}); });
  }

  @override
  void didUpdateWidget(RelojDigital old) {
    super.didUpdateWidget(old);
    // Solo se corrige si la nueva estimación se aleja más de 45 s de lo que va marcando.
    if (!widget.enMarcha || (_restantes() - widget.segundos).abs() > 45) {
      _meta = DateTime.now().add(Duration(seconds: widget.segundos));
    }
  }

  int _restantes() => widget.enMarcha ? _meta.difference(DateTime.now()).inSeconds : widget.segundos;

  @override
  void dispose() { _tic?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final r = _restantes();
    final color = widget.enMarcha ? colorReloj(r) : Sv.texto;
    final a = r.abs();
    final texto = '${r < 0 ? '+' : ''}${(a ~/ 60).toString().padLeft(2, '0')}:${(a % 60).toString().padLeft(2, '0')}';
    final tam = widget.tam;
    return Relieve(
      forma: BoxShape.circle, ancho: tam, alto: tam, profundidad: 10,
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color), duration: const Duration(milliseconds: 700),
        builder: (context, c, _) => CustomPaint(
          painter: _ArcoReloj(r < 0 ? 1 : (r / widget.maximo).clamp(0.0, 1.0), c ?? color),
          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: tam * 0.07, vertical: tam * 0.025),
              decoration: BoxDecoration(color: Sv.oscuro, borderRadius: BorderRadius.circular(tam * 0.08),
                  boxShadow: [BoxShadow(color: (c ?? color).withValues(alpha: 0.45), blurRadius: 14)]),
              child: Text(texto, key: const Key('reloj_digital'), style: Sv.t(tam * 0.17, peso: 700, color: c ?? color, espacio: 1)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ),
            SizedBox(height: tam * 0.04),
            Text(r < 0 && widget.enMarcha ? 'tarde' : widget.debajo, style: Sv.t(tam * 0.072, color: Sv.tenue)),
          ])),
        ),
      ),
    );
  }
}

class _ArcoReloj extends CustomPainter {
  final double v;
  final Color color;
  _ArcoReloj(this.v, this.color);
  @override
  void paint(Canvas c, Size s) {
    final rect = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width * 0.42);
    c.drawArc(rect, 0, 6.2832, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = Sv.sombra.withValues(alpha: 0.35));
    c.drawArc(rect, -1.5708, 6.2832 * v, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 5
      ..strokeCap = StrokeCap.round..color = color);
  }
  @override
  bool shouldRepaint(_ArcoReloj o) => o.v != v || o.color != color;
}

class _Esfera extends CustomPainter {
  final double v;
  _Esfera(this.v);
  @override
  void paint(Canvas c, Size s) {
    final centro = s.center(Offset.zero);
    final r = s.width * 0.39;
    c.drawCircle(centro, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = Sv.sombra.withValues(alpha: 0.7));
    final marca = Paint()..color = Sv.texto..strokeWidth = 1.6;
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final p1 = centro + Offset(math.cos(a), math.sin(a)) * (r - 8);
      final p2 = centro + Offset(math.cos(a), math.sin(a)) * (r + 8);
      c.drawLine(p1, p2, marca);
    }
    final fin = -math.pi / 2 + math.pi * 2 * v;
    if (v > 0) {
      c.drawArc(Rect.fromCircle(center: centro, radius: r), -math.pi / 2, math.pi * 2 * v, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 3.2..strokeCap = StrokeCap.round..color = Sv.naranja);
    }
    c.drawCircle(centro + Offset(0, -r), 5.5, Paint()..color = Sv.naranja);
    final punta = centro + Offset(math.cos(fin), math.sin(fin)) * (r * 0.42);
    c.drawLine(centro, punta, Paint()..color = Sv.texto..strokeWidth = 2.6..strokeCap = StrokeCap.round);
    c.drawCircle(centro, 9, Paint()..color = Sv.fondo);
    c.drawCircle(centro, 9, Paint()..style = PaintingStyle.stroke..color = Sv.sombra.withValues(alpha: 0.6));
  }
  @override
  bool shouldRepaint(_Esfera o) => o.v != v;
}

/// Efecto líquido: desenfoque + umbral de opacidad (las formas cercanas se funden).
Widget liquido({required Widget child, double sigma = 10}) => ColorFiltered(
      colorFilter: const ColorFilter.matrix([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 22, -2400]),
      child: ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: child),
    );

/// Tarjeta oscura con manchas naranjas que se mueven como líquido.
class TarjetaLiquida extends StatefulWidget {
  final double tam;
  final Widget? child;
  const TarjetaLiquida({super.key, this.tam = 140, this.child});
  @override
  State<TarjetaLiquida> createState() => _TarjetaLiquidaState();
}

class _TarjetaLiquidaState extends State<TarjetaLiquida> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Container(
        width: widget.tam, height: widget.tam,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.tam * 0.22),
            gradient: const RadialGradient(center: Alignment(-0.4, -0.5), radius: 1.1,
                colors: [Color(0xFF4A524F), Sv.oscuro]),
            boxShadow: Sv.relieve(8)),
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          RepaintBoundary(child: AnimatedBuilder(animation: _c, builder: (_, _) => CustomPaint(painter: _Manchas(_c.value)))),
          if (widget.child != null) widget.child!,
        ]),
      );
}

class _Manchas extends CustomPainter {
  final double t;
  _Manchas(this.t);

  /// Manchas líquidas sin desenfoque: campo de "metabolas" y contorno por cuadrícula (barato en cualquier celular).
  @override
  void paint(Canvas c, Size s) {
    final a = t * math.pi * 2;
    final w = s.width;
    final bolas = [
      (w * (0.64 + 0.05 * math.sin(a)), w * (0.36 + 0.05 * math.cos(a)), w * 0.17),
      (w * (0.36 + 0.07 * math.cos(a * 2)), w * (0.66 + 0.04 * math.sin(a)), w * 0.12),
      (w * (0.50 + 0.12 * math.sin(a + 1.5)), w * (0.50 + 0.10 * math.cos(a * 2 + 1)), w * 0.075),
    ];
    double campo(double x, double y) {
      var f = 0.0;
      for (final (bx, by, r) in bolas) {
        final d = (x - bx) * (x - bx) + (y - by) * (y - by);
        f += r * r / (d + 0.01);
      }
      return f;
    }
    const paso = 4.0;
    final n = (w / paso).ceil() + 1;
    final v = List.generate(n, (i) => List.generate(n, (j) => campo(i * paso, j * paso)));
    final path = Path();
    double cruce(double a, double b) => ((1 - a) / (b - a)).clamp(0.0, 1.0);
    for (var i = 0; i < n - 1; i++) {
      for (var j = 0; j < n - 1; j++) {
        final x = i * paso, y = j * paso;
        final f0 = v[i][j], f1 = v[i + 1][j], f2 = v[i + 1][j + 1], f3 = v[i][j + 1];
        final dentro = [f0 >= 1, f1 >= 1, f2 >= 1, f3 >= 1];
        final k = dentro.where((e) => e).length;
        if (k == 0) continue;
        if (k == 4) { path.addRect(Rect.fromLTWH(x, y, paso, paso)); continue; }
        // Polígono de la parte "dentro" de la celda (interpolado en los bordes).
        final esq = [Offset(x, y), Offset(x + paso, y), Offset(x + paso, y + paso), Offset(x, y + paso)];
        final fs = [f0, f1, f2, f3];
        final pts = <Offset>[];
        for (var e = 0; e < 4; e++) {
          final sig = (e + 1) % 4;
          if (dentro[e]) pts.add(esq[e]);
          if (dentro[e] != dentro[sig]) pts.add(Offset.lerp(esq[e], esq[sig], cruce(fs[e], fs[sig]))!);
        }
        path.addPolygon(pts, true);
      }
    }
    c.drawPath(path, Paint()..isAntiAlias = true..shader = const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Sv.naranja, Sv.naranjaClaro]).createShader(Offset.zero & s));
  }
  @override
  bool shouldRepaint(_Manchas o) => o.t != t;
}

/// Barra hundida que se llena de naranja como un líquido (onda arriba).
class BarraLiquida extends StatefulWidget {
  final double valor; // 0..1
  final double ancho, alto;
  const BarraLiquida({super.key, required this.valor, this.ancho = 58, this.alto = 190});
  @override
  State<BarraLiquida> createState() => _BarraLiquidaState();
}

class _BarraLiquidaState extends State<BarraLiquida> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Hundido(
        ancho: widget.ancho, alto: widget.alto, radio: widget.ancho / 2, profundidad: 5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.ancho / 2),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: widget.valor.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 1300), curve: Curves.easeOutCubic,
            builder: (_, v, _) => RepaintBoundary(child: AnimatedBuilder(animation: _c,
                builder: (_, _) => CustomPaint(size: Size.infinite, painter: _Onda(v, _c.value)))),
          ),
        ),
      );
}

class _Onda extends CustomPainter {
  final double v, t;
  _Onda(this.v, this.t);
  @override
  void paint(Canvas c, Size s) {
    final nivel = s.height * (1 - v);
    final path = Path()..moveTo(0, s.height)..lineTo(0, nivel);
    for (double x = 0; x <= s.width; x += 2) {
      path.lineTo(x, nivel + math.sin(x / s.width * math.pi * 2 + t * math.pi * 2) * 4);
    }
    path..lineTo(s.width, s.height)..close();
    c.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Sv.naranja, Color(0xFFFF5A2A)]).createShader(Offset.zero & s));
  }
  @override
  bool shouldRepaint(_Onda o) => o.v != v || o.t != t;
}

/// Punto naranja que late dentro de un hueco (buscando pedidos).
class Pulso extends StatefulWidget {
  final bool activo;
  final double tam;
  const Pulso({super.key, this.activo = true, this.tam = 120});
  @override
  State<Pulso> createState() => _PulsoState();
}

class _PulsoState extends State<Pulso> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Hundido(
        ancho: widget.tam, alto: widget.tam, radio: widget.tam / 2, profundidad: 6,
        child: Center(child: Relieve(forma: BoxShape.circle, ancho: widget.tam * 0.66, alto: widget.tam * 0.66, profundidad: 5,
          child: Center(child: RepaintBoundary(child: AnimatedBuilder(animation: _c, builder: (_, _) {
            final v = widget.activo ? Curves.easeOut.transform(_c.value) : 0.0;
            return Stack(alignment: Alignment.center, children: [
              if (widget.activo) Container(width: widget.tam * (0.2 + 0.32 * v), height: widget.tam * (0.2 + 0.32 * v),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Sv.naranja.withValues(alpha: 0.35 * (1 - v)))),
              Container(width: widget.tam * 0.2, height: widget.tam * 0.2, decoration: BoxDecoration(shape: BoxShape.circle,
                  color: widget.activo ? Sv.naranja : Sv.sombra,
                  boxShadow: widget.activo ? [BoxShadow(color: Sv.naranja.withValues(alpha: 0.6), blurRadius: 12)] : null)),
            ]);
          }))),
        )),
      );
}

/// Interruptor hundido que se llena de naranja al encenderse.
class InterruptorSuave extends StatelessWidget {
  final bool valor;
  final ValueChanged<bool> alCambiar;
  const InterruptorSuave({super.key, required this.valor, required this.alCambiar});
  @override
  Widget build(BuildContext context) => Semantics(
        toggled: valor, button: true,
        child: GestureDetector(
          onTap: () => alCambiar(!valor),
          child: Hundido(ancho: 84, alto: 46, radio: 23, profundidad: 4, padding: const EdgeInsets.all(5),
            child: Stack(children: [
              AnimatedContainer(duration: const Duration(milliseconds: 300), curve: Curves.easeOut,
                  width: valor ? 74 : 36, decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                      gradient: valor ? const LinearGradient(colors: [Color(0xFFFF5A2A), Sv.naranja]) : null)),
              AnimatedAlign(duration: const Duration(milliseconds: 300), curve: Curves.easeOutBack,
                  alignment: valor ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle,
                      color: const Color(0xFFF1F3F2), boxShadow: Sv.relieve(3)))),
            ]),
          ),
        ),
      );
}

/// Anillo de progreso con el número al centro.
class AnilloSuave extends StatelessWidget {
  final double valor;
  final String centro;
  final double tam;
  const AnilloSuave({super.key, required this.valor, required this.centro, this.tam = 86});
  @override
  Widget build(BuildContext context) => Relieve(forma: BoxShape.circle, ancho: tam, alto: tam, profundidad: 5,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 1100), curve: Curves.easeOutCubic,
          builder: (_, v, _) => CustomPaint(painter: _Anillo(v),
              child: Center(child: Text(centro, style: Sv.t(tam * 0.22, peso: 700)))),
        ));
}

class _Anillo extends CustomPainter {
  final double v;
  _Anillo(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width * 0.34);
    c.drawArc(r, 0, math.pi * 2, false, Paint()..style = PaintingStyle.stroke..strokeWidth = 6..color = Sv.hundidoFondo);
    c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 6..strokeCap = StrokeCap.round..color = Sv.naranja);
  }
  @override
  bool shouldRepaint(_Anillo o) => o.v != v;
}

/// Botón hundido largo que se llena de naranja (como líquido) al tocarlo y luego ejecuta la acción.
class BotonLlenado extends StatefulWidget {
  final String texto, textoLleno;
  final IconData icono;
  final Future<void> Function() alCompletar;
  const BotonLlenado({super.key, required this.texto, required this.textoLleno, required this.alCompletar,
      this.icono = Icons.electric_scooter_rounded});
  @override
  State<BotonLlenado> createState() => _BotonLlenadoState();
}

class _BotonLlenadoState extends State<BotonLlenado> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  bool _lleno = false;
  @override
  void dispose() { _c.dispose(); super.dispose(); }

  Future<void> _tocar() async {
    if (_c.isAnimating || _lleno) return;
    await _c.forward();
    setState(() => _lleno = true);
    try {
      await widget.alCompletar();
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (mounted) { setState(() => _lleno = false); _c.value = 0; }
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true, label: widget.texto,
        child: MouseRegion(cursor: SystemMouseCursors.click, child: GestureDetector(
          onTap: _tocar,
          child: DecoratedBox(position: DecorationPosition.foreground,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), border: bordeTocable()),
            child: Hundido(alto: 64, radio: 32, profundidad: 5,
            child: ClipRRect(borderRadius: BorderRadius.circular(32), child: Stack(children: [
              Positioned.fill(child: AnimatedBuilder(animation: _c, builder: (_, _) =>
                  CustomPaint(painter: _Llenado(Curves.easeInOutCubic.transform(_c.value))))),
              Center(child: AnimatedBuilder(animation: _c, builder: (_, _) => FittedBox(fit: BoxFit.scaleDown, child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.icono, size: 22, color: Sv.texto),
                const SizedBox(width: 10),
                Text(_lleno ? widget.textoLleno : widget.texto, style: Sv.t(18, peso: 700)),
              ]))))),
            ])),
          ),
          ),
        )),
      );
}

class _Llenado extends CustomPainter {
  final double v;
  _Llenado(this.v);
  @override
  void paint(Canvas c, Size s) {
    if (v <= 0) return;
    final x = s.width * v;
    final onda = 14 * (1 - v);
    final path = Path()..moveTo(0, 0)..lineTo(x - onda, 0)
      ..cubicTo(x + onda, s.height * 0.3, x - onda, s.height * 0.7, x + onda * 0.5, s.height)
      ..lineTo(0, s.height)..close();
    c.drawPath(path, Paint()..shader = const LinearGradient(colors: [Color(0xFFFF6A35), Sv.naranja, Color(0xFFFF8A5C)])
        .createShader(Offset.zero & s));
  }
  @override
  bool shouldRepaint(_Llenado o) => o.v != v;
}

/// Bloque en relieve con título: para agrupar datos en cualquier pantalla.
class SeccionSuave extends StatelessWidget {
  final String? titulo;
  final List<Widget> hijos;
  const SeccionSuave({super.key, this.titulo, required this.hijos});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Relieve(radio: 32, profundidad: 7, padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (titulo != null) ...[Text(titulo!, style: Sv.t(19, peso: 600)), const SizedBox(height: 8)],
              ...hijos,
            ])),
      );
}
