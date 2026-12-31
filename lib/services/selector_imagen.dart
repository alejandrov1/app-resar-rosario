import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

enum OrigenFoto { camara, galeria }

/// Toma una foto o la elige de la galería. La foto es temporal: se descarta después de leerla.
abstract interface class SelectorImagen {
  Future<String?> elegir(OrigenFoto origen);

  /// En Android, el sistema puede cerrar la app mientras la cámara está abierta; aquí se recupera esa foto.
  Future<String?> recuperarPerdida();
  Future<void> descartar(String ruta);
}

class SelectorImagenSistema implements SelectorImagen {
  final ImagePicker _selector = ImagePicker();

  @override
  Future<String?> elegir(OrigenFoto origen) async {
    final camara = origen == OrigenFoto.camara;
    final foto = await _selector.pickImage(
      source: camara ? ImageSource.camera : ImageSource.gallery,
      // Al reducir una foto de la galería, el plugin deja en caché la copia original.
      maxWidth: camara ? 2400 : null,
      maxHeight: camara ? 2400 : null,
      imageQuality: camara ? 90 : null,
    );
    return foto?.path;
  }

  @override
  Future<String?> recuperarPerdida() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    final perdida = await _selector.retrieveLostData();
    return perdida.isEmpty ? null : perdida.file?.path;
  }

  @override
  Future<void> descartar(String ruta) async {
    try {
      final archivo = File(ruta);
      if (archivo.existsSync()) await archivo.delete();
    } catch (error) {
      debugPrint('No se pudo borrar la foto temporal: $error');
    }
  }
}
