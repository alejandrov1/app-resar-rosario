import 'dart:async';

import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Un `FlutterTts` que anota la categoría de audio de iPhone en [registro]: el plugin real solo la envía si
/// `Platform.isIOS`, y en la computadora de pruebas nunca lo es.
class _TtsDePrueba extends FlutterTts {
  _TtsDePrueba(this.registro);

  final List<MethodCall> registro;

  @override
  Future<dynamic> setIosAudioCategory(
    IosTextToSpeechAudioCategory category,
    List<IosTextToSpeechAudioCategoryOptions> options, [
    IosTextToSpeechAudioMode mode = IosTextToSpeechAudioMode.defaultMode,
  ]) async {
    registro.add(MethodCall('setIosAudioCategory', {'categoria': category}));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel('flutter_tts');
  final mensajero = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const local = {'name': 'es-es-x-eea-local', 'locale': 'es-ES', 'network_required': '0', 'features': ''};
  late List<MethodCall> llamadas;
  late Object? respuestaHablar;
  late Object? predeterminada;
  late List<Object?> respuestasDeVoces;

  setUp(() {
    llamadas = [];
    respuestaHablar = 1;
    respuestasDeVoces = [];
    predeterminada = {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'network_required': '0', 'features': ''};
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      llamadas.add(llamada);
      return switch (llamada.method) {
        'getVoices' when respuestasDeVoces.isNotEmpty => respuestasDeVoces.removeAt(0),
        'getVoices' => [
            local,
            {'name': 'es-us-x-esd-network', 'locale': 'es-US', 'network_required': '1', 'features': ''},
            {'name': 'es-us-x-esc-local', 'locale': 'es-US', 'network_required': '0', 'features': ''},
          ],
        'getDefaultVoice' => predeterminada,
        'speak' => respuestaHablar,
        _ => 1,
      };
    });
  });

  tearDown(() => mensajero.setMockMethodCallHandler(canal, null));

  /// Un aviso del teléfono hacia la app, como "speak.onStart".
  Future<void> avisar(String metodo, [Object? argumentos]) async {
    await mensajero.handlePlatformMessage(canal.name, canal.codec.encodeMethodCall(MethodCall(metodo, argumentos)), (_) {});
  }

  Iterable<String> metodos() => llamadas.map((l) => l.method);

  test('lee solo las voces en español instaladas', () async {
    final voces = await MotorVozDelTelefono().vocesEnEspanol();
    expect(voces.map((v) => v.nombre), ['es-es-x-eea-local', 'es-us-x-esc-local']);
  });

  test('avisa cuando la frase empieza a sonar', () async {
    final motor = MotorVozDelTelefono();
    var empezo = false;
    final frase = motor.hablar('Amén.', alEmpezar: () => empezo = true);
    await pumpEventQueue();
    expect(empezo, isFalse);
    await avisar('speak.onStart');
    expect(empezo, isTrue);
    await avisar('speak.onComplete');
    expect(await frase, ResultadoVoz.termino);
  });

  test('hablar termina cuando el teléfono avisa que acabó la frase', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    expect(metodos(), contains('speak'));
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    expect(await frase, ResultadoVoz.termino);
  });

  test('el aviso tardío del fin de una frase anterior no termina la nueva', () async {
    final motor = MotorVozDelTelefono();
    final primera = motor.hablar('Primera.');
    await pumpEventQueue();
    await avisar('speak.onStart');
    final segunda = motor.hablar('Segunda.');
    expect(await primera, ResultadoVoz.detenida);
    var terminada = false;
    unawaited(segunda.then((_) => terminada = true));
    await avisar('speak.onComplete'); // el fin de la primera llega tarde
    await pumpEventQueue();
    expect(terminada, isFalse);
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    expect(await segunda, ResultadoVoz.termino);
  });

  test('detener termina la frase como detenida y calla al teléfono', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.detener();
    expect(await frase, ResultadoVoz.detenida);
    expect(metodos(), contains('stop'));
  });

  test('un error del teléfono termina la frase como fallo', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await avisar('speak.onError', 'Error from TextToSpeech (speak)');
    expect(await frase, ResultadoVoz.fallo);
  });

  test('si el teléfono no acepta la frase, termina como fallo', () async {
    respuestaHablar = 0;
    expect(await MotorVozDelTelefono().hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('una voz elegida se pide por nombre e idioma', () async {
    await MotorVozDelTelefono().usarVoz(const VozDisponible(nombre: 'es-es-x-eea-local', idioma: 'es-ES'));
    expect(llamadas.singleWhere((l) => l.method == 'setVoice').arguments, {'name': 'es-es-x-eea-local', 'locale': 'es-ES'});
  });

  test('la del teléfono: su voz predeterminada si es en español', () async {
    predeterminada = local;
    await MotorVozDelTelefono().usarVoz(null);
    expect(llamadas.singleWhere((l) => l.method == 'setVoice').arguments, {'name': 'es-es-x-eea-local', 'locale': 'es-ES'});
    expect(metodos(), isNot(contains('setLanguage')));
  });

  test('la del teléfono: si su voz predeterminada no es en español, el español preferido', () async {
    await MotorVozDelTelefono().usarVoz(null);
    expect(llamadas.singleWhere((l) => l.method == 'setLanguage').arguments, 'es-US');
    expect(metodos(), isNot(contains('setVoice')));
  });

  test('la velocidad normal del plugin es 0.5; lenta 0.35 y rápida 0.625', () async {
    final motor = MotorVozDelTelefono();
    for (final velocidad in VelocidadVoz.values) {
      await motor.fijarVelocidad(velocidad);
    }
    final valores = [for (final l in llamadas.where((l) => l.method == 'setSpeechRate')) l.arguments as double];
    expect(valores, [closeTo(0.35, 1e-9), closeTo(0.5, 1e-9), closeTo(0.625, 1e-9)]);
  });

  test('detener sin haber hablado no prepara el motor de voz', () async {
    await MotorVozDelTelefono().detener();
    expect(llamadas, isEmpty);
  });

  test('si el teléfono no avisa el fin de la frase, termina como fallo', () async {
    final motor = MotorVozDelTelefono(limiteDeFrase: (_) => const Duration(milliseconds: 20));
    final frase = motor.hablar('Amén.');
    expect(await frase, ResultadoVoz.fallo);
  });

  test('una frase que sí termina no se marca como fallo después', () async {
    final motor = MotorVozDelTelefono(limiteDeFrase: (_) => const Duration(milliseconds: 500));
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    expect(await frase, ResultadoVoz.termino);
    await Future<void>.delayed(const Duration(milliseconds: 600));
  });

  test('si la primera lectura de voces falla, vuelve a leer una vez', () async {
    respuestasDeVoces = [null];
    final voces = await MotorVozDelTelefono(esperar: (_) async {}).vocesEnEspanol();
    expect(voces.map((v) => v.nombre), ['es-es-x-eea-local', 'es-us-x-esc-local']);
    expect(llamadas.where((l) => l.method == 'getVoices'), hasLength(2));
  });

  test('si no hay voces en español, lee dos veces y devuelve la lista vacía', () async {
    const ingles = {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'network_required': '0', 'features': ''};
    respuestasDeVoces = [
      [ingles],
      [ingles],
    ];
    final voces = await MotorVozDelTelefono(esperar: (_) async {}).vocesEnEspanol();
    expect(voces, isEmpty);
    expect(llamadas.where((l) => l.method == 'getVoices'), hasLength(2));
  });

  test('en iPhone la voz usa la categoría de reproducción antes de hablar', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final frase = MotorVozDelTelefono(crearMotor: () => _TtsDePrueba(llamadas)).hablar('Amén.');
    await pumpEventQueue();
    final categoria = llamadas.indexWhere((l) => l.method == 'setIosAudioCategory');
    expect(categoria, isNonNegative);
    expect((llamadas[categoria].arguments as Map)['categoria'], IosTextToSpeechAudioCategory.playback);
    expect(categoria, lessThan(llamadas.indexWhere((l) => l.method == 'speak')));
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    await frase;
  });

  test('en Android no toca la categoría de audio', () async {
    final frase = MotorVozDelTelefono(crearMotor: () => _TtsDePrueba(llamadas)).hablar('Amén.');
    await pumpEventQueue();
    expect(metodos(), isNot(contains('setIosAudioCategory')));
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    await frase;
  });
}
