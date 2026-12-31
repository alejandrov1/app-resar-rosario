import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/ilustracion_rosario.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final temas = {
    'claro': (AppTheme.claro(), 'claro'),
    'oscuro': (AppTheme.oscuro(), 'oscuro'),
    'claro alto contraste': (AppTheme.claro(altoContraste: true), 'claro'),
    'oscuro alto contraste': (AppTheme.oscuro(altoContraste: true), 'oscuro'),
  };
  for (final MapEntry(key: nombre, value: (tema, version)) in temas.entries) {
    testWidgets('$nombre: usa la imagen de su tema y se anuncia una vez', (tester) async {
      await tester.pumpWidget(MaterialApp(theme: tema, home: const Scaffold(body: IlustracionRosario())));
      final imagen = tester.widget<Image>(find.byType(Image)).image as AssetImage;
      expect(imagen.assetName, 'assets/images/virgen-$version.webp');
      expect(find.bySemanticsLabel('La Virgen María en oración, con un rosario en las manos'), findsOneWidget);
    });
  }

  for (final version in ['claro', 'oscuro']) {
    test('$version: pesa menos de 300 KB y no trae fondo', () async {
      final archivo = File('assets/images/virgen-$version.webp');
      expect(archivo.lengthSync(), lessThan(300 * 1024));
      final imagen = (await (await ui.instantiateImageCodec(archivo.readAsBytesSync())).getNextFrame()).image;
      final rgba = (await imagen.toByteData())!.buffer.asUint8List();
      int alfa(int x, int y) => rgba[(y * imagen.width + x) * 4 + 3];
      final (derecha, abajo) = (imagen.width - 1, imagen.height - 1);
      expect([alfa(0, 0), alfa(derecha, 0), alfa(0, abajo), alfa(derecha, abajo)], everyElement(0));
    });
  }
}
