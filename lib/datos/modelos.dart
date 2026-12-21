import 'package:latlong2/latlong.dart';

enum EstadoPedido { buscandoSocio, asignado, recogido, entregado, cancelado }

EstadoPedido estadoDesdeTexto(String s) => switch (s) {
      'asignado' => EstadoPedido.asignado,
      'recogido' => EstadoPedido.recogido,
      'entregado' => EstadoPedido.entregado,
      'cancelado' => EstadoPedido.cancelado,
      _ => EstadoPedido.buscandoSocio,
    };

String textoEstado(EstadoPedido e) => switch (e) {
      EstadoPedido.buscandoSocio => 'Buscando socio',
      EstadoPedido.asignado => 'Socio en camino a recoger',
      EstadoPedido.recogido => 'En camino al cliente',
      EstadoPedido.entregado => 'Entregado',
      EstadoPedido.cancelado => 'Cancelado',
    };

class Lugar {
  final String direccion;
  final LatLng punto;
  const Lugar(this.direccion, this.punto);
}

class NuevoPedido {
  final Lugar recogida;
  final Lugar destino;
  final String destinatarioNombre;
  final String destinatarioTelefono;
  final String? nota;
  final int metrosRuta;
  const NuevoPedido({
    required this.recogida,
    required this.destino,
    required this.destinatarioNombre,
    required this.destinatarioTelefono,
    required this.metrosRuta,
    this.nota,
  });
}

class Pedido {
  final String id;
  final EstadoPedido estado;
  final String recogidaDireccion;
  final String destinoDireccion;
  final String destinatarioNombre;
  final int metrosRuta;
  final int tarifa;
  final String tokenSeguimiento;
  final DateTime creadoEn;
  const Pedido({
    required this.id,
    required this.estado,
    required this.recogidaDireccion,
    required this.destinoDireccion,
    required this.destinatarioNombre,
    required this.metrosRuta,
    required this.tarifa,
    required this.tokenSeguimiento,
    required this.creadoEn,
  });

  factory Pedido.desdeMapa(Map<String, dynamic> m) => Pedido(
        id: m['id'] as String,
        estado: estadoDesdeTexto(m['estado'] as String),
        recogidaDireccion: m['recogida_direccion'] as String,
        destinoDireccion: m['destino_direccion'] as String,
        destinatarioNombre: m['destinatario_nombre'] as String,
        metrosRuta: m['metros_ruta'] as int,
        tarifa: m['tarifa'] as int,
        tokenSeguimiento: m['token_seguimiento'] as String,
        creadoEn: DateTime.parse(m['creado_en'] as String),
      );
}

/// Datos del negocio que publica.
class Negocio {
  final String nombre;
  final Lugar ubicacion;
  const Negocio(this.nombre, this.ubicacion);
}
