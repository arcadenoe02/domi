import 'package:material_ui/material_ui.dart';
import '../datos/modelos.dart';
import '../datos/repositorio.dart';
import '../logica/hora.dart';
import '../logica/tarifa.dart';
import 'estilo.dart';

/// Tablero del dueño con el estilo del panel de control (computador y celular).
class DuenoTablero extends StatefulWidget {
  final RepositorioAdmin repo;
  const DuenoTablero({super.key, required this.repo});
  @override
  State<DuenoTablero> createState() => _DuenoTableroState();
}

class _DuenoTableroState extends State<DuenoTablero> {
  int _seccion = 0;
  static const _secciones = [
    (Icons.space_dashboard_rounded, 'Resumen'),
    (Icons.receipt_long_rounded, 'Pedidos'),
    (Icons.electric_scooter_rounded, 'Socios'),
    (Icons.tune_rounded, 'Ajustes'),
  ];
  static const metaEquilibrio = 43;
  (List<Liquidacion>, List<SocioAdmin>)? _ultimo;

  Future<(List<Liquidacion>, List<SocioAdmin>)> _datos() async {
    final d = (await widget.repo.liquidaciones(hoyColombia()), await widget.repo.socios());
    _ultimo = d;
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final computador = ancho >= 900;
    return Theme(
      data: temaTablero(),
      child: Scaffold(
        body: FondoMatcha(
          child: SafeArea(
            child: StreamBuilder<List<Pedido>>(
              stream: widget.repo.todosLosPedidos(),
              builder: (context, s) {
                final ahora = DateTime.now();
                final hoy = (s.data ?? const <Pedido>[]).where((p) => mismoDiaColombia(p.creadoEn, ahora)).toList();
                final contenido = FutureBuilder<(List<Liquidacion>, List<SocioAdmin>)>(
                  future: _datos(),
                  initialData: _ultimo,
                  builder: (context, f) {
                    final (liq, socios) = f.data ?? (const <Liquidacion>[], const <SocioAdmin>[]);
                    final hijo = switch (_seccion) {
                      0 => _resumen(hoy, liq, socios, computador),
                      1 => _pedidos(hoy),
                      2 => _socios(liq, socios),
                      _ => _ajustes(),
                    };
                    return cambioSuave(hijo, _seccion);
                  },
                );
                final entregados = hoy.where((p) => p.estado == EstadoPedido.entregado).length;
                return Padding(
                  padding: EdgeInsets.all(computador ? 20 : 12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (computador) ...[
                      Padding(padding: const EdgeInsets.only(top: 90),
                          child: BarraLateral(opciones: _secciones, actual: _seccion,
                              alCambiar: (i) => setState(() => _seccion = i))),
                      const SizedBox(width: 18),
                    ],
                    Expanded(child: Column(children: [
                      _encabezado(entregados, computador),
                      const SizedBox(height: 16),
                      Expanded(child: Stack(children: [
                        Positioned.fill(child: contenido),
                        if (!computador)
                          Positioned(left: 0, right: 0, bottom: 8,
                              child: BarraPildora(opciones: _secciones, actual: _seccion,
                                  alCambiar: (i) => setState(() => _seccion = i))),
                      ])),
                    ])),
                  ]),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _encabezado(int entregados, bool computador) {
    final fecha = hoyColombia();
    const meses = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre',
      'octubre', 'noviembre', 'diciembre'];
    return Vidrio(
      oscuro: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radio: 30,
      child: Row(children: [
        if (Navigator.of(context).canPop()) const BackButton(color: Tb.crema),
        Container(width: 44, height: 44, decoration: BoxDecoration(color: Tb.fondo, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.electric_scooter_rounded, color: Tb.nogal)),
        const SizedBox(width: 12),
        Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Domi', style: Tb.t(19, peso: 700, color: Tb.crema), overflow: TextOverflow.ellipsis),
          Text('San José del Guaviare', style: Tb.t(12, color: Tb.crema.withValues(alpha: 0.7)), overflow: TextOverflow.ellipsis),
        ])),
        const Spacer(),
        if (computador) ...[
          Pildora(color: Colors.white.withValues(alpha: 0.08), child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.calendar_today_rounded, size: 16, color: Tb.crema),
            const SizedBox(width: 8),
            Text('Hoy, ${fecha.day} de ${meses[fecha.month - 1]}', style: Tb.t(14, color: Tb.crema)),
          ])),
          const SizedBox(width: 10),
        ],
        Pildora(color: Colors.white.withValues(alpha: 0.08), child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: const BoxDecoration(color: Tb.rosa, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text('$entregados entregados', style: Tb.t(14, peso: 600, color: Tb.crema)),
        ])),
        const SizedBox(width: 10),
        CircleAvatar(radius: 20, backgroundColor: Tb.fondo, child: Text('D', style: Tb.t(16, peso: 700))),
        if (computador) ...[
          const SizedBox(width: 8),
          Text('Hola, Dueño', style: Tb.t(14, color: Tb.crema)),
        ],
      ]),
    );
  }

  Widget _resumen(List<Pedido> hoy, List<Liquidacion> liq, List<SocioAdmin> socios, bool computador) {
    final entregados = hoy.where((p) => p.estado == EstadoPedido.entregado).toList();
    final ventas = liq.fold(0, (a, l) => a + l.totalTarifas);
    final domi = liq.fold(0, (a, l) => a + l.comisionDomi);
    final pagoSocios = liq.fold(0, (a, l) => a + l.pagoSocio);
    final enCamino = hoy.where((p) => p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido).length;
    // Pedidos por hora (hora de Colombia): de 6 a. m. a 10 p. m., o desde antes si ya hubo pedidos.
    final conPedidos = hoy.map((p) => enColombia(p.creadoEn).hour);
    final desde = conPedidos.fold(6, (a, h) => h < a ? h : a);
    final hasta = conPedidos.fold(22, (a, h) => h > a ? h : a);
    final horas = List.generate(hasta - desde + 1, (i) => i + desde);
    final porHora = [for (final h in horas) hoy.where((p) => enColombia(p.creadoEn).hour == h).length];
    final horaActual = enColombia(DateTime.now()).hour;
    final avance = entregados.length / metaEquilibrio;

    final cifras = [
      TarjetaCifra(icono: Icons.point_of_sale_rounded, titulo: 'Ventas de hoy', valor: pesos(ventas),
          pie: '${entregados.length} domicilios entregados', fondo: Tb.nogal, texto: Tb.crema),
      TarjetaCifra(icono: Icons.savings_rounded, titulo: 'Ganancia Domi', valor: pesos(domi),
          pie: 'Proyección: ${pesos(domi * 30)} al mes', fondo: Tb.rosa),
      TarjetaCifra(icono: Icons.electric_scooter_rounded, titulo: 'A pagar a socios', valor: pesos(pagoSocios),
          pie: 'Liquidación diaria escalonada', fondo: Tb.verdeClaro),
      TarjetaCifra(icono: Icons.route_rounded, titulo: 'En camino ahora', valor: '$enCamino',
          pie: '${socios.where((x) => x.estado == 'aprobado').length} socios activos', fondo: Tb.rosa),
    ];

    final grafico = Vidrio(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pedidos por hora', style: Tb.t(18, peso: 600)),
          Text('Hoy, hora de Colombia', style: Tb.t(13, color: Tb.nogalSuave)),
        ])),
        Pildora(color: Tb.rosa, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text('Hoy', style: Tb.t(13, peso: 700))),
      ]),
      const SizedBox(height: 14),
      GraficoBarras(valores: porHora, etiquetas: [for (final h in horas) h % 3 == 0 ? '$h' : ''],
          destacada: horas.contains(horaActual) ? horas.indexOf(horaActual) : null, alto: computador ? 210 : 170),
    ]));

    final medidor = Vidrio(child: Column(children: [
      Align(alignment: Alignment.centerLeft, child: Text('Meta de equilibrio', style: Tb.t(18, peso: 600))),
      Align(alignment: Alignment.centerLeft, child: Text('$metaEquilibrio pedidos al día', style: Tb.t(13, color: Tb.nogalSuave))),
      const SizedBox(height: 14),
      MedidorCircular(valor: avance, centro: '${(avance * 100).round()} %', debajo: '${entregados.length} de $metaEquilibrio',
          tam: computador ? 170 : 150),
      const SizedBox(height: 14),
      _fila('Faltan hoy', '${(metaEquilibrio - entregados.length).clamp(0, metaEquilibrio)} pedidos'),
      _fila('Costos fijos', r'$1,75 M al mes'),
    ]));

    final porSocio = Vidrio(oscuro: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Socios hoy', style: Tb.t(18, peso: 600, color: Tb.crema)),
      Text('Pedidos y nivel de comisión', style: Tb.t(13, color: Tb.crema.withValues(alpha: 0.7))),
      const SizedBox(height: 10),
      if (liq.isEmpty) Text('Aún no hay entregas hoy.', style: Tb.t(14, color: Tb.crema)),
      for (final l in liq) _barraSocio(l, socios),
    ]));

    final grid = computador
        ? Column(children: [
            Row(children: [for (var i = 0; i < cifras.length; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              Expanded(child: Aparecer(orden: i, child: cifras[i])),
            ]]),
            const SizedBox(height: 14),
            IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 2, child: Aparecer(orden: 4, child: grafico)),
              const SizedBox(width: 14),
              Expanded(child: Aparecer(orden: 5, child: medidor)),
            ])),
            const SizedBox(height: 14),
            Aparecer(orden: 6, child: porSocio),
          ])
        : Column(children: [
            Row(children: [Expanded(child: Aparecer(child: cifras[0])), const SizedBox(width: 10), Expanded(child: Aparecer(orden: 1, child: cifras[1]))]),
            const SizedBox(height: 10),
            Row(children: [Expanded(child: Aparecer(orden: 2, child: cifras[2])), const SizedBox(width: 10), Expanded(child: Aparecer(orden: 3, child: cifras[3]))]),
            const SizedBox(height: 10),
            Aparecer(orden: 4, child: medidor),
            const SizedBox(height: 10),
            Aparecer(orden: 5, child: grafico),
            const SizedBox(height: 10),
            Aparecer(orden: 6, child: porSocio),
          ]);
    return ListView(padding: EdgeInsets.only(bottom: computador ? 20 : 96), children: [grid]);
  }

  Widget _fila(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(a, style: Tb.t(14, color: Tb.nogalSuave))),
          Expanded(child: Text(b, style: Tb.t(14, peso: 600), textAlign: TextAlign.right)),
        ]),
      );

  Widget _barraSocio(Liquidacion l, List<SocioAdmin> socios) {
    final nombre = socios.where((x) => x.id == l.socioId).map((x) => x.nombre).firstOrNull ?? 'Socio';
    final siguiente = l.pedidos < 10 ? 10 : l.pedidos < 15 ? 15 : l.pedidos < 20 ? 20 : l.pedidos < 25 ? 25 : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(flex: 2, child: Text(nombre, style: Tb.t(15, peso: 600, color: Tb.crema), overflow: TextOverflow.ellipsis)),
        Expanded(flex: 3, child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (l.pedidos / 25).clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 14, color: Tb.rosa,
                backgroundColor: Colors.white.withValues(alpha: 0.12)),
          ),
        )),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: Text(
            '${l.pedidos} pedidos · ${l.porcentajeSocio} %${siguiente == null ? '' : ' · ${siguiente - l.pedidos} para subir'}',
            style: Tb.t(13, peso: 500, color: Tb.crema), textAlign: TextAlign.right, maxLines: 2)),
      ]),
    );
  }

  Widget _pedidos(List<Pedido> hoy) => ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        for (var i = 0; i < hoy.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Aparecer(orden: i.clamp(0, 6), child: Vidrio(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(children: [
                Container(width: 42, height: 42,
                    decoration: BoxDecoration(color: hoy[i].estado == EstadoPedido.entregado ? Tb.nogal : Tb.rosa,
                        shape: BoxShape.circle),
                    child: Icon(hoy[i].estado == EstadoPedido.entregado ? Icons.check_rounded : Icons.electric_scooter_rounded,
                        color: hoy[i].estado == EstadoPedido.entregado ? Tb.crema : Tb.nogal)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(hoy[i].destinatarioNombre, style: Tb.t(16, peso: 600)),
                  Text('${textoEstado(hoy[i].estado)} · ${hoy[i].destinoDireccion}', style: Tb.t(13, color: Tb.nogalSuave),
                      overflow: TextOverflow.ellipsis),
                ])),
                Text(pesos(hoy[i].tarifa), style: Tb.t(17, peso: 700)),
                const SizedBox(width: 8),
                Text(horaColombia(hoy[i].creadoEn), style: Tb.t(12, color: Tb.nogalSuave)),
              ]),
            )),
          ),
      ]);

  Widget _socios(List<Liquidacion> liq, List<SocioAdmin> socios) => ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        for (var i = 0; i < socios.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Aparecer(orden: i, child: Vidrio(child: Row(children: [
              CircleAvatar(radius: 24, backgroundColor: Tb.nogal,
                  child: Text(socios[i].nombre.characters.first, style: Tb.t(18, peso: 700, color: Tb.crema))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(socios[i].nombre, style: Tb.t(16, peso: 600)),
                Text(switch (socios[i].estado) { 'aprobado' => 'Activo', 'pendiente' => 'Por revisar', _ => 'Suspendido' },
                    style: Tb.t(13, color: Tb.nogalSuave)),
              ])),
              Pildora(
                color: socios[i].estado == 'aprobado' ? Tb.nogal : Tb.rosa,
                child: Text('${liq.where((l) => l.socioId == socios[i].id).map((l) => l.pedidos).firstOrNull ?? 0} hoy',
                    style: Tb.t(14, peso: 600, color: socios[i].estado == 'aprobado' ? Tb.crema : Tb.nogal)),
              ),
            ]))),
          ),
      ]);

  Widget _ajustes() => FutureBuilder<bool>(
        future: widget.repo.modoPruebas(),
        builder: (context, s) => ListView(padding: const EdgeInsets.only(bottom: 96), children: [
          Aparecer(child: Vidrio(child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Modo pruebas', style: Tb.t(18, peso: 600)),
              Text('Permite pagar domicilios sin cobro real.', style: Tb.t(14, color: Tb.nogalSuave)),
            ])),
            Switch(key: const Key('modo_pruebas_tablero'), value: s.data ?? false, onChanged: (v) async {
              await widget.repo.cambiarModoPruebas(v);
              setState(() {});
            }),
          ]))),
        ]),
      );
}
