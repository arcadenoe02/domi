import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
        await auth.signUp(email: _correo.text.trim(), password: _clave.text);
      } else {
        await auth.signInWithPassword(email: _correo.text.trim(), password: _clave.text);
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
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

