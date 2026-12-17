import 'dart:io';

import 'package:app_resar_rosario/data/version_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la versión de "Acerca de" es la de pubspec.yaml', () {
    final linea = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(linea.substring('version:'.length).trim().split('+').first, versionDeLaApp);
  });
}
