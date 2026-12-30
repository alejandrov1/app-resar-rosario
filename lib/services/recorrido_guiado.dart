import 'dart:async';

import 'package:flutter/widgets.dart';

import '../logic/recorrido.dart';
import '../logic/rosario_session.dart';
import 'preferences_service.dart';

/// En qué paso va el recorrido guiado. Lleva la app a la pantalla de cada paso; lo que se ve lo dibuja `CapaRecorrido`.
///
/// No guarda, programa ni enciende nada: solo abre pantallas y mueve un rezo de prueba, que al salir se descarta.
class RecorridoGuiado extends ChangeNotifier {
  RecorridoGuiado({
    required PreferencesService preferencias,
    required RosarioSession sesion,
    required GlobalKey<NavigatorState> navegador,
    required Map<LugarRecorrido, Route<void> Function()> pantallas,
  })  : _preferencias = preferencias,
        _sesion = sesion,
        _navegador = navegador,
        _pantallas = pantallas;

  /// Lo que tarda en aceptar otro avance: el segundo toque de un doble toque no se salta un paso.
  static const Duration pausa = Duration(milliseconds: 400);

  final PreferencesService _preferencias;
  final RosarioSession _sesion;
  final GlobalKey<NavigatorState> _navegador;

  /// Las pantallas que se abren encima de Inicio.
  final Map<LugarRecorrido, Route<void> Function()> _pantallas;

  final Map<PasoRecorrido, BuildContext> _anclas = {};
  PasoRecorrido? _paso;
  LugarRecorrido _lugar = LugarRecorrido.inicio;
  Timer? _pausa;

  /// `null` si no hay recorrido.
  PasoRecorrido? get paso => _paso;
  bool get activo => _paso != null;

  /// Queda visto desde este momento: cerrar la app a la mitad no lo repite.
  void empezar({bool conSaludo = true}) {
    if (activo) return;
    _preferencias.marcarRecorridoVisto();
    _lugar = LugarRecorrido.inicio;
    _irA(conSaludo ? PasoRecorrido.saludo : PasoRecorrido.values[1]);
  }

  void siguiente() {
    final actual = _paso;
    if (actual == null || _pausa != null) return;
    if (actual == PasoRecorrido.fin) return saltar();
    _irA(PasoRecorrido.values[actual.index + 1]);
  }

  /// En el saludo y en el primer paso no hay a dónde regresar: se cierra.
  void anterior() {
    final actual = _paso;
    if (actual == null || _pausa != null) return;
    if (actual.index <= 1) return saltar();
    _irA(PasoRecorrido.values[actual.index - 1]);
  }

  /// Termina el recorrido y deja la app en Inicio. Nunca espera.
  void saltar() {
    if (!activo) return;
    _paso = null;
    _soltarPausa();
    _llevarA(PasoRecorrido.saludo);
    notifyListeners();
  }

  void _irA(PasoRecorrido paso) {
    _paso = paso;
    _soltarPausa();
    _pausa = Timer(pausa, _soltarPausa);
    _llevarA(paso);
    notifyListeners();
  }

  void _soltarPausa() {
    _pausa?.cancel();
    _pausa = null;
  }

  /// Deja la app como la pide [paso], venga de donde venga: así avanzar, regresar y saltar usan el mismo camino.
  void _llevarA(PasoRecorrido paso) {
    if (paso.lugar != _lugar) {
      _lugar = paso.lugar;
      final pantalla = _pantallas[paso.lugar];
      if (pantalla == null) {
        _navegador.currentState?.popUntil((ruta) => ruta.isFirst);
      } else {
        _navegador.currentState?.pushAndRemoveUntil(pantalla(), (ruta) => ruta.isFirst);
      }
    }
    if (paso.lugar != LugarRecorrido.rezo) {
      if (!_sesion.enInicio) _sesion.reiniciar();
      return;
    }
    // Siempre el tradicional, aunque Inicio tenga elegido otro.
    if (_sesion.enInicio) _sesion.comenzar();
    while (_sesion.indice < paso.indiceRezo) {
      _sesion.siguiente();
    }
    while (_sesion.indice > paso.indiceRezo) {
      _sesion.anterior();
    }
  }

  /// El control de [paso] que está ahora en pantalla.
  BuildContext? anclaDe(PasoRecorrido paso) => _anclas[paso];

  void registrar(PasoRecorrido paso, BuildContext ancla) => _anclas[paso] = ancla;

  void soltar(PasoRecorrido paso, BuildContext ancla) {
    if (_anclas[paso] == ancla) _anclas.remove(paso);
  }

  @override
  void dispose() {
    _pausa?.cancel();
    super.dispose();
  }
}
