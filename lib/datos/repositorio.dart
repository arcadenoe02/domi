import 'dart:async';
import 'dart:math';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import 'modelos.dart';
import 'rutas.dart';

/// Lo que la app del negocio necesita de la base de datos.
abstract class RepositorioNegocio {
  Future<Negocio> miNegocio();
  Stream<List<Pedido>> misPedidos();
  Future<Pedido> crearPedido(NuevoPedido p);
  Future<String?> codigoCierre(String pedidoId);
  /// Pago simulado (solo si el modo pruebas está encendido).
  Future<void> pagarPrueba(String pedidoId);
}

/// Consulta pública del cliente final con el token del enlace.
abstract class RepositorioSeguimiento {
  Future<Seguimiento?> consultar(String token);
}

/// Panel de administración.
abstract class RepositorioAdmin {
  Stream<List<Pedido>> todosLosPedidos();
  Future<List<SocioAdmin>> socios();
  Future<void> cambiarEstadoSocio(String socioId, String estado);
  Future<List<Liquidacion>> liquidaciones(DateTime fecha);
  Future<bool> modoPruebas();
  Future<void> cambiarModoPruebas(bool activo);
  /// Documentos y referencias que envió el socio (null si no ha enviado).
  Future<Map<String, dynamic>?> verificacion(String socioId);
  /// Lista de verificación y notas de administración.
  Future<Map<String, dynamic>> revision(String socioId);
  Future<void> guardarRevision(String socioId, Map<String, dynamic> datos);
  /// Enlace temporal para ver una foto privada.
  Future<String?> urlDocumento(String ruta);
  /// Número de WhatsApp de Domi que recibe los códigos.
  Future<String> whatsappDomi();
  Future<void> cambiarWhatsappDomi(String numero);
  Future<List<PorConfirmar>> whatsappPorConfirmar();
  Future<void> confirmarWhatsapp(String perfilId);
}

/// Lo que la app del socio necesita de la base de datos.
abstract class RepositorioSocio {
  /// Pedidos publicados esperando "Yo lo llevo".
  Stream<List<Pedido>> disponibles();
  /// El pedido que el socio lleva ahora (o null).
  Stream<Pedido?> enCurso();
  Future<void> aceptar(String pedidoId);
  Future<void> marcarRecogido(String pedidoId);
  /// Cierra con el código del cliente. Lanza error si el código no es correcto.
  Future<void> cerrar(String pedidoId, String codigo);
  Future<void> enviarUbicacion(LatLng punto, {String? pedidoId});
  /// Pedidos que este socio entregó hoy (hora de Colombia).
  Stream<List<Pedido>> entregadosHoy();
}

/// Almacén en memoria compartido por negocio y socio en modo demostración,
/// para probar el ciclo completo en un solo navegador.
class AlmacenDemo {
  AlmacenDemo();
  static final instancia = AlmacenDemo();
  final pedidos = <Pedido>[];
  final codigos = <String, String>{};
  final _cambios = StreamController<void>.broadcast();
  final azar = Random();
  bool modoPruebas = true;
  final socios = <SocioAdmin>[
    const SocioAdmin(id: RepositorioSocioDemo.yo, nombre: 'Ana Rodríguez', telefono: '3001234567',
        documento: '1000000', estado: 'aprobado', puntaje: 92,
        whatsappVerificado: true, documentosEnviados: true),
    const SocioAdmin(id: 'socio-demo-3', nombre: 'Luisa Castro', telefono: '3127654321',
        documento: '1120567890', estado: 'aprobado', puntaje: 88,
        whatsappVerificado: true, documentosEnviados: true),
    const SocioAdmin(id: 'socio-demo-2', nombre: 'Carlos Méndez', telefono: '3110000000',
        documento: '2000000', estado: 'pendiente', puntaje: 100, documentosEnviados: true,
        codigoWhatsapp: '482913'),
  ];
  final entregadoEn = <String, DateTime>{};
  final revisiones = <String, Map<String, dynamic>>{};
  /// Aceptaciones del contrato en la demo: socioId → datos de la aceptación.
  final aceptacionesContrato = <String, Map<String, dynamic>>{};
  String whatsappDomi = '';

  void avisar() => _cambios.add(null);
  Stream<T> observar<T>(T Function() leer) async* {
    yield leer();
    yield* _cambios.stream.map((_) => leer());
  }

  void reiniciar() { pedidos.clear(); codigos.clear(); entregadoEn.clear(); aceptacionesContrato.clear(); avisar(); }
}

class RepositorioDemo implements RepositorioNegocio {
  final AlmacenDemo _a;
  RepositorioDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  @override
  Future<Negocio> miNegocio() async =>
      const Negocio('Asadero El Llanero', Lugar('Parque Principal, San José', centroSanJose));

  @override
  Stream<List<Pedido>> misPedidos() => _a.observar(() => List.unmodifiable(_a.pedidos.reversed));

  @override
  Future<Pedido> crearPedido(NuevoPedido p) async {
    final id = 'demo-${_a.pedidos.length + 1}';
    final pedido = Pedido(
      id: id,
      estado: EstadoPedido.buscandoSocio,
      recogidaDireccion: p.recogida.direccion,
      recogida: p.recogida.punto,
      destinoDireccion: p.destino.direccion,
      destino: p.destino.punto,
      destinatarioNombre: p.destinatarioNombre,
      nota: p.nota,
      metrosRuta: p.metrosRuta,
      tarifa: calcularTarifa(p.metrosRuta),
      tokenSeguimiento: 'demo${_a.azar.nextInt(0x7fffffff).toRadixString(16)}',
      creadoEn: DateTime.now(),
    );
    _a.pedidos.add(pedido);
    _a.codigos[id] = _a.azar.nextInt(10000).toString().padLeft(4, '0');
    _a.avisar();
    return pedido;
  }

  @override
  Future<String?> codigoCierre(String pedidoId) async => _a.codigos[pedidoId];

  @override
  Future<void> pagarPrueba(String pedidoId) async {
    if (!_a.modoPruebas) throw StateError('El pago de prueba está desactivado');
    final i = _a.pedidos.indexWhere((p) => p.id == pedidoId);
    _a.pedidos[i] = _a.pedidos[i].conEstado(_a.pedidos[i].estado, pagado: true);
    _a.avisar();
  }
}

class RepositorioSeguimientoDemo implements RepositorioSeguimiento {
  final AlmacenDemo _a;
  RepositorioSeguimientoDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  static final _caminos = <String, Future<Ruta>>{};
  Future<LatLng> _enRuta(LatLng a, LatLng b, String id) async {
    final ruta = await _caminos.putIfAbsent('$id-${a.latitude}-${b.latitude}', () => calcularRuta(a, b));
    final pts = ruta.puntos.length > 1 ? ruta.puntos : [a, b];
    final t = (DateTime.now().millisecondsSinceEpoch % 90000) / 90000 * 0.9; // nunca llega del todo
    final i = (t * (pts.length - 1)).floor();
    final f = t * (pts.length - 1) - i;
    final x = pts[i], y = pts[(i + 1).clamp(0, pts.length - 1)];
    return LatLng(x.latitude + (y.latitude - x.latitude) * f, x.longitude + (y.longitude - x.longitude) * f);
  }

  @override
  Future<Seguimiento?> consultar(String token) async {
    for (final p in _a.pedidos) {
      if (p.tokenSeguimiento != token) continue;
      // Posición simulada del socio: recorre las calles (al negocio y luego al cliente) en un ciclo de 90 s.
      final socio = switch (p.estado) {
        EstadoPedido.asignado => await _enRuta(LatLng(p.recogida.latitude - 0.006, p.recogida.longitude + 0.005), p.recogida, p.id),
        EstadoPedido.recogido => await _enRuta(p.recogida, p.destino, p.id),
        _ => null,
      };
      return Seguimiento(
        estado: p.estado, destino: p.destinoDireccion, puntoDestino: p.destino,
        puntoRecogida: p.recogida,
        socioNombre: p.socioId == null ? null
            : _a.socios.where((s) => s.id == p.socioId).firstOrNull?.nombre.split(' ').first ?? 'Tu socio',
        socio: socio, actualizado: socio == null ? null : DateTime.now(),
      );
    }
    return null;
  }
}

class RepositorioAdminDemo implements RepositorioAdmin {
  final AlmacenDemo _a;
  RepositorioAdminDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  @override
  Stream<List<Pedido>> todosLosPedidos() => _a.observar(() => List.unmodifiable(_a.pedidos.reversed));

  @override
  Future<List<SocioAdmin>> socios() async => List.unmodifiable(_a.socios);

  @override
  Future<void> cambiarEstadoSocio(String socioId, String estado) async {
    final rev = _a.revisiones[socioId] ?? {};
    if (estado == 'aprobado' && socioId != RepositorioSocioDemo.yo &&
        !chequeosSocio.keys.every((k) => rev[k] == true)) {
      throw StateError('Completa toda la lista de verificación antes de aprobar');
    }
    final i = _a.socios.indexWhere((s) => s.id == socioId);
    final s = _a.socios[i];
    _a.socios[i] = SocioAdmin(id: s.id, nombre: s.nombre, telefono: s.telefono,
        documento: s.documento, estado: estado, puntaje: s.puntaje,
        whatsappVerificado: s.whatsappVerificado, documentosEnviados: s.documentosEnviados);
  }

  @override
  Future<List<Liquidacion>> liquidaciones(DateTime fecha) async {
    final dia = DateTime(fecha.year, fecha.month, fecha.day); // fecha ya es un día de Colombia
    final res = <Liquidacion>[];
    for (final s in _a.socios) {
      final suyos = _a.pedidos.where((p) {
        final e = _a.entregadoEn[p.id];
        return p.socioId == s.id && e != null && diaColombia(e) == dia;
      }).toList();
      if (suyos.isEmpty) continue;
      final total = suyos.fold<int>(0, (t, p) => t + p.tarifa);
      final pct = porcentajeSocio(suyos.length, s.puntaje);
      final pago = (total * pct / 100).round();
      res.add(Liquidacion(socioId: s.id, fecha: dia, pedidos: suyos.length, totalTarifas: total,
          porcentajeSocio: pct, pagoSocio: pago, comisionDomi: total - pago,
          diaCompletado: suyos.length >= 12 && s.puntaje >= 80));
    }
    return res;
  }

  @override
  Future<bool> modoPruebas() async => _a.modoPruebas;

  @override
  Future<void> cambiarModoPruebas(bool activo) async => _a.modoPruebas = activo;

  @override
  Future<Map<String, dynamic>?> verificacion(String socioId) async => socioId == 'socio-demo-2'
      ? {
          'fecha_nacimiento': '1998-05-10', 'direccion': 'Calle 10 # 5-20', 'barrio': 'El Centro',
          'cedula_frente': null, 'cedula_reverso': null, 'selfie': null,
          'referencias': [
            {'nombre': 'María Gómez', 'telefono': '3101112233', 'relacion': 'exjefe'},
            {'nombre': 'Luis Pérez', 'telefono': '3204445566', 'relacion': 'vecino'},
          ],
          'acepta_datos_en': DateTime.now().toIso8601String(),
        }
      : null;

  @override
  Future<Map<String, dynamic>> revision(String socioId) async => _a.revisiones[socioId] ?? {};

  @override
  Future<void> guardarRevision(String socioId, Map<String, dynamic> datos) async =>
      _a.revisiones[socioId] = {...?_a.revisiones[socioId], ...datos};

  @override
  Future<String?> urlDocumento(String ruta) async => null;

  @override
  Future<String> whatsappDomi() async => _a.whatsappDomi;

  @override
  Future<void> cambiarWhatsappDomi(String numero) async => _a.whatsappDomi = numero;

  @override
  Future<List<PorConfirmar>> whatsappPorConfirmar() async => [
        for (final s in _a.socios.where((s) => !s.whatsappVerificado))
          PorConfirmar(id: s.id, rol: 'socio', nombre: s.nombre, telefono: s.telefono, codigo: '482913'),
      ];

  @override
  Future<void> confirmarWhatsapp(String perfilId) async {
    final i = _a.socios.indexWhere((s) => s.id == perfilId);
    if (i < 0) return;
    final s = _a.socios[i];
    _a.socios[i] = SocioAdmin(id: s.id, nombre: s.nombre, telefono: s.telefono, documento: s.documento,
        estado: s.estado, puntaje: s.puntaje, whatsappVerificado: true, documentosEnviados: s.documentosEnviados);
  }
}

class RepositorioSocioDemo implements RepositorioSocio {
  static const yo = 'socio-demo';
  final AlmacenDemo _a;
  RepositorioSocioDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  int _indice(String id) => _a.pedidos.indexWhere((p) => p.id == id);

  @override
  Stream<List<Pedido>> disponibles() => _a.observar(() =>
      _a.pedidos.where((p) => p.estado == EstadoPedido.buscandoSocio && p.pagado).toList());

  @override
  Stream<List<Pedido>> entregadosHoy() => _a.observar(() => _a.pedidos.where((p) => p.socioId == yo &&
      p.estado == EstadoPedido.entregado && mismoDiaColombia(_a.entregadoEn[p.id] ?? p.creadoEn, DateTime.now())).toList());

  @override
  Stream<Pedido?> enCurso() => _a.observar(() {
        for (final p in _a.pedidos) {
          if (p.socioId == yo && (p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido)) {
            return p;
          }
        }
        return null;
      });

  @override
  Future<void> aceptar(String pedidoId) async {
    final i = _indice(pedidoId);
    if (i < 0 || _a.pedidos[i].estado != EstadoPedido.buscandoSocio || !_a.pedidos[i].pagado) {
      throw StateError('Otro socio ya lo tomó');
    }
    _a.pedidos[i] = _a.pedidos[i].conEstado(EstadoPedido.asignado, socioId: yo);
    _a.avisar();
  }

  @override
  Future<void> marcarRecogido(String pedidoId) async {
    final i = _indice(pedidoId);
    _a.pedidos[i] = _a.pedidos[i].conEstado(EstadoPedido.recogido);
    _a.avisar();
  }

  @override
  Future<void> cerrar(String pedidoId, String codigo) async {
    if (_a.codigos[pedidoId] != codigo.trim()) throw StateError('Código incorrecto');
    final i = _indice(pedidoId);
    _a.pedidos[i] = _a.pedidos[i].conEstado(EstadoPedido.entregado);
    _a.entregadoEn[pedidoId] = DateTime.now();
    _a.avisar();
  }

  @override
  Future<void> enviarUbicacion(LatLng punto, {String? pedidoId}) async {}
}

/// Datos reales en Supabase (requiere sesión iniciada de un negocio).
class RepositorioSupabase implements RepositorioNegocio {
  SupabaseClient get _db => Supabase.instance.client;
  String get _uid => _db.auth.currentUser!.id;

  @override
  Future<Negocio> miNegocio() async {
    final n = await _db.from('negocios').select().eq('id', _uid).single();
    return Negocio(
      n['nombre_negocio'] as String,
      Lugar(n['direccion'] as String,
          LatLng((n['lat'] as num).toDouble(), (n['lng'] as num).toDouble())),
    );
  }

  @override
  Stream<List<Pedido>> misPedidos() => _db
      .from('pedidos')
      .stream(primaryKey: ['id'])
      .eq('negocio_id', _uid)
      .order('creado_en')
      .map((filas) => filas.map(Pedido.desdeMapa).toList());

  @override
  Future<Pedido> crearPedido(NuevoPedido p) async {
    final fila = await _db.from('pedidos').insert({
      'negocio_id': _uid,
      'recogida_direccion': p.recogida.direccion,
      'recogida_lat': p.recogida.punto.latitude,
      'recogida_lng': p.recogida.punto.longitude,
      'destino_direccion': p.destino.direccion,
      'destino_lat': p.destino.punto.latitude,
      'destino_lng': p.destino.punto.longitude,
      'destinatario_nombre': p.destinatarioNombre,
      'destinatario_telefono': p.destinatarioTelefono,
      'nota': p.nota,
      'metros_ruta': p.metrosRuta,
    }).select().single();
    return Pedido.desdeMapa(fila);
  }

  @override
  Future<String?> codigoCierre(String pedidoId) async {
    final f = await _db.from('codigos_cierre').select('codigo').eq('pedido_id', pedidoId).maybeSingle();
    return f?['codigo'] as String?;
  }

  @override
  Future<void> pagarPrueba(String pedidoId) => _db.rpc('pagar_prueba', params: {'p_pedido': pedidoId});
}

/// Datos reales del socio en Supabase. Las acciones usan las funciones seguras de la base.
class RepositorioSocioSupabase implements RepositorioSocio {
  SupabaseClient get _db => Supabase.instance.client;
  String get _uid => _db.auth.currentUser!.id;

  @override
  Stream<List<Pedido>> disponibles() => _db
      .from('pedidos')
      .stream(primaryKey: ['id'])
      .eq('estado', 'buscando_socio')
      .order('creado_en')
      .map((f) => f.map(Pedido.desdeMapa).where((p) => p.pagado).toList());

  @override
  Stream<Pedido?> enCurso() => _db
      .from('pedidos')
      .stream(primaryKey: ['id'])
      .eq('socio_id', _uid)
      .map((f) => f
          .map(Pedido.desdeMapa)
          .where((p) => p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido)
          .firstOrNull);

  @override
  Future<void> aceptar(String pedidoId) => _db.rpc('aceptar_pedido', params: {'p_pedido': pedidoId});

  @override
  Future<void> marcarRecogido(String pedidoId) => _db.rpc('marcar_recogido', params: {'p_pedido': pedidoId});

  @override
  Future<void> cerrar(String pedidoId, String codigo) =>
      _db.rpc('cerrar_pedido', params: {'p_pedido': pedidoId, 'p_codigo': codigo.trim()});

  @override
  Stream<List<Pedido>> entregadosHoy() => _db
      .from('pedidos')
      .stream(primaryKey: ['id'])
      .eq('socio_id', _uid)
      .map((f) => f
          .where((m) => m['estado'] == 'entregado' && m['entregado_en'] != null &&
              mismoDiaColombia(DateTime.parse(m['entregado_en'] as String), DateTime.now()))
          .map(Pedido.desdeMapa)
          .toList());

  @override
  Future<void> enviarUbicacion(LatLng punto, {String? pedidoId}) async {
    await _db.from('ubicaciones').insert({
      'socio_id': _uid, 'pedido_id': pedidoId, 'lat': punto.latitude, 'lng': punto.longitude,
    });
  }
}

class RepositorioSeguimientoSupabase implements RepositorioSeguimiento {
  @override
  Future<Seguimiento?> consultar(String token) async {
    final filas = await Supabase.instance.client.rpc('seguimiento', params: {'p_token': token}) as List;
    if (filas.isEmpty) return null;
    final m = filas.first as Map<String, dynamic>;
    double d(String k) => (m[k] as num).toDouble();
    return Seguimiento(
      estado: estadoDesdeTexto(m['estado'] as String),
      destino: m['destino'] as String,
      socioNombre: m['socio_nombre'] as String?,
      socio: m['lat'] == null ? null : LatLng(d('lat'), d('lng')),
      actualizado: m['actualizado'] == null ? null : DateTime.parse(m['actualizado'] as String),
      puntoDestino: LatLng(d('destino_lat'), d('destino_lng')),
      puntoRecogida: LatLng(d('recogida_lat'), d('recogida_lng')),
    );
  }
}

class RepositorioAdminSupabase implements RepositorioAdmin {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  Stream<List<Pedido>> todosLosPedidos() => _db
      .from('pedidos')
      .stream(primaryKey: ['id'])
      .order('creado_en')
      .map((f) => f.map(Pedido.desdeMapa).toList());

  @override
  Future<List<SocioAdmin>> socios() async {
    final f = await _db.from('socios_admin').select().order('estado');
    return f.map(SocioAdmin.desdeMapa).toList();
  }

  @override
  Future<void> cambiarEstadoSocio(String socioId, String estado) =>
      _db.rpc('admin_estado_socio', params: {'p_socio': socioId, 'p_estado': estado});

  @override
  Future<List<Liquidacion>> liquidaciones(DateTime fecha) async {
    final dia = '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';
    final f = await _db.from('liquidacion_diaria').select().eq('fecha', dia);
    return f.map(Liquidacion.desdeMapa).toList();
  }

  @override
  Future<bool> modoPruebas() async =>
      (await _db.from('configuracion').select('modo_pruebas').single())['modo_pruebas'] as bool;

  @override
  Future<void> cambiarModoPruebas(bool activo) =>
      _db.from('configuracion').update({'modo_pruebas': activo}).eq('id', true);

  @override
  Future<Map<String, dynamic>?> verificacion(String socioId) =>
      _db.from('verificacion_socio').select().eq('socio_id', socioId).maybeSingle();

  @override
  Future<Map<String, dynamic>> revision(String socioId) async =>
      await _db.from('revision_socio').select().eq('socio_id', socioId).maybeSingle() ?? {};

  @override
  Future<void> guardarRevision(String socioId, Map<String, dynamic> datos) =>
      _db.from('revision_socio').upsert({
        'socio_id': socioId, ...datos,
        'revisado_por': _db.auth.currentUser!.id,
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      });

  @override
  Future<String?> urlDocumento(String ruta) =>
      _db.storage.from('documentos').createSignedUrl(ruta, 600);

  @override
  Future<String> whatsappDomi() async =>
      (await _db.from('configuracion').select('whatsapp_domi').single())['whatsapp_domi'] as String? ?? '';

  @override
  Future<void> cambiarWhatsappDomi(String numero) =>
      _db.from('configuracion').update({'whatsapp_domi': numero}).eq('id', true);

  @override
  Future<List<PorConfirmar>> whatsappPorConfirmar() async {
    final f = await _db.from('whatsapp_por_confirmar').select().order('creado_en');
    return f.map(PorConfirmar.desdeMapa).toList();
  }

  @override
  Future<void> confirmarWhatsapp(String perfilId) =>
      _db.rpc('admin_confirmar_whatsapp', params: {'p_perfil': perfilId});
}
