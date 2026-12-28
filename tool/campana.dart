// Genera la campana de la alarma: suma de tonos con caída, sin grabaciones de nadie.
//
//   dart run tool/campana.dart campana.wav
//   ffmpeg -i campana.wav -map_metadata -1 -fflags +bitexact -flags:a +bitexact -id3v2_version 0 -write_xing 0 \
//     -c:a libmp3lame -b:a 128k android/app/src/main/res/raw/alarm_sound.mp3
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int muestrasPorSegundo = 44100;
const double duracion = 10;

/// Parciales de una campana afinada: proporción con la nota, volumen y segundos que tarda en caer a la tercera parte.
/// La tercera menor (1.2) es lo que hace que suene a campana y no a órgano.
const List<(double, double, double)> _parciales = [
  (0.5, .45, 3.2),
  (1.0, .80, 2.2),
  (1.2, .55, 1.7),
  (1.5, .35, 1.3),
  (2.0, .75, 1.1),
  (2.5, .28, .7),
  (3.0, .25, .5),
  (4.0, .20, .35),
  (5.4, .10, .2),
];

/// Cuándo suena cada golpe y con qué nota: dos campanas que se alternan, sol y mi.
const List<(double, double)> _golpes = [
  (0, 783.99),
  (1.1, 659.26),
  (2.2, 783.99),
  (3.3, 659.26),
  (4.9, 783.99),
  (6.0, 659.26),
];

/// Las muestras de la campana, entre -1 y 1. Da siempre las mismas.
Float64List generarCampana() {
  final total = (duracion * muestrasPorSegundo).round();
  final onda = Float64List(total);
  for (final (inicio, nota) in _golpes) {
    final desde = (inicio * muestrasPorSegundo).round();
    for (final (proporcion, volumen, caida) in _parciales) {
      final giro = 2 * pi * nota * proporcion / muestrasPorSegundo;
      for (var i = desde; i < total; i++) {
        final t = (i - desde) / muestrasPorSegundo;
        // Cuatro milésimas de subida evitan el chasquido del golpe.
        onda[i] += volumen * min(1, t / .004) * exp(-t / caida) * sin(giro * (i - desde));
      }
    }
  }
  // Compresión suave para que se oiga desde lejos, y el último segundo y medio baja a silencio.
  var mayor = 0.0;
  for (final muestra in onda) {
    mayor = max(mayor, muestra.abs());
  }
  double suavizar(double x) => (exp(1.1 * x) - exp(-1.1 * x)) / (exp(1.1 * x) + exp(-1.1 * x));
  final techo = suavizar(1);
  for (var i = 0; i < total; i++) {
    final cierre = min(1.0, (total - 1 - i) / (1.5 * muestrasPorSegundo));
    onda[i] = suavizar(onda[i] / mayor) / techo * .84 * cierre;
  }
  return onda;
}

/// Un WAV de 16 bits y un canal.
Uint8List comoWav(Float64List onda) {
  final datos = ByteData(44 + onda.length * 2);
  void texto(int lugar, String valor) {
    for (var i = 0; i < valor.length; i++) {
      datos.setUint8(lugar + i, valor.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  datos.setUint32(4, 36 + onda.length * 2, Endian.little);
  texto(8, 'WAVEfmt ');
  datos
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, muestrasPorSegundo, Endian.little)
    ..setUint32(28, muestrasPorSegundo * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  texto(36, 'data');
  datos.setUint32(40, onda.length * 2, Endian.little);
  for (var i = 0; i < onda.length; i++) {
    datos.setInt16(44 + i * 2, (onda[i] * 32767).round(), Endian.little);
  }
  return datos.buffer.asUint8List();
}

void main(List<String> argumentos) {
  if (argumentos.length != 1) {
    stderr.writeln('Uso: dart run tool/campana.dart SALIDA.wav');
    exitCode = 64;
    return;
  }
  File(argumentos.single).writeAsBytesSync(comoWav(generarCampana()));
}
