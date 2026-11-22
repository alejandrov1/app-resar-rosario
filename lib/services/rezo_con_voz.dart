import 'dart:async';

import 'package:flutter/widgets.dart';

import '../logic/lectura_voz.dart';
import '../logic/rosario_session.dart';
import '../models/voz.dart';
import 'motor_voz.dart';
import 'pantalla_encendida.dart';
import 'preferences_service.dart';

/// Lo que hace la voz en el rezo.
enum EstadoVoz { apagada, rezando, enPausa }

/// Lo que pasó al tocar la bocina.
enum InicioVoz { empezo, sinVozEnEspanol }

/// Reza en voz alta el rosario de [RosarioSession]: dice el paso actual, guarda un silencio y pasa al siguiente.
///
/// Escucha a la sesión: si la persona cambia de paso, corta y sigue desde el nuevo; si sale del rosario, se detiene.
/// Si la app deja de verse, queda en pausa.
class RezoConVoz extends ChangeNotifier {
  RezoConVoz({
    required this._sesion,
    required this._motor,
    required this._pantalla,
    required this._preferencias,
    Future<void> Function(Duration duracion)? esperar,
  }) : _esperar = esperar ?? ((duracion) => Future<void>.delayed(duracion)) {
    _sesion.addListener(_alCambiarSesion);
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }

  /// Silencio entre una oración y la siguiente.
  static const Duration silencioEntreOraciones = Duration(seconds: 1);

  /// Silencio después del anuncio de un misterio, para meditar.
  static const Duration silencioTrasAnuncio = Duration(seconds: 3);

  final RosarioSession _sesion;
  final MotorVoz _motor;
  final PantallaEncendida _pantalla;
  final PreferencesService _preferencias;
  final Future<void> Function(Duration duracion) _esperar;
  late final AppLifecycleListener _ciclo;
  final StreamController<void> _fallos = StreamController<void>.broadcast();

  EstadoVoz _estado = EstadoVoz.apagada;

  /// Sube cada vez que la voz deja lo que hacía (pausa, salto, fin): una vuelta vieja del ciclo ve que su turno ya
  /// pasó y termina sin tocar nada.
  int _turno = 0;

  /// El paso que la voz conoce. Si la sesión pasa a otro sin que la voz avance, fue la persona.
  int _indiceVisto = -1;
  bool _avanzandoSola = false;

  /// Mientras se preparan la voz y la velocidad, otro toque en la bocina no hace nada.
  bool _preparando = false;

  /// Se vuelve verdadera al desechar el controlador: nada de lo que quedó pendiente debe tocar el estado.
  bool _desechado = false;

  /// Falso mientras la app no se ve: si la voz termina de prepararse en ese momento, queda en pausa sin hablar.
  bool _enPrimerPlano = true;

  EstadoVoz get estado => _estado;
  bool get activa => _estado != EstadoVoz.apagada;
  VelocidadVoz get velocidad => _preferencias.velocidadVoz;

  /// Avisa cada vez que el motor de voz falla mientras reza.
  Stream<void> get fallos => _fallos.stream;

  /// La bocina: empieza a rezar desde el paso actual con la voz y la velocidad guardadas.
  Future<InicioVoz> empezar() async {
    if (activa || _preparando || _sesion.enInicio) return InicioVoz.empezo;
    _preparando = true;
    try {
      final voces = await _motor.vocesEnEspanol();
      if (voces.isEmpty) return InicioVoz.sinVozEnEspanol;
      // Una voz guardada que ya no está en el teléfono no falla: se usa la del teléfono.
      final guardada = _preferencias.voz;
      await _motor.usarVoz(voces.where((v) => v.clave == guardada).firstOrNull);
      await _motor.fijarVelocidad(velocidad);
    } finally {
      _preparando = false;
    }
    if (_desechado || activa || _sesion.enInicio) return InicioVoz.empezo;
    if (!_enPrimerPlano) {
      _estado = EstadoVoz.enPausa;
      notifyListeners();
      return InicioVoz.empezo;
    }
    _estado = EstadoVoz.rezando;
    notifyListeners();
    _arrancar();
    return InicioVoz.empezo;
  }

  Future<void> pausar() async {
    if (_estado != EstadoVoz.rezando) return;
    _estado = EstadoVoz.enPausa;
    _turno++;
    notifyListeners();
    await _callar();
  }

  /// Sigue desde el principio del paso actual.
  Future<void> reanudar() async {
    if (_estado != EstadoVoz.enPausa || _sesion.enInicio) return;
    _estado = EstadoVoz.rezando;
    notifyListeners();
    _arrancar();
  }

  Future<void> detener() async {
    if (_estado == EstadoVoz.apagada) return;
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    await _callar();
  }

  /// Guarda la velocidad. Si la voz está rezando, el paso actual vuelve a empezar para que se oiga el cambio.
  Future<void> cambiarVelocidad(VelocidadVoz nueva) async {
    if (nueva == velocidad) return;
    _preferencias.cambiarVelocidadVoz(nueva);
    notifyListeners();
    await _motor.fijarVelocidad(nueva);
    if (_estado != EstadoVoz.rezando) return;
    _turno++;
    await _motor.detener();
    if (_estado == EstadoVoz.rezando) _arrancar();
  }

  /// La app dejó de verse (otra app, la pantalla bloqueada, una llamada): la voz queda en pausa. `inactive` no
  /// cuenta: bajar la cortina de notificaciones no pausa.
  @visibleForTesting
  void alCambiarCicloDeVida(AppLifecycleState estado) {
    if (estado == AppLifecycleState.hidden || estado == AppLifecycleState.paused || estado == AppLifecycleState.detached) {
      _enPrimerPlano = false;
      unawaited(pausar());
    } else if (estado == AppLifecycleState.resumed) {
      _enPrimerPlano = true;
    }
  }

  void _arrancar() {
    final turno = ++_turno;
    _indiceVisto = _sesion.indice;
    unawaited(_pantalla.mantener());
    unawaited(_rezar(turno));
  }

  Future<void> _callar() async {
    await _motor.detener();
    // Si mientras se callaba la persona volvió a empezar (Reanudar o la bocina), la pantalla sigue encendida.
    if (_estado != EstadoVoz.rezando) await _pantalla.soltar();
  }

  bool _vigente(int turno) => !_desechado && turno == _turno && _estado == EstadoVoz.rezando && !_sesion.enInicio;

  /// Dice el paso, guarda el silencio y avanza, hasta que se acaba el rosario o cambia el turno.
  Future<void> _rezar(int turno) async {
    while (_vigente(turno)) {
      final paso = _sesion.pasoActual;
      for (final fragmento in fragmentosParaVoz(textoParaVoz(paso, _sesion.tipoMisterio))) {
        final resultado = await _motor.hablar(fragmento);
        if (!_vigente(turno)) return;
        if (resultado == ResultadoVoz.fallo) return _fallar();
        // El teléfono la calló sin que la app lo pidiera: queda en pausa y la persona decide.
        if (resultado == ResultadoVoz.detenida) return pausar();
      }
      // Después del último paso la voz calla y la pantalla se queda ahí: la persona toca "Terminar Rosario".
      if (_sesion.esUltimo) return _terminar();
      await _esperar(esAnuncio(paso) ? silencioTrasAnuncio : silencioEntreOraciones);
      if (!_vigente(turno)) return;
      _avanzandoSola = true;
      try {
        _sesion.siguiente();
      } finally {
        _avanzandoSola = false;
      }
    }
  }

  Future<void> _terminar() async {
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    await _pantalla.soltar();
  }

  Future<void> _fallar() async {
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    _fallos.add(null);
    await _callar();
  }

  void _alCambiarSesion() {
    if (_estado == EstadoVoz.apagada) return;
    if (_sesion.enInicio) {
      unawaited(detener());
      return;
    }
    if (_sesion.indice == _indiceVisto) return;
    _indiceVisto = _sesion.indice;
    if (_avanzandoSola) return;
    // La persona cambió de paso: se corta lo que se decía; si no está en pausa, sigue desde el nuevo paso.
    _turno++;
    unawaited(_motor.detener());
    if (_estado == EstadoVoz.rezando) unawaited(_rezar(_turno));
  }

  @override
  void dispose() {
    _desechado = true;
    _sesion.removeListener(_alCambiarSesion);
    _ciclo.dispose();
    _turno++;
    if (activa) {
      _estado = EstadoVoz.apagada;
      unawaited(_callar());
    }
    unawaited(_fallos.close());
    super.dispose();
  }
}
