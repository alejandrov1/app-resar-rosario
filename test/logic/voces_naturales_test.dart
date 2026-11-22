import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el modelo son 7 archivos que suman 145295768 bytes: 145 MB', () {
    expect(archivosDelModelo, hasLength(7));
    expect(archivosDelModelo.fold<int>(0, (suma, a) => suma + a.bytes), bytesDelModelo);
    expect(megabytes(bytesDelModelo), 145);
    expect(archivosDelModelo.map((a) => a.nombre), [
      'duration_predictor.int8.onnx',
      'text_encoder.int8.onnx',
      'vector_estimator.int8.onnx',
      'vocoder.int8.onnx',
      'tts.json',
      'unicode_indexer.bin',
      'voice.bin',
    ]);
    expect(archivosDelModelo.every((a) => RegExp(r'^[0-9a-f]{64}$').hasMatch(a.sha256)), isTrue);
  });

  test('las 10 voces: Mujer 1 a 5 son las voces 0 a 4 del modelo y Hombre 1 a 5, las 5 a 9', () {
    expect(vocesNaturales, hasLength(10));
    expect(vocesNaturales.map(nombreDeVozNatural), [
      'Mujer 1', 'Mujer 2', 'Mujer 3', 'Mujer 4', 'Mujer 5', //
      'Hombre 1', 'Hombre 2', 'Hombre 3', 'Hombre 4', 'Hombre 5',
    ]);
    expect(vocesNaturales.map(numeroEnElModelo), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(vocesNaturales.every((v) => v.natural && v.idioma == 'es'), isTrue);
    expect(vocesNaturales.first.clave, (nombre: 'natural-mujer-1', idioma: 'es'));
    expect(vocesNaturales.last.clave, (nombre: 'natural-hombre-5', idioma: 'es'));
    expect(vozNaturalPorOmision, vocesNaturales.first);
  });

  test('una voz del teléfono no es natural, aunque se llame igual', () {
    const delTelefono = VozDisponible(nombre: 'natural-mujer-1', idioma: 'es', tipo: TipoVoz.femenina);
    expect(delTelefono == vocesNaturales.first, isFalse);
    expect(numeroEnElModelo(delTelefono), -1);
    expect(esVozNatural((nombre: 'natural-hombre-2', idioma: 'es')), isTrue);
    expect(esVozNatural((nombre: 'es-mx-x-voz1-local', idioma: 'es-MX')), isFalse);
    expect(esVozNatural(null), isFalse);
  });

  test('la descarga viene de la Release; solo en depuración se puede cambiar', () {
    expect(urlDeLaRelease, 'https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/');
    expect(urlBaseSegun(depuracion: false, prueba: 'http://127.0.0.1:8000/'), urlDeLaRelease);
    expect(urlBaseSegun(depuracion: true, prueba: ''), urlDeLaRelease);
    expect(urlBaseSegun(depuracion: true, prueba: 'http://127.0.0.1:8000'), 'http://127.0.0.1:8000/');
  });

  test('los avisos de error dicen qué hacer', () {
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.sinConexion),
        'No hay conexión a internet. Vuelve a intentarlo cuando tengas conexión.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.sinEspacio),
        'No hay espacio suficiente en el teléfono. Se necesitan 145 MB.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.danada), 'La descarga llegó dañada. Vuelve a intentarlo.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.otro), 'No se pudo descargar. Vuelve a intentarlo más tarde.');
  });
}
