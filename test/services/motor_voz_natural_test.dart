import 'dart:async';
import 'dart:typed_data';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/motor_voz_natural.dart';
import 'package:app_resar_rosario/services/muestras_voz.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/voz_natural_falsa.dart';

void main() {
  late GeneradorVozFalso generador;
  late ReproductorVozFalso reproductor;
  late DescargaVocesFalsa descarga;
  late MotorVozNatural motor;

  MotorVozNatural crear({
    Duration Function(String texto)? limiteParaGenerar,
    Duration? margenAlSonar,
    MuestrasVoz? muestras,
  }) =>
      MotorVozNatural(
        generador: generador,
        muestras: muestras,
        reproductor: reproductor,
        descarga: descarga,
        limiteParaGenerar: limiteParaGenerar,
        margenAlSonar: margenAlSonar ?? const Duration(seconds: 5),
      );

  setUp(() {
    generador = GeneradorVozFalso();
    reproductor = ReproductorVozFalso();
    descarga = DescargaVocesFalsa(estado: EstadoDescarga.listas);
    motor = crear();
  });

  test('sin las voces descargadas no ofrece ninguna; con ellas, las 10', () async {
    expect(await motor.vocesEnEspanol(), vocesNaturales);
    descarga.estado = EstadoDescarga.noDescargadas;
    expect(await motor.vocesEnEspanol(), isEmpty);
  });

  test('dice una frase: la genera con la voz elegida y siempre en Normal, la toca y termina', () async {
    await motor.usarVoz(vocesNaturales[6]); // Hombre 2
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    var empezo = false;
    final frase = motor.hablar('Amén.', alEmpezar: () => empezo = true);
    await pumpEventQueue();
    expect(generador.cargas, 1);
    expect(generador.generados, ['Amén.|6|1.0'], reason: 'Lenta no cambia lo que se genera');
    expect(reproductor.tocados, hasLength(1));
    expect(empezo, isTrue);
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
  });

  test('lo ya generado no se vuelve a generar, y el modelo se carga una vez', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    final segunda = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await segunda;
    expect(generador.generados, hasLength(1));
    expect(generador.cargas, 1);
    expect(reproductor.tocados, hasLength(2));
  });

  test('preparar mientras suena una frase genera sin decir; después, hablar usa lo preparado', () async {
    final primera = motor.hablar('Hola.');
    await pumpEventQueue();
    await motor.preparar('Amén.');
    expect(generador.generados, ['Hola.|0|1.0', 'Amén.|0|1.0']);
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    await primera;
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.generados, hasLength(2));
    expect(reproductor.tocados, hasLength(2));
  });

  test('si hablar llega mientras se prepara lo mismo, espera esa generación sin repetirla', () async {
    generador.espera = Completer<void>();
    unawaited(motor.preparar('Amén.'));
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    expect(reproductor.tocados, isEmpty);
    generador.espera!.complete();
    await pumpEventQueue();
    expect(generador.generados, hasLength(1));
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
  });

  test('otra voz se genera de nuevo; otra velocidad no', () async {
    unawaited(motor.hablar('Hola.'));
    await pumpEventQueue(); // suena una frase: preparar genera al momento
    await motor.preparar('Amén.');
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.preparar('Amén.');
    await motor.usarVoz(vocesNaturales[1]);
    await motor.preparar('Amén.');
    expect(generador.generados, ['Hola.|0|1.0', 'Amén.|0|1.0', 'Amén.|1|1.0']);
  });

  test('detener mientras se genera: no suena y la frase da detenida', () async {
    generador.espera = Completer<void>();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.detener();
    generador.espera!.complete();
    expect(await frase, ResultadoVoz.detenida);
    expect(reproductor.tocados, isEmpty);
  });

  test('si el modelo no carga, hablar lanza NoArrancoLaVozNatural y revisa la descarga', () async {
    generador.errorAlCargar = StateError('sin memoria');
    await expectLater(motor.hablar('Amén.'), throwsA(isA<NoArrancoLaVozNatural>()));
    expect(descarga.revisiones, 1);
    await motor.preparar('Amén.'); // preparar no lanza
  });

  test('si falla al generar, la frase da fallo', () async {
    generador.errorAlGenerar = StateError('se cayó');
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('si la generación tarda más que su límite, la frase da fallo', () async {
    motor = crear(limiteParaGenerar: (_) => const Duration(milliseconds: 10));
    generador.espera = Completer<void>();
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('si el audio no avisa que terminó a tiempo, la frase da fallo', () async {
    motor = crear(margenAlSonar: Duration.zero);
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo); // 0.1 s de audio y ningún aviso de fin
    expect(reproductor.tocando, isFalse);
  });

  test('soltar suelta el modelo y lo generado; al volver a hablar se carga otra vez', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    await motor.soltar();
    expect(generador.sueltas, 1);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.cargas, 2);
    expect(generador.generados, hasLength(2));
  });

  test('no tiene avisos propios', () async {
    expect(await motor.avisos.isEmpty, isTrue);
  });

  test('preparar sin que suene nada espera: primero se genera la frase que se va a decir', () async {
    generador.espera = Completer<void>();
    await motor.preparar('Siguiente.');
    expect(generador.generados, isEmpty);
    final frase = motor.hablar('Actual.');
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0'], reason: 'la siguiente espera al audio de la actual');
    generador.espera!.complete();
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0', 'Siguiente.|0|1.0']);
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
  });

  test('detener descarta la frase pendiente: nunca se genera', () async {
    await motor.preparar('Siguiente.');
    await motor.detener();
    unawaited(motor.hablar('Actual.'));
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0']);
  });

  test('si hablar pide lo pendiente, se genera una sola vez', () async {
    await motor.preparar('Amén.');
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.generados, ['Amén.|0|1.0']);
    expect(reproductor.tocados, hasLength(1));
  });

  test('soltar mientras carga el modelo lo suelta y la próxima frase lo carga otra vez', () async {
    generador.esperaAlCargar = Completer<void>();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.soltar();
    expect(generador.sueltas, 1, reason: 'se pide soltar aunque la carga no haya terminado');
    generador.esperaAlCargar!.complete();
    expect(await frase, ResultadoVoz.detenida);
    expect(generador.sueltas, 2, reason: 'el modelo que terminó de cargar después se descarta');
    expect(reproductor.tocados, isEmpty);
    generador.esperaAlCargar = null;
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.cargas, 2);
    expect(reproductor.tocados, hasLength(1));
  });

  test('hablar justo después de soltar a media carga empieza una carga nueva y la frase suena', () async {
    generador.esperaAlCargar = Completer<void>();
    final vieja = motor.hablar('Amén.');
    await pumpEventQueue();
    unawaited(motor.soltar());
    final nueva = motor.hablar('Gloria.');
    await pumpEventQueue();
    expect(generador.cargas, 2, reason: 'no se une a la carga que se soltó');
    generador.esperaAlCargar!.complete();
    await pumpEventQueue();
    expect(await vieja, ResultadoVoz.detenida);
    expect(generador.generados, ['Gloria.|0|1.0']);
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    expect(await nueva, ResultadoVoz.termino);
  });

  test('una carga soltada que falla no se avisa como un fallo del modelo', () async {
    generador.esperaAlCargar = Completer<void>();
    generador.errorAlCargar = StateError('Se soltó el modelo mientras cargaba.');
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.soltar();
    generador.esperaAlCargar!.complete();
    expect(await frase, ResultadoVoz.detenida);
    expect(descarga.revisiones, 0);
  });

  test('si el modelo falla al cargar después de detener, la frase da detenida y no lanza', () async {
    generador.esperaAlCargar = Completer<void>();
    generador.errorAlCargar = StateError('sin memoria');
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.detener();
    generador.esperaAlCargar!.complete();
    expect(await frase, ResultadoVoz.detenida);
  });

  group('muestras grabadas', () {
    late MuestrasVozFalsas muestras;

    setUp(() {
      muestras = MuestrasVozFalsas();
      motor = crear(muestras: muestras);
    });

    test('la muestra de Escuchar es la de Normal y el reproductor aplica la velocidad, sin cargar el modelo', () async {
      await motor.usarVoz(vocesNaturales[1]); // Mujer 2
      await motor.fijarVelocidad(VelocidadVoz.lenta);
      var empezo = false;
      final frase = motor.hablar(muestraDeVoz, alEmpezar: () => empezo = true);
      await pumpEventQueue();
      expect(muestras.pedidas, ['natural-mujer-2']);
      expect(reproductor.velocidades, [0.7]);
      expect(reproductor.tocados, [muestras.bytes]);
      expect(reproductor.tipos, ['audio/mpeg']);
      expect(empezo, isTrue);
      expect(generador.cargas, 0);
      expect(generador.generados, isEmpty);
      reproductor.terminar();
      expect(await frase, ResultadoVoz.termino);
    });

    test('detener mientras suena la muestra la calla', () async {
      final frase = motor.hablar(muestraDeVoz);
      await pumpEventQueue();
      await motor.detener();
      expect(await frase, ResultadoVoz.detenida);
      expect(reproductor.tocando, isFalse);
    });

    test('detener mientras se lee la muestra: no suena', () async {
      final frase = motor.hablar(muestraDeVoz);
      await motor.detener();
      expect(await frase, ResultadoVoz.detenida);
      expect(reproductor.tocados, isEmpty);
    });

    test('si no hay muestra, se genera como siempre', () async {
      muestras.sinMuestra = true;
      final frase = motor.hablar(muestraDeVoz);
      await pumpEventQueue();
      expect(generador.generados, ['$muestraDeVoz|0|1.0']);
      expect(reproductor.tipos, ['audio/wav']);
      reproductor.terminar();
      expect(await frase, ResultadoVoz.termino);
    });

    test('otro texto se genera como siempre', () async {
      final frase = motor.hablar('Amén.');
      await pumpEventQueue();
      expect(generador.generados, ['Amén.|0|1.0']);
      expect(muestras.pedidas, isEmpty);
      reproductor.terminar();
      expect(await frase, ResultadoVoz.termino);
    });

    test('preparar la muestra no genera nada', () async {
      await motor.preparar(muestraDeVoz);
      expect(generador.cargas, 0);
      expect(generador.generados, isEmpty);
    });

    test('si la muestra no avisa que terminó, el vigilante la da por fallida', () async {
      // 480 bytes a 48 kbps son 80 ms.
      motor = crear(muestras: MuestrasVozFalsas(bytes: Uint8List(480)), margenAlSonar: Duration.zero);
      expect(await motor.hablar(muestraDeVoz), ResultadoVoz.fallo);
      expect(reproductor.detenciones, greaterThan(1));
    });
  });

  const dos = 'Esta es la primera frase. Esta es la segunda frase.';
  const p1 = 'Esta es la primera frase.';
  const p2 = 'Esta es la segunda frase.';

  test('dice las frases de un texto una tras otra y termina al acabar la última', () async {
    var empiezos = 0;
    final frase = motor.hablar(dos, alEmpezar: () => empiezos++);
    await pumpEventQueue();
    expect(generador.generados.first, '$p1|0|1.0');
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2));
    expect(empiezos, 1, reason: 'alEmpezar solo al empezar la primera frase');
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0']);
  });

  test('adelanta, una a la vez, las frases que faltan y luego las del texto preparado', () async {
    final primera = generador.espera = Completer<void>();
    await motor.preparar('Lo que sigue después del texto.');
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    expect(generador.generados, ['$p1|0|1.0']);
    final segunda = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1));
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0'], reason: 'el texto preparado espera a la segunda');
    generador.espera = null;
    segunda.complete();
    await pumpEventQueue();
    expect(generador.generados.last, 'Lo que sigue después del texto.|0|1.0');
  });

  test('detener deja de adelantar: no se piden más frases', () async {
    final primera = generador.espera = Completer<void>();
    await motor.preparar('Lo que sigue después del texto.');
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    final segunda = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue();
    await motor.detener();
    generador.espera = null;
    segunda.complete();
    await pumpEventQueue();
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0']);
  });

  test('cambiar la velocidad sin nada sonando no genera nada', () async {
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    await pumpEventQueue();
    expect(generador.generados, isEmpty);
  });

  test('con Lenta y con Rápida se genera siempre a 1.0', () async {
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    unawaited(motor.hablar('Gloria.'));
    await pumpEventQueue();
    expect(generador.generados, ['Amén.|0|1.0', 'Gloria.|0|1.0']);
    expect(generador.generados.every((g) => g.endsWith('|1.0')), isTrue);
  });

  test('fijarVelocidad llega al reproductor al momento, también a media frase, sin generar nada nuevo', () async {
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1));
    final generadas = generador.generados.length;
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    expect(reproductor.velocidades, [1.25]);
    await pumpEventQueue();
    expect(generador.generados, hasLength(generadas));
    expect(reproductor.tocados, hasLength(1), reason: 'la frase que suena sigue siendo la misma');
  });

  test('cambiar de velocidad y volver a decir lo mismo no genera otra vez', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.generados, ['Amén.|0|1.0']);
    expect(reproductor.tocados, hasLength(2));
  });

  test('el aviso de fin espera siempre la duración entre el factor más lento, aunque se pase de Rápida a Lenta',
      () async {
    // 0.1 s de audio entre 0.7 son ~143 ms: con Rápida el plazo no se acorta (entre 1.25 serían 80 ms).
    motor = crear(margenAlSonar: Duration.zero);
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    final inicio = DateTime.now();
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
    expect(DateTime.now().difference(inicio), greaterThan(const Duration(milliseconds: 120)));
  });

  test('soltar olvida todos los preparados', () async {
    await motor.preparar('Uno que sigue.');
    await motor.preparar('Dos que sigue.');
    await motor.soltar();
    unawaited(motor.hablar('Actual.'));
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0']);
  });

  test('al decir el segundo texto preparado, lo adelantado de los siguientes no se pierde ni se repite', () async {
    final primera = motor.hablar('Primero que suena.');
    await pumpEventQueue();
    await motor.preparar('Segundo que sigue.');
    await motor.preparar('Tercero que sigue.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    unawaited(motor.hablar('Segundo que sigue.'));
    await pumpEventQueue();
    expect(generador.generados, ['Primero que suena.|0|1.0', 'Segundo que sigue.|0|1.0', 'Tercero que sigue.|0|1.0']);
    reproductor.terminar();
    await pumpEventQueue();
    unawaited(motor.hablar('Tercero que sigue.'));
    await pumpEventQueue();
    expect(generador.generados, hasLength(3), reason: 'nada se genera dos veces');
  });

  test('el aviso de fin espera la duración real dividida entre el factor más lento', () async {
    // 0.1 s de audio a 0.7 son ~143 ms: con margen cero y sin aviso de fin, se da por fallida pasado ese tiempo.
    motor = crear(margenAlSonar: Duration.zero);
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    final inicio = DateTime.now();
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
    expect(DateTime.now().difference(inicio), greaterThan(const Duration(milliseconds: 120)));
  });

  test('dos preparar sin que suene nada se generan los dos, en orden, después de la primera frase de lo que se dice',
      () async {
    final espera = generador.espera = Completer<void>();
    await motor.preparar('Uno que sigue.');
    await motor.preparar('Dos que sigue.');
    await motor.preparar('Uno que sigue.'); // repetido: no se agrega otra vez
    expect(generador.generados, isEmpty);
    unawaited(motor.hablar('Actual.'));
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0']);
    generador.espera = null;
    espera.complete();
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0', 'Uno que sigue.|0|1.0', 'Dos que sigue.|0|1.0']);
  });

  test('hablar un texto preparado lo quita de los preparados', () async {
    await motor.preparar('Uno que sigue.');
    await motor.preparar('Dos que sigue.');
    unawaited(motor.hablar('Uno que sigue.'));
    await pumpEventQueue();
    expect(generador.generados, ['Uno que sigue.|0|1.0', 'Dos que sigue.|0|1.0']);
  });

  test('detener olvida todos los preparados', () async {
    await motor.preparar('Uno que sigue.');
    await motor.preparar('Dos que sigue.');
    await motor.detener();
    unawaited(motor.hablar('Actual.'));
    await pumpEventQueue();
    expect(generador.generados, ['Actual.|0|1.0']);
  });

  test('si falla la segunda frase, el texto da fallo', () async {
    final primera = generador.espera = Completer<void>();
    final frase = motor.hablar(dos);
    await pumpEventQueue();
    final segunda = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue();
    generador.errorAlGenerar = StateError('x');
    segunda.complete();
    await pumpEventQueue();
    reproductor.terminar();
    expect(await frase, ResultadoVoz.fallo);
  });
}
