import 'package:app_resar_rosario/services/generador_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('genera en español con una semilla fija: la misma frase suena igual siempre', () {
    expect(GeneradorSupertonic.extra, {'lang': 'es', 'seed': '42'});
  });
}
