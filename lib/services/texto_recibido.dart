import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// Texto que otra app comparte hacia Santo Rosario.
abstract interface class TextoRecibido {
  /// El texto con el que se abrió la app, si lo hay.
  Future<String?> inicial();

  /// Los textos que llegan con la app abierta.
  Stream<String> get nuevos;

  /// Olvida el texto ya atendido, para no abrirlo otra vez.
  Future<void> limpiar();
}

/// Solo funciona en Android. En iPhone requiere una extensión aparte (Task 21).
class TextoRecibidoSistema implements TextoRecibido {
  bool get _disponible => defaultTargetPlatform == TargetPlatform.android;

  String? _texto(List<SharedMediaFile> archivos) {
    for (final archivo in archivos) {
      if (archivo.type == SharedMediaType.text || archivo.type == SharedMediaType.url) {
        // Un archivo de texto compartido llega como su ruta, no como su contenido.
        if (File(archivo.path).existsSync()) continue;
        return archivo.path;
      }
    }
    return null;
  }

  @override
  Future<String?> inicial() async {
    if (!_disponible) return null;
    return _texto(await ReceiveSharingIntent.instance.getInitialMedia());
  }

  @override
  Stream<String> get nuevos {
    if (!_disponible) return const Stream.empty();
    return ReceiveSharingIntent.instance.getMediaStream().map(_texto).where((t) => t != null).cast<String>();
  }

  @override
  Future<void> limpiar() async {
    if (_disponible) await ReceiveSharingIntent.instance.reset();
  }
}
