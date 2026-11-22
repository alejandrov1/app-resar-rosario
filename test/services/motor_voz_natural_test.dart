import 'dart:async';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/motor_voz_natural.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/voz_natural_falsa.dart';

void main() {
  late GeneradorVozFalso generador;
  late ReproductorVozFalso reproductor;
  late DescargaVocesFalsa descarga;
  late MotorVozNatural motor;

  MotorVozNatural crear({Duration Function(String texto)? limiteParaGenerar, Duration? margenAlSonar}) => MotorVozNatural(
        generador: generador,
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

  test('dice una frase: la genera con la voz y la velocidad elegidas, la toca y termina', () async {
    await motor.usarVoz(vocesNaturales[6]); // Hombre 2
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    var empezo = false;
    final frase = motor.hablar('Amén.', alEmpezar: () => empezo = true);
    await pumpEventQueue();
    expect(generador.cargas, 1);
    expect(generador.generados, ['Amén.|6|0.7']);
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

  test('preparar genera sin decir; después, hablar usa lo preparado', () async {
    await motor.preparar('Amén.');
    expect(generador.generados, ['Amén.|0|1.0']);
    expect(reproductor.tocados, isEmpty);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.generados, hasLength(1));
    expect(reproductor.tocados, hasLength(1));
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

  test('otra voz u otra velocidad se generan de nuevo', () async {
    await motor.preparar('Amén.');
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.preparar('Amén.');
    await motor.usarVoz(vocesNaturales[1]);
    await motor.preparar('Amén.');
    expect(generador.generados, ['Amén.|0|1.0', 'Amén.|0|1.2', 'Amén.|1|1.2']);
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
}
