import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cuenta.dart';

/// Confirmar el WhatsApp: Domi envía un código de 6 dígitos y el usuario lo escribe.
class ConfirmarWhatsappPage extends StatefulWidget {
  const ConfirmarWhatsappPage({super.key});
  @override
  State<ConfirmarWhatsappPage> createState() => _ConfirmarWhatsappPageState();
}

class _ConfirmarWhatsappPageState extends State<ConfirmarWhatsappPage> {
  final _codigo = TextEditingController();
  bool _enviado = false;
  bool _ocupado = false;

  void _aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _enviar() async {
    setState(() => _ocupado = true);
    try {
      await Supabase.instance.client.functions.invoke('enviar-codigo-whatsapp');
      setState(() => _enviado = true);
      _aviso('Te enviamos el código por WhatsApp.');
    } on FunctionException catch (e) {
      final d = e.details;
      _aviso(d is Map && d['error'] != null ? '${d['error']}' : 'No pudimos enviar el código todavía.');
    } catch (_) {
      _aviso('No pudimos enviar el código todavía.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _verificar() async {
    setState(() => _ocupado = true);
    try {
      final ok = await Supabase.instance.client
          .rpc('verificar_codigo_whatsapp', params: {'p_codigo': _codigo.text.trim()}) as bool;
      if (!mounted) return;
      if (ok) {
        _aviso('¡WhatsApp confirmado!');
        Navigator.of(context).pop(true);
      } else {
        _aviso('Código incorrecto.');
      }
    } on PostgrestException catch (e) {
      _aviso(e.message);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirma tu WhatsApp'), actions: const [AccionesCuenta()]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
            const Text('Te enviaremos un código de 6 dígitos al WhatsApp que registraste.'),
            const SizedBox(height: 16),
            FilledButton(onPressed: _ocupado ? null : _enviar,
                child: Text(_enviado ? 'Enviar otro código' : 'Enviarme el código')),
            if (_enviado) ...[
              const SizedBox(height: 16),
              TextField(controller: _codigo, keyboardType: TextInputType.number, maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Código de 6 dígitos')),
              FilledButton(onPressed: _ocupado ? null : _verificar, child: const Text('Confirmar')),
            ],
          ]),
        ),
      ),
    );
  }
}
