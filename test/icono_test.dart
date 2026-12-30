import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Los tipos de bloque de un PNG, en orden.
List<String> _bloques(Uint8List png) {
  final datos = ByteData.sublistView(png);
  final tipos = <String>[];
  for (var i = 8; i < png.length;) {
    tipos.add(String.fromCharCodes(png, i + 4, i + 8));
    i += datos.getUint32(i) + 12;
  }
  return tipos;
}

Future<(int, Uint8List)> _pixeles(String ruta) async {
  final codec = await ui.instantiateImageCodec(File(ruta).readAsBytesSync());
  final imagen = (await codec.getNextFrame()).image;
  return (imagen.width, (await imagen.toByteData())!.buffer.asUint8List());
}

void main() {
  test('ningún PNG de la app lleva metadatos', () {
    final imagenes = [
      for (final carpeta in ['assets', 'android/app/src/main', 'ios/Runner', 'tool'])
        ...Directory(carpeta).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.png')),
    ];
    expect(imagenes.length, greaterThan(20));
    for (final imagen in imagenes) {
      expect(
        _bloques(imagen.readAsBytesSync()).toSet().intersection({'tEXt', 'iTXt', 'zTXt', 'eXIf'}),
        isEmpty,
        reason: imagen.path,
      );
    }
  });

  for (final capa in ['frente', 'monocromo']) {
    test('$capa: nada queda fuera del círculo que Android siempre deja ver', () async {
      final (lado, rgba) = await _pixeles('tool/icono/$capa.png');
      final radio = lado * 66 / 108 / 2;
      var pintados = 0;
      for (var y = 0; y < lado; y++) {
        for (var x = 0; x < lado; x++) {
          if (rgba[(y * lado + x) * 4 + 3] == 0) continue;
          pintados++;
          final dx = x + .5 - lado / 2;
          final dy = y + .5 - lado / 2;
          if (dx * dx + dy * dy > radio * radio) fail('($x, $y) queda fuera');
        }
      }
      expect(pintados, greaterThan(0));
    });
  }

  test('la capa monocroma es de un solo color', () async {
    final (_, rgba) = await _pixeles('tool/icono/monocromo.png');
    for (var i = 0; i < rgba.length; i += 4) {
      // Los colores vienen multiplicados por su transparencia.
      if ({rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]}.length > 1) fail('píxel ${i ~/ 4} no es blanco');
    }
  });

  test('Android tiene la capa monocroma y iPhone no lleva transparencia', () async {
    final adaptable = File('android/app/src/main/res/mipmap-anydpi-v26/launcher_icon.xml').readAsStringSync();
    expect(adaptable, contains('<monochrome'));
    final (lado, rgba) = await _pixeles('ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png');
    expect(lado, 1024);
    expect([for (var i = 3; i < rgba.length; i += 4) rgba[i]].every((alfa) => alfa == 255), isTrue);
  });
}
