import 'package:material_ui/material_ui.dart';
import '../tema.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import 'cuenta.dart';

/// Número en formato wa.me (Colombia: 57 + 10 dígitos).
String numeroWa(String telefono) {
  final d = telefono.replaceAll(RegExp(r'\D'), '');
  return d.length == 10 ? '57$d' : d;
}

/// Confirmar WhatsApp como en habita: el usuario envía su código al WhatsApp de Domi
/// desde su celular y administración, al recibirlo, toca "Recibí el código".
class TarjetaWhatsapp extends StatefulWidget {
  const TarjetaWhatsapp({super.key});
  @override
  State<TarjetaWhatsapp> createState() => _TarjetaWhatsappState();
}

class _TarjetaWhatsappState extends State<TarjetaWhatsapp> {
  late Future<(Map<String, dynamic>?, String?)> _f = _cargar();

  Future<(Map<String, dynamic>?, String?)> _cargar() async {
    if (modoDemo) return (null, null);
    final db = Supabase.instance.client;
    final perfil = await db.from('perfiles')
        .select('nombre, telefono, telefono_verificado, codigo_whatsapp')
        .eq('id', db.auth.currentUser!.id).maybeSingle();
    final conf = await db.from('configuracion').select('whatsapp_domi').maybeSingle();
    return (perfil, conf?['whatsapp_domi'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _f,
      builder: (context, s) {
        final (perfil, numeroDomi) = s.data ?? (null, null);
        if (perfil == null || perfil['telefono_verificado'] == true) return const SizedBox.shrink();
        final codigo = perfil['codigo_whatsapp'] as String? ?? '';
        final msg = 'Hola, soy ${perfil['nombre']}. Mi código de verificación de Domi es $codigo';
        return Card(
          color: ColoresDomi.de(context).aviso,
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Confirma tu WhatsApp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text('Envía tu código $codigo al WhatsApp de Domi desde tu número '
                  '${perfil['telefono']}. Cuando lo recibamos, quedará confirmado.'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  key: const Key('enviar_wa'),
                  onPressed: numeroDomi == null || numeroDomi.isEmpty ? null : () => launchUrl(
                      Uri.parse('https://wa.me/${numeroWa(numeroDomi)}?text=${Uri.encodeComponent(msg)}'),
                      mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.chat),
                  label: Text(numeroDomi == null || numeroDomi.isEmpty
                      ? 'Domi aún no configura su WhatsApp' : 'Enviar código por WhatsApp'),
                ),
                TextButton(onPressed: () => setState(() => _f = _cargar()), child: const Text('Ya lo envié, revisar')),
              ]),
            ]),
          ),
        );
      },
    );
  }
}

/// Página con la tarjeta, para abrir desde otras pantallas.
class ConfirmarWhatsappPage extends StatelessWidget {
  const ConfirmarWhatsappPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Confirma tu WhatsApp'), actions: const [AccionesCuenta()]),
        body: ListView(children: const [TarjetaWhatsapp()]),
      );
}
