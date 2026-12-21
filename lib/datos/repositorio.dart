import 'dart:async';
import 'dart:math';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import '../logica/tarifa.dart';
import 'modelos.dart';

/// Lo que la app del negocio necesita de la base de datos.
abstract class RepositorioNegocio {
  Future<Negocio> miNegocio();
  Stream<List<Pedido>> misPedidos();
  Future<Pedido> crearPedido(NuevoPedido p);
  Future<String?> codigoCierre(String pedidoId);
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

  void avisar() => _cambios.add(null);
  Stream<T> observar<T>(T Function() leer) async* {
    yield leer();
    yield* _cambios.stream.map((_) => leer());
  }

  void reiniciar() { pedidos.clear(); codigos.clear(); avisar(); }
}

class RepositorioDemo implements RepositorioNegocio {
  final AlmacenDemo _a;
  RepositorioDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  @override
  Future<Negocio> miNegocio() async =>
      const Negocio('Mi negocio (demo)', Lugar('Parque principal', centroSanJose));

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
      tokenSeguimiento: 'demo${_a.azar.nextInt(1 << 32).toRadixString(16)}',
      creadoEn: DateTime.now(),
    );
    _a.pedidos.add(pedido);
    _a.codigos[id] = _a.azar.nextInt(10000).toString().padLeft(4, '0');
    _a.avisar();
    return pedido;
  }

  @override
  Future<String?> codigoCierre(String pedidoId) async => _a.codigos[pedidoId];
}

class RepositorioSocioDemo implements RepositorioSocio {
  static const yo = 'socio-demo';
  final AlmacenDemo _a;
  RepositorioSocioDemo([AlmacenDemo? almacen]) : _a = almacen ?? AlmacenDemo.instancia;

  int _indice(String id) => _a.pedidos.indexWhere((p) => p.id == id);

  @override
  Stream<List<Pedido>> disponibles() => _a.observar(() =>
      _a.pedidos.where((p) => p.estado == EstadoPedido.buscandoSocio).toList());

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
    if (i < 0 || _a.pedidos[i].estado != EstadoPedido.buscandoSocio) {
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
      .map((f) => f.map(Pedido.desdeMapa).toList());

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
  Future<void> enviarUbicacion(LatLng punto, {String? pedidoId}) async {
    await _db.from('ubicaciones').insert({
      'socio_id': _uid, 'pedido_id': pedidoId, 'lat': punto.latitude, 'lng': punto.longitude,
    });
  }
}
