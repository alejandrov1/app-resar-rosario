import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import '../tool/campana.dart';

void main() {
  test('la campana da siempre lo mismo, no satura y termina en silencio', () {
    final onda = generarCampana();
    expect(onda, generarCampana());
    expect(onda.length / muestrasPorSegundo, inInclusiveRange(8, 12));
    final mayor = onda.fold(0.0, (m, x) => max(m, x.abs()));
    expect(mayor, inInclusiveRange(.7, .95));
    expect(onda.sublist(onda.length - 441).every((x) => x.abs() < .01), isTrue);
  });

  test('el sonido de la alarma no lleva etiquetas ID3 y dura de 8 a 12 segundos', () {
    final mp3 = File('android/app/src/main/res/raw/alarm_sound.mp3').readAsBytesSync();
    // Empieza directo con audio: sin etiqueta ID3 al inicio ni al final.
    expect(mp3[0], 0xFF);
    expect(String.fromCharCodes(mp3, mp3.length - 128, mp3.length - 125), isNot('TAG'));
    // 128 kbps constantes: el tamaño dice cuánto dura.
    expect(mp3.length / 16000, inInclusiveRange(8, 12));
  });
}
