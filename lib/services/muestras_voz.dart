import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/voz.dart';

/// La muestra grabada de una voz natural a una velocidad: así "Escuchar" suena al instante, sin cargar el modelo.
abstract interface class MuestrasVoz {
  /// El MP3 de [voz] a [velocidad]; `null` si la voz no es natural o no hay muestra.
  Future<Uint8List?> leer(VozDisponible voz, VelocidadVoz velocidad);
}

/// La ruta del asset de la muestra: `assets/voces/muestras/natural-mujer-1-lenta.mp3`.
String rutaDeMuestra(VozDisponible voz, VelocidadVoz velocidad) =>
    'assets/voces/muestras/${voz.nombre}-${velocidad.name}.mp3';

/// Cuánto dura un MP3 de velocidad constante de 48 kbps (como las muestras): bytes por 8 entre 48000 por segundo.
Duration duracionDeMp3(Uint8List mp3) => Duration(microseconds: mp3.length * 8 * 1000000 ~/ 48000);

/// Lee las muestras que vienen dentro de la app.
class MuestrasDeLaApp implements MuestrasVoz {
  @override
  Future<Uint8List?> leer(VozDisponible voz, VelocidadVoz velocidad) async {
    if (!voz.natural) return null;
    try {
      final datos = await rootBundle.load(rutaDeMuestra(voz, velocidad));
      return datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes);
    } catch (error) {
      debugPrint('No hay muestra de ${voz.nombre}: $error');
      return null;
    }
  }
}
