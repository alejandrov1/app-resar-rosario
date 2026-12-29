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
/// Si la app deja de verse, queda en pausa. La pantalla sigue a la sesión: mientras haya un rosario en curso no se
/// apaga, con la voz encendida, en pausa o apagada.
class RezoConVoz extends ChangeNotifier {
  RezoConVoz({
    required this._sesion,
    required this._motor,
    required this._pantalla,
    required this._preferencias,
    Future<void> Function(Duration duracion)? esperar,
    Timer Function(Duration duracion, void Function() alVencer)? temporizador,
  })  : _esperar = esperar ?? ((duracion) => Future<void>.delayed(duracion)),
        _temporizador = temporizador ?? Timer.new {
    _sesion.addListener(_alCambiarSesion);
    _seguirConLaPantalla();
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }

  /// Silencio entre una oración y la siguiente.
  static const Duration silencioEntreOraciones = Duration(seconds: 1);

  /// Silencio después del anuncio de un misterio, para meditar.
  static const Duration silencioTrasAnuncio = Duration(seconds: 3);

  /// Lo que una frase espera su voz antes de que aparezca "Preparando la voz…".
  static const Duration esperaAntesDePreparando = Duration(milliseconds: 500);

  final RosarioSession _sesion;
  final MotorVoz _motor;
  final PantallaEncendida _pantalla;
  final PreferencesService _preferencias;
  final Future<void> Function(Duration duracion) _esperar;
  final Timer Function(Duration duracion, void Function() alVencer) _temporizador;
  late final AppLifecycleListener _ciclo;
  final StreamController<void> _fallos = StreamController<void>.broadcast();

  EstadoVoz _estado = EstadoVoz.apagada;

  /// Si la pantalla se mantiene encendida: mientras haya un rosario en curso, con voz o sin ella.
  bool _pantallaEncendida = false;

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
  bool _preparandoVoz = false;
  bool _fallo = false;

  /// La frase que viene, ya pedida al motor; si cambia la velocidad, se vuelve a pedir.
  String? _siguiente;

  EstadoVoz get estado => _estado;
  bool get activa => _estado != EstadoVoz.apagada;
  VelocidadVoz get velocidad => _preferencias.velocidadVoz;

  /// Si la última vez la voz se apagó porque el motor falló.
  bool get fallo => _fallo;

  /// Una frase lleva más de medio segundo esperando su voz (la voz natural se está generando).
  bool get preparandoVoz => _preparandoVoz;

  /// Avisa cada vez que el motor de voz falla mientras reza.
  Stream<void> get fallos => _fallos.stream;

  /// La bocina: empieza a rezar desde el paso actual con la voz y la velocidad guardadas.
  Future<InicioVoz> empezar() async {
    if (activa || _preparando || _sesion.enInicio) return InicioVoz.empezo;
    _preparando = true;
    _fallo = false;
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
    _preparandoVoz = false;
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
    _preparandoVoz = false;
    notifyListeners();
    await _callar();
    // Salir del rezo llega aquí (la sesión pasa a inicio) y este controlador vive con la app: se suelta el modelo.
    await _soltarModelo();
  }

  /// Guarda la velocidad y la fija en el motor. La frase que suena termina como iba: con la voz natural la nueva
  /// velocidad se oye al instante (el reproductor la aplica); con la voz del teléfono, desde la frase siguiente.
  Future<void> cambiarVelocidad(VelocidadVoz nueva) async {
    if (nueva == velocidad) return;
    _preferencias.cambiarVelocidadVoz(nueva);
    notifyListeners();
    await _motor.fijarVelocidad(nueva);
    final siguiente = _siguiente;
    if (_estado == EstadoVoz.rezando && siguiente != null) unawaited(_motor.preparar(siguiente));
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
    unawaited(_rezar(turno));
  }

  Future<void> _callar() => _motor.detener();

  /// Con un rosario en curso la pantalla no se apaga; al salir o terminar vuelve a apagarse como siempre.
  void _seguirConLaPantalla() {
    final enCurso = !_sesion.enInicio;
    if (enCurso == _pantallaEncendida) return;
    _pantallaEncendida = enCurso;
    unawaited(enCurso ? _pantalla.mantener() : _pantalla.soltar());
  }

  bool _vigente(int turno) => !_desechado && turno == _turno && _estado == EstadoVoz.rezando && !_sesion.enInicio;

  /// Dice el paso, guarda el silencio y avanza, hasta que se acaba el rosario o cambia el turno. Mientras dice una
  /// frase, pide al motor que prepare la siguiente.
  Future<void> _rezar(int turno) async {
    while (_vigente(turno)) {
      final paso = _sesion.pasoActual;
      final fragmentos = fragmentosParaVoz(textoParaVoz(paso, _sesion.tipoMisterio));
      for (var i = 0; i < fragmentos.length; i++) {
        _prepararSiguiente(i + 1 < fragmentos.length ? fragmentos[i + 1] : _primeraDelPasoSiguiente());
        if (i == 0 && fragmentos.length > 1) {
          // El modelo genera una frase a la vez y en el orden pedido: primero el resto del paso, después la que viene.
          for (final linea in fragmentos.skip(2)) {
            unawaited(_motor.preparar(linea));
          }
          final primera = _primeraDelPasoSiguiente();
          if (primera != null) unawaited(_motor.preparar(primera));
        }
        final resultado = await _hablar(turno, fragmentos[i]);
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

  /// La primera frase del paso que viene; en el último paso, ninguna.
  String? _primeraDelPasoSiguiente() {
    final siguiente = _sesion.indice + 1;
    if (siguiente >= _sesion.pasos.length) return null;
    final fragmentos = fragmentosParaVoz(textoParaVoz(_sesion.pasos[siguiente], _sesion.tipoMisterio));
    return fragmentos.isEmpty ? null : fragmentos.first;
  }

  void _prepararSiguiente(String? texto) {
    _siguiente = texto;
    if (texto != null) unawaited(_motor.preparar(texto));
  }

  /// Dice [texto]. Si tarda más de [esperaAntesDePreparando] en empezar a sonar, avisa "Preparando la voz…".
  Future<ResultadoVoz> _hablar(int turno, String texto) async {
    final aviso = _temporizador(esperaAntesDePreparando, () {
      if (_vigente(turno)) _cambiarPreparando(true);
    });
    // Una frase vieja (el motor natural no vuelve de hablar hasta terminar de generar) no apaga el aviso de la nueva.
    try {
      return await _motor.hablar(texto, alEmpezar: () {
        aviso.cancel();
        if (turno == _turno) _cambiarPreparando(false);
      });
    } finally {
      aviso.cancel();
      if (turno == _turno) _cambiarPreparando(false);
    }
  }

  void _cambiarPreparando(bool valor) {
    if (_desechado || _preparandoVoz == valor) return;
    _preparandoVoz = valor;
    notifyListeners();
  }

  /// La voz se apagó: el modelo de las voces naturales se suelta (en pausa se conserva).
  Future<void> _soltarModelo() async {
    _siguiente = null;
    await _motor.soltar();
  }

  Future<void> _terminar() async {
    _estado = EstadoVoz.apagada;
    _turno++;
    _preparandoVoz = false;
    // La voz terminó el rosario: la pantalla se suelta. Si la persona vuelve un paso, se mantiene otra vez.
    if (_pantallaEncendida) {
      _pantallaEncendida = false;
      unawaited(_pantalla.soltar());
    }
    notifyListeners();
    await _soltarModelo();
  }

  Future<void> _fallar() async {
    _fallo = true;
    _estado = EstadoVoz.apagada;
    _turno++;
    _preparandoVoz = false;
    notifyListeners();
    _fallos.add(null);
    await _callar();
    await _soltarModelo();
  }

  void _alCambiarSesion() {
    _seguirConLaPantalla();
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
    if (_estado == EstadoVoz.rezando) {
      // El aviso sigue hasta que suene la frase nueva: si el motor aún genera la vieja, la nueva espera en silencio.
      unawaited(_rezar(_turno));
    } else if (_preparandoVoz) {
      _preparandoVoz = false;
      notifyListeners();
    }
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
      unawaited(_motor.soltar());
    }
    unawaited(_fallos.close());
    if (_pantallaEncendida) unawaited(_pantalla.soltar());
    super.dispose();
  }
}
