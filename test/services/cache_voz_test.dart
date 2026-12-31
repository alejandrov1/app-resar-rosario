import 'dart:typed_data';

import 'package:app_resar_rosario/services/cache_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Uint8List bytes(int n) => Uint8List(n);
  const ave = (texto: 'Dios te salve, María', voz: 0, velocidad: 1.0);
  const padre = (texto: 'Padre nuestro', voz: 0, velocidad: 1.0);
  const gloria = (texto: 'Gloria al Padre', voz: 0, velocidad: 1.0);

  test('guarda y lee por texto, voz y velocidad', () {
    final cache = CacheVoz(tope: 100);
    cache.guardar(ave, bytes(10));
    expect(cache.leer(ave), hasLength(10));
    expect(cache.leer((texto: 'Dios te salve, María', voz: 1, velocidad: 1.0)), isNull);
    expect(cache.leer((texto: 'Dios te salve, María', voz: 0, velocidad: 0.7)), isNull);
    expect(cache.bytes, 10);
  });

  test('al pasar el tope borra lo usado hace más tiempo', () {
    final cache = CacheVoz(tope: 25)
      ..guardar(ave, bytes(10))
      ..guardar(padre, bytes(10));
    cache.leer(ave); // el Ave María se usó hace poco
    cache.guardar(gloria, bytes(10));
    expect(cache.leer(padre), isNull);
    expect(cache.leer(ave), isNotNull);
    expect(cache.leer(gloria), isNotNull);
    expect(cache.bytes, 20);
  });

  test('guardar lo mismo lo reemplaza sin contar dos veces', () {
    final cache = CacheVoz(tope: 100)
      ..guardar(ave, bytes(10))
      ..guardar(ave, bytes(30));
    expect(cache.bytes, 30);
  });

  test('lo que no cabe ni solo no se guarda; vaciar borra todo', () {
    final cache = CacheVoz(tope: 10)..guardar(ave, bytes(11));
    expect(cache.leer(ave), isNull);
    cache
      ..guardar(padre, bytes(5))
      ..vaciar();
    expect(cache.leer(padre), isNull);
    expect(cache.bytes, 0);
  });

  test('el tope por omisión es de 40 MB', () {
    expect(CacheVoz().tope, 40 * 1024 * 1024);
  });
}
