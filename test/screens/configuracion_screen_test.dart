import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/screens/configuracion_screen.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:app_resar_rosario/widgets/titulo_seccion.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cambiar tema, contraste y botones se refleja en las preferencias', (tester) async {
    final preferencias = await preferenciasDePrueba();
    await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: preferencias));

    await tester.tap(find.text('Alto contraste'));
    await tester.tap(find.text('Botones grandes'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Oscuro'), 200);
    await tester.tap(find.text('Oscuro'));
    await tester.pump();

    expect(preferencias.useHighContrast, isTrue);
    expect(preferencias.useLargeButtons, isTrue);
    expect(preferencias.themeMode, ThemeMode.dark);
  });

  testWidgets('restablecer pide confirmación y vuelve a los valores por defecto', (tester) async {
    final preferencias = await preferenciasDePrueba({'pref_large_buttons': true});
    await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: preferencias));

    await tester.scrollUntilVisible(find.text('Restablecer configuración'), 200);
    await tocar(tester, find.text('Restablecer configuración'));
    expect(
      find.text('El tamaño del texto, el contraste, los botones, el tema y la voz vuelven a sus valores iniciales.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Restablecer'));
    await tester.pumpAndSettle();

    expect(preferencias.useLargeButtons, isFalse);
    expect(find.text('Configuración restablecida'), findsOneWidget);
  });

  testWidgets('los grupos de ajustes tienen encabezados de sección y van en tarjetas', (tester) async {
    await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    expect(find.byType(TituloSeccion), findsAtLeastNWidgets(2));
    expect(find.ancestor(of: find.text('Alto contraste'), matching: find.byType(Card)), findsOneWidget);
  });
  group('Voz para rezar', () {
    String marcada(WidgetTester tester) => tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue!;

    Future<({MotorVozFalso motor, PreferencesService preferencias})> abrir(
      WidgetTester tester, {
      Map<String, Object> guardado = const {},
      List<VozDisponible>? voces,
    }) async {
      final motor = MotorVozFalso();
      if (voces != null) motor.voces = voces;
      final preferencias = await preferenciasDePrueba(guardado);
      await tester.pumpWidget(
        envolver(const ConfiguracionScreen(), preferencias: preferencias, servicios: serviciosDePrueba(voz: motor)),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Voz para rezar'), 200);
      await tester.pumpAndSettle();
      return (motor: motor, preferencias: preferencias);
    }

    testWidgets('lista las voces en español con su región y marca la del teléfono', (tester) async {
      await abrir(tester);
      expect(find.text('La del teléfono'), findsOneWidget);
      expect(find.text('Voz 1'), findsOneWidget);
      expect(find.text('Español de México'), findsOneWidget);
      expect(find.text('Femenina'), findsOneWidget);
      expect(find.text('Español de España'), findsOneWidget);
      expect(find.text('Escuchar'), findsNWidgets(3));
      expect(marcada(tester), '');
    });

    testWidgets('elegir una voz la guarda y la marca', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Voz 1'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, d.motor.voces[0].clave);
      expect(marcada(tester), 'es-mx-x-voz1-local|es-MX');
      await tester.tap(find.text('La del teléfono'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, isNull);
    });

    testWidgets('Escuchar dice la muestra con esa voz y la velocidad guardada', (tester) async {
      final d = await abrir(tester, guardado: {'pref_voz_velocidad': 'lenta'});
      await tester.tap(find.text('Escuchar').at(2)); // la de "Femenina"
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, d.motor.voces[1]);
      expect(d.motor.velocidades.last, VelocidadVoz.lenta);
      expect(d.motor.dichos.last, 'Dios te salve, María, llena eres de gracia.');
      await tester.tap(find.text('Escuchar').first); // la del teléfono
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, isNull);
      expect(d.preferencias.voz, isNull, reason: 'escuchar no elige la voz');
    });

    testWidgets('cada Escuchar le dice al lector de pantalla de qué voz es', (tester) async {
      final semantica = tester.ensureSemantics();
      try {
        final d = await abrir(tester);
        expect(find.bySemanticsLabel('Escuchar La del teléfono'), findsOneWidget);
        expect(find.bySemanticsLabel('Escuchar Voz 1'), findsOneWidget);
        expect(find.bySemanticsLabel('Escuchar Femenina'), findsOneWidget);
        tester.semantics.tap(find.semantics.byLabel('Escuchar Voz 1'));
        await tester.pumpAndSettle();
        expect(d.motor.usadas.last, d.motor.voces[0]);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('una voz guardada que ya no está en el teléfono marca la del teléfono', (tester) async {
      await abrir(tester, guardado: {'pref_voz': 'ya-no-existe|es-AR'});
      expect(marcada(tester), '');
    });

    testWidgets('sin voces en español lo explica', (tester) async {
      await abrir(tester, voces: const []);
      expect(find.text(avisoSinVozEnEspanol), findsOneWidget);
      expect(find.text('Escuchar'), findsNothing);
      expect(find.text('La del teléfono'), findsNothing);
    });

    testWidgets('restablecer vuelve a la del teléfono y a la velocidad normal', (tester) async {
      final d = await abrir(tester, guardado: {'pref_voz': 'es-mx-x-voz1-local|es-MX', 'pref_voz_velocidad': 'rapida'});
      expect(marcada(tester), 'es-mx-x-voz1-local|es-MX');
      await tocar(tester, find.text('Restablecer configuración'));
      await tester.tap(find.text('Restablecer'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, isNull);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.normal);
      expect(marcada(tester), '');
    });

    testWidgets('al salir de Configuración calla la muestra', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      expect(d.motor.hablando, isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(d.motor.hablando, isFalse);
    });

    testWidgets('Escuchar va junto al nombre y, con letra grande, debajo', (tester) async {
      await abrir(tester);
      expect(tester.getRect(find.text('Escuchar').at(1)).left, greaterThan(tester.getRect(find.text('Voz 1')).right));

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Voz 1'), 200);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Escuchar').at(1)).top, greaterThan(tester.getRect(find.text('Voz 1')).bottom));
    });

    testWidgets('Escuchar cambia a Detener mientras suena y Detener la calla', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').at(1)); // la de "Voz 1"
      await tester.pumpAndSettle();
      expect(find.text('Detener'), findsOneWidget);
      expect(find.text('Escuchar'), findsNWidgets(2));
      expect(d.motor.hablando, isTrue);
      await tester.tap(find.text('Detener'));
      await tester.pumpAndSettle();
      expect(d.motor.hablando, isFalse);
      expect(find.text('Detener'), findsNothing);
      expect(find.text('Escuchar'), findsNWidgets(3));
    });

    testWidgets('al terminar la muestra vuelve a decir Escuchar', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      d.motor.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Detener'), findsNothing);
      expect(find.text('Escuchar'), findsNWidgets(3));
    });

    testWidgets('Escuchar en otra voz calla la anterior y suena la nueva', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').at(1)); // "Voz 1"
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuchar').at(1)); // ahora es la de "Femenina"
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, d.motor.voces[1]);
      expect(find.text('Detener'), findsOneWidget);
    });

    testWidgets('mientras se prepara la voz gira un indicador en lugar del ícono', (tester) async {
      final d = await abrir(tester);
      d.motor.empiezaAlHablar = false;
      await tester.tap(find.text('Escuchar').first);
      await tester.pump();
      await tester.pump();
      expect(find.text('Detener'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      d.motor.empezar();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.stop), findsOneWidget);
    });

    testWidgets('el lector de pantalla oye Detener y de qué voz es', (tester) async {
      final semantica = tester.ensureSemantics();
      try {
        await abrir(tester);
        tester.semantics.tap(find.semantics.byLabel('Escuchar Voz 1'));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Detener Voz 1'), findsOneWidget);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('la velocidad se elige en la tarjeta y Escuchar la usa', (tester) async {
      final d = await abrir(tester);
      await tester.scrollUntilVisible(find.text('Lenta'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lenta'));
      await tester.pumpAndSettle();
      expect(d.preferencias.velocidadVoz, VelocidadVoz.lenta);
      await tester.scrollUntilVisible(find.text('La del teléfono'), -200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      expect(d.motor.velocidades.last, VelocidadVoz.lenta);
    });
  });
}
