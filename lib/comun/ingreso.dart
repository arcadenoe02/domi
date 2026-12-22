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
  if (codigo == 'otp_expired' || m.contains('token has expired') || m.contains('invalid')) {
    if (m.contains('token') || codigo == 'otp_expired') return 'Código incorrecto o vencido. Pide uno nuevo.';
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
        if (r.session == null && mounted) await _pedirCodigoCorreo();
      } else {
        await auth.signInWithPassword(email: _correo.text.trim(), password: _clave.text);
      }
    } on AuthException catch (e) {
      final sinConfirmar = e.code == 'email_not_confirmed' || e.message.toLowerCase().contains('not confirmed');
      if (sinConfirmar && mounted) {
        try {
          await auth.resend(type: OtpType.signup, email: _correo.text.trim());
        } on AuthException catch (_) {/* puede que ya se haya enviado uno hace poco */}
        if (mounted) await _pedirCodigoCorreo();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorEnEspanol(e))));
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  /// Confirmar el correo con el código de 6 dígitos que llega por correo (como en habita).
  Future<void> _pedirCodigoCorreo() async {
    final correo = _correo.text.trim();
    final codigo = TextEditingController();
    final auth = Supabase.instance.client.auth;
    await showDialog<void>(context: context, barrierDismissible: false, builder: (c) {
      String? error;
      var ocupado = false;
      return StatefulBuilder(builder: (c, set) => AlertDialog(
        title: const Text('Confirma tu correo'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Te enviamos un correo a $correo. Escribe aquí el código de 6 dígitos, o abre el '
              'enlace del correo y luego toca "Entrar". Si no llega, revisa la carpeta de spam.'),
          TextField(key: const Key('codigo_correo'), controller: codigo, keyboardType: TextInputType.number,
              maxLength: 6, autofocus: true,
              decoration: InputDecoration(labelText: 'Código', errorText: error)),
        ]),
        actions: [
          TextButton(
            onPressed: ocupado ? null : () async {
              try {
                await auth.resend(type: OtpType.signup, email: correo);
                set(() => error = 'Te enviamos un código nuevo.');
              } on AuthException catch (e) {
                set(() => error = errorEnEspanol(e));
              }
            },
            child: const Text('Reenviar código'),
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Después')),
          FilledButton(
            onPressed: ocupado ? null : () async {
              set(() => ocupado = true);
              try {
                await auth.verifyOTP(type: OtpType.signup, email: correo, token: codigo.text.trim());
                if (c.mounted) Navigator.pop(c);
              } on AuthException catch (e) {
                set(() { ocupado = false; error = errorEnEspanol(e); });
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ));
    });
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

