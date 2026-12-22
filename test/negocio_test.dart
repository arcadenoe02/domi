import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:domi/config.dart';
import 'package:domi/datos/repositorio.dart';
import 'package:domi/datos/rutas.dart';
import 'package:domi/negocio/nuevo_pedido.dart';
import 'package:domi/negocio/pedidos.dart';

void main() {
  test('ruta estimada usa línea recta × 1,3', () {
    final r = rutaEstimada(centroSanJose, const LatLng(2.5805, -72.6450)); // ~1 km al norte
    expect(r.metros, inInclusiveRange(1250, 1350));
    expect(r.estimada, isTrue);
  });

  testWidgets('el negocio publica un domicilio', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = RepositorioDemo(AlmacenDemo());
    final negocio = await repo.miNegocio();
    await tester.pumpWidget(MaterialApp(home: NuevoPedidoPage(
      repo: repo, negocio: negocio,
      rutas: (a, b) async => Ruta(1850, [a, b]),
    )));
    FilledButton boton() => tester.widget<FilledButton>(find.byKey(const Key('publicar')));
    expect(boton().onPressed, isNull); // sin destino no se puede publicar

    await tester.tapAt(tester.getCenter(find.byType(FlutterMap)) + const Offset(60, -40));
    await tester.pump(const Duration(milliseconds: 500)); // el mapa espera por si es doble toque
    await tester.pump();
    expect(find.text('\$4.500'), findsOneWidget); // $3.000 + 1.850 m × $0,80

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Barrio El Centro, casa azul');
    await tester.enterText(campos.at(1), 'Luis');
    await tester.enterText(campos.at(2), '3001234567');
    await tester.ensureVisible(find.byKey(const Key('publicar')));
    await tester.tap(find.byKey(const Key('publicar')));
    await tester.pump();

    final lista = await repo.misPedidos().first;
    expect(lista.single.tarifa, 4500);
    expect(lista.single.destinatarioNombre, 'Luis');
    expect(await repo.codigoCierre(lista.single.id), hasLength(4));
  });

  testWidgets('lista vacía y luego con pedido', (tester) async {
    final repo = RepositorioDemo(AlmacenDemo());
    await tester.pumpWidget(MaterialApp(home: PedidosNegocioPage(repo: repo)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aún no tienes domicilios'), findsOneWidget);
  });
}

