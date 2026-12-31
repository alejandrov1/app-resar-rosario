import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_resar_rosario/logic/wav.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('arma un WAV mono de 16 bits con su encabezado', () {
    final wav = wavDesdeMuestras(Float32List.fromList([0, 1, -1, 2]), 44100);
    final datos = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(datos.getUint16(22, Endian.little), 1, reason: 'mono');
    expect(datos.getUint32(24, Endian.little), 44100);
    expect(datos.getUint16(34, Endian.little), 16);
    expect(datos.getUint32(40, Endian.little), 8);
    expect(wav.length, 44 + 8);
    expect([for (var i = 0; i < 4; i++) datos.getInt16(44 + i * 2, Endian.little)], [0, 32767, -32767, 32767]);
  });

  test('sabe cuánto dura', () {
    expect(duracionDeWav(wavDesdeMuestras(Float32List(44100), 44100)), const Duration(seconds: 1));
    expect(duracionDeWav(wavDesdeMuestras(Float32List(4410), 44100)), const Duration(milliseconds: 100));
  });

  group('recortarSilencio', () {
    const frecuencia = 44100;

    Float32List senal(double silencioAntes, double tono, double silencioDespues) {
      final antes = (frecuencia * silencioAntes).round();
      final medio = (frecuencia * tono).round();
      final despues = (frecuencia * silencioDespues).round();
      final muestras = Float32List(antes + medio + despues);
      for (var i = 0; i < medio; i++) {
        muestras[antes + i] = 0.5 * math.sin(2 * math.pi * 440 * i / frecuencia);
      }
      return muestras;
    }

    test('deja 0.08 s al inicio y 0.20 s al final alrededor de la voz', () {
      final recortada = recortarSilencio(senal(0.5, 0.3, 0.6), frecuencia);
      final segundos = recortada.length / frecuencia;
      expect(segundos, closeTo(0.08 + 0.3 + 0.20, 0.01));
    });

    test('una señal toda en silencio queda igual', () {
      final silencio = Float32List(frecuencia);
      expect(recortarSilencio(silencio, frecuencia), hasLength(frecuencia));
    });

    test('una señal sin silencio en los extremos queda igual', () {
      final tono = senal(0, 0.5, 0);
      expect(recortarSilencio(tono, frecuencia), hasLength(tono.length));
    });
  });
}
