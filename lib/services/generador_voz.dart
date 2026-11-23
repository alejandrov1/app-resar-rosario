import 'dart:async';
import 'dart:ffi' show nullptr;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../logic/wav.dart';

/// Genera la voz natural.
abstract interface class GeneradorVoz {
  /// Carga el modelo de [carpeta]. Lanza si no puede.
  Future<void> cargar(Directory carpeta);

  /// La voz de [texto] como WAV mono de 16 bits, con la voz [voz] (0 a 9) y la velocidad [velocidad] (1.0 es normal).
  Future<Uint8List> generar(String texto, {required int voz, required double velocidad});

  /// Suelta el modelo y su memoria.
  Future<void> soltar();
}

/// Supertonic 3 con `sherpa_onnx`, en un `Isolate` propio para que la pantalla nunca se congele. Las peticiones se
/// atienden una por una, en orden.
class GeneradorSupertonic implements GeneradorVoz {
  /// Los 4 núcleos rápidos del teléfono: con los 8 tarda más (medido en el teléfono del usuario).
  static const int hilos = 4;

  /// La calidad que eligió el usuario.
  static const int pasos = 8;

  /// Español y una semilla fija: la misma frase, con la misma voz y velocidad, sale igual siempre. Si una palabra
  /// sale mal con alguna voz, se cambia la semilla.
  static const Map<String, String> extra = {'lang': 'es', 'seed': '42'};

  Future<void>? _cargando;

  /// El puerto del hilo, solo cuando el modelo ya cargó y se puede pedir.
  SendPort? _envio;

  /// El último arranque. Se conserva aunque se haya soltado: el siguiente espera a que su hilo termine.
  _Lanzamiento? _actual;
  final Map<int, Completer<Uint8List>> _pendientes = {};
  int _ultimoPedido = 0;

  @override
  Future<void> cargar(Directory carpeta) => _cargando ??= _arrancar(carpeta);

  Future<void> _arrancar(Directory carpeta) async {
    final previo = _actual;
    final lanzamiento = _actual = _Lanzamiento();
    final respuestas = lanzamiento.respuestas;
    lanzamiento.cargado.future.ignore(); // si se suelta a medio cargar, el error lo recibe quien espera abajo
    respuestas.listen((mensaje) {
      switch (mensaje) {
        case SendPort puerto:
          // El hilo saluda antes de cargar el modelo: así una orden de soltar siempre le llega.
          lanzamiento.puerto = puerto;
          if (lanzamiento.soltado) {
            puerto.send(const _Soltar());
            respuestas.close();
          }
        case _Cargado():
          if (lanzamiento.soltado || lanzamiento.cargado.isCompleted) return;
          _envio = lanzamiento.puerto;
          lanzamiento.cargado.complete();
        case _Respuesta(:final id, :final wav, :final error):
          final pendiente = _pendientes.remove(id);
          if (pendiente == null) return;
          if (wav != null) {
            pendiente.complete(wav.materialize().asUint8List());
          } else {
            pendiente.completeError(StateError(error ?? 'La voz no se generó.'));
          }
        case _ErrorDelHilo(:final mensaje):
          _fallo(lanzamiento, mensaje);
        case [final Object? error, _]: // un error sin atrapar dentro del hilo
          _fallo(lanzamiento, '$error');
      }
    });
    final salida = ReceivePort();
    var lanzado = false;
    salida.listen((_) {
      // El hilo terminó: ya no hay modelo suyo en memoria.
      salida.close();
      respuestas.close();
      if (!lanzamiento.salio.isCompleted) lanzamiento.salio.complete();
      _fallo(lanzamiento, 'El hilo de la voz terminó.');
    });
    try {
      // Nunca hay dos modelos en memoria: el hilo anterior termina (y suelta el suyo) antes de lanzar otro.
      if (previo != null) await previo.salio.future;
      if (lanzamiento.soltado) throw StateError('Se soltó el modelo mientras cargaba.');
      await Isolate.spawn(
        _principal,
        _Arranque(respuestas.sendPort, carpeta.path, hilos),
        onError: respuestas.sendPort,
        onExit: salida.sendPort,
      );
      lanzado = true;
      await lanzamiento.cargado.future;
    } catch (_) {
      if (!lanzado) {
        salida.close();
        respuestas.close();
        if (!lanzamiento.salio.isCompleted) lanzamiento.salio.complete();
      }
      _soltarLanzamiento(lanzamiento);
      rethrow;
    }
  }

  @override
  Future<Uint8List> generar(String texto, {required int voz, required double velocidad}) {
    final envio = _envio;
    if (envio == null) return Future.error(StateError('El modelo no está cargado.'));
    final id = ++_ultimoPedido;
    final pendiente = _pendientes[id] = Completer<Uint8List>();
    envio.send(_Pedido(id, texto, voz, velocidad));
    return pendiente.future;
  }

  @override
  Future<void> soltar() async {
    final lanzamiento = _actual;
    if (lanzamiento != null) _soltarLanzamiento(lanzamiento);
  }

  /// El hilo falló o terminó. Si ya se había soltado, no hay nadie a quien avisar.
  void _fallo(_Lanzamiento lanzamiento, String motivo) {
    if (lanzamiento.soltado) return;
    if (!lanzamiento.cargado.isCompleted) lanzamiento.cargado.completeError(StateError(motivo));
    _soltarLanzamiento(lanzamiento, motivo: motivo);
  }

  /// Pide al hilo soltar el modelo y salir por su cuenta (nunca se mata: no podría liberar la memoria nativa). Lo
  /// pendiente falla y la próxima vez se vuelve a cargar.
  void _soltarLanzamiento(_Lanzamiento lanzamiento, {String motivo = 'Se soltó el modelo.'}) {
    if (!lanzamiento.soltado) {
      lanzamiento.soltado = true;
      if (!lanzamiento.cargado.isCompleted) {
        lanzamiento.cargado.completeError(StateError('Se soltó el modelo mientras cargaba.'));
      }
      final puerto = lanzamiento.puerto;
      if (puerto != null) {
        // Si aún no saludó, la orden sale en cuanto llegue el saludo.
        puerto.send(const _Soltar());
        lanzamiento.respuestas.close();
      }
    }
    if (!identical(_actual, lanzamiento)) return;
    _envio = null;
    _cargando = null;
    final pendientes = _pendientes.values.toList();
    _pendientes.clear();
    for (final pendiente in pendientes) {
      pendiente.completeError(StateError(motivo));
    }
  }
}

/// Un arranque del hilo y todo lo que hace falta para soltarlo.
class _Lanzamiento {
  final ReceivePort respuestas = ReceivePort();

  /// Se completa cuando el modelo ya cargó, o con error si no se pudo o se soltó antes.
  final Completer<void> cargado = Completer<void>();

  /// Se completa cuando el hilo terminó (o nunca llegó a lanzarse).
  final Completer<void> salio = Completer<void>();
  SendPort? puerto;
  bool soltado = false;
}

class _Cargado {
  const _Cargado();
}

class _Arranque {
  const _Arranque(this.respuestas, this.carpeta, this.hilos);

  final SendPort respuestas;
  final String carpeta;
  final int hilos;
}

class _Pedido {
  const _Pedido(this.id, this.texto, this.voz, this.velocidad);

  final int id;
  final String texto;
  final int voz;
  final double velocidad;
}

class _Respuesta {
  const _Respuesta(this.id, this.wav, this.error);

  final int id;
  final TransferableTypedData? wav;
  final String? error;
}

class _ErrorDelHilo {
  const _ErrorDelHilo(this.mensaje);

  final String mensaje;
}

class _Soltar {
  const _Soltar();
}

sherpa.OfflineTts _crearModelo(_Arranque arranque) {
  sherpa.initBindings();
  final ruta = arranque.carpeta;
  final tts = sherpa.OfflineTts(sherpa.OfflineTtsConfig(
    model: sherpa.OfflineTtsModelConfig(
      supertonic: sherpa.OfflineTtsSupertonicModelConfig(
        durationPredictor: '$ruta/duration_predictor.int8.onnx',
        textEncoder: '$ruta/text_encoder.int8.onnx',
        vectorEstimator: '$ruta/vector_estimator.int8.onnx',
        vocoder: '$ruta/vocoder.int8.onnx',
        ttsJson: '$ruta/tts.json',
        unicodeIndexer: '$ruta/unicode_indexer.bin',
        voiceStyle: '$ruta/voice.bin',
      ),
      numThreads: arranque.hilos,
      provider: 'cpu',
    ),
  ));
  if (tts.ptr == nullptr) throw StateError('El modelo de voz no cargó.');
  return tts;
}

/// El hilo aparte: saluda, carga el modelo y genera, una petición a la vez, hasta que le piden soltarlo. Siempre
/// libera el modelo antes de salir.
void _principal(_Arranque arranque) {
  final respuestas = arranque.respuestas;
  final entrada = ReceivePort();
  // Antes de cargar: mientras carga (más de un segundo) los mensajes esperan en el puerto, y una orden de soltar se
  // atiende en cuanto termina.
  respuestas.send(entrada.sendPort);
  final sherpa.OfflineTts tts;
  try {
    tts = _crearModelo(arranque);
  } catch (error) {
    entrada.close();
    respuestas.send(_ErrorDelHilo('$error'));
    return;
  }
  respuestas.send(const _Cargado());
  entrada.listen((mensaje) {
    switch (mensaje) {
      case _Pedido(:final id, :final texto, :final voz, :final velocidad):
        try {
          final audio = tts.generateWithConfig(
            text: texto,
            config: sherpa.OfflineTtsGenerationConfig(
              sid: voz,
              speed: velocidad,
              numSteps: GeneradorSupertonic.pasos,
              extra: GeneradorSupertonic.extra,
            ),
          );
          if (audio.samples.isEmpty) throw StateError('El modelo no generó voz.');
          final wav = wavDesdeMuestras(recortarSilencio(audio.samples, audio.sampleRate), audio.sampleRate);
          respuestas.send(_Respuesta(id, TransferableTypedData.fromList([wav]), null));
        } catch (error) {
          respuestas.send(_Respuesta(id, null, '$error'));
        }
      case _Soltar():
        tts.free();
        entrada.close();
    }
  });
}
