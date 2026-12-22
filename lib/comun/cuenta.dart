import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import 'ingreso.dart';

const _nombreRol = {'negocio': 'negocio', 'socio': 'socio domiciliario', 'admin': 'administración'};

/// Correo de la cuenta activa y botón Salir, para poner en la barra superior.
/// Ojo: todas las pestañas del mismo navegador comparten la misma sesión.
class AccionesCuenta extends StatelessWidget {
  const AccionesCuenta({super.key});

  @override
  Widget build(BuildContext context) {
    if (modoDemo) return const SizedBox.shrink();
    final auth = Supabase.instance.client.auth;
    final correo = auth.currentUser?.email;
    if (correo == null) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 180),
        child: Text(correo, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
      ),
      IconButton(
        key: const Key('salir'),
        tooltip: 'Salir',
        icon: const Icon(Icons.logout),
        onPressed: () async {
          await auth.signOut();
          if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
        },
      ),
    ]);
  }
}

/// Decide qué ver según la cuenta activa y su papel:
/// sin sesión → ingreso; sin perfil → [sinPerfil]; con el papel esperado → [conRol];
/// con otro papel → aviso para salir. Los errores se muestran con "Reintentar".
class PuertaCuenta extends StatefulWidget {
  final String rol;
  final String titulo;
  final WidgetBuilder sinPerfil;
  final WidgetBuilder conRol;
  const PuertaCuenta({super.key, required this.rol, required this.titulo,
      required this.sinPerfil, required this.conRol});
  @override
  State<PuertaCuenta> createState() => _PuertaCuentaState();
}

class _PuertaCuentaState extends State<PuertaCuenta> {
  int _intento = 0;

  @override
  Widget build(BuildContext context) {
    final db = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, _) {
        final u = db.auth.currentUser;
        if (u == null) return IngresoPage(titulo: widget.titulo);
        return FutureBuilder(
          key: ValueKey('${u.id}-$_intento'),
          future: db.from('perfiles').select('rol').eq('id', u.id).maybeSingle(),
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (s.hasError) {
              return AvisoCuenta(titulo: widget.titulo,
                  mensaje: 'No pudimos revisar tu cuenta. Revisa tu conexión.\n(${s.error})',
                  alReintentar: () => setState(() => _intento++));
            }
            final rol = s.data?['rol'] as String?;
            if (rol == null) return widget.sinPerfil(context);
            if (rol == widget.rol) return widget.conRol(context);
            return AvisoCuenta(titulo: widget.titulo,
                mensaje: 'Entraste con ${u.email}, que es una cuenta de ${_nombreRol[rol] ?? rol}.\n'
                    'Toca "Salir" y entra con la cuenta de ${_nombreRol[widget.rol]}.\n\n'
                    'Todas las pestañas de este navegador usan la misma cuenta. Para probar varios '
                    'papeles a la vez usa otro navegador o tu celular.');
          },
        );
      },
    );
  }
}

/// Pantalla de aviso con la cuenta activa, Salir y opcionalmente Reintentar.
class AvisoCuenta extends StatelessWidget {
  final String titulo;
  final String mensaje;
  final VoidCallback? alReintentar;
  final (String, VoidCallback)? accion;
  const AvisoCuenta({super.key, required this.titulo, required this.mensaje, this.alReintentar, this.accion});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo), actions: const [AccionesCuenta()]),
      body: Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(mensaje, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (accion != null) FilledButton(onPressed: accion!.$2, child: Text(accion!.$1)),
          if (alReintentar != null)
            (accion == null ? FilledButton.new : OutlinedButton.new)(
                onPressed: alReintentar, child: const Text('Reintentar')),
          TextButton(
            onPressed: () => Supabase.instance.client.auth.signOut(),
            child: const Text('Salir'),
          ),
        ]),
      )),
    );
  }
}
