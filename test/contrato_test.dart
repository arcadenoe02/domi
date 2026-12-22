import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/contrato/contrato.dart';
import 'package:domi/datos/repositorio.dart';
import 'package:domi/demo/sembrar.dart';

void main() {
  testWidgets('el socio lee, marca, firma con contraseña y queda registrado', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final a = AlmacenDemo();
    sembrarDemo(a);
    final repo = RepositorioContratoDemo(a);
    await tester.pumpWidget(MaterialApp(home: PuertaContrato(repo: repo, hijo: const Text('PANTALLA SOCIO'))));
    await tester.pumpAndSettle();
    expect(find.text('Acepto y firmo'), findsOneWidget);
    expect(find.text('PANTALLA SOCIO'), findsNothing);

    // Sin leer hasta el final no puede marcar la casilla.
    await tester.tap(find.byKey(const Key('leido_contrato')));
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('leido_contrato'))).value, false);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -30000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('leido_contrato')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('aceptar_contrato')));
    await tester.pumpAndSettle();

    // Sin contraseña no firma.
    await tester.tap(find.byKey(const Key('firmar_contrato')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu contraseña para confirmar.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('clave_contrato')), 'secreta');
    await tester.tap(find.byKey(const Key('firmar_contrato')));
    await tester.pumpAndSettle();
    expect(find.text('PANTALLA SOCIO'), findsOneWidget);
    expect((await repo.aceptaciones()).single.version, 1);

    // Copia del contrato y PDF.
    await tester.pumpWidget(MaterialApp(home: MiContratoPage(repo: repo, nombre: 'Ana Rodríguez')));
    await tester.pumpAndSettle();
    expect(find.text('✓ Firmado electrónicamente'), findsOneWidget);
    final c = await repo.vigente();
    expect(c.integro, true);
    final ac = (await repo.aceptaciones()).single;
    final pdf = await tester.runAsync(() => pdfContrato(c, ac, 'Ana Rodríguez'));
    expect(pdf!.length, greaterThan(5000));
  });
}
