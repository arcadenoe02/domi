import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:domi/datos/modelos.dart';
import 'package:domi/negocio/mensaje_cliente.dart';

Pedido _p(EstadoPedido e) => Pedido(id: '1', estado: e, recogidaDireccion: 'A', recogida: const LatLng(2.57, -72.64),
    destinoDireccion: 'Calle 10 # 5-20', destino: const LatLng(2.57, -72.64), destinatarioNombre: 'Laura',
    metrosRuta: 1000, tarifa: 3800, tokenSeguimiento: 'tok', creadoEn: DateTime(2026), pagado: true);

void main() {
  test('dice "va en camino" solo cuando un socio tomó el pedido', () {
    expect(textoMensajeCliente(_p(EstadoPedido.asignado), 'L', '5299'),
        'Tu Domi va en camino. Síguelo aquí: L\nTu código de entrega es 5299. Dáselo al socio solo cuando recibas.');
    expect(textoMensajeCliente(_p(EstadoPedido.buscandoSocio), 'L', '5299'), startsWith('Tu Domi está confirmado.'));
  });

  testWidgets('vista previa con imagen y botones', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(
        onPressed: () => enviarMensajeCliente(c, _p(EstadoPedido.recogido), 'L', '5299'), child: const Text('abrir')))));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('codigo_imagen')), findsOneWidget);
    expect(find.text('Tu Domi va en camino.'), findsOneWidget);
    expect(find.byKey(const Key('compartir_whatsapp')), findsOneWidget); // en pruebas la plataforma es Android
  });
}
