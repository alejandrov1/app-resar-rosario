import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Enviar una oración a otras apps, copiarla y pegar texto.
abstract interface class CompartirTexto {
  Future<void> compartir({required String titulo, required String texto});
  Future<void> copiar({required String titulo, required String texto});
  Future<String?> pegar();
}

String textoParaCompartir(String titulo, String texto) => '$titulo\n\n$texto';

class CompartirTextoSistema implements CompartirTexto {
  @override
  Future<void> compartir({required String titulo, required String texto}) async {
    await SharePlus.instance.share(ShareParams(text: textoParaCompartir(titulo, texto), subject: titulo));
  }

  @override
  Future<void> copiar({required String titulo, required String texto}) =>
      Clipboard.setData(ClipboardData(text: textoParaCompartir(titulo, texto)));

  @override
  Future<String?> pegar() async => (await Clipboard.getData(Clipboard.kTextPlain))?.text;
}
