import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la licencia OpenRAIL-M de las voces naturales viene en la app y se registra', () {
    final licencia = File('assets/licencias/openrail-m-supertonic.txt').readAsStringSync();
    expect(licencia, contains('RAIL'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/licencias/openrail-m-supertonic.txt'));
    expect(
      File('lib/logic/voces_naturales.dart').readAsStringSync(),
      contains("'assets/licencias/openrail-m-supertonic.txt'"),
    );
    expect(File('lib/main.dart').readAsStringSync(), contains('licenciaDeLasVoces'));
  });
}
