import 'dart:ui';

import 'package:app_resar_rosario/logic/lugar_consejo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Rect.fromLTRB(16, 40, 344, 600);

  test('va del lado con más alto libre', () {
    final arriba = huecoParaConsejo(area: area, objetivo: const Rect.fromLTRB(20, 500, 340, 548));
    expect(arriba.abajo, isFalse);
    expect(arriba.hueco, const Rect.fromLTRB(16, 40, 344, 500 - separacionConsejo));
    final abajo = huecoParaConsejo(area: area, objetivo: const Rect.fromLTRB(0, 24, 48, 72));
    expect(abajo.abajo, isTrue);
    expect(abajo.hueco, const Rect.fromLTRB(16, 72 + separacionConsejo, 344, 600));
  });

  test('sin lugar, el hueco no tiene alto negativo', () {
    expect(huecoParaConsejo(area: area, objetivo: const Rect.fromLTRB(0, 0, 360, 640)).hueco.height, 0);
  });

  test('si el control quedó fuera del área, el hueco no se sale de ella', () {
    for (final fuera in const [Rect.fromLTRB(20, 700, 340, 760), Rect.fromLTRB(20, -90, 340, -20)]) {
      final hueco = huecoParaConsejo(area: area, objetivo: fuera).hueco;
      expect(hueco, area, reason: '$fuera');
    }
  });
}
