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

/// Datos en memoria para probar sin Supabase.
class RepositorioDemo implements RepositorioNegocio {
  final _pedidos = <Pedido>[];
  final _codigos = <String, String>{};
  final _flujo = StreamController<List<Pedido>>.broadcast();
  final _azar = Random();

  @override
  Future<Negocio> miNegocio() async =>
      const Negocio('Mi negocio (demo)', Lugar('Parque principal', centroSanJose));

  @override
  Stream<List<Pedido>> misPedidos() async* {
    yield List.unmodifiable(_pedidos.reversed);
    yield* _flujo.stream;
  }

  @override
  Future<Pedido> crearPedido(NuevoPedido p) async {
    final id = 'demo-${_pedidos.length + 1}';
    final pedido = Pedido(
      id: id,
      estado: EstadoPedido.buscandoSocio,
      recogidaDireccion: p.recogida.direccion,
      destinoDireccion: p.destino.direccion,
      destinatarioNombre: p.destinatarioNombre,
      metrosRuta: p.metrosRuta,
      tarifa: calcularTarifa(p.metrosRuta),
      tokenSeguimiento: 'demo${_azar.nextInt(1 << 32).toRadixString(16)}',
      creadoEn: DateTime.now(),
    );
    _pedidos.add(pedido);
    _codigos[id] = _azar.nextInt(10000).toString().padLeft(4, '0');
    _flujo.add(List.unmodifiable(_pedidos.reversed));
    return pedido;
  }

  @override
  Future<String?> codigoCierre(String pedidoId) async => _codigos[pedidoId];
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

RepositorioNegocio crearRepositorio() => modoDemo ? RepositorioDemo() : RepositorioSupabase();
