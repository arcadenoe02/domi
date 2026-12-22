import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../tema.dart';

/// Estilo del tablero (referencia: panel de control de la casa inteligente):
/// 60 % verde matcha (fondo y superficies grandes), 30 % café nogal (barras, paneles, texto), 10 % rosado (acentos).
abstract final class Tb {
  // Estilo vigente "suave y líquido" (aprobado): fondo gris verdoso, relieve suave, acento naranja.
  static const fondo = Color(0xFFDCE0DE);
  static const fondoHondo = Color(0xFFD3D8D5);
  static const verdeClaro = Color(0xFFE6EAE8);
  static const verdeHondo = Color(0xFFE6EAE8);
  static const nogal = Color(0xFF1F2321);
  static const nogalSuave = Color(0xFF5F6663);
  static const crema = Color(0xFFF4F6F5);
  static const rosa = Color(0xFFFF7340);
  static const sombra = Color(0xFFA7AFAB);
  static List<BoxShadow> relieve([double d = 8]) => [
        BoxShadow(color: sombra.withValues(alpha: 0.75), offset: Offset(d, d), blurRadius: d * 2.4),
        BoxShadow(color: Colors.white.withValues(alpha: 0.95), offset: Offset(-d, -d), blurRadius: d * 2.4),
      ];

  /// Outfit es una fuente variable: se le indica el grosor con el eje "wght".
  static TextStyle t(double tam, {double peso = 400, Color color = nogal, double? alto, double espacio = 0}) =>
      TextStyle(fontFamily: 'Outfit', fontSize: tam, color: color, height: alto, letterSpacing: espacio,
          fontWeight: FontWeight.values[((peso / 100).round() - 1).clamp(0, 8)],
          fontVariations: [ui.FontVariation('wght', peso)]);
}

/// Tema para las pantallas del tablero (texto café sobre verde, botones café en forma de píldora).
ThemeData temaTablero() {
  final base = ThemeData(useMaterial3: true, fontFamily: 'Outfit', colorScheme: const ColorScheme.light(
    primary: Tb.nogal, onPrimary: Tb.crema, secondary: Tb.rosa, onSecondary: Tb.nogal,
    surface: Tb.fondo, onSurface: Tb.nogal, onSurfaceVariant: Tb.nogalSuave,
    surfaceContainer: Tb.verdeClaro, outline: Tb.nogalSuave, error: Color(0xFFB3261E),
  ));
  final pill = WidgetStatePropertyAll<OutlinedBorder>(RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)));
  return base.copyWith(
    scaffoldBackgroundColor: Tb.fondo,
    extensions: const [ColoresDomi(
      principal: Tb.nogal, resalte: Tb.rosa, sobreResalte: Tb.nogal, destacado: Tb.verdeHondo, sobreDestacado: Tb.nogal,
      suave: Tb.verdeClaro, sobreSuave: Tb.nogal, aviso: Color(0xFFF3E3B5), sobreAviso: Tb.nogal,
      peligro: Color(0xFFB3261E), exito: Tb.nogal, tenue: Tb.nogalSuave, borde: Tb.nogalSuave)],
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, foregroundColor: Tb.nogal, elevation: 0,
        scrolledUnderElevation: 0, titleTextStyle: Tb.t(22, peso: 700)),
    filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(
      shape: pill, minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? Tb.verdeHondo : Tb.nogal),
      foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? Tb.nogalSuave : Tb.crema),
      textStyle: WidgetStatePropertyAll(Tb.t(17, peso: 600)),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(
      shape: pill, minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
      foregroundColor: const WidgetStatePropertyAll(Tb.nogal),
      side: const WidgetStatePropertyAll(BorderSide(color: Tb.nogal, width: 1.5)),
      textStyle: WidgetStatePropertyAll(Tb.t(15, peso: 600)),
    )),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(foregroundColor: const WidgetStatePropertyAll(Tb.nogal),
        textStyle: WidgetStatePropertyAll(Tb.t(15, peso: 600)))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white.withValues(alpha: 0.45),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Tb.nogal : Tb.verdeHondo),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((s) =>
        s.contains(WidgetState.selected) ? Tb.nogal : null), checkColor: const WidgetStatePropertyAll(Tb.crema)),
    dialogTheme: DialogThemeData(backgroundColor: Tb.verdeClaro,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    snackBarTheme: SnackBarThemeData(backgroundColor: Tb.nogal, behavior: SnackBarBehavior.floating,
        contentTextStyle: Tb.t(15, color: Tb.crema), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    cardTheme: CardThemeData(color: Tb.verdeClaro, elevation: 6, shadowColor: Tb.sombra.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
  );
}

/// Fondo verde matcha con manchas suaves para que el vidrio se note.
class FondoMatcha extends StatelessWidget {
  final Widget child;
  const FondoMatcha({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(child: ColoredBox(color: Tb.fondo)),
        Positioned.fill(child: child),
      ]);
}

/// Panel de vidrio translúcido con desenfoque real (menos desenfoque en pantallas pequeñas).
class Vidrio extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;
  final bool oscuro;
  const Vidrio({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radio = 26, this.oscuro = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radio + 8),
          color: oscuro ? null : Tb.fondo,
          gradient: oscuro ? const RadialGradient(center: Alignment(-0.5, -0.6), radius: 1.3,
              colors: [Color(0xFF4A524F), Color(0xFF2B302E)]) : null,
          boxShadow: Tb.relieve(oscuro ? 7 : 9),
        ),
        child: oscuro ? DefaultTextStyle.merge(style: const TextStyle(color: Tb.crema),
            child: IconTheme.merge(data: const IconThemeData(color: Tb.crema), child: child)) : child,
      );
}

/// Tarjeta de color sólido con una cifra grande.
class TarjetaCifra extends StatelessWidget {
  final IconData icono;
  final String titulo, valor;
  final String? pie;
  final Color fondo, texto;
  const TarjetaCifra({super.key, required this.icono, required this.titulo, required this.valor, this.pie,
      this.fondo = Tb.verdeHondo, this.texto = Tb.nogal});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(color: fondo == Tb.nogal ? null : fondo, borderRadius: BorderRadius.circular(32),
            gradient: fondo == Tb.nogal ? const RadialGradient(center: Alignment(-0.5, -0.6), radius: 1.3,
                colors: [Color(0xFF4A524F), Color(0xFF2B302E)]) : null,
            boxShadow: fondo == Tb.rosa ? [BoxShadow(color: Tb.rosa.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 8))] : Tb.relieve(7)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(icono, size: 18, color: texto),
            const SizedBox(width: 8),
            Flexible(child: Text(titulo, style: Tb.t(14, peso: 500, color: texto), overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(valor, style: Tb.t(30, peso: 700, color: texto, espacio: -0.5))),
          if (pie != null) ...[
            const SizedBox(height: 8),
            Text(pie!, style: Tb.t(13, color: texto.withValues(alpha: 0.8)), maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ]),
      );
}

/// Píldora café (encabezados, filtros).
class Pildora extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  const Pildora({super.key, required this.child, this.color = Tb.nogal,
      this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10)});
  @override
  Widget build(BuildContext context) => Container(padding: padding,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(40)), child: child);
}

/// Medidor circular (anillo) con el valor en el centro.
class MedidorCircular extends StatelessWidget {
  final double valor; // 0..1
  final String centro, debajo;
  final double tam;
  final Color color, pista, texto;
  const MedidorCircular({super.key, required this.valor, required this.centro, required this.debajo, this.tam = 150,
      this.color = Tb.rosa, this.pista = const Color(0x332A1F15), this.texto = Tb.nogal});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: valor.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox(
          width: tam, height: tam,
          child: CustomPaint(
            painter: _Anillo(v, color, pista, tam * 0.1),
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(centro, style: Tb.t(tam * 0.2, peso: 700, color: texto)),
              Text(debajo, style: Tb.t(tam * 0.085, color: texto.withValues(alpha: 0.75)), textAlign: TextAlign.center),
            ])),
          ),
        ),
      );
}

class _Anillo extends CustomPainter {
  final double v, grosor;
  final Color color, pista;
  _Anillo(this.v, this.color, this.pista, this.grosor);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(grosor / 2, grosor / 2, s.width - grosor, s.height - grosor);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = grosor..strokeCap = StrokeCap.round;
    c.drawArc(r, 0, math.pi * 2, false, p..color = pista);
    if (v > 0) c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = color);
  }
  @override
  bool shouldRepaint(_Anillo o) => o.v != v;
}

/// Gráfico de barras sencillo (una serie) con la barra destacada en rosado.
class GraficoBarras extends StatelessWidget {
  final List<int> valores;
  final List<String> etiquetas;
  final int? destacada;
  final double alto;
  const GraficoBarras({super.key, required this.valores, required this.etiquetas, this.destacada, this.alto = 190});
  @override
  Widget build(BuildContext context) {
    final maximo = valores.fold<int>(1, math.max);
    return SizedBox(
      height: alto,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, a, _) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < valores.length; i++)
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (valores[i] > 0) Text('${valores[i]}', style: Tb.t(11, peso: 600)),
              const SizedBox(height: 4),
              Container(
                height: math.max(4, (alto - 44) * a * valores[i] / maximo),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == destacada ? Tb.rosa : (valores[i] == 0 ? const Color(0x332A1F15) : Tb.nogal),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 6),
              Text(etiquetas[i], style: Tb.t(11, color: Tb.nogalSuave)),
            ])),
        ]),
      ),
    );
  }
}

/// Aparece con un leve desplazamiento hacia arriba (entrada escalonada).
class Aparecer extends StatelessWidget {
  final Widget child;
  final int orden;
  const Aparecer({super.key, required this.child, this.orden = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 450 + orden * 90),
        curve: Curves.easeOutCubic,
        builder: (context, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: c)),
        child: child,
      );
}

/// Barra inferior flotante en forma de píldora.
class BarraPildora extends StatelessWidget {
  final List<(IconData, String)> opciones;
  final int actual;
  final ValueChanged<int> alCambiar;
  const BarraPildora({super.key, required this.opciones, required this.actual, required this.alCambiar});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: Tb.fondo, borderRadius: BorderRadius.circular(40), boxShadow: Tb.relieve(7)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < opciones.length; i++)
              GestureDetector(
                key: Key('pildora_${opciones[i].$2}'),
                onTap: () => alCambiar(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(color: i == actual ? Tb.rosa : Colors.transparent,
                      borderRadius: BorderRadius.circular(30)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(opciones[i].$1, size: 20, color: i == actual ? Tb.nogal : Tb.nogalSuave),
                    if (i == actual) ...[
                      const SizedBox(width: 8),
                      Text(opciones[i].$2, style: Tb.t(15, peso: 600)),
                    ],
                  ]),
                ),
              ),
          ]),
        ),
      );
}

/// Barra lateral de íconos (computador).
class BarraLateral extends StatelessWidget {
  final List<(IconData, String)> opciones;
  final int actual;
  final ValueChanged<int> alCambiar;
  const BarraLateral({super.key, required this.opciones, required this.actual, required this.alCambiar});
  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: Tb.fondo, borderRadius: BorderRadius.circular(40), boxShadow: Tb.relieve(7)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < opciones.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Tooltip(
                message: opciones[i].$2,
                child: InkWell(
                  key: Key('lateral_${opciones[i].$2}'),
                  customBorder: const CircleBorder(),
                  onTap: () => alCambiar(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 46, height: 46,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        color: i == actual ? Tb.rosa : Colors.transparent),
                    child: Icon(opciones[i].$1, size: 21, color: i == actual ? Tb.nogal : Tb.nogalSuave),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// Transición suave entre secciones.
Widget cambioSuave(Widget hijo, Object clave) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (c, a) => FadeTransition(opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a), child: c)),
      child: KeyedSubtree(key: ValueKey(clave), child: hijo),
    );
