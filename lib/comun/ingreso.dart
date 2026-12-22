import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce los errores más comunes de Supabase Auth.
String errorEnEspanol(AuthException e) {
  final m = e.message.toLowerCase();
  final codigo = e.code ?? '';
  if (m.contains('for security purposes') || codigo == 'over_request_rate_limit') {
    final seg = RegExp(r'(\d+) seconds').firstMatch(e.message)?.group(1);
    return 'Espera ${seg ?? 'unos'} segundos antes de intentar otra vez. '
        'Si ya creaste la cuenta, revisa tu correo.';
  }
  if (codigo == 'over_email_send_rate_limit' || m.contains('email rate limit')) {
    return 'Se alcanzó el límite de correos por hora. Intenta más tarde.';
  }
  if (codigo == 'user_already_exists' || m.contains('already registered')) {
    return 'Ese correo ya tiene cuenta. Toca "Entrar".';
  }
  if (codigo == 'invalid_credentials' || m.contains('invalid login')) {
    return 'Correo o contraseña incorrectos.';
  }
  if (codigo == 'email_not_confirmed' || m.contains('not confirmed')) {
    return 'Falta confirmar el correo. Abre el enlace que te enviamos.';
  }
  if (codigo == 'weak_password' || m.contains('password should be')) {
    return 'La contraseña debe tener al menos 6 caracteres.';
  }
  if (codigo == 'validation_failed' || m.contains('invalid format') || m.contains('is invalid')) {
    return 'Revisa que el correo esté bien escrito.';
  }
  return 'No se pudo: ${e.message}';
}

/// Ingreso o creación de cuenta con correo y contraseña (negocios y socios).
class IngresoPage extends StatefulWidget {
  final String titulo;
  const IngresoPage({super.key, required this.titulo});
  @override
  State<IngresoPage> createState() => IngresoPageState();
}

class IngresoPageState extends State<IngresoPage> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _ocupado = false;

  Future<void> _entrar({required bool crear}) async {
    setState(() => _ocupado = true);
    final auth = Supabase.instance.client.auth;
    try {
      if (crear) {
        final r = await auth.signUp(email: _correo.text.trim(), password: _clave.text);
        if (r.session == null && mounted) {
          await showDialog<void>(context: context, builder: (c) => AlertDialog(
            title: const Text('Revisa tu correo'),
            content: Text('Te enviamos un enlace a ${_correo.text.trim()}. Ábrelo para confirmar la '
                'cuenta y luego vuelve aquí y toca "Entrar". Si no llega, mira en spam.'),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Entendido'))],
          ));
        }
      } else {
        await auth.signInWithPassword(email: _correo.text.trim(), password: _clave.text);
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorEnEspanol(e))));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
            TextField(controller: _correo, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo')),
            TextField(controller: _clave, obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña (mínimo 6)')),
            const SizedBox(height: 20),
            FilledButton(onPressed: _ocupado ? null : () => _entrar(crear: false), child: const Text('Entrar')),
            TextButton(onPressed: _ocupado ? null : () => _entrar(crear: true), child: const Text('Crear cuenta')),
          ]),
        ),
      ),
    );
  }
}

