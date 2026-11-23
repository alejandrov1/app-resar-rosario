import 'dart:async';

import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/rezo_con_voz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

/// Un rosario corto de 6 pasos: la Señal de la Cruz y un misterio glorioso con dos Ave Marías.
final Rosario _corto = Rosario(
  id: 'corto',
  nombre: 'Corto',
  tipo: TipoRosario.propio,
  partes: [
    ParteLibre(
      id: 'inicio',
      nombre: 'Inicio',
      elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('inicio'))],
      misterios: const SinMisterios(),
    ),
    BloqueMisterios(id: 'misterios', anuncio: const AnuncioGrupo(TipoMisterio.gloriosos), cantidad: 1, avesMarias: 2),
  ],
);

/// Un rosario de dos pasos: el Cordero de Dios (varias líneas) y el Gloria.
final Rosario _conCordero = Rosario(
  id: 'cordero',
  nombre: 'Cordero',
  tipo: TipoRosario.propio,
  partes: [
    ParteLibre(
      id: 'inicio',
      nombre: 'Inicio',
      elementos: [
        ElementoParte(id: 'e1', oracionId: idDeApp('cordero')),
        ElementoParte(id: 'e2', oracionId: idDeApp('gloria')),
      ],
      misterios: const SinMisterios(),
    ),
  ],
);

const String _anuncio = 'Primer misterio glorioso. La Resurrección del Hijo de Dios.';

List<String> _lineas(String tipo) => oracionesDeLaApp[idDeApp(tipo)]!.texto.split('\n');

/// Un temporizador que la prueba vence a mano.
class _TemporizadorFalso implements Timer {
  _TemporizadorFalso(this._alVencer);

  final void Function() _alVencer;
  bool _activo = true;

  @override
  void cancel() => _activo = false;

  @override
  bool get isActive => _activo;

  @override
  int get tick => 0;

  void vencer() {
    if (!_activo) return;
    _activo = false;
    _alVencer();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final senal = oracionesDeLaApp[idDeApp('inicio')]!.texto;
  late MotorVozFalso motor;
  late PantallaFalsa pantalla;
  late PreferencesService preferencias;
  late RosarioSession sesion;
  late List<Duration> esperas;
  late RezoConVoz voz;

  RezoConVoz crear({
    Future<void> Function(Duration duracion)? esperar,
    Timer Function(Duration duracion, void Function() alVencer)? temporizador,
  }) =>
      RezoConVoz(
        sesion: sesion,
        motor: motor,
        pantalla: pantalla,
        preferencias: preferencias,
        esperar: esperar ?? ((duracion) async => esperas.add(duracion)),
        temporizador: temporizador,
      );

  setUp(() async {
    motor = MotorVozFalso();
    pantalla = PantallaFalsa();
    preferencias = await preferenciasDePrueba();
    sesion = RosarioSession(reloj: () => lunes)..comenzar(rosario: _corto);
    esperas = [];
    voz = crear();
  });

  tearDown(() => voz.dispose());

  test('reza el rosario completo en orden, con 1 s entre oraciones y 3 s tras el anuncio', () async {
    motor.hablaSola = true;
    expect(await voz.empezar(), InicioVoz.empezo);
    await pumpEventQueue();
    expect(motor.dichos, [
      ..._lineas('inicio'),
      _anuncio,
      ..._lineas('padrenuestro'),
      ..._lineas('avemaria'),
      ..._lineas('avemaria'),
      ..._lineas('gloria'),
    ]);
    expect(esperas, const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 1),
      Duration(seconds: 1),
      Duration(seconds: 1),
    ]);
    expect(sesion.indice, 5, reason: 'después del último paso la pantalla se queda en ese paso');
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
  });

  test('si la voz termina el rosario, la pantalla se suelta; si la persona vuelve un paso, se mantiene otra vez',
      () async {
    motor.hablaSola = true;
    await voz.empezar();
    await pumpEventQueue();
    expect(pantalla.encendida, isFalse);
    expect(sesion.esUltimo, isTrue);
    sesion.anterior();
    await pumpEventQueue();
    expect(pantalla.encendida, isTrue);
  });

  test('con un rosario en curso la pantalla sigue encendida aunque la voz esté apagada', () {
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isTrue);
  });

  test('al salir del rosario se suelta la pantalla y al comenzar otro se vuelve a mantener', () async {
    sesion.reiniciar();
    await pumpEventQueue();
    expect(pantalla.encendida, isFalse);
    sesion.comenzar(rosario: _corto);
    await pumpEventQueue();
    expect(pantalla.encendida, isTrue);
  });

  test('sin rosario en curso no mantiene la pantalla; al desechar con uno en curso la suelta', () async {
    voz.dispose();
    expect(pantalla.encendida, isFalse);
    sesion = RosarioSession(reloj: () => lunes);
    voz = crear();
    expect(pantalla.encendida, isFalse);
  });

  test('empieza en el paso donde está la persona y mantiene la pantalla encendida', () async {
    sesion.siguiente(); // el anuncio
    await voz.empezar();
    await pumpEventQueue();
    expect(motor.dichos, [_anuncio]);
    expect(voz.estado, EstadoVoz.rezando);
    expect(pantalla.encendida, isTrue);
  });

  test('cuando termina la oración pasa sola al paso siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.terminar();
    await pumpEventQueue();
    expect(sesion.indice, 1);
    expect(motor.dichos.last, _anuncio);
  });

  test('usa la voz y la velocidad guardadas', () async {
    final femenina = motor.voces[1];
    preferencias
      ..elegirVoz(femenina)
      ..cambiarVelocidadVoz(VelocidadVoz.rapida);
    await voz.empezar();
    expect(motor.usadas.last, femenina);
    expect(motor.velocidades.last, VelocidadVoz.rapida);
  });

  test('si la voz guardada ya no está en el teléfono, reza con la del teléfono', () async {
    preferencias.elegirVoz(const VozDisponible(nombre: 'ya-no-existe', idioma: 'es-AR'));
    await voz.empezar();
    expect(motor.usadas.last, isNull);
    expect(voz.estado, EstadoVoz.rezando);
  });

  test('sin voz en español no empieza', () async {
    motor.voces = const [];
    expect(await voz.empezar(), InicioVoz.sinVozEnEspanol);
    await pumpEventQueue();
    expect(motor.dichos, isEmpty);
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isTrue);
  });

  test('si la pantalla se cierra mientras se prepara la voz, no empieza a rezar', () async {
    final otra = crear();
    final inicio = otra.empezar();
    otra.dispose();
    await expectLater(inicio, completes);
    await pumpEventQueue();
    expect(motor.dichos, isEmpty);
    expect(pantalla.encendida, isFalse);
  });

  test('si la app deja de verse mientras se prepara la voz, queda en pausa sin hablar', () async {
    final inicio = voz.empezar();
    voz.alCambiarCicloDeVida(AppLifecycleState.hidden);
    await inicio;
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.enPausa);
    expect(motor.dichos, isEmpty);
    expect(pantalla.encendida, isTrue);
    voz.alCambiarCicloDeVida(AppLifecycleState.resumed);
    await voz.reanudar();
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
    expect(voz.estado, EstadoVoz.rezando);
  });

  test('dos toques seguidos en la bocina empiezan una sola vez', () async {
    await Future.wait([voz.empezar(), voz.empezar()]);
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
  });

  test('pausar calla; reanudar repite el paso desde el principio', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    expect(voz.estado, EstadoVoz.enPausa);
    expect(pantalla.encendida, isTrue);
    expect(motor.hablando, isFalse);
    await voz.reanudar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.rezando);
    expect(pantalla.encendida, isTrue);
    expect(motor.dichos, [senal, senal]);
  });

  test('detener apaga la voz y la persona sigue sin ella', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.detener();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isTrue);
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
  });

  test('Continuar y Paso anterior cortan lo que se dice y la voz sigue desde el nuevo paso', () async {
    await voz.empezar();
    await pumpEventQueue();
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
    expect(motor.detenciones, greaterThan(0));
    sesion.anterior();
    await pumpEventQueue();
    expect(motor.dichos.last, senal);
    expect(voz.estado, EstadoVoz.rezando);
  });

  test('en pausa, saltar mueve el paso y sigue en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
    expect(voz.estado, EstadoVoz.enPausa);
    await voz.reanudar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
  });

  test('si la persona salta durante el silencio, la voz no se salta otro paso', () async {
    final silencio = Completer<void>();
    final otra = crear(esperar: (_) => silencio.future);
    addTearDown(otra.dispose);
    await otra.empezar();
    await pumpEventQueue();
    motor.terminar(); // acaba la Señal de la Cruz y empieza el silencio de 1 s
    await pumpEventQueue();
    sesion.siguiente(); // la persona toca Continuar durante el silencio
    await pumpEventQueue();
    silencio.complete();
    await pumpEventQueue();
    expect(sesion.indice, 1);
    expect(motor.dichos.last, _anuncio);
  });

  test('salir del rosario detiene la voz', () async {
    await voz.empezar();
    await pumpEventQueue();
    sesion.reiniciar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
    expect(motor.hablando, isFalse);
  });

  test('si la app deja de verse, la voz queda en pausa; al volver sigue en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    voz.alCambiarCicloDeVida(AppLifecycleState.inactive);
    expect(voz.estado, EstadoVoz.rezando, reason: 'bajar la cortina de notificaciones no pausa');
    voz.alCambiarCicloDeVida(AppLifecycleState.hidden);
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.enPausa);
    expect(pantalla.encendida, isTrue);
    voz.alCambiarCicloDeVida(AppLifecycleState.resumed);
    expect(voz.estado, EstadoVoz.enPausa);
  });

  test('si el teléfono calla la voz sin que se pida, queda en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.interrumpir();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.enPausa);
  });

  test('si el motor falla, la voz se detiene y avisa', () async {
    var avisos = 0;
    final suscripcion = voz.fallos.listen((_) => avisos++);
    addTearDown(suscripcion.cancel);
    await voz.empezar();
    await pumpEventQueue();
    motor.fallar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isTrue);
    expect(avisos, 1);
  });

  test('cambiar la velocidad la guarda sin cortar la frase: se oye desde la siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    final detenciones = motor.detenciones;
    await voz.cambiarVelocidad(VelocidadVoz.lenta);
    await pumpEventQueue();
    expect(preferencias.velocidadVoz, VelocidadVoz.lenta);
    expect(voz.velocidad, VelocidadVoz.lenta);
    expect(motor.velocidades.last, VelocidadVoz.lenta);
    expect(motor.detenciones, detenciones, reason: 'la frase que suena no se corta');
    expect(motor.dichos, [senal], reason: 'el paso no vuelve a empezar');
    expect(motor.hablando, isTrue);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio, reason: 'la voz sigue con el paso siguiente');
  });

  test('en pausa, cambiar la velocidad la guarda sin hablar', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    await voz.cambiarVelocidad(VelocidadVoz.rapida);
    await pumpEventQueue();
    expect(preferencias.velocidadVoz, VelocidadVoz.rapida);
    expect(motor.dichos, [senal]);
    expect(voz.estado, EstadoVoz.enPausa);
  });

  test('reanudar mientras la voz se calla deja la pantalla encendida', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.esperaAlDetener = Completer<void>();
    final pausa = voz.pausar();
    await voz.reanudar();
    await pumpEventQueue();
    motor.esperaAlDetener!.complete();
    motor.esperaAlDetener = null;
    await pausa;
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.rezando);
    expect(pantalla.encendida, isTrue);
  });

  test('mientras dice una frase prepara la siguiente; en la última del paso, la primera del paso que viene', () async {
    await voz.empezar();
    await pumpEventQueue();
    expect(motor.preparados, [_anuncio], reason: 'la Señal de la Cruz es una sola frase: sigue el anuncio');
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
    expect(motor.preparados.last, _lineas('padrenuestro').first);
  });

  test('al empezar un paso de varias líneas prepara la siguiente y luego la primera del paso que viene', () async {
    final padre = _lineas('padrenuestro');
    expect(padre.length, greaterThan(1));
    await voz.empezar();
    await pumpEventQueue();
    for (var i = 0; i < 2; i++) {
      motor.terminar();
      await pumpEventQueue();
    }
    expect(motor.dichos.last, padre.first, reason: 'ya está en la primera línea del Padrenuestro');
    expect(
      motor.preparados.sublist(motor.preparados.length - 2),
      [padre[1], _lineas('avemaria').first],
      reason: 'desde el inicio del paso, la línea siguiente y la primera del paso que viene',
    );
  });

  test('en un paso de 3 o más líneas prepara el resto del paso en orden y al final la primera del que viene',
      () async {
    final cordero = _lineas('cordero').where((l) => l.trim().isNotEmpty).toList();
    expect(cordero.length, greaterThan(2));
    sesion = RosarioSession(reloj: () => lunes)..comenzar(rosario: _conCordero);
    voz.dispose();
    voz = crear();
    await voz.empezar();
    await pumpEventQueue();
    final desde = motor.preparados.indexOf(cordero[1]);
    expect(desde, greaterThanOrEqualTo(0));
    expect(
      motor.preparados.sublist(desde, desde + cordero.length),
      [...cordero.skip(1), _lineas('gloria').first],
      reason: 'las líneas 1..n del paso y, al final, la primera del paso que viene',
    );
  });

  test('después de la última frase del rosario no prepara nada', () async {
    motor.hablaSola = true;
    await voz.empezar();
    await pumpEventQueue();
    final gloria = _lineas('gloria');
    expect(motor.preparados.last, gloria.length > 1 ? gloria.last : gloria.first);
    expect(motor.preparados.where((p) => p == gloria.last), hasLength(1));
  });

  test('cambiar la velocidad vuelve a preparar la frase siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.cambiarVelocidad(VelocidadVoz.lenta);
    expect(motor.preparados, [_anuncio, _anuncio]);
  });

  test('si la frase tarda más de medio segundo en sonar, avisa que prepara la voz hasta que suena', () async {
    final temporizadores = <_TemporizadorFalso>[];
    voz.dispose();
    voz = crear(temporizador: (duracion, alVencer) {
      expect(duracion, RezoConVoz.esperaAntesDePreparando);
      final temporizador = _TemporizadorFalso(alVencer);
      temporizadores.add(temporizador);
      return temporizador;
    });
    motor.empiezaAlHablar = false;
    await voz.empezar();
    await pumpEventQueue();
    expect(voz.preparandoVoz, isFalse);
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isTrue);
    motor.empezar();
    expect(voz.preparandoVoz, isFalse);
  });

  test('si la frase suena enseguida, no avisa', () async {
    final temporizadores = <_TemporizadorFalso>[];
    voz.dispose();
    voz = crear(temporizador: (duracion, alVencer) {
      final temporizador = _TemporizadorFalso(alVencer);
      temporizadores.add(temporizador);
      return temporizador;
    });
    await voz.empezar();
    await pumpEventQueue();
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isFalse);
  });

  RezoConVoz conTemporizadores(List<_TemporizadorFalso> temporizadores) {
    voz.dispose();
    return voz = crear(temporizador: (duracion, alVencer) {
      final temporizador = _TemporizadorFalso(alVencer);
      temporizadores.add(temporizador);
      return temporizador;
    });
  }

  test('saltar de paso mientras prepara la voz mantiene el aviso hasta que suena la frase nueva', () async {
    final temporizadores = <_TemporizadorFalso>[];
    conTemporizadores(temporizadores);
    motor.empiezaAlHablar = false;
    motor.sigueTrasDetener = true;
    await voz.empezar();
    await pumpEventQueue();
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isTrue);
    sesion.siguiente(); // la persona toca Continuar
    await pumpEventQueue();
    motor.liberarViejas(); // la generación vieja termina: su limpieza no debe apagar el aviso
    await pumpEventQueue();
    expect(voz.preparandoVoz, isTrue, reason: 'la frase nueva sigue esperando su voz');
    motor.empezar();
    expect(voz.preparandoVoz, isFalse);
  });

  test('pausar mientras prepara la voz oculta el aviso al momento, aunque la generación siga', () async {
    final temporizadores = <_TemporizadorFalso>[];
    conTemporizadores(temporizadores);
    motor.empiezaAlHablar = false;
    motor.sigueTrasDetener = true;
    await voz.empezar();
    await pumpEventQueue();
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isTrue);
    await voz.pausar();
    expect(voz.preparandoVoz, isFalse);
    motor.liberarViejas();
    await pumpEventQueue();
    expect(voz.preparandoVoz, isFalse);
  });

  test('detener y terminar sueltan el modelo; pausar no', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    expect(motor.soltadas, 0);
    await voz.reanudar();
    await pumpEventQueue();
    await voz.detener();
    expect(motor.soltadas, 1);
    motor.hablaSola = true;
    await voz.empezar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(motor.soltadas, 2);
  });

  test('salir del rezo por la sesión con la voz activa suelta el modelo una vez', () async {
    await voz.empezar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.rezando);
    sesion.reiniciar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(motor.soltadas, 1);
  });

  test('si el motor falla, se suelta el modelo; al desechar con la voz activa también', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.fallar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(motor.soltadas, 1);
    await voz.empezar();
    await pumpEventQueue();
    voz.dispose();
    expect(motor.soltadas, 2);
    voz = crear(); // el tearDown desecha otra vez
  });
}
