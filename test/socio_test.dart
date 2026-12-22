import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/config.dart';
import 'package:domi/datos/modelos.dart';
import 'package:domi/datos/repositorio.dart';
import 'package:domi/socio/inicio_socio.dart';
import 'package:domi/cliente/seguimiento.dart';
import 'package:domi/logica/hora.dart';

NuevoPedido _pedido() => const NuevoPedido(
      recogida: Lugar('Tienda', centroSanJose),
      destino: Lugar('Casa azul', LatLng(2.58, -72.64)),
      destinatarioNombre: 'Luis',
      destinatarioTelefono: '3001234567',
      metrosRuta: 1850,
    );

void main() {
  testWidgets('ciclo completo: publicar, Yo lo llevo, recoger y entregar con código', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final almacen = AlmacenDemo();
    final negocio = RepositorioDemo(almacen);
    final socio = RepositorioSocioDemo(almacen);
    final creado = await negocio.crearPedido(_pedido());
    await negocio.pagarPrueba(creado.id);
    final codigo = (await negocio.codigoCierre(creado.id))!;

    await tester.pumpWidget(MaterialApp(home: InicioSocioPage(repo: socio, usarGps: false)));
    await tester.pump();
    expect(find.text('\$4.500'), findsOneWidget);

    await tester.tap(find.byKey(Key('llevar_${creado.id}')));
    await tester.pump(); await tester.pump();
    expect(find.text('Pedido en curso'), findsOneWidget);

    await tester.tap(find.byKey(const Key('recogido')));
    await tester.pump(); await tester.pump();

    // Código equivocado: no cierra.
    await tester.enterText(find.byKey(const Key('codigo')), codigo == '0000' ? '1111' : '0000');
    await tester.tap(find.byKey(const Key('entregar')));
    await tester.pump(); await tester.pump();
    expect(find.text('Código incorrecto'), findsOneWidget);
    expect(almacen.pedidos.single.estado, EstadoPedido.recogido);

    await tester.enterText(find.byKey(const Key('codigo')), codigo);
    await tester.tap(find.byKey(const Key('entregar')));
    await tester.pump(); await tester.pump();
    expect(almacen.pedidos.single.estado, EstadoPedido.entregado);
    expect(find.textContaining('No hay domicilios'), findsOneWidget);
  });

  test('sin pago el socio no lo ve ni lo puede tomar; con modo pruebas apagado no se paga', () async {
    final almacen = AlmacenDemo();
    final negocio = RepositorioDemo(almacen);
    final socio = RepositorioSocioDemo(almacen);
    final p = await negocio.crearPedido(_pedido());
    expect(await socio.disponibles().first, isEmpty);
    expect(() => socio.aceptar(p.id), throwsStateError);
    await RepositorioAdminDemo(almacen).cambiarModoPruebas(false);
    expect(() => negocio.pagarPrueba(p.id), throwsStateError);
  });

  test('seguimiento, reloj de llegada y liquidación del día', () async {
    final almacen = AlmacenDemo();
    final negocio = RepositorioDemo(almacen);
    final socio = RepositorioSocioDemo(almacen);
    final p = await negocio.crearPedido(_pedido());
    await negocio.pagarPrueba(p.id);
    await socio.aceptar(p.id);
    final seg = (await RepositorioSeguimientoDemo(almacen).consultar(p.tokenSeguimiento))!;
    expect(seg.estado, EstadoPedido.asignado);
    expect(minutosLlegada(seg), greaterThan(0));
    await socio.marcarRecogido(p.id);
    await socio.cerrar(p.id, (await negocio.codigoCierre(p.id))!);
    final liq = await RepositorioAdminDemo(almacen).liquidaciones(hoyColombia());
    expect(liq.single.pedidos, 1);
    expect(liq.single.porcentajeSocio, 50);
    expect(liq.single.pagoSocio, 2250);
    expect(liq.single.comisionDomi, 2250);
  });

  test('dos socios no pueden tomar el mismo pedido', () async {
    final almacen = AlmacenDemo();
    final p = await RepositorioDemo(almacen).crearPedido(_pedido());
    await RepositorioDemo(almacen).pagarPrueba(p.id);
    await RepositorioSocioDemo(almacen).aceptar(p.id);
    expect(() => RepositorioSocioDemo(almacen).aceptar(p.id), throwsStateError);
  });
}

