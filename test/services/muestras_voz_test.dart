import 'dart:io';
import 'dart:typed_data';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/muestras_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final rutas = [
    for (final voz in vocesNaturales)
      for (final velocidad in VelocidadVoz.values) (voz: voz, velocidad: velocidad, ruta: rutaDeMuestra(voz, velocidad)),
  ];

  test('hay 30 rutas, de natural-mujer-1-lenta a natural-hombre-5-rapida', () {
    expect(rutas, hasLength(30));
    expect(rutas.first.ruta, 'assets/voces/muestras/natural-mujer-1-lenta.mp3');
    expect(rutas.last.ruta, 'assets/voces/muestras/natural-hombre-5-rapida.mp3');
    expect(rutas.map((r) => r.ruta).toSet(), hasLength(30));
  });

  test('cada muestra existe en disco y la carpeta está declarada en el pubspec', () {
    for (final r in rutas) {
      expect(File(r.ruta).existsSync(), isTrue, reason: r.ruta);
    }
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/voces/muestras/'));
  });

  test('MuestrasDeLaApp lee cada muestra del paquete; una voz del teléfono no tiene', () async {
    final muestras = MuestrasDeLaApp();
    for (final r in rutas) {
      final bytes = await muestras.leer(r.voz, r.velocidad);
      expect(bytes, isNotNull, reason: r.ruta);
      expect(bytes, isNotEmpty, reason: r.ruta);
    }
    const delTelefono = VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX');
    expect(await muestras.leer(delTelefono, VelocidadVoz.normal), isNull);
  });

  test('una voz natural sin archivo da null', () async {
    const rara = VozDisponible(nombre: 'natural-mujer-9', idioma: 'es', natural: true);
    expect(await MuestrasDeLaApp().leer(rara, VelocidadVoz.lenta), isNull);
  });

  test('duracionDeMp3: 48000 bytes a 48 kbps son 8 segundos', () {
    expect(duracionDeMp3(Uint8List(48000)), const Duration(seconds: 8));
  });
}
