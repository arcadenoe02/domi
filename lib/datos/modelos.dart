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
  final bool pagado;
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
    this.pagado = false,
  });

  Pedido conEstado(EstadoPedido e, {String? socioId, bool? pagado}) => Pedido(
        id: id, estado: e, recogidaDireccion: recogidaDireccion, recogida: recogida,
        destinoDireccion: destinoDireccion, destino: destino, destinatarioNombre: destinatarioNombre,
        metrosRuta: metrosRuta, tarifa: tarifa, tokenSeguimiento: tokenSeguimiento,
        creadoEn: creadoEn, nota: nota, socioId: socioId ?? this.socioId,
        pagado: pagado ?? this.pagado,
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
        pagado: m['pagado'] as bool? ?? false,
      );
}

/// Datos del negocio que publica.
class Negocio {
  final String nombre;
  final Lugar ubicacion;
  const Negocio(this.nombre, this.ubicacion);
}

/// Lo que ve el cliente final en el enlace de seguimiento.
class Seguimiento {
  final EstadoPedido estado;
  final String destino;
  final String? socioNombre;
  final LatLng? socio; // última ubicación conocida
  final DateTime? actualizado;
  final LatLng puntoDestino;
  final LatLng puntoRecogida;
  const Seguimiento({
    required this.estado,
    required this.destino,
    required this.puntoDestino,
    required this.puntoRecogida,
    this.socioNombre,
    this.socio,
    this.actualizado,
  });
}

/// Socio visto desde el panel admin.
class SocioAdmin {
  final String id;
  final String nombre;
  final String telefono;
  final String documento;
  final String estado; // pendiente, aprobado, suspendido
  final double puntaje;
  final bool whatsappVerificado;
  final bool documentosEnviados;
  final String? codigoWhatsapp;
  const SocioAdmin({this.codigoWhatsapp, required this.id, required this.nombre, required this.telefono,
      required this.documento, required this.estado, required this.puntaje,
      this.whatsappVerificado = false, this.documentosEnviados = false});
  factory SocioAdmin.desdeMapa(Map<String, dynamic> m) => SocioAdmin(
        id: m['id'] as String,
        nombre: m['nombre'] as String,
        telefono: m['telefono'] as String,
        documento: m['documento'] as String,
        estado: m['estado'] as String,
        puntaje: (m['puntaje'] as num).toDouble(),
        whatsappVerificado: m['telefono_verificado'] as bool? ?? false,
        documentosEnviados: m['documentos_enviados'] as bool? ?? false,
        codigoWhatsapp: m['codigo_whatsapp'] as String?,
      );
}

/// Liquidación de un socio en un día.
class Liquidacion {
  final String socioId;
  final DateTime fecha;
  final int pedidos;
  final int totalTarifas;
  final int porcentajeSocio;
  final int pagoSocio;
  final int comisionDomi;
  final bool diaCompletado;
  const Liquidacion({required this.socioId, required this.fecha, required this.pedidos,
      required this.totalTarifas, required this.porcentajeSocio, required this.pagoSocio,
      required this.comisionDomi, required this.diaCompletado});
  factory Liquidacion.desdeMapa(Map<String, dynamic> m) => Liquidacion(
        socioId: m['socio_id'] as String,
        fecha: DateTime.parse(m['fecha'] as String),
        pedidos: m['pedidos'] as int,
        totalTarifas: m['total_tarifas'] as int,
        porcentajeSocio: m['porcentaje_socio'] as int,
        pagoSocio: m['pago_socio'] as int,
        comisionDomi: m['comision_domi'] as int,
        diaCompletado: m['dia_completado'] as bool,
      );
}

/// Lista de verificación de administración antes de aprobar a un socio.
const chequeosSocio = {
  'chk_cedula': 'La cédula es legible y coincide con sus datos',
  'chk_selfie': 'La persona de la selfie es la misma de la cédula',
  'chk_referencias': 'Llamé a las referencias y lo recomiendan',
  'chk_antecedentes': 'Consulté antecedentes (Policía y Procuraduría) sin pendientes',
  'chk_entrevista': 'Hice entrevista en persona',
  'chk_contrato': 'Firmó el acta de entrega de la patineta (marca, serial y estado)',
};

/// Cuenta con WhatsApp por confirmar (vista de administración).
class PorConfirmar {
  final String id, rol, nombre, telefono, codigo;
  const PorConfirmar({required this.id, required this.rol, required this.nombre,
      required this.telefono, required this.codigo});
  factory PorConfirmar.desdeMapa(Map<String, dynamic> m) => PorConfirmar(
        id: m['id'] as String, rol: m['rol'] as String, nombre: m['nombre'] as String,
        telefono: m['telefono'] as String, codigo: m['codigo_whatsapp'] as String? ?? '');
}
