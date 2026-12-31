import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pide al sistema que una carpeta no entre al respaldo de la nube.
abstract interface class Respaldo {
  Future<void> excluir(Directory carpeta);
}

/// [Respaldo] con un canal propio en iPhone. En Android no hace nada: allá lo hacen las reglas de respaldo del
/// manifiesto. Si falla, solo avisa en la consola: la carpeta se puede volver a descargar.
class RespaldoDelSistema implements Respaldo {
  static const _canal = MethodChannel('santo_rosario/respaldo');

  @override
  Future<void> excluir(Directory carpeta) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await _canal.invokeMethod<void>('excluirDelRespaldo', {'ruta': carpeta.path});
    } catch (error) {
      debugPrint('No se pudo excluir la carpeta del respaldo: $error');
    }
  }
}
