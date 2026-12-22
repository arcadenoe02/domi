import 'package:material_ui/material_ui.dart';

/// Paleta de Domi: verde matcha (60 %), café nogal (30 %) y rosado peonía (10 %, solo para lo importante).
abstract final class Paleta {
  static const matcha = Color(0xFF98B466);
  static const matchaHondo = Color(0xFF7E9A4F);
  static const matchaClaro = Color(0xFFD5E3BC);
  static const nogal = Color(0xFF291F15);
  static const nogalFondo = Color(0xFF1E1710);
  static const nogalPanel = Color(0xFF33281C);
  static const nogalBorde = Color(0xFF4D3E2E);
  static const crema = Color(0xFFF4EEE3);
  static const cremaTenue = Color(0xFFC9BEAD);
  static const peonia = Color(0xFFFF2E8F);
  static const azulGps = Color(0xFF3D8BFF);
}

/// Colores con significado. El tema viejo y el nuevo dan valores distintos.
@immutable
class ColoresDomi extends ThemeExtension<ColoresDomi> {
  final Color principal;      // marca: íconos, enlaces, ruta
  final Color resalte;        // lo más importante: dinero, código, estado activo
  final Color sobreResalte;
  final Color destacado;      // tarjetas sólidas con cifras grandes
  final Color sobreDestacado;
  final Color suave;          // fondos de avisos positivos
  final Color sobreSuave;
  final Color aviso;
  final Color sobreAviso;
  final Color peligro;
  final Color exito;
  final Color tenue;          // texto secundario
  final Color borde;
  const ColoresDomi({required this.principal, required this.resalte, required this.sobreResalte,
      required this.destacado, required this.sobreDestacado, required this.suave, required this.sobreSuave,
      required this.aviso, required this.sobreAviso, required this.peligro, required this.exito,
      required this.tenue, required this.borde});

  static const viejo = ColoresDomi(
    principal: Color(0xFF1B8A5A), resalte: Color(0xFF1B8A5A), sobreResalte: Colors.white,
    destacado: Color(0xFF1B8A5A), sobreDestacado: Colors.white,
    suave: Color(0xFFE3F4EA), sobreSuave: Color(0xDD000000),
    aviso: Color(0xFFFFF3CD), sobreAviso: Color(0xFF7A5300),
    peligro: Color(0xFFD32F2F), exito: Color(0xFF2E7D32), tenue: Color(0x8A000000), borde: Color(0x42000000),
  );

  static const nuevo = ColoresDomi(
    principal: Paleta.matcha, resalte: Paleta.peonia, sobreResalte: Paleta.nogal,
    destacado: Paleta.matcha, sobreDestacado: Paleta.nogal,
    suave: Color(0xFF3A4A28), sobreSuave: Paleta.crema,
    aviso: Color(0xFF4A3A1C), sobreAviso: Color(0xFFFFD98A),
    peligro: Color(0xFFFF6B6B), exito: Paleta.matcha, tenue: Paleta.cremaTenue, borde: Paleta.nogalBorde,
  );

  static ColoresDomi de(BuildContext context) => Theme.of(context).extension<ColoresDomi>() ?? viejo;

  @override
  ColoresDomi copyWith() => this;
  @override
  ColoresDomi lerp(ColoresDomi? other, double t) => t < 0.5 ? this : (other ?? this);
}

ThemeData temaViejo() => ThemeData(colorSchemeSeed: const Color(0xFF1B8A5A), useMaterial3: true,
    extensions: const [ColoresDomi.viejo]);

/// Tema nuevo: fondo café nogal oscuro (como el panel del video), con el verde matcha como color
/// principal de botones, tarjetas y cifras, y el rosado solo para lo importante.
ThemeData temaNuevo() {
  const esquinas = 24.0;
  final esquema = const ColorScheme.dark(
    primary: Paleta.matcha, onPrimary: Paleta.nogal,
    primaryContainer: Paleta.matchaHondo, onPrimaryContainer: Paleta.nogal,
    secondary: Paleta.peonia, onSecondary: Paleta.nogal,
    secondaryContainer: Color(0xFF4A3B1F), onSecondaryContainer: Paleta.crema,
    tertiary: Paleta.matchaClaro, onTertiary: Paleta.nogal,
    surface: Paleta.nogalFondo, onSurface: Paleta.crema, onSurfaceVariant: Paleta.cremaTenue,
    surfaceContainerLowest: Paleta.nogalFondo, surfaceContainerLow: Color(0xFF2A2117),
    surfaceContainer: Paleta.nogalPanel, surfaceContainerHigh: Color(0xFF3B2F22), surfaceContainerHighest: Color(0xFF443627),
    outline: Paleta.nogalBorde, outlineVariant: Color(0xFF3E3225),
    error: Color(0xFFFF6B6B), onError: Paleta.nogal,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: esquema, brightness: Brightness.dark);
  final texto = base.textTheme.apply(bodyColor: Paleta.crema, displayColor: Paleta.crema).copyWith(
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: Paleta.crema, letterSpacing: -0.5),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: Paleta.crema),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: Paleta.crema),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15, color: Paleta.crema),
    bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, color: Paleta.cremaTenue),
  );
  final botonForma = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)));
  const botonAlto = WidgetStatePropertyAll(Size(64, 54));
  const botonTexto = WidgetStatePropertyAll(TextStyle(fontSize: 16, fontWeight: FontWeight.w700));
  return base.copyWith(
    scaffoldBackgroundColor: Paleta.nogalFondo,
    textTheme: texto,
    extensions: const [ColoresDomi.nuevo],
    appBarTheme: const AppBarTheme(
      backgroundColor: Paleta.nogalFondo, foregroundColor: Paleta.crema, elevation: 0, scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Paleta.crema, letterSpacing: -0.3),
    ),
    // "Vidrio" sin desenfoque: panel algo más claro con borde fino (rápido en celulares sencillos).
    cardTheme: CardThemeData(
      color: Paleta.nogalPanel, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(esquinas),
          side: const BorderSide(color: Color(0x1FFFFFFF))),
    ),
    filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(
      shape: botonForma, minimumSize: botonAlto, textStyle: botonTexto,
      backgroundColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.disabled) ? const Color(0xFF3B2F22) : Paleta.matcha),
      foregroundColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.disabled) ? const Color(0xFF8C7F6E) : Paleta.nogal),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22)),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(
      shape: botonForma, minimumSize: botonAlto, textStyle: botonTexto,
      foregroundColor: const WidgetStatePropertyAll(Paleta.crema),
      side: const WidgetStatePropertyAll(BorderSide(color: Paleta.matcha, width: 1.5)),
    )),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(
      foregroundColor: const WidgetStatePropertyAll(Paleta.matcha),
      textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      shape: botonForma,
    )),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Paleta.nogalPanel,
      labelStyle: const TextStyle(color: Paleta.cremaTenue),
      floatingLabelStyle: const TextStyle(color: Paleta.matcha),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Paleta.nogalBorde)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Paleta.nogalBorde)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Paleta.matcha, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    // Pestañas en forma de píldora, como la barra flotante del video.
    tabBarTheme: TabBarThemeData(
      labelColor: Paleta.nogal, unselectedLabelColor: Paleta.cremaTenue,
      indicatorSize: TabBarIndicatorSize.tab, dividerColor: Colors.transparent,
      indicator: BoxDecoration(color: Paleta.matcha, borderRadius: BorderRadius.circular(30)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
      tabAlignment: TabAlignment.start,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Paleta.matcha : null),
      checkColor: const WidgetStatePropertyAll(Paleta.nogal),
      side: const BorderSide(color: Paleta.cremaTenue, width: 2),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Paleta.nogal : Paleta.cremaTenue),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Paleta.matcha : Paleta.nogalPanel),
    ),
    dialogTheme: DialogThemeData(backgroundColor: Paleta.nogalPanel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    snackBarTheme: SnackBarThemeData(backgroundColor: Paleta.matcha, contentTextStyle: const TextStyle(color: Paleta.nogal, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    listTileTheme: const ListTileThemeData(iconColor: Paleta.matcha),
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: Colors.transparent, collapsedBackgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(esquinas)),
      collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(esquinas)),
      iconColor: Paleta.matcha, collapsedIconColor: Paleta.cremaTenue,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Paleta.matcha),
    dividerTheme: const DividerThemeData(color: Color(0x1FFFFFFF)),
    chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder()),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
