import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

bool _esImagenOSonido(String ruta) =>
    RegExp(r'\.(png|jpe?g|webp|gif|svg|mp3|wav|ogg|m4a|caf|ttf|otf)$').hasMatch(ruta) ||
    (ruta.contains('/res/drawable') && File(ruta).readAsStringSync().contains('<vector'));

void main() {
  test('cada imagen, sonido, letra y licencia de la app tiene su crédito', () {
    final creditos = File('docs/creditos.md').readAsStringSync();
    final archivos = [
      for (final carpeta in ['assets', 'tool/icono', 'android/app/src/main', 'ios/Runner'])
        ...Directory(carpeta)
            .listSync(recursive: true)
            .whereType<File>()
            .map((f) => f.path.replaceAll(r'\', '/'))
            .where((ruta) => carpeta == 'assets' || _esImagenOSonido(ruta)),
    ];
    expect(archivos.length, greaterThan(15));
    for (final archivo in archivos) {
      final carpeta = archivo.substring(0, archivo.lastIndexOf('/'));
      final nombre = archivo.split('/').last;
      final conCredito = creditos.contains(archivo) ||
          creditos.contains('$carpeta/*.${nombre.split('.').last}') ||
          creditos.contains('`$carpeta/`') ||
          // Las copias del ícono por densidad comparten una fila.
          (RegExp(r'/res/(mipmap|drawable)-\w+$').hasMatch(carpeta) && creditos.contains('`$nombre`'));
      expect(conCredito, isTrue, reason: '$archivo sin crédito');
    }
  });

  test('las muestras de voz son las diez que declaran los créditos', () {
    expect(Directory('assets/voces/muestras').listSync().where((f) => f.path.endsWith('.mp3')), hasLength(10));
  });
}
