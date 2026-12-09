/// Tarifa Domi: $3.000 + $0,80 por metro, redondeada hacia arriba a la centena.
/// Debe coincidir con calcular_tarifa() en supabase/migrations.
int calcularTarifa(int metros) {
  final bruto = 3000 + 0.80 * (metros < 0 ? 0 : metros);
  return ((bruto / 100).ceil() * 100);
}

/// Porcentaje del socio según pedidos entregados en el día.
int porcentajeSocio(int pedidosDia, double puntaje) {
  if (pedidosDia >= 25 && puntaje >= 80) return 70;
  if (pedidosDia >= 20) return 65;
  if (pedidosDia >= 15) return 60;
  if (pedidosDia >= 10) return 55;
  return 50;
}

String pesos(int valor) {
  final s = valor.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '\$$b';
}
