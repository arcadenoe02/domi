import 'package:material_ui/material_ui.dart';

/// Autorización de tratamiento de datos personales (Ley 1581 de 2012).
const textoAutorizacionDatos =
    'Autorizo a Domi a recolectar, guardar y usar mis datos personales (incluidos mi documento, '
    'fotos, teléfono, dirección y los datos de mis referencias) para verificar mi identidad, '
    'gestionar el servicio, el comodato de la patineta y los pagos, conforme a la Ley 1581 de 2012. '
    'Mis documentos solo los ve el equipo de administración de Domi. Puedo conocer, actualizar o '
    'pedir que se borren mis datos escribiendo a Domi. Declaro que mis referencias aceptaron ser '
    'contactadas.';

class CasillaAutorizacion extends StatelessWidget {
  final bool valor;
  final ValueChanged<bool> alCambiar;
  const CasillaAutorizacion({super.key, required this.valor, required this.alCambiar});

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      key: const Key('autorizo'),
      value: valor,
      onChanged: (v) => alCambiar(v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      title: const Text('Autorizo el tratamiento de mis datos personales'),
      subtitle: const Text(textoAutorizacionDatos, style: TextStyle(fontSize: 12)),
    );
  }
}
