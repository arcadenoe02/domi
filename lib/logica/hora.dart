/// Colombia (America/Bogota) es UTC-5 todo el año, sin horario de verano.
/// Usamos esto en vez de la zona del dispositivo para que horas y "hoy" siempre
/// coincidan con la liquidación de la base (que corta el día en America/Bogota).
const _desfase = Duration(hours: -5);

/// Hora de pared en Colombia (los campos year/month/day/hour ya son de Colombia).
DateTime enColombia(DateTime t) {
  final u = t.toUtc().add(_desfase);
  return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
}

/// Fecha (sin hora) en Colombia.
DateTime diaColombia(DateTime t) {
  final c = enColombia(t);
  return DateTime(c.year, c.month, c.day);
}

DateTime hoyColombia() => diaColombia(DateTime.now());

bool mismoDiaColombia(DateTime a, DateTime b) => diaColombia(a) == diaColombia(b);

/// "10:11 p. m."
String horaColombia(DateTime t) {
  final c = enColombia(t);
  final h12 = c.hour % 12 == 0 ? 12 : c.hour % 12;
  return '$h12:${c.minute.toString().padLeft(2, '0')} ${c.hour < 12 ? 'a. m.' : 'p. m.'}';
}

String fechaCorta(DateTime dia) => '${dia.day}/${dia.month}/${dia.year}';
