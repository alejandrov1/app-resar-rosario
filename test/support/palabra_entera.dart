import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verdadero si [palabra] queda completa en un solo renglón dentro del texto que encuentra [texto].
bool palabraEnUnRenglon(WidgetTester tester, Finder texto, String palabra) {
  final parrafo = tester.renderObject<RenderParagraph>(texto);
  final inicio = parrafo.text.toPlainText().indexOf(palabra);
  expect(inicio, isNonNegative, reason: 'la palabra "$palabra" está en el texto');
  final cajas = parrafo.getBoxesForSelection(TextSelection(baseOffset: inicio, extentOffset: inicio + palabra.length));
  return cajas.isNotEmpty && cajas.every((c) => c.top == cajas.first.top);
}
