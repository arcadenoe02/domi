import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../datos/modelos.dart';
import 'mapa.dart';
import '../config.dart';
import '../tema.dart';

/// "Va en camino" solo cuando un socio ya tomó el pedido.
bool yaVaEnCamino(Pedido p) => p.estado == EstadoPedido.asignado || p.estado == EstadoPedido.recogido;

String tituloMensaje(Pedido p) => yaVaEnCamino(p) ? 'Tu Domi va en camino.' : 'Tu Domi está confirmado.';

String textoMensajeCliente(Pedido p, String enlace, String codigo) =>
    '${tituloMensaje(p)} Síguelo aquí: $enlace\n'
    'Tu código de entrega es $codigo. Dáselo al socio solo cuando recibas.';

bool get _esCelular =>
    defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// Imagen que recibe el cliente.
class ImagenMensajeCliente extends StatelessWidget {
  final Pedido pedido;
  final String codigo;
  const ImagenMensajeCliente({super.key, required this.pedido, required this.codigo});

  @override
  Widget build(BuildContext context) {
    final n = temaNuevoActivo;
    final sobreCab = n ? Paleta.nogal : Colors.white;
    final texto = n ? Paleta.crema : Colors.black87;
    return DefaultTextStyle.merge(style: TextStyle(color: texto), child: Container(
      width: 360,
      color: n ? Paleta.nogalFondo : Colors.white,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          decoration: BoxDecoration(gradient: LinearGradient(
              colors: n ? const [Paleta.matcha, Paleta.matchaHondo] : const [Color(0xFF1B8A5A), Color(0xFF0F5E3C)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.electric_scooter, color: sobreCab, size: 28),
              SizedBox(width: 8),
              Text('Domi', style: TextStyle(color: sobreCab, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            ]),
            const SizedBox(height: 10),
            Text(tituloMensaje(pedido), textAlign: TextAlign.center,
                style: TextStyle(color: sobreCab, fontSize: 23, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Para ${pedido.destinatarioNombre}', style: TextStyle(color: sobreCab.withValues(alpha: 0.75), fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(children: [
            Text('TU CÓDIGO DE ENTREGA', style: TextStyle(letterSpacing: 1.5, color: n ? Paleta.cremaTenue : Colors.black54, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              decoration: BoxDecoration(color: n ? Paleta.peonia : const Color(0xFFE3F4EA), borderRadius: BorderRadius.circular(n ? 22 : 14),
                  border: n ? null : Border.all(color: verdeDomi, width: 2)),
              child: Text(codigo, key: const Key('codigo_imagen'),
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: 12, color: n ? Paleta.nogal : const Color(0xFF113322))),
            ),
            const SizedBox(height: 14),
            const Text('Dáselo al socio solo cuando recibas tu pedido.', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.place, color: verdeDomi, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text(pedido.destinoDireccion, style: const TextStyle(fontSize: 14))),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.map, color: verdeDomi, size: 20),
              SizedBox(width: 6),
              Expanded(child: Text('Sigue tu domicilio en el mapa con el enlace del mensaje.', style: TextStyle(fontSize: 14))),
            ]),
          ]),
        ),
      ]),
    ));
  }
}

/// Vista previa con los botones para enviarlo por WhatsApp.
Future<void> enviarMensajeCliente(BuildContext context, Pedido p, String enlace, String codigo) {
  final clave = GlobalKey();
  final texto = textoMensajeCliente(p, enlace, codigo);

  Future<XFile> imagen() async {
    final borde = clave.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await borde.toImage(pixelRatio: 3);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return XFile.fromData(bytes, mimeType: 'image/png', name: 'domi-${p.tokenSeguimiento}.png');
  }

  void aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  Future<void> abrirWhatsapp() => launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(texto)}'),
      mode: LaunchMode.externalApplication);

  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Mensaje para el cliente'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(child: RepaintBoundary(key: clave, child: ImagenMensajeCliente(pedido: p, codigo: codigo))),
        const SizedBox(height: 10),
        SelectableText(texto, style: const TextStyle(fontSize: 13)),
        if (!yaVaEnCamino(p)) Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Cuando un socio tome el pedido, el mensaje dirá "Tu Domi va en camino".',
              style: TextStyle(fontSize: 12, color: ColoresDomi.de(context).tenue)),
        ),
      ])),
      actions: [
        if (_esCelular)
          FilledButton.icon(
            key: const Key('compartir_whatsapp'),
            icon: const Icon(Icons.send),
            label: const Text('Enviar por WhatsApp'),
            onPressed: () async {
              // Copiamos el texto por si WhatsApp no lo pega junto a la imagen (pasa en algunos iPhone).
              await Clipboard.setData(ClipboardData(text: texto));
              final f = await imagen();
              await SharePlus.instance.share(ShareParams(files: [f], text: texto));
              aviso('Si el texto no aparece junto a la imagen, mantén presionado y toca Pegar.');
            },
          )
        else ...[
          OutlinedButton.icon(
            key: const Key('descargar_imagen'),
            icon: const Icon(Icons.download),
            label: const Text('1. Descargar imagen'),
            onPressed: () async {
              final f = await imagen();
              await f.saveTo(f.name);
              aviso('Imagen descargada. Adjúntala en WhatsApp con el clip 📎.');
            },
          ),
          FilledButton.icon(
            key: const Key('abrir_whatsapp'),
            icon: const Icon(Icons.chat),
            label: const Text('2. Abrir WhatsApp con el texto'),
            onPressed: abrirWhatsapp,
          ),
        ],
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: texto));
            aviso('Texto copiado.');
          },
          child: const Text('Copiar texto'),
        ),
      ],
    ),
  );
}
