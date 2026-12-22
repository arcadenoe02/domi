import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/carne/carne.dart';

void main() {
  testWidgets('carné de la demo con QR y verificación', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: CarnePage(repo: RepositorioCarneDemo())));
    await tester.pumpAndSettle();
    expect(find.text('Ana Rodríguez'), findsOneWidget);
    expect(find.text('DOMI-0007'), findsOneWidget);
    expect(find.text('● ACTIVO'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: VerificarCarnePage(
        token: RepositorioCarneDemo.tokenDemo, repo: RepositorioCarneDemo())));
    await tester.pumpAndSettle();
    expect(find.text('Socio activo de Domi'), findsOneWidget);
    expect(find.text('Ana R.'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: VerificarCarnePage(token: 'falso', repo: RepositorioCarneDemo())));
    await tester.pumpAndSettle();
    expect(find.text('Carné no válido'), findsOneWidget);
  });
}
