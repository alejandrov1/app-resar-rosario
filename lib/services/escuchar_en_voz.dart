import 'dart:async';

import 'package:flutter/widgets.dart';

import '../logic/lectura_voz.dart';
import '../models/voz.dart';
import 'motor_voz.dart';
import 'preferences_service.dart';
import 'rezo_con_voz.dart';

/// Lo que hace "Escuchar".
enum EstadoEscucha { callada, preparando, hablando }

/// "Escuchar" en Configuración y en Mis oraciones: dice un texto completo, frase por frase, con la velocidad guardada,
/// y se puede detener. La clave de cada lectura (una voz o una oración) dice qué botón muestra "Detener".
///
/// Calla si la app deja de verse y al desecharse.
class EscucharEnVoz extends ChangeNotifier {
  EscucharEnVoz({required this._motor, required this._preferencias}) {
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }

  final MotorVoz _motor;
  final PreferencesService _preferencias;
  late final AppLifecycleListener _ciclo;

  EstadoEscucha _estado = EstadoEscucha.callada;
  Object? _clave;

  /// Sube con cada lectura nueva y al detener: una lectura vieja ve que su turno pasó y no toca el estado.
  int _turno = 0;
  bool _desechado = false;

  EstadoEscucha get estado => _estado;

  /// Si [clave] es lo que suena o se prepara.
  bool suena(Object clave) => _estado != EstadoEscucha.callada && _clave == clave;

  /// Dice [texto] con [voz] (`null`: "La del teléfono"). Calla lo que sonaba antes.
  Future<void> escucharCon(VozDisponible? voz, String texto, {required Object clave}) async {
    final turno = await _empezar(clave);
    if (!_vigente(turno)) return;
    await _motor.usarVoz(voz);
    unawaited(_decir(turno, texto));
  }

  /// Dice [texto] con la voz guardada; si ya no está, con la del teléfono. Sin ninguna voz en español no dice nada.
  Future<InicioVoz> escucharConLaGuardada(String texto, {required Object clave}) async {
    final turno = await _empezar(clave);
    final voces = await _motor.vocesEnEspanol();
    if (voces.isEmpty) {
      if (_vigente(turno)) _callar();
      return InicioVoz.sinVozEnEspanol;
    }
    if (!_vigente(turno)) return InicioVoz.empezo;
    final guardada = _preferencias.voz;
    await _motor.usarVoz(voces.where((v) => v.clave == guardada).firstOrNull);
    unawaited(_decir(turno, texto));
    return InicioVoz.empezo;
  }

  Future<void> detener() async {
    if (_estado == EstadoEscucha.callada) return;
    _turno++;
    _callar();
    await _motor.detener();
  }

  /// La app dejó de verse: la voz calla. `inactive` no cuenta (bajar la cortina de notificaciones).
  @visibleForTesting
  void alCambiarCicloDeVida(AppLifecycleState estado) {
    if (estado == AppLifecycleState.hidden || estado == AppLifecycleState.paused || estado == AppLifecycleState.detached) {
      unawaited(detener());
    }
  }

  Future<int> _empezar(Object clave) async {
    final turno = ++_turno;
    _clave = clave;
    _cambiar(EstadoEscucha.preparando);
    await _motor.detener();
    return turno;
  }

  bool _vigente(int turno) => !_desechado && turno == _turno;

  Future<void> _decir(int turno, String texto) async {
    await _motor.fijarVelocidad(_preferencias.velocidadVoz);
    final fragmentos = fragmentosParaVoz(texto);
    for (var i = 0; i < fragmentos.length; i++) {
      if (!_vigente(turno)) return;
      if (i + 1 < fragmentos.length) unawaited(_motor.preparar(fragmentos[i + 1]));
      final resultado = await _motor.hablar(fragmentos[i], alEmpezar: () {
        if (_vigente(turno)) _cambiar(EstadoEscucha.hablando);
      });
      if (!_vigente(turno)) return;
      if (resultado != ResultadoVoz.termino) break;
    }
    if (_vigente(turno)) _callar();
  }

  void _callar() {
    _clave = null;
    _cambiar(EstadoEscucha.callada);
  }

  void _cambiar(EstadoEscucha nuevo) {
    if (_desechado || _estado == nuevo) return;
    _estado = nuevo;
    notifyListeners();
  }

  @override
  void dispose() {
    _desechado = true;
    _turno++;
    _ciclo.dispose();
    unawaited(_motor.detener());
    // El modelo de las voces naturales ocupa memoria: se suelta al salir de la pantalla.
    unawaited(_motor.soltar());
    super.dispose();
  }
}
