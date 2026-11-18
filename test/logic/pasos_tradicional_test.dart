import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/resumen_pasos.dart';

const _generar = bool.fromEnvironment('GENERAR_REFERENCIA');

void main() {
  final archivo = File('test/fixtures/pasos_tradicional.json');

  test('el Rosario tradicional produce exactamente los 93 pasos de referencia', () {
    final actual = resumenPasos(construirPasos());
    if (_generar) {
      archivo
        ..createSync(recursive: true)
        ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(actual));
    }
    expect(actual, hasLength(93));
    expect(jsonEncode(actual), jsonEncode(jsonDecode(archivo.readAsStringSync())));
  });
}
