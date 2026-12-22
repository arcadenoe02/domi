import 'package:flutter_test/flutter_test.dart';
import 'package:domi/datos/modelos.dart';
import 'package:domi/datos/repositorio.dart';

void main() {
  test('admin no puede aprobar sin la lista de verificación completa', () async {
    final repo = RepositorioAdminDemo(AlmacenDemo());
    expect(() => repo.cambiarEstadoSocio('socio-demo-2', 'aprobado'), throwsStateError);
    await repo.guardarRevision('socio-demo-2', {for (final k in chequeosSocio.keys) k: true});
    await repo.cambiarEstadoSocio('socio-demo-2', 'aprobado');
    expect((await repo.socios()).firstWhere((s) => s.id == 'socio-demo-2').estado, 'aprobado');
  });

  test('WhatsApp como habita: pendiente hasta que admin confirma', () async {
    final repo = RepositorioAdminDemo(AlmacenDemo());
    final pend = await repo.whatsappPorConfirmar();
    expect(pend.single.id, 'socio-demo-2');
    await repo.confirmarWhatsapp('socio-demo-2');
    expect(await repo.whatsappPorConfirmar(), isEmpty);
    await repo.cambiarWhatsappDomi('3001234567');
    expect(await repo.whatsappDomi(), '3001234567');
  });
}
