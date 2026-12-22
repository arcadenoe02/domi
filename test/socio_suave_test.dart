import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/datos/repositorio.dart';
import 'package:domi/demo/sembrar.dart';
import 'package:domi/suave/socio_suave.dart';

void main() {
  testWidgets('socio suave: entra con la gota y toma un pedido con "Yo lo llevo"', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final a = AlmacenDemo();
    sembrarDemo(a);
    await tester.pumpWidget(MaterialApp(home: SocioSuave(repo: RepositorioSocioDemo(a), almacen: a,
        socioId: RepositorioSocioDemo.yo, nombre: 'Ana Rodríguez')));
    for (var i = 0; i < 25; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    expect(tester.takeException(), isNull);
    expect(find.text('Hola, Ana'), findsOneWidget);
    expect(find.text('Yo lo llevo'), findsOneWidget);
    await tester.tap(find.text('Yo lo llevo'));
    for (var i = 0; i < 20; i++) { await tester.pump(const Duration(milliseconds: 100)); }
    expect(find.text('Ya recogí el paquete'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
