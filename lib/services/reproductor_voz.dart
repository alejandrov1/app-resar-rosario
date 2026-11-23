import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'motor_voz.dart';

/// Toca la voz natural ya generada.
abstract interface class ReproductorVoz {
  /// Toca [audio] (un WAV, o lo que diga [tipo]). Termina cuando acaba de sonar ([ResultadoVoz.termino]), cuando se
  /// llama a [detener] (`detenida`) o si falla (`fallo`). Llama a [alEmpezar] cuando empieza a sonar.
  Future<ResultadoVoz> tocar(Uint8List audio, {String tipo = 'audio/wav', void Function()? alEmpezar});

  /// Cambia la velocidad con que suena el audio ([factor] 1.0 es normal): se oye al instante y vale para los audios
  /// que se toquen después.
  Future<void> fijarVelocidad(double factor);

  Future<void> detener();

  /// Suelta el reproductor del sistema. Se vuelve a crear al tocar.
  Future<void> soltar();
}

/// [ReproductorVoz] con `audioplayers`.
class ReproductorAudioplayers implements ReproductorVoz {
  AudioPlayer? _reproductor;
  StreamSubscription<void>? _fin;
  Completer<ResultadoVoz>? _pendiente;

  /// La velocidad de ahora: se aplica a cada reproductor nuevo antes de tocar.
  double _factor = 1.0;

  AudioPlayer _crear() {
    final reproductor = AudioPlayer();
    _fin = reproductor.onPlayerComplete.listen((_) => _completar(_pendiente, ResultadoVoz.termino));
    return reproductor;
  }

  @override
  Future<ResultadoVoz> tocar(Uint8List audio, {String tipo = 'audio/wav', void Function()? alEmpezar}) async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final frase = _pendiente = Completer<ResultadoVoz>();
    try {
      final reproductor = _reproductor ??= _crear();
      await reproductor.setReleaseMode(ReleaseMode.stop);
      await reproductor.setPlaybackRate(_factor);
      await reproductor.play(BytesSource(audio, mimeType: tipo));
      if (identical(frase, _pendiente)) {
        alEmpezar?.call();
      } else {
        // Se detuvo mientras arrancaba: que no suene.
        await reproductor.stop();
      }
    } catch (error) {
      debugPrint('No se pudo tocar la voz: $error');
      _completar(frase, ResultadoVoz.fallo);
    }
    return frase.future;
  }

  @override
  Future<void> fijarVelocidad(double factor) async {
    _factor = factor;
    try {
      await _reproductor?.setPlaybackRate(factor);
    } catch (error) {
      debugPrint('No se pudo cambiar la velocidad de la voz: $error');
    }
  }

  @override
  Future<void> detener() async {
    _completar(_pendiente, ResultadoVoz.detenida);
    try {
      await _reproductor?.stop();
    } catch (error) {
      debugPrint('No se pudo detener la voz: $error');
    }
  }

  @override
  Future<void> soltar() async {
    await detener();
    await _fin?.cancel();
    _fin = null;
    final reproductor = _reproductor;
    _reproductor = null;
    await reproductor?.dispose();
  }

  void _completar(Completer<ResultadoVoz>? frase, ResultadoVoz resultado) {
    if (frase == null || frase.isCompleted) return;
    if (identical(frase, _pendiente)) _pendiente = null;
    frase.complete(resultado);
  }
}
