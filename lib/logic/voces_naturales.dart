import 'package:flutter/foundation.dart';

import '../models/voz.dart';

/// Un archivo del modelo de voces naturales: su nombre, lo que pesa y su huella SHA-256.
@immutable
class ArchivoModelo {
  const ArchivoModelo(this.nombre, this.bytes, this.sha256);

  final String nombre;
  final int bytes;

  /// En hexadecimal y en minúsculas.
  final String sha256;
}

/// Los 7 archivos de Supertonic 3 (la versión int8 de sherpa-onnx), en el orden en que se descargan.
const List<ArchivoModelo> archivosDelModelo = [
  ArchivoModelo('duration_predictor.int8.onnx', 3700147, 'c3eb91414d5ff8a7a239b7fe9e34e7e2bf8a8140d8375ffb14718b1c639325db'),
  ArchivoModelo('text_encoder.int8.onnx', 36416150, 'c7befd5ea8c3119769e8a6c1486c4edc6a3bc8365c67621c881bbb774b9902ff'),
  ArchivoModelo('vector_estimator.int8.onnx', 78400833, '20cd86fa5c6effedfda0e7cffe5b0569ca401c440a0c3a1d72bf39286c0db3fd'),
  ArchivoModelo('vocoder.int8.onnx', 25991073, 'e923d60f53f95eb1ce235f1dc33ec56d9c057823c96fa6f8acf98f32b0da6152'),
  ArchivoModelo('tts.json', 8253, '42078d3aef1cd43ab43021f3c54f47d2d75ceb4e75f627f118890128b06a0d09'),
  ArchivoModelo('unicode_indexer.bin', 262144, '8402ca48e5189a8950138580b0fff64db6f072f24ac07cd54ba8b2fbb9883b30'),
  ArchivoModelo('voice.bin', 517168, '67d5209b0ee8ce6c74105ffbe12fe6a7628aea3b4ba2fcb308a4a67938a93ce8'),
];

/// Lo que pesan juntos los 7 archivos.
const int bytesDelModelo = 145295768;

/// Megabytes enteros, como se muestran: 145295768 bytes son 145.
int megabytes(int bytes) => bytes ~/ 1000000;

/// La licencia OpenRAIL-M de las voces, incluida en la app.
const String licenciaDeLasVoces = 'assets/licencias/openrail-m-supertonic.txt';

/// La carpeta del modelo dentro de la carpeta privada de la app.
const String carpetaDelModelo = 'voces/supertonic-3-int8';

/// La Release del repositorio de la app con los 7 archivos.
const String urlDeLaRelease = 'https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/';

/// De dónde se descargan las voces. Solo la versión de depuración acepta otra dirección, con
/// `--dart-define=VOCES_URL=...` (un servidor en la PC para las pruebas).
String get urlBaseVoces => urlBaseSegun(depuracion: kDebugMode, prueba: const String.fromEnvironment('VOCES_URL'));

@visibleForTesting
String urlBaseSegun({required bool depuracion, required String prueba}) {
  if (!depuracion || prueba.isEmpty) return urlDeLaRelease;
  return prueba.endsWith('/') ? prueba : '$prueba/';
}

/// Las 10 voces naturales en el orden en que se muestran: Mujer 1 a Mujer 5 (las voces 0 a 4 del modelo) y Hombre 1
/// a Hombre 5 (las 5 a 9).
final List<VozDisponible> vocesNaturales = List.unmodifiable([
  for (var i = 1; i <= 5; i++)
    VozDisponible(nombre: 'natural-mujer-$i', idioma: 'es', tipo: TipoVoz.femenina, natural: true),
  for (var i = 1; i <= 5; i++)
    VozDisponible(nombre: 'natural-hombre-$i', idioma: 'es', tipo: TipoVoz.masculina, natural: true),
]);

/// La que se elige sola al terminar la descarga: Mujer 1.
VozDisponible get vozNaturalPorOmision => vocesNaturales.first;

/// El número de [voz] dentro del modelo (0 a 9); -1 si no es una voz natural.
int numeroEnElModelo(VozDisponible voz) => vocesNaturales.indexOf(voz);

/// "Mujer 1" … "Hombre 5". Solo para voces naturales.
String nombreDeVozNatural(VozDisponible voz) {
  final numero = numeroEnElModelo(voz);
  return numero < 5 ? 'Mujer ${numero + 1}' : 'Hombre ${numero - 4}';
}

/// Si la voz guardada en las preferencias es una de las naturales.
bool esVozNatural(({String nombre, String idioma})? clave) => clave != null && vocesNaturales.any((v) => v.clave == clave);

/// En qué va la descarga de las voces naturales.
enum EstadoDescarga { noDescargadas, descargando, listas, error }

/// Por qué falló la descarga.
enum ErrorDescarga { sinConexion, sinEspacio, danada, otro }

/// Lo que se le dice a la persona cuando la descarga falla.
String mensajeDeErrorDeDescarga(ErrorDescarga error) => switch (error) {
      ErrorDescarga.sinConexion => 'No hay conexión a internet. Vuelve a intentarlo cuando tengas conexión.',
      ErrorDescarga.sinEspacio =>
        'No hay espacio suficiente en el teléfono. Se necesitan ${megabytes(bytesDelModelo)} MB.',
      ErrorDescarga.danada => 'La descarga llegó dañada. Vuelve a intentarlo.',
      ErrorDescarga.otro => 'No se pudo descargar. Vuelve a intentarlo más tarde.',
    };
