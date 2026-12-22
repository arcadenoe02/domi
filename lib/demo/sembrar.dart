import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../logica/hora.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/tarifa.dart';

/// Datos de ejemplo de San José del Guaviare para la demostración.
/// Solo viven en el navegador: no tocan la base de datos real.
void sembrarDemo(AlmacenDemo a) {
  a.reiniciar();
  // Luisa ya firmó el contrato; Ana lo firma al entrar a la demo.
  a.aceptacionesContrato['socio-demo-3'] = {
    'version': 1, 'huella': 'demo', 'aceptado_en': DateTime.now().toUtc().subtract(const Duration(days: 20)),
    'ip': '181.0.0.2 (demo)', 'dispositivo': 'App · android',
  };
  a.whatsappDomi = '3001234567';
  final ahora = DateTime.now();
  const destinos = [
    ('Barrio La Esperanza, Cra 24 # 9-15', LatLng(2.5660, -72.6380)),
    ('Barrio El Centro, Calle 8 # 22-40', LatLng(2.5700, -72.6420)),
    ('Barrio 20 de Julio, casa esquinera azul', LatLng(2.5785, -72.6505)),
    ('Barrio Villa Andrea, Mz 4 Casa 7', LatLng(2.5620, -72.6470)),
    ('Barrio El Modelo, frente al colegio', LatLng(2.5750, -72.6360)),
    ('Barrio Primero de Octubre, Calle 15', LatLng(2.5810, -72.6430)),
    ('Barrio La Granja, al lado de la tienda', LatLng(2.5640, -72.6530)),
    ('Barrio Divino Niño, Cra 30', LatLng(2.5690, -72.6560)),
  ];
  const clientes = ['Luis Gómez', 'María Torres', 'Andrés Ruiz', 'Paola Díaz', 'Jorge Rincón',
    'Diana Moreno', 'Camilo Vargas', 'Sandra López', 'Felipe Rojas', 'Natalia Cruz', 'Óscar Peña',
    'Laura Beltrán', 'Edwin Suárez', 'Yuliana Ortiz', 'Mauricio León', 'Carolina Ríos'];
  var n = 0;
  // Que todo quede dentro del día de hoy en Colombia, aunque se abra la demo poco después de medianoche.
  final minutosHoy = enColombia(ahora).hour * 60 + enColombia(ahora).minute;
  final escala = minutosHoy >= 300 ? 1.0 : (minutosHoy * 0.9 / 300).clamp(0.01, 1.0);
  Pedido nuevo({required EstadoPedido estado, String? socio, required bool pagado, required Duration hace}) {
    hace = Duration(seconds: (hace.inSeconds * escala).round());
    n++;
    final (dir, punto) = destinos[n % destinos.length];
    final metros = 500 + (n * 373) % 2600;
    final p = Pedido(
      id: 'demo-$n', estado: estado,
      recogidaDireccion: 'Asadero El Llanero, Parque Principal', recogida: centroSanJose,
      destinoDireccion: dir, destino: punto, destinatarioNombre: clientes[n % clientes.length],
      metrosRuta: metros, tarifa: calcularTarifa(metros),
      tokenSeguimiento: 'demo-seguimiento-$n', creadoEn: ahora.subtract(hace),
      socioId: socio, pagado: pagado,
    );
    a.pedidos.add(p);
    a.codigos[p.id] = (1000 + (n * 7919) % 9000).toString();
    if (estado == EstadoPedido.entregado) a.entregadoEn[p.id] = ahora.subtract(hace * 0.6);
    return p;
  }

  // Entregados hoy: Ana lleva 11 (ya pasó a 55 %), Luisa 6.
  for (var i = 0; i < 11; i++) {
    nuevo(estado: EstadoPedido.entregado, socio: RepositorioSocioDemo.yo, pagado: true,
        hace: Duration(minutes: 40 + i * 22));
  }
  for (var i = 0; i < 6; i++) {
    nuevo(estado: EstadoPedido.entregado, socio: 'socio-demo-3', pagado: true,
        hace: Duration(minutes: 55 + i * 35));
  }
  // En camino ahora (lo ve el cliente en el mapa).
  nuevo(estado: EstadoPedido.recogido, socio: 'socio-demo-3', pagado: true, hace: const Duration(minutes: 9));
  // Esperando "Yo lo llevo" (los ve la socia Ana).
  nuevo(estado: EstadoPedido.buscandoSocio, pagado: true, hace: const Duration(minutes: 3));
  nuevo(estado: EstadoPedido.buscandoSocio, pagado: true, hace: const Duration(minutes: 1));
  // Recién creado, sin pagar (el negocio ve el botón de pago de prueba).
  nuevo(estado: EstadoPedido.buscandoSocio, pagado: false, hace: const Duration(seconds: 30));
  a.avisar();
}
