import 'package:material_ui/material_ui.dart';
import 'suave/socio_suave.dart' show temaSuave;
export 'suave/socio_suave.dart' show temaSuave;

/// Paleta de Domi: verde matcha (60 %), café nogal (30 %) y rosado peonía (10 %, solo para lo importante).
abstract final class Paleta {
  // Estilo vigente "suave y líquido": gris verdoso claro, relieve suave y un solo acento naranja.
  // Los nombres vienen del diseño anterior; ahora apuntan a los colores nuevos.
  static const matcha = Color(0xFFFF7340);      // acento (botones, lo que se toca)
  static const matchaHondo = Color(0xFFFF5A2A);
  static const matchaClaro = Color(0xFFFFB08A);
  static const nogal = Color(0xFF1B1D1C);       // texto casi negro
  static const nogalFondo = Color(0xFFDCE0DE);  // fondo
  static const nogalPanel = Color(0xFFE6EAE8);  // piezas en relieve
  static const nogalBorde = Color(0xFFA7AFAB);  // sombra / borde
  static const crema = Color(0xFFF4F6F5);
  static const cremaTenue = Color(0xFF5F6663);  // texto secundario
  static const peonia = Color(0xFFFF7340);      // lo importante (mismo acento)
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
    principal: Paleta.nogal, resalte: Paleta.matcha, sobreResalte: Paleta.nogal,
    destacado: Paleta.nogalPanel, sobreDestacado: Paleta.nogal,
    suave: Color(0xFFD3D8D5), sobreSuave: Paleta.nogal,
    aviso: Color(0xFFFFE2D4), sobreAviso: Paleta.nogal,
    peligro: Color(0xFFC62828), exito: Paleta.nogal, tenue: Paleta.cremaTenue, borde: Paleta.nogalBorde,
  );

  static ColoresDomi de(BuildContext context) => Theme.of(context).extension<ColoresDomi>() ?? viejo;

  @override
  ColoresDomi copyWith() => this;
  @override
  ColoresDomi lerp(ColoresDomi? other, double t) => t < 0.5 ? this : (other ?? this);
}

ThemeData temaViejo() => ThemeData(colorSchemeSeed: const Color(0xFF1B8A5A), useMaterial3: true,
    extensions: const [ColoresDomi.viejo]);

/// Tema nuevo: estilo suave y líquido (aprobado por Eme). Ver lib/suave/estilo_suave.dart.
ThemeData temaNuevo() => temaSuave();
