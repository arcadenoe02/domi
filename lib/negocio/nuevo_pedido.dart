import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../datos/rutas.dart';
import '../logica/tarifa.dart';
import 'mapa.dart';
import '../suave/estilo_suave.dart';

class NuevoPedidoPage extends StatefulWidget {
  final RepositorioNegocio repo;
  final Negocio negocio;
  final Future<Ruta> Function(LatLng, LatLng) rutas;
  const NuevoPedidoPage({super.key, required this.repo, required this.negocio, this.rutas = calcularRuta});

  @override
  State<NuevoPedidoPage> createState() => _NuevoPedidoPageState();
}

class _NuevoPedidoPageState extends State<NuevoPedidoPage> {
  final _form = GlobalKey<FormState>();
  final _direccion = TextEditingController();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _nota = TextEditingController();
  LatLng? _destino;
  Ruta? _ruta;
  bool _calculando = false;
  bool _enviando = false;

  Future<void> _elegirDestino(LatLng punto) async {
    setState(() { _destino = punto; _calculando = true; });
    final ruta = await widget.rutas(widget.negocio.ubicacion.punto, punto);
    if (!mounted || _destino != punto) return;
    setState(() { _ruta = ruta; _calculando = false; });
  }

  Future<void> _publicar() async {
    if (!_form.currentState!.validate() || _ruta == null) return;
    setState(() => _enviando = true);
    try {
      await widget.repo.crearPedido(NuevoPedido(
        recogida: widget.negocio.ubicacion,
        destino: Lugar(_direccion.text.trim(), _destino!),
        destinatarioNombre: _nombre.text.trim(),
        destinatarioTelefono: _telefono.text.trim(),
        nota: _nota.text.trim().isEmpty ? null : _nota.text.trim(),
        metrosRuta: _ruta!.metros,
      ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo publicar: $e')));
    }
  }

  String? _requerido(String? v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tarifa = _ruta == null ? null : calcularTarifa(_ruta!.metros);
    final mapa = MapaPedido(
      recogida: widget.negocio.ubicacion.punto,
      destino: _destino,
      ruta: _ruta?.puntos ?? const [],
      alTocar: _elegirDestino,
    );
    final datos = <Widget>[
      Text('Recoge en: ${widget.negocio.ubicacion.direccion}', style: t.bodyMedium),
      const SizedBox(height: 8),
      Text('Toca el mapa donde se entrega', style: t.titleSmall),
      const SizedBox(height: 8),
    ];
    final resto = <Widget>[
      const SizedBox(height: 12),
      if (_calculando) const LinearProgressIndicator(),
      if (tarifa != null)
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Relieve(radio: 30, padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(width: 46, height: 46, decoration: const BoxDecoration(shape: BoxShape.circle, color: Sv.naranja),
                child: const Icon(Icons.electric_scooter_rounded, color: Sv.texto)),
            const SizedBox(width: 14),
            Expanded(child: Text('${_ruta!.metros} m de recorrido${_ruta!.estimada ? ' (aproximado)' : ''}',
                style: Sv.t(14, color: Sv.tenue))),
            Text(pesos(tarifa), key: const Key('tarifa_pedido'), style: Sv.t(30, peso: 700, espacio: -0.5)),
          ]))),
      const SizedBox(height: 8),
      TextFormField(controller: _direccion, validator: _requerido,
          decoration: const InputDecoration(labelText: 'Dirección o referencia de entrega')),
      const SizedBox(height: 12),
      TextFormField(controller: _nombre, validator: _requerido,
          decoration: const InputDecoration(labelText: 'Nombre de quien recibe')),
      const SizedBox(height: 12),
      TextFormField(controller: _telefono, keyboardType: TextInputType.phone,
          validator: (v) => (v == null || v.replaceAll(RegExp(r'\D'), '').length < 10)
              ? 'Celular de 10 dígitos' : null,
          decoration: const InputDecoration(labelText: 'Celular de quien recibe')),
      const SizedBox(height: 12),
      TextFormField(controller: _nota,
          decoration: const InputDecoration(labelText: 'Nota para el socio (opcional)')),
      const SizedBox(height: 20),
      FilledButton.icon(
        key: const Key('publicar'),
        onPressed: (_ruta == null || _enviando) ? null : _publicar,
        icon: const Icon(Icons.send),
        label: Text(_destino == null ? 'Elige el destino en el mapa' : 'Publicar domicilio'),
      ),
    ];
    Widget mapaEnRelieve() => Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: Sv.relieve(7)),
          clipBehavior: Clip.antiAlias, child: mapa);
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo domicilio')),
      body: Form(
        key: _form,
        child: LayoutBuilder(builder: (context, c) {
          if (c.maxWidth >= 900) {
            // Computador: mapa a la izquierda a todo el alto, datos a la derecha.
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 10, 22), child: mapaEnRelieve())),
              SizedBox(width: 480, child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 8, 24, 30),
                children: [...datos, ...resto],
              )),
            ]);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            children: [...datos, SizedBox(height: 280, child: mapaEnRelieve()), ...resto],
          );
        }),
      ),
    );
  }
}
