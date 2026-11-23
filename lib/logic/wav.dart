import 'dart:math' as math;
import 'dart:typed_data';

/// Muestras entre -1 y 1 como un WAV mono de 16 bits (encabezado de 44 bytes).
Uint8List wavDesdeMuestras(Float32List muestras, int frecuencia) {
  final bytesDeDatos = muestras.length * 2;
  final wav = ByteData(44 + bytesDeDatos);
  void texto(int desde, String letras) {
    for (var i = 0; i < 4; i++) {
      wav.setUint8(desde + i, letras.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  wav.setUint32(4, 36 + bytesDeDatos, Endian.little);
  texto(8, 'WAVE');
  texto(12, 'fmt ');
  wav.setUint32(16, 16, Endian.little);
  wav.setUint16(20, 1, Endian.little); // PCM
  wav.setUint16(22, 1, Endian.little); // mono
  wav.setUint32(24, frecuencia, Endian.little);
  wav.setUint32(28, frecuencia * 2, Endian.little);
  wav.setUint16(32, 2, Endian.little);
  wav.setUint16(34, 16, Endian.little);
  texto(36, 'data');
  wav.setUint32(40, bytesDeDatos, Endian.little);
  for (var i = 0; i < muestras.length; i++) {
    wav.setInt16(44 + i * 2, (muestras[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return wav.buffer.asUint8List();
}

/// Quita el silencio de los extremos y deja [margenInicio] y [margenFin] segundos: el modelo deja casi medio segundo
/// de cada lado y, entre frase y frase, la pausa se oía demasiado larga. Si todo es silencio, no cambia nada.
Float32List recortarSilencio(Float32List muestras, int frecuencia,
    {double margenInicio = 0.08, double margenFin = 0.20, double umbralDb = -40}) {
  final ventana = (frecuencia * 0.01).round();
  final umbral = math.pow(10, umbralDb / 20);
  int? primera;
  int? ultima;
  for (var inicio = 0; inicio + ventana <= muestras.length; inicio += ventana) {
    var suma = 0.0;
    for (var i = inicio; i < inicio + ventana; i++) {
      suma += muestras[i] * muestras[i];
    }
    if (math.sqrt(suma / ventana) > umbral) {
      primera ??= inicio;
      ultima = inicio + ventana;
    }
  }
  if (primera == null || ultima == null) return muestras;
  final desde = math.max(0, primera - (frecuencia * margenInicio).round());
  final hasta = math.min(muestras.length, ultima + (frecuencia * margenFin).round());
  return Float32List.sublistView(muestras, desde, hasta);
}

/// Cuánto dura un WAV hecho con [wavDesdeMuestras].
Duration duracionDeWav(Uint8List wav) {
  final bytesPorSegundo = ByteData.sublistView(wav).getUint32(28, Endian.little);
  return Duration(microseconds: ((wav.length - 44) * 1000000 / bytesPorSegundo).round());
}
