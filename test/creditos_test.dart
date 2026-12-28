import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada imagen, sonido, letra y licencia de la app tiene su crédito', () {
    final creditos = File('docs/creditos.md').readAsStringSync();
    final archivos = [
      for (final carpeta in ['assets', 'tool/icono', 'android/app/src/main/res/raw'])
        ...Directory(carpeta).listSync(recursive: true).whereType<File>().map((f) => f.path.replaceAll(r'\', '/')),
    ];
    expect(archivos.length, greaterThan(15));
    for (final archivo in archivos) {
      // keep.xml solo le dice al compilador qué conservar.
      if (archivo.endsWith('/keep.xml')) continue;
      final porCarpeta = '${archivo.substring(0, archivo.lastIndexOf('/'))}/*.${archivo.split('.').last}';
      expect(creditos.contains(archivo) || creditos.contains(porCarpeta), isTrue, reason: '$archivo sin crédito');
    }
  });

  test('las muestras de voz son las diez que declaran los créditos', () {
    expect(Directory('assets/voces/muestras').listSync().where((f) => f.path.endsWith('.mp3')), hasLength(10));
  });
}
