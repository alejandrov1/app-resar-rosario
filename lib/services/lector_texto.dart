import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Lee el texto de una foto dentro del teléfono. Devuelve los renglones de cada bloque.
abstract interface class LectorTexto {
  Future<List<List<String>>> leer(String rutaImagen);
}

class LectorTextoMlKit implements LectorTexto {
  @override
  Future<List<List<String>>> leer(String rutaImagen) async {
    final lector = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await lector.processImage(InputImage.fromFilePath(rutaImagen));
      return [
        for (final bloque in resultado.blocks) [for (final renglon in bloque.lines) renglon.text],
      ];
    } finally {
      await lector.close();
    }
  }
}
