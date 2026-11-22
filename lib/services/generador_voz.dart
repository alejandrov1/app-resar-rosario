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

  Future<void>? _cargando;
  SendPort? _envio;
  ReceivePort? _respuestas;
  Isolate? _hilo;

  /// El saludo del hilo (su puerto), mientras no llega.
  Completer<SendPort>? _listo;
  final Map<int, Completer<Uint8List>> _pendientes = {};
  int _ultimoPedido = 0;

  @override
  Future<void> cargar(Directory carpeta) => _cargando ??= _arrancar(carpeta);

  Future<void> _arrancar(Directory carpeta) async {
    final respuestas = _respuestas = ReceivePort();
    final listo = _listo = Completer<SendPort>();
    listo.future.ignore(); // si se suelta a medio cargar, el error lo recibe quien espera abajo
    respuestas.listen((mensaje) {
      switch (mensaje) {
        case SendPort envio:
          if (!listo.isCompleted) listo.complete(envio);
        case _Respuesta(:final id, :final wav, :final error):
          final pendiente = _pendientes.remove(id);
          if (pendiente == null) return;
          if (wav != null) {
            pendiente.complete(wav.materialize().asUint8List());
          } else {
            pendiente.completeError(StateError(error ?? 'La voz no se generó.'));
          }
        case _ErrorDelHilo(:final mensaje):
          if (!listo.isCompleted) listo.completeError(StateError(mensaje));
          _perder(mensaje);
        case [final Object? error, _]: // un error sin atrapar dentro del hilo
          if (!listo.isCompleted) listo.completeError(StateError('$error'));
          _perder('$error');
        case null: // el hilo terminó
          if (!listo.isCompleted) listo.completeError(StateError('El hilo de la voz terminó.'));
          _perder('El hilo de la voz terminó.');
      }
    });
    try {
      final hilo = await Isolate.spawn(
        _principal,
        _Arranque(respuestas.sendPort, carpeta.path, hilos),
        onError: respuestas.sendPort,
        onExit: respuestas.sendPort,
      );
      if (!identical(_respuestas, respuestas)) {
        // Se soltó mientras el hilo arrancaba: se mata para que no cargue el modelo.
        hilo.kill(priority: Isolate.immediate);
        throw StateError('Se soltó el modelo mientras cargaba.');
      }
      _hilo = hilo;
      _envio = await listo.future;
      _hilo = null;
    } catch (_) {
      _cerrar();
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
    _envio?.send(const _Soltar());
    _cerrar();
  }

  /// El hilo ya no responde: lo pendiente falla y la próxima vez se vuelve a cargar.
  void _perder(String motivo) {
    _envio = null;
    _cargando = null;
    final pendientes = _pendientes.values.toList();
    _pendientes.clear();
    for (final pendiente in pendientes) {
      pendiente.completeError(StateError(motivo));
    }
  }

  void _cerrar() {
    final listo = _listo;
    if (listo != null && !listo.isCompleted) {
      // Aún no saludaba: nadie le mandará soltar el modelo, así que se mata el hilo y se despierta a quien espera.
      _hilo?.kill(priority: Isolate.immediate);
      listo.completeError(StateError('Se soltó el modelo mientras cargaba.'));
    }
    _listo = null;
    _hilo = null;
    _perder('Se soltó el modelo.');
    _respuestas?.close();
    _respuestas = null;
  }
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

/// El hilo aparte: carga el modelo y genera, una petición a la vez, hasta que le piden soltarlo.
void _principal(_Arranque arranque) {
  final respuestas = arranque.respuestas;
  final sherpa.OfflineTts tts;
  try {
    tts = _crearModelo(arranque);
  } catch (error) {
    respuestas.send(_ErrorDelHilo('$error'));
    return;
  }
  final entrada = ReceivePort();
  respuestas.send(entrada.sendPort);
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
              extra: const {'lang': 'es'},
            ),
          );
          if (audio.samples.isEmpty) throw StateError('El modelo no generó voz.');
          final wav = wavDesdeMuestras(audio.samples, audio.sampleRate);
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
