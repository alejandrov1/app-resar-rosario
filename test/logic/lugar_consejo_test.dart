import 'dart:ui';

import 'package:app_resar_rosario/logic/lugar_consejo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Rect.fromLTRB(16, 40, 344, 600);

  ({Rect hueco, bool abajo, bool junto}) hueco(
    Rect objetivo, [
    List<Rect> evitar = const [],
    double minimo = 0,
  ]) =>
      huecoParaConsejo(area: area, objetivo: objetivo, evitar: evitar, minimo: minimo);

  test('va del lado con más alto libre', () {
    final arriba = hueco(const Rect.fromLTRB(20, 500, 340, 548));
    expect(arriba.abajo, isFalse);
    expect(arriba.hueco, const Rect.fromLTRB(16, 40, 344, 500 - separacionConsejo));
    final abajo = hueco(const Rect.fromLTRB(0, 24, 48, 72));
    expect(abajo.abajo, isTrue);
    expect(abajo.hueco, const Rect.fromLTRB(16, 72 + separacionConsejo, 344, 600));
  });

  test('no cruza lo que hay que evitar', () {
    final h = hueco(const Rect.fromLTRB(16, 100, 344, 200), const [Rect.fromLTRB(16, 450, 344, 500)]);
    expect(h.abajo, isTrue);
    expect(h.hueco.bottom, 450 - separacionConsejo);
    final g = hueco(const Rect.fromLTRB(16, 560, 344, 590), const [Rect.fromLTRB(16, 200, 344, 250)]);
    expect(g.abajo, isFalse);
    expect(g.hueco.top, 250 + separacionConsejo);
  });

  test('lo que comparte renglón con el control cuenta como parte de él', () {
    final h = hueco(const Rect.fromLTRB(16, 510, 64, 540), const [Rect.fromLTRB(80, 500, 344, 548)]);
    expect(h.abajo, isFalse);
    expect(h.hueco.bottom, 500 - separacionConsejo);
  });

  test('pegado a lo que hay que evitar, usa el hueco más alto de más lejos', () {
    const principal = Rect.fromLTRB(16, 450, 344, 498);
    final h = hueco(const Rect.fromLTRB(16, 498, 344, 546), const [principal], 120);
    expect(h.junto, isFalse);
    expect(h.abajo, isFalse);
    expect(h.hueco, Rect.fromLTRB(16, 40, 344, principal.top - separacionConsejo));
    // Con lugar a su lado, se queda a su lado.
    expect(hueco(const Rect.fromLTRB(16, 498, 344, 546), const [principal], 40).junto, isTrue);
  });

  test('sin lugar, el hueco no tiene alto negativo', () {
    expect(hueco(const Rect.fromLTRB(0, 0, 360, 640)).hueco.height, 0);
  });
}
