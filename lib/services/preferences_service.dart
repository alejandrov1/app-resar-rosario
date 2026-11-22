import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
        _avisoVocesNaturales = _prefs.get(_kAvisoVocesNaturales) == true;

  static const double minTextScale = 0.8;
  static const double maxTextScale = 2.0;

  static const String _kEscala = 'pref_text_scale';
  static const String _kContraste = 'pref_high_contrast';
  static const String _kBotones = 'pref_large_buttons';
  static const String _kTema = 'pref_theme_mode';
  static const String _kVoz = 'pref_voz';
  static const String _kVelocidadVoz = 'pref_voz_velocidad';
  static const String _kAvisoVocesNaturales = 'pref_aviso_voces_naturales';

  final SharedPreferences _prefs;
  double _textScaleFactor;
  bool _useHighContrast;
  bool _useLargeButtons;
  ThemeMode _themeMode;
  ({String nombre, String idioma})? _voz;
  VelocidadVoz _velocidadVoz;
  bool _avisoVocesNaturales;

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

  /// "nombre|idioma". Lo que no tenga esa forma se ignora: se usa la del teléfono.
  static ({String nombre, String idioma})? _leerVoz(SharedPreferences prefs) {
    final valor = prefs.get(_kVoz);
    if (valor is! String) return null;
    final separador = valor.lastIndexOf('|');
    if (separador <= 0 || separador == valor.length - 1) return null;
    return (nombre: valor.substring(0, separador), idioma: valor.substring(separador + 1));
  }

  static VelocidadVoz _leerVelocidad(SharedPreferences prefs) {
    final valor = prefs.get(_kVelocidadVoz);
    return (valor is String ? VelocidadVoz.values.asNameMap()[valor] : null) ?? VelocidadVoz.normal;
  }
}
