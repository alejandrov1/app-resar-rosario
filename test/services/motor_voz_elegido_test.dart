import 'dart:async';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/motor_voz_elegido.dart';
import 'package:app_resar_rosario/services/motor_voz_natural.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/servicios_falsos.dart';

/// Un motor natural cuyo modelo nunca carga.
class _NaturalQueNoArranca extends MotorVozFalso {
  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) =>
      Future.error(const NoArrancoLaVozNatural('sin memoria'));
}

void main() {
  late MotorVozFalso telefono;
  late MotorVozFalso natural;
  late MotorVozElegido motor;

  setUp(() {
    telefono = MotorVozFalso();
    natural = MotorVozFalso()..voces = vocesNaturales;
    motor = MotorVozElegido(telefono: telefono, natural: natural);
  });

  test('ofrece primero las voces naturales y después las del teléfono', () async {
    expect(await motor.vocesEnEspanol(), [...vocesNaturales, ...telefono.voces]);
  });

  test('una voz natural va al motor natural; una del teléfono o la del teléfono, al del teléfono', () async {
    await motor.usarVoz(vocesNaturales[2]);
    unawaited(motor.hablar('Amén.'));
    expect(natural.usadas.last, vocesNaturales[2]);
    expect(natural.dichos, ['Amén.']);
    await motor.usarVoz(telefono.voces[0]);
    unawaited(motor.hablar('Gloria.'));
    expect(telefono.usadas.last, telefono.voces[0]);
    expect(telefono.dichos, ['Gloria.']);
    await motor.usarVoz(null);
    expect(telefono.usadas.last, isNull);
  });

  test('la velocidad va a los dos motores', () async {
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    expect(natural.velocidades.last, VelocidadVoz.lenta);
    expect(telefono.velocidades.last, VelocidadVoz.lenta);
  });

  test('preparar va al motor de la voz elegida', () async {
    await motor.usarVoz(vocesNaturales[0]);
    await motor.preparar('Amén.');
    expect(natural.preparados, ['Amén.']);
    expect(telefono.preparados, isEmpty);
  });

  test('detener calla los dos; soltar suelta el natural', () async {
    await motor.detener();
    expect(natural.detenciones, 1);
    expect(telefono.detenciones, 1);
    await motor.soltar();
    expect(natural.soltadas, 1);
  });

  test('si la voz natural no arranca, dice la frase con la del teléfono y avisa', () async {
    final noArranca = _NaturalQueNoArranca()..voces = vocesNaturales;
    motor = MotorVozElegido(telefono: telefono, natural: noArranca);
    final avisos = <String>[];
    final suscripcion = motor.avisos.listen(avisos.add);
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.usarVoz(vocesNaturales[0]);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(telefono.usadas.last, isNull, reason: '"La del teléfono"');
    expect(telefono.velocidades.last, VelocidadVoz.rapida);
    expect(telefono.dichos, ['Amén.']);
    expect(avisos, [MotorVozElegido.avisoNoArranco]);
    unawaited(motor.hablar('Gloria.'));
    await pumpEventQueue();
    expect(telefono.dichos, ['Amén.', 'Gloria.'], reason: 'sigue con el teléfono el resto del rezo');
    await suscripcion.cancel();
  });
}
