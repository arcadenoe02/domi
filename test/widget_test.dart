import 'package:flutter_test/flutter_test.dart';
import 'package:domi/logica/tarifa.dart';
import 'package:domi/main.dart';

void main() {
  test('tarifa', () {
    expect(calcularTarifa(0), 3000);
    expect(calcularTarifa(1850), 4500);
    expect(calcularTarifa(1000), 3800);
    expect(calcularTarifa(1001), 3900);
  });
  test('comision', () {
    expect(porcentajeSocio(9, 90), 50);
    expect(porcentajeSocio(10, 90), 55);
    expect(porcentajeSocio(25, 90), 70);
    expect(porcentajeSocio(25, 70), 65);
  });
  test('pesos', () => expect(pesos(4500), '\$4.500'));
  testWidgets('inicio muestra tarifa', (tester) async {
    await tester.pumpWidget(const DomiApp());
    expect(find.text('\$4.200'), findsOneWidget);
  });
}
