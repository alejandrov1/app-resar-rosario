import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/consejos.dart';
import '../models/voz.dart';

/// Preferencias de accesibilidad, apariencia y voz, guardadas en el teléfono.
class PreferencesService extends ChangeNotifier {
  PreferencesService(this._prefs)
      : _textScaleFactor = _leerEscala(_prefs),
        _useHighContrast = _prefs.getBool(_kContraste) ?? false,
        _useLargeButtons = _prefs.getBool(_kBotones) ?? false,
        _themeMode = _leerTema(_prefs),
        _voz = _leerVoz(_prefs),
        _velocidadVoz = _leerVelocidad(_prefs),
        _avisoVocesNaturales = _prefs.get(_kAvisoVocesNaturales) == true,
        _guiaVista = _prefs.get(_kGuiaVista) == true,
        _consejosVistos = _leerConsejosVistos(_prefs),
        _recorridoVisto = _prefs.get(_kRecorridoVisto) == true,
        _rosarioDeInicio = _leerRosarioDeInicio(_prefs);

  static const double minTextScale = 0.8;
  static const double maxTextScale = 2.0;

  static const String _kEscala = 'pref_text_scale';
  static const String _kContraste = 'pref_high_contrast';
  static const String _kBotones = 'pref_large_buttons';
  static const String _kTema = 'pref_theme_mode';
  static const String _kVoz = 'pref_voz';
  static const String _kVelocidadVoz = 'pref_voz_velocidad';
  static const String _kAvisoVocesNaturales = 'pref_aviso_voces_naturales';
  static const String _kGuiaVista = 'pref_guia_vista';
  static const String _kConsejosVistos = 'pref_consejos_vistos';
  static const String _kRecorridoVisto = 'pref_recorrido_visto';
  static const String _kRosarioDeInicio = 'pref_rosario_inicio';

  final SharedPreferences _prefs;
  double _textScaleFactor;
  bool _useHighContrast;
  bool _useLargeButtons;
  ThemeMode _themeMode;
  ({String nombre, String idioma})? _voz;
  VelocidadVoz _velocidadVoz;
  bool _avisoVocesNaturales;
  bool _guiaVista;
  Set<Consejo> _consejosVistos;
  bool _recorridoVisto;
  String? _rosarioDeInicio;

  double get textScaleFactor => _textScaleFactor;
  bool get useHighContrast => _useHighContrast;
  bool get useLargeButtons => _useLargeButtons;
  ThemeMode get themeMode => _themeMode;

  /// La voz elegida para rezar; `null` es "La del teléfono".
  ({String nombre, String idioma})? get voz => _voz;

  VelocidadVoz get velocidadVoz => _velocidadVoz;

  /// Con `null`, vuelve a "La del teléfono".
  void elegirVoz(VozDisponible? voz) {
    _voz = voz?.clave;
    if (voz == null) {
      unawaited(_prefs.remove(_kVoz));
    } else {
      unawaited(_prefs.setString(_kVoz, '${voz.nombre}|${voz.idioma}'));
    }
    notifyListeners();
  }

  void cambiarVelocidadVoz(VelocidadVoz velocidad) {
    _velocidadVoz = velocidad;
    unawaited(_prefs.setString(_kVelocidadVoz, velocidad.name));
    notifyListeners();
  }

  /// Si ya se mostró el aviso de las voces naturales al tocar la bocina. "Restablecer configuración" no lo borra.
  bool get avisoVocesNaturalesVisto => _avisoVocesNaturales;

  void marcarAvisoVocesNaturales() {
    if (_avisoVocesNaturales) return;
    _avisoVocesNaturales = true;
    unawaited(_prefs.setBool(_kAvisoVocesNaturales, true));
    notifyListeners();
  }

  /// Si el recorrido guiado ya salió, aunque no se terminara. "Restablecer configuración" no lo borra.
  bool get recorridoVisto => _recorridoVisto;

  void marcarRecorridoVisto() {
    if (_recorridoVisto) return;
    _recorridoVisto = true;
    unawaited(_prefs.setBool(_kRecorridoVisto, true));
    notifyListeners();
  }

  /// Si ya se vio la bienvenida (con Empezar o cerrada con Atrás). "Restablecer configuración" no lo borra.
  bool get guiaVista => _guiaVista;

  void marcarGuiaVista() {
    if (_guiaVista) return;
    _guiaVista = true;
    unawaited(_prefs.setBool(_kGuiaVista, true));
    notifyListeners();
  }

  /// Los consejos en pantalla que ya salieron. "Restablecer configuración" no los borra.
  Set<Consejo> get consejosVistos => Set.unmodifiable(_consejosVistos);

  void marcarConsejoVisto(Consejo consejo) {
    if (_consejosVistos.contains(consejo)) return;
    _consejosVistos = {..._consejosVistos, consejo};
    unawaited(_prefs.setStringList(_kConsejosVistos, [for (final c in _consejosVistos) c.id]));
    notifyListeners();
  }

  /// Los consejos vuelven a salir, desde el primero.
  void olvidarConsejos() {
    _consejosVistos = const {};
    unawaited(_prefs.remove(_kConsejosVistos));
    notifyListeners();
  }

  /// El id del rosario que empieza con «Comenzar a Rezar»; `null` es el tradicional. "Restablecer configuración" no
  /// lo cambia: es una elección sobre qué se reza, no una preferencia de pantalla.
  String? get rosarioDeInicio => _rosarioDeInicio;

  /// Con `null`, vuelve al tradicional.
  void elegirRosarioDeInicio(String? id) {
    if (id == _rosarioDeInicio) return;
    _rosarioDeInicio = id;
    if (id == null) {
      unawaited(_prefs.remove(_kRosarioDeInicio));
    } else {
      unawaited(_prefs.setString(_kRosarioDeInicio, id));
    }
    notifyListeners();
  }

  void updateTextScaleFactor(double factor) {
    if (factor < minTextScale || factor > maxTextScale) return;
    _textScaleFactor = factor;
    unawaited(_prefs.setDouble(_kEscala, factor));
    notifyListeners();
  }

  void toggleHighContrast() {
    _useHighContrast = !_useHighContrast;
    unawaited(_prefs.setBool(_kContraste, _useHighContrast));
    notifyListeners();
  }

  void toggleLargeButtons() {
    _useLargeButtons = !_useLargeButtons;
    unawaited(_prefs.setBool(_kBotones, _useLargeButtons));
    notifyListeners();
  }

  void updateThemeMode(ThemeMode mode) {
    _themeMode = mode;
    unawaited(_prefs.setInt(_kTema, mode.index));
    notifyListeners();
  }

  void resetToDefaults() {
    _textScaleFactor = 1.0;
    _useHighContrast = false;
    _useLargeButtons = false;
    _themeMode = ThemeMode.system;
    _voz = null;
    _velocidadVoz = VelocidadVoz.normal;
    for (final clave in [_kEscala, _kContraste, _kBotones, _kTema, _kVoz, _kVelocidadVoz]) {
      unawaited(_prefs.remove(clave));
    }
    notifyListeners();
  }

  static double _leerEscala(SharedPreferences prefs) {
    final valor = prefs.getDouble(_kEscala) ?? 1.0;
    return valor < minTextScale || valor > maxTextScale ? 1.0 : valor;
  }

  static ThemeMode _leerTema(SharedPreferences prefs) {
    final indice = prefs.getInt(_kTema);
    if (indice == null || indice < 0 || indice >= ThemeMode.values.length) {
      return ThemeMode.system;
    }
    return ThemeMode.values[indice];
  }

  /// Lo que no sea una lista, o un id que esta versión no conoce, se ignora.
  static Set<Consejo> _leerConsejosVistos(SharedPreferences prefs) {
    final valor = prefs.get(_kConsejosVistos);
    if (valor is! List) return const {};
    return {for (final id in valor.whereType<String>()) ?Consejo.deId(id)};
  }

  /// "nombre|idioma". Lo que no tenga esa forma se ignora: se usa la del teléfono.
  static ({String nombre, String idioma})? _leerVoz(SharedPreferences prefs) {
    final valor = prefs.get(_kVoz);
    if (valor is! String) return null;
    final separador = valor.lastIndexOf('|');
    if (separador <= 0 || separador == valor.length - 1) return null;
    return (nombre: valor.substring(0, separador), idioma: valor.substring(separador + 1));
  }

  /// Lo que no sea un texto con algo escrito se ignora: empieza el tradicional.
  static String? _leerRosarioDeInicio(SharedPreferences prefs) {
    final valor = prefs.get(_kRosarioDeInicio);
    return valor is String && valor.isNotEmpty ? valor : null;
  }

  static VelocidadVoz _leerVelocidad(SharedPreferences prefs) {
    final valor = prefs.get(_kVelocidadVoz);
    return (valor is String ? VelocidadVoz.values.asNameMap()[valor] : null) ?? VelocidadVoz.normal;
  }
}
