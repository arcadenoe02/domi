import 'package:flutter_test/flutter_test.dart';
import 'package:domi/logica/hora.dart';

void main() {
  test('3:11 UTC es 10:11 p. m. del día anterior en Colombia', () {
    final t = DateTime.parse('2026-12-22T03:11:00+00:00');
    expect(horaColombia(t), '10:11 p. m.');
    expect(diaColombia(t), DateTime(2026, 12, 21));
  });
  test('mediodía y medianoche', () {
    expect(horaColombia(DateTime.utc(2026, 12, 21, 17, 5)), '12:05 p. m.');
    expect(horaColombia(DateTime.utc(2026, 12, 21, 5, 0)), '12:00 a. m.');
  });
  test('4:59 a. m. UTC sigue siendo el día anterior en Colombia', () {
    expect(mismoDiaColombia(DateTime.utc(2026, 12, 22, 4, 59), DateTime.utc(2026, 12, 21, 20)), isTrue);
    expect(mismoDiaColombia(DateTime.utc(2026, 12, 22, 5, 0), DateTime.utc(2026, 12, 21, 20)), isFalse);
  });
}
