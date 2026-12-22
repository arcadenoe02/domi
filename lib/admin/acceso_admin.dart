import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../comun/ingreso.dart';
import '../datos/repositorio.dart';
import 'panel.dart';

/// Solo cuentas con rol admin (se asigna con hacer_admin en el SQL Editor).
class AccesoAdmin extends StatelessWidget {
  const AccesoAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    final db = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, _) {
        final u = db.auth.currentUser;
        if (u == null) return const IngresoPage(titulo: 'Domi Administración');
        return FutureBuilder(
          future: db.from('perfiles').select('rol').eq('id', u.id).maybeSingle(),
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (s.data?['rol'] != 'admin') {
              return Scaffold(
                appBar: AppBar(title: const Text('Domi Administración')),
                body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Esta cuenta no es administradora.'),
                  TextButton(onPressed: () => db.auth.signOut(), child: const Text('Salir')),
                ])),
              );
            }
            return PanelAdminPage(repo: RepositorioAdminSupabase());
          },
        );
      },
    );
  }
}
