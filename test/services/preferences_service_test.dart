import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('valores por defecto', () async {
    final p = await preferenciasDePrueba();
    expect(p.textScaleFactor, 1.0);
    expect(p.useHighContrast, isFalse);
    expect(p.useLargeButtons, isFalse);
    expect(p.themeMode, ThemeMode.system);
  });

  test('los cambios se guardan y se recuperan al volver a abrir la app', () async {
    final p = await preferenciasDePrueba();
    p
      ..updateTextScaleFactor(1.5)
      ..toggleHighContrast()
      ..toggleLargeButtons()
      ..updateThemeMode(ThemeMode.dark);

    final reabierta = PreferencesService(await SharedPreferences.getInstance());
    expect(reabierta.textScaleFactor, 1.5);
    expect(reabierta.useHighContrast, isTrue);
    expect(reabierta.useLargeButtons, isTrue);
    expect(reabierta.themeMode, ThemeMode.dark);
  });

  test('ignora tamaños de texto fuera de rango', () async {
    final p = await preferenciasDePrueba();
    p.updateTextScaleFactor(1.4);
    p.updateTextScaleFactor(0.5);
    p.updateTextScaleFactor(3.0);
    expect(p.textScaleFactor, 1.4);
  });

  test('si lo guardado está dañado usa los valores por defecto', () async {
    final p = await preferenciasDePrueba({'pref_text_scale': 9.0, 'pref_theme_mode': 7});
    expect(p.textScaleFactor, 1.0);
    expect(p.themeMode, ThemeMode.system);
  });

  test('restablecer borra lo guardado', () async {
    final p = await preferenciasDePrueba({'pref_large_buttons': true, 'pref_text_scale': 1.8});
    p.resetToDefaults();
    final reabierta = PreferencesService(await SharedPreferences.getInstance());
    expect(reabierta.useLargeButtons, isFalse);
    expect(reabierta.textScaleFactor, 1.0);
  });

  test('avisa a quien escucha en cada cambio', () async {
    final p = await preferenciasDePrueba();
    var avisos = 0;
    p.addListener(() => avisos++);
    p
      ..toggleHighContrast()
      ..updateThemeMode(ThemeMode.light);
    expect(avisos, 2);
  });

  group('voz para rezar', () {
    test('por omisión, la del teléfono a velocidad normal', () async {
      final p = await preferenciasDePrueba();
      expect(p.voz, isNull);
      expect(p.velocidadVoz, VelocidadVoz.normal);
    });

    test('la voz y la velocidad se guardan y se recuperan al volver a abrir la app', () async {
      final p = await preferenciasDePrueba();
      p
        ..elegirVoz(const VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'))
        ..cambiarVelocidadVoz(VelocidadVoz.lenta);
      final guardado = await SharedPreferences.getInstance();
      expect(guardado.getString('pref_voz'), 'es-mx-x-voz1-local|es-MX');
      expect(guardado.getString('pref_voz_velocidad'), 'lenta');
      final reabierta = PreferencesService(guardado);
      expect(reabierta.voz, (nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'));
      expect(reabierta.velocidadVoz, VelocidadVoz.lenta);
    });

    test('volver a la del teléfono borra la voz guardada', () async {
      final p = await preferenciasDePrueba({'pref_voz': 'es-mx-x-voz1-local|es-MX'});
      expect(p.voz, (nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'));
      p.elegirVoz(null);
      expect(p.voz, isNull);
      expect((await SharedPreferences.getInstance()).containsKey('pref_voz'), isFalse);
    });

    test('lo guardado dañado vuelve a la del teléfono y a la velocidad normal', () async {
      for (final guardado in <Map<String, Object>>[
        {'pref_voz': 7, 'pref_voz_velocidad': 'turbo'},
        {'pref_voz': 'sin-separador', 'pref_voz_velocidad': 3},
        {'pref_voz': '|es-MX'},
        {'pref_voz': 'es-mx-x-voz1-local|'},
      ]) {
        final p = await preferenciasDePrueba(guardado);
        expect(p.voz, isNull, reason: '$guardado');
        expect(p.velocidadVoz, VelocidadVoz.normal, reason: '$guardado');
      }
    });

    test('restablecer vuelve a la del teléfono y a la velocidad normal', () async {
      final p = await preferenciasDePrueba({'pref_voz': 'es-mx-x-voz1-local|es-MX', 'pref_voz_velocidad': 'rapida'});
      p.resetToDefaults();
      expect(p.voz, isNull);
      expect(p.velocidadVoz, VelocidadVoz.normal);
      final reabierta = PreferencesService(await SharedPreferences.getInstance());
      expect(reabierta.voz, isNull);
      expect(reabierta.velocidadVoz, VelocidadVoz.normal);
    });

    test('avisa a quien escucha al cambiar la voz o la velocidad', () async {
      final p = await preferenciasDePrueba();
      var avisos = 0;
      p.addListener(() => avisos++);
      p
        ..elegirVoz(null)
        ..cambiarVelocidadVoz(VelocidadVoz.rapida);
      expect(avisos, 2);
    });
    test('el aviso de las voces naturales se recuerda y restablecer no lo borra', () async {
      final preferencias = await preferenciasDePrueba();
      expect(preferencias.avisoVocesNaturalesVisto, isFalse);
      preferencias.marcarAvisoVocesNaturales();
      expect(preferencias.avisoVocesNaturalesVisto, isTrue);
      preferencias.resetToDefaults();
      expect(preferencias.avisoVocesNaturalesVisto, isTrue);
      final reabierta = await preferenciasDePrueba({'pref_aviso_voces_naturales': true});
      expect(reabierta.avisoVocesNaturalesVisto, isTrue);
    });
  });
}
