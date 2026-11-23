import 'dart:io';
import 'dart:typed_data';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/muestras_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final rutas = [
    for (final voz in vocesNaturales) (voz: voz, ruta: rutaDeMuestra(voz)),
  ];

  test('hay 10 rutas, de natural-mujer-1-normal a natural-hombre-5-normal', () {
    expect(rutas, hasLength(10));
    expect(rutas.first.ruta, 'assets/voces/muestras/natural-mujer-1-normal.mp3');
    expect(rutas.last.ruta, 'assets/voces/muestras/natural-hombre-5-normal.mp3');
    expect(rutas.map((r) => r.ruta).toSet(), hasLength(10));
  });

  test('cada muestra existe en disco, no quedan de Lenta ni de Rápida y la carpeta está en el pubspec', () {
    for (final r in rutas) {
      expect(File(r.ruta).existsSync(), isTrue, reason: r.ruta);
    }
    final archivos = [for (final f in Directory('assets/voces/muestras').listSync()) f.path];
    expect(archivos, hasLength(10));
    expect(archivos.where((a) => a.endsWith('-lenta.mp3') || a.endsWith('-rapida.mp3')), isEmpty);
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/voces/muestras/'));
  });

  test('MuestrasDeLaApp lee cada muestra del paquete; una voz del teléfono no tiene', () async {
    final muestras = MuestrasDeLaApp();
    for (final r in rutas) {
      final bytes = await muestras.leer(r.voz);
      expect(bytes, isNotNull, reason: r.ruta);
      expect(bytes, isNotEmpty, reason: r.ruta);
    }
    const delTelefono = VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX');
    expect(await muestras.leer(delTelefono), isNull);
  });

  test('una voz natural sin archivo da null', () async {
    const rara = VozDisponible(nombre: 'natural-mujer-9', idioma: 'es', natural: true);
    expect(await MuestrasDeLaApp().leer(rara), isNull);
  });

  test('duracionDeMp3: 48000 bytes a 48 kbps son 8 segundos', () {
    expect(duracionDeMp3(Uint8List(48000)), const Duration(seconds: 8));
  });
}
