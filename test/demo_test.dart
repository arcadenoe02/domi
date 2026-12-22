import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/config.dart';
import 'package:domi/datos/modelos.dart';
import 'package:domi/datos/repositorio.dart';
import 'package:domi/demo/demo_page.dart';
import 'package:domi/demo/sembrar.dart';
import 'package:domi/logica/hora.dart';

void main() {
  setUp(() => demoForzado = true);

  test('datos de ejemplo: liquidación de hoy con niveles correctos', () async {
    final a = AlmacenDemo();
    sembrarDemo(a);
    final liq = await RepositorioAdminDemo(a).liquidaciones(hoyColombia());
    final ana = liq.firstWhere((l) => l.socioId == RepositorioSocioDemo.yo);
    expect(ana.pedidos, 11);
    expect(ana.porcentajeSocio, 55);
    expect(await RepositorioSocioDemo(a).disponibles().first, hasLength(2));
    expect(a.pedidos.where((p) => !p.pagado), hasLength(1));
    expect(a.pedidos.where((p) => p.estado == EstadoPedido.recogido), hasLength(1));
  });

  testWidgets('se puede entrar a los 6 papeles', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: DemoPage()));
    await tester.pumpAndSettle();
    for (final papel in ['Dueño', 'Administrador', 'Contador', 'Socio domiciliario', 'Socio negocio', 'Cliente']) {
      await tester.tap(find.byKey(Key('papel_$papel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull, reason: papel);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }
    // El dueño ve la ganancia de Domi.
    await tester.tap(find.byKey(const Key('papel_Dueño')));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ganancia Domi'), findsOneWidget);
    expect(find.textContaining('Meta de equilibrio'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop(); await tester.pumpAndSettle();
    // El contador no ve Pedidos ni Ajustes.
    await tester.tap(find.byKey(const Key('papel_Contador')));
    await tester.pump(); await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ajustes'), findsNothing);
    expect(find.text('Liquidación'), findsOneWidget);
  });
}
