import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../datos/rutas.dart';
import '../logica/tarifa.dart';
import 'mapa.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo domicilio')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Recoge en: ${widget.negocio.ubicacion.direccion}', style: t.bodyMedium),
            const SizedBox(height: 8),
            Text('Toca el mapa donde se entrega', style: t.titleSmall),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: MapaPedido(
                  recogida: widget.negocio.ubicacion.punto,
                  destino: _destino,
                  ruta: _ruta?.puntos ?? const [],
                  alTocar: _elegirDestino,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_calculando) const LinearProgressIndicator(),
            if (tarifa != null)
              Card(
                color: verdeDomi.withValues(alpha: 0.08),
                child: ListTile(
                  leading: const Icon(Icons.electric_scooter, color: verdeDomi),
                  title: Text(pesos(tarifa), key: const Key('tarifa_pedido'),
                      style: t.headlineSmall?.copyWith(color: verdeDomi)),
                  subtitle: Text('${_ruta!.metros} m de recorrido'
                      '${_ruta!.estimada ? ' (aproximado)' : ''}'),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(controller: _direccion, validator: _requerido,
                decoration: const InputDecoration(labelText: 'Dirección o referencia de entrega')),
            TextFormField(controller: _nombre, validator: _requerido,
                decoration: const InputDecoration(labelText: 'Nombre de quien recibe')),
            TextFormField(controller: _telefono, keyboardType: TextInputType.phone,
                validator: (v) => (v == null || v.replaceAll(RegExp(r'\D'), '').length < 10)
                    ? 'Celular de 10 dígitos' : null,
                decoration: const InputDecoration(labelText: 'Celular de quien recibe')),
            TextFormField(controller: _nota,
                decoration: const InputDecoration(labelText: 'Nota para el socio (opcional)')),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('publicar'),
              onPressed: (_ruta == null || _enviando) ? null : _publicar,
              icon: const Icon(Icons.send),
              label: Text(_destino == null ? 'Elige el destino en el mapa' : 'Publicar domicilio'),
            ),
          ],
        ),
      ),
    );
  }
}
