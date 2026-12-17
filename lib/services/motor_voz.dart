import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';

/// Cómo terminó una frase: la dijo completa, se detuvo a pedido o el motor falló.
enum ResultadoVoz { termino, detenida, fallo }

/// El motor de texto a voz del teléfono. La voz se genera en el teléfono: no se envía nada.
abstract interface class MotorVoz {
  /// Las voces en español instaladas, sin las que necesitan internet; primero las de México.
  Future<List<VozDisponible>> vocesEnEspanol();

  /// Usa [voz]; con `null`, la del teléfono.
  Future<void> usarVoz(VozDisponible? voz);

  Future<void> fijarVelocidad(VelocidadVoz velocidad);

  /// Dice [texto]. Termina cuando acaba de decirlo, cuando se llama a [detener] o cuando el motor falla. Llama a
  /// [alEmpezar] cuando la frase empieza a sonar.
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar});

  /// Calla lo que se está diciendo.
  Future<void> detener();

  /// Genera de antemano la voz de [texto], sin decirla, para que suene sin espera. El motor del teléfono no hace nada.
  Future<void> preparar(String texto);

  /// Suelta lo que el motor tenga cargado (el modelo de las voces naturales). Se vuelve a cargar solo al usarse.
  Future<void> soltar();

  /// Avisos para la persona, como "La voz natural no pudo arrancar. Se usa la voz del teléfono.".
  Stream<String> get avisos;
}

/// En `flutter_tts`, 0.5 es la velocidad normal del motor (en Android el plugin la multiplica por 2).
const double velocidadNormalDelPlugin = 0.5;

/// El motor de voz del teléfono, con `flutter_tts`. Se prepara la primera vez que se usa, no al abrir la app.
class MotorVozDelTelefono implements MotorVoz {
  MotorVozDelTelefono({
    Duration Function(String texto)? limiteDeFrase,
    Future<void> Function(Duration duracion)? esperar,
    FlutterTts Function()? crearMotor,
  })  : _limiteDeFrase = limiteDeFrase ?? _limitePorOmision,
        _esperar = esperar ?? ((duracion) => Future<void>.delayed(duracion)),
        _crearMotor = crearMotor ?? FlutterTts.new;

  /// Lo más que se espera el aviso de fin de una frase: 30 s más 150 ms por letra.
  static Duration _limitePorOmision(String texto) => Duration(milliseconds: 30000 + 150 * texto.length);

  final Duration Function(String texto) _limiteDeFrase;
  final Future<void> Function(Duration duracion) _esperar;
  final FlutterTts Function() _crearMotor;
  FlutterTts? _tts;
  Completer<ResultadoVoz>? _pendiente;

  /// El aviso "terminó" de una frase anterior puede llegar tarde: solo cuenta después de que empezó la actual.
  bool _empezo = false;

  /// A quién avisar cuando la frase actual empiece a sonar.
  void Function()? _alEmpezar;

  FlutterTts get _motor => _tts ??= _crear();

  // El aviso de "cancelado" no se escucha: es el eco de detener(), que ya terminó la frase.
  FlutterTts _crear() {
    final motor = _crearMotor()
      ..setStartHandler(() {
        _empezo = true;
        final aviso = _alEmpezar;
        _alEmpezar = null;
        aviso?.call();
      })
      ..setCompletionHandler(() {
        if (_empezo) _completar(_pendiente, ResultadoVoz.termino);
      })
      ..setErrorHandler((mensaje) {
        debugPrint('Falló la voz: $mensaje');
        _completar(_pendiente, ResultadoVoz.fallo);
      });
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // Categoría de reproducción: la voz suena aunque el interruptor de silencio esté activado. Las llamadas al
      // canal llegan en orden, así que esta queda antes del primer speak.
      unawaited(
        motor
            .setIosAudioCategory(IosTextToSpeechAudioCategory.playback, const [], IosTextToSpeechAudioMode.defaultMode)
            .catchError((Object error) => debugPrint('No se pudo fijar el audio de la voz: $error')),
      );
    }
    return motor;
  }

  void _completar(Completer<ResultadoVoz>? frase, ResultadoVoz resultado) {
    if (frase == null || frase.isCompleted) return;
    if (identical(frase, _pendiente)) _pendiente = null;
    frase.complete(resultado);
  }

  /// Las voces en español de una lectura; vacía si el plugin lanza o no da lista.
  Future<List<VozDisponible>> _leerVoces() async {
    try {
      final crudas = await _motor.getVoices;
      return vocesDesdeMotor(crudas is List ? crudas : const []);
    } catch (error) {
      debugPrint('No se pudieron leer las voces: $error');
      return const [];
    }
  }

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async {
    final primera = await _leerVoces();
    if (primera.isNotEmpty) return primera;
    // Recién creado, el motor de Android puede no haber terminado de enlazarse: se lee una vez más.
    await _esperar(const Duration(milliseconds: 300));
    return _leerVoces();
  }

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    try {
      final elegida = voz ?? await _predeterminada();
      if (elegida != null) {
        await _motor.setVoice({'name': elegida.nombre, 'locale': elegida.idioma});
      } else {
        await _motor.setLanguage(idiomaPreferido(await vocesEnEspanol()));
      }
    } catch (error) {
      debugPrint('No se pudo elegir la voz: $error');
    }
  }

  /// La voz predeterminada del teléfono, si es en español e instalada. En iOS no se informa: `null`.
  Future<VozDisponible?> _predeterminada() async {
    try {
      final voces = vocesDesdeMotor([await _motor.getDefaultVoice]);
      return voces.isEmpty ? null : voces.first;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    try {
      await _motor.setSpeechRate(velocidadNormalDelPlugin * velocidad.factor);
    } catch (error) {
      debugPrint('No se pudo cambiar la velocidad de la voz: $error');
    }
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final frase = _pendiente = Completer<ResultadoVoz>();
    _empezo = false;
    _alEmpezar = alEmpezar;
    // Si el teléfono nunca avisa el fin de la frase, no se espera para siempre: se da por fallida.
    final vigilante = Timer(_limiteDeFrase(texto), () {
      if (frase.isCompleted) return;
      debugPrint('La voz no avisó el fin de la frase.');
      _completar(frase, ResultadoVoz.fallo);
    });
    unawaited(frase.future.whenComplete(vigilante.cancel));
    try {
      final aceptada = await _motor.speak(texto);
      if (aceptada != 1) _completar(frase, ResultadoVoz.fallo);
    } catch (error) {
      debugPrint('No se pudo hablar: $error');
      _completar(frase, ResultadoVoz.fallo);
    }
    return frase.future;
  }

  @override
  Future<void> detener() async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final tts = _tts;
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (error) {
      debugPrint('No se pudo detener la voz: $error');
    }
  }

  @override
  Future<void> preparar(String texto) async {}

  @override
  Future<void> soltar() async {}

  @override
  Stream<String> get avisos => const Stream.empty();
}
