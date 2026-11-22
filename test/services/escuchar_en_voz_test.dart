import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/escuchar_en_voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/rezo_con_voz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MotorVozFalso motor;
  late PreferencesService preferencias;
  late EscucharEnVoz escucha;

  setUp(() async {
    motor = MotorVozFalso();
    preferencias = await preferenciasDePrueba({'pref_voz_velocidad': 'rapida'});
    escucha = EscucharEnVoz(motor: motor, preferencias: preferencias);
  });

  tearDown(() => escucha.dispose());

  test('dice el texto frase por frase con esa voz y la velocidad guardada; al terminar calla', () async {
    final voz = motor.voces[1];
    await escucha.escucharCon(voz, 'Primera línea.\nSegunda línea.', clave: 'a');
    await pumpEventQueue();
    expect(motor.usadas.last, voz);
    expect(motor.velocidades.last, VelocidadVoz.rapida);
    expect(motor.dichos, ['Primera línea.']);
    expect(escucha.estado, EstadoEscucha.hablando);
    expect(escucha.suena('a'), isTrue);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos, ['Primera línea.', 'Segunda línea.']);
    motor.terminar();
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(escucha.suena('a'), isFalse);
  });

  test('mientras la frase no empieza a sonar, está preparando', () async {
    motor.empiezaAlHablar = false;
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.preparando);
    expect(escucha.suena('a'), isTrue);
    motor.empezar();
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.hablando);
  });

  test('detener calla al momento', () async {
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    await escucha.detener();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(motor.hablando, isFalse);
  });

  test('escuchar otra cosa calla la anterior, y la lectura vieja no toca el estado', () async {
    motor.sigueTrasDetener = true; // como el motor natural: la vieja no vuelve hasta terminar de generar
    await escucha.escucharCon(motor.voces[0], 'Primera.', clave: 'a');
    await pumpEventQueue();
    await escucha.escucharCon(motor.voces[1], 'Segunda.', clave: 'b');
    await pumpEventQueue();
    expect(motor.dichos, ['Primera.', 'Segunda.']);
    expect(escucha.suena('a'), isFalse);
    expect(escucha.suena('b'), isTrue);
    expect(escucha.estado, EstadoEscucha.hablando);
    motor.liberarViejas(); // ahora sí termina la lectura vieja, ya con la nueva sonando
    await pumpEventQueue();
    expect(escucha.suena('a'), isFalse);
    expect(escucha.suena('b'), isTrue);
    expect(escucha.estado, EstadoEscucha.hablando);
  });

  test('con la voz guardada; si ya no está en el teléfono, con la del teléfono', () async {
    preferencias.elegirVoz(motor.voces[1]);
    expect(await escucha.escucharConLaGuardada('Amén.', clave: 'o'), InicioVoz.empezo);
    expect(motor.usadas.last, motor.voces[1]);
    motor.voces = [motor.voces[0]];
    await escucha.escucharConLaGuardada('Amén.', clave: 'o');
    expect(motor.usadas.last, isNull);
  });

  test('sin voz en español no dice nada', () async {
    motor.voces = const [];
    expect(await escucha.escucharConLaGuardada('Amén.', clave: 'o'), InicioVoz.sinVozEnEspanol);
    await pumpEventQueue();
    expect(motor.dichos, isEmpty);
    expect(escucha.estado, EstadoEscucha.callada);
  });

  test('si la app deja de verse, calla', () async {
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    escucha.alCambiarCicloDeVida(AppLifecycleState.hidden);
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(motor.hablando, isFalse);
  });

  test('al desecharse calla la voz', () async {
    final otra = EscucharEnVoz(motor: motor, preferencias: preferencias);
    await otra.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    otra.dispose();
    await pumpEventQueue();
    expect(motor.hablando, isFalse);
  });

  test('prepara la frase siguiente mientras dice la actual', () async {
    await escucha.escucharCon(null, 'Primera.\nSegunda.\nTercera.', clave: 'a');
    await pumpEventQueue();
    expect(motor.preparados, ['Segunda.']);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.preparados, ['Segunda.', 'Tercera.']);
  });

  test('al desecharse suelta el modelo', () async {
    final otra = EscucharEnVoz(motor: motor, preferencias: preferencias);
    otra.dispose();
    await pumpEventQueue();
    expect(motor.soltadas, 1);
  });
}
