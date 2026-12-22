import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/admin/panel.dart';
import 'package:domi/cliente/seguimiento.dart';
import 'package:domi/config.dart';
import 'package:domi/datos/modelos.dart';
import 'package:domi/datos/repositorio.dart';

void main() {
  testWidgets('panel admin: aprobar socio y ver todas las pestañas', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final almacen = AlmacenDemo();
    final repo = RepositorioAdminDemo(almacen);
    await tester.pumpWidget(MaterialApp(home: PanelAdminPage(repo: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Ganancia Domi'), findsOneWidget);
    await tester.tap(find.text('Pedidos'));
    await tester.pumpAndSettle();
    expect(find.text('Pedidos hoy'), findsOneWidget);

    await tester.tap(find.text('Socios'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('socio_socio-demo-2')));
    await tester.pumpAndSettle();
    expect(find.text('María Gómez (exjefe)'), findsOneWidget);
    // No se puede aprobar sin la lista completa.
    await tester.scrollUntilVisible(find.byKey(const Key('aprobar')), 300, scrollable: find.descendant(of: find.byKey(const Key('detalle_lista')), matching: find.byType(Scrollable)).first);
    expect(tester.widget<FilledButton>(find.byKey(const Key('aprobar'))).onPressed, isNull);
    for (final k in chequeosSocio.keys) {
      await tester.ensureVisible(find.byKey(Key(k)));
      await tester.tap(find.byKey(Key(k)));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byKey(const Key('aprobar')));
    await tester.tap(find.byKey(const Key('aprobar')));
    await tester.pumpAndSettle();
    expect((await repo.socios()).every((s) => s.estado == 'aprobado'), isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recibi_socio-demo-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nadie pendiente'), findsOneWidget);

    await tester.tap(find.text('Liquidación'));
    await tester.pumpAndSettle();
    expect(find.text('Sin entregas ese día.'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('modo_pruebas')));
    await tester.pumpAndSettle();
    expect(await repo.modoPruebas(), isFalse);
  });

  testWidgets('seguimiento del cliente muestra reloj de llegada', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final almacen = AlmacenDemo();
    final negocio = RepositorioDemo(almacen);
    final p = await negocio.crearPedido(const NuevoPedido(
      recogida: Lugar('Tienda', centroSanJose), destino: Lugar('Casa', LatLng(2.58, -72.64)),
      destinatarioNombre: 'Luis', destinatarioTelefono: '3001234567', metrosRuta: 1500));
    await negocio.pagarPrueba(p.id);
    await RepositorioSocioDemo(almacen).aceptar(p.id);

    await tester.pumpWidget(MaterialApp(home: SeguimientoPage(
        token: p.tokenSeguimiento, repo: RepositorioSeguimientoDemo(almacen))));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('eta')), findsOneWidget);
    expect(find.text('en patineta eléctrica'), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // detiene el temporizador
  });
}
