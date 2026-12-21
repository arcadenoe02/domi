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
  final LatLng recogida;
  final String destinoDireccion;
  final LatLng destino;
  final String destinatarioNombre;
  final String? nota;
  final int metrosRuta;
  final int tarifa;
  final String tokenSeguimiento;
  final DateTime creadoEn;
  final String? socioId;
  const Pedido({
    required this.id,
    required this.estado,
    required this.recogidaDireccion,
    required this.recogida,
    required this.destinoDireccion,
    required this.destino,
    required this.destinatarioNombre,
    required this.metrosRuta,
    required this.tarifa,
    required this.tokenSeguimiento,
    required this.creadoEn,
    this.nota,
    this.socioId,
  });

  Pedido conEstado(EstadoPedido e, {String? socioId}) => Pedido(
        id: id, estado: e, recogidaDireccion: recogidaDireccion, recogida: recogida,
        destinoDireccion: destinoDireccion, destino: destino, destinatarioNombre: destinatarioNombre,
        metrosRuta: metrosRuta, tarifa: tarifa, tokenSeguimiento: tokenSeguimiento,
        creadoEn: creadoEn, nota: nota, socioId: socioId ?? this.socioId,
      );

  static double _d(dynamic v) => (v as num).toDouble();

  factory Pedido.desdeMapa(Map<String, dynamic> m) => Pedido(
        id: m['id'] as String,
        estado: estadoDesdeTexto(m['estado'] as String),
        recogidaDireccion: m['recogida_direccion'] as String,
        recogida: LatLng(_d(m['recogida_lat']), _d(m['recogida_lng'])),
        destinoDireccion: m['destino_direccion'] as String,
        destino: LatLng(_d(m['destino_lat']), _d(m['destino_lng'])),
        destinatarioNombre: m['destinatario_nombre'] as String,
        nota: m['nota'] as String?,
        metrosRuta: m['metros_ruta'] as int,
        tarifa: m['tarifa'] as int,
        tokenSeguimiento: m['token_seguimiento'] as String,
        creadoEn: DateTime.parse(m['creado_en'] as String),
        socioId: m['socio_id'] as String?,
      );
}

/// Datos del negocio que publica.
class Negocio {
  final String nombre;
  final Lugar ubicacion;
  const Negocio(this.nombre, this.ubicacion);
}
