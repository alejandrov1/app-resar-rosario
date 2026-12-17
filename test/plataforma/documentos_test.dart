import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final privacidad = File('docs/privacidad.md').readAsStringSync();
  final publicacion = File('docs/publicacion.md').readAsStringSync();

  test('la política ya no promete que la app no usa internet', () {
    expect(privacidad, isNot(contains('la app no se conecta a internet')));
  });

  test('la política explica cámara, ML Kit, la descarga de voces y su licencia', () {
    for (final tema in ['cámara', 'galería', 'ML Kit', 'no se guarda', 'GitHub', 'dirección IP', 'OpenRAIL-M']) {
      expect(privacidad, contains(tema), reason: tema);
    }
  });

  test('la guía de publicación avisa que está en pausa', () {
    expect(publicacion, contains('en pausa'));
    expect(publicacion, contains('docs/privacidad.md'));
    expect(publicacion, isNot(contains('no recopila')));
    expect(publicacion, isNot(contains('Datos no recopilados')));
  });
}
