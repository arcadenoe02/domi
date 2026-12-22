import 'package:material_ui/material_ui.dart';
import '../comun/cuenta.dart';
import '../datos/repositorio.dart';
import 'panel.dart';

/// Solo cuentas con rol admin (se asigna con hacer_admin en el SQL Editor).
class AccesoAdmin extends StatelessWidget {
  const AccesoAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    return PuertaCuenta(
      rol: 'admin',
      titulo: 'Domi Administración',
      sinPerfil: (_) => const AvisoCuenta(titulo: 'Domi Administración',
          mensaje: 'Esta cuenta todavía no es administradora. '
              'Ejecuta hacer_admin con este correo en Supabase y toca Reintentar.'),
      conRol: (_) => PanelAdminPage(repo: RepositorioAdminSupabase()),
    );
  }
}
