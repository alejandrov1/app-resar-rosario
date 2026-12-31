import 'dart:async';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/screens/configuracion_screen.dart';
import 'package:app_resar_rosario/screens/licencia_voces_screen.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/boton_destructivo.dart';
import 'package:flutter/material.dart';
import 'package:app_resar_rosario/widgets/titulo_seccion.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';
import '../support/servicios_falsos.dart';
import '../support/voz_natural_falsa.dart';

/// Un motor cuyas voces del teléfono tardan en leerse hasta que la prueba las suelta.
class _MotorLento extends MotorVozFalso {
  final Completer<List<VozDisponible>> lectura = Completer<List<VozDisponible>>();

  @override
  Future<List<VozDisponible>> vocesEnEspanol() => lectura.future;
}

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

  testWidgets('en un teléfono de 360 dp el contenido no toca las orillas y en una tableta sigue centrado',
      (tester) async {
    final preferencias = await preferenciasDePrueba();
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: preferencias));
    final tarjeta = tester.getRect(find.byType(Card).first);
    expect(tarjeta.left, greaterThanOrEqualTo(AppTokens.espacioM));
    expect(360 - tarjeta.right, greaterThanOrEqualTo(AppTokens.espacioM));
    expect(tester.getRect(find.text('Texto')).left, greaterThanOrEqualTo(AppTokens.espacioM));

    tester.view.physicalSize = const Size(1000, 800);
    await tester.pumpAndSettle();
    final centrada = tester.getRect(find.byType(Card).first);
    expect(centrada.left, closeTo(1000 - centrada.right, 0.5));
    expect(centrada.width, lessThanOrEqualTo(AppTokens.anchoMaximo));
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
    await tester.tap(find.widgetWithText(BotonDestructivo, 'Restablecer'));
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
      // La tarjeta trae ahora el bloque de descarga: el botón queda más abajo y hay que desplazar hasta él.
      await tester.scrollUntilVisible(find.text('Restablecer configuración'), 200, scrollable: find.byType(Scrollable).first);
      await tocar(tester, find.text('Restablecer configuración'));
      await tester.tap(find.widgetWithText(BotonDestructivo, 'Restablecer'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, isNull);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.normal);
      // La lista es perezosa: se vuelve a la tarjeta de la voz para leer la opción marcada.
      await tester.scrollUntilVisible(find.byType(RadioGroup<String>), -200, scrollable: find.byType(Scrollable).first);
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

  group('Voces naturales', () {
    Future<({MotorVozFalso motor, PreferencesService preferencias, DescargaVocesFalsa descarga})> abrir(
      WidgetTester tester, {
      EstadoDescarga estado = EstadoDescarga.noDescargadas,
      ErrorDescarga? error,
      int bytesListos = 0,
      Map<String, Object> guardado = const {},
    }) async {
      final descarga = DescargaVocesFalsa(estado: estado, error: error, bytesListos: bytesListos);
      final motor = MotorVozFalso();
      if (estado == EstadoDescarga.listas) motor.voces = [...vocesNaturales, ...motor.voces];
      final preferencias = await preferenciasDePrueba(guardado);
      await tester.pumpWidget(envolver(
        const ConfiguracionScreen(),
        preferencias: preferencias,
        servicios: serviciosDePrueba(voz: motor, descargaVoces: descarga),
      ));
      await tester.pumpAndSettle();
      return (motor: motor, preferencias: preferencias, descarga: descarga);
    }

    Future<void> verTexto(WidgetTester tester, String texto) async {
      await tester.scrollUntilVisible(find.text(texto), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }

    testWidgets('sin descargar ofrece la descarga con su peso y dice que son generadas', (tester) async {
      await abrir(tester);
      await verTexto(tester, 'Descargar voces con IA');
      expect(
        find.text(
          'Creadas con inteligencia artificial, suenan más naturales. '
          'Se descargan una vez (145 MB) y funcionan sin internet.',
        ),
        findsOneWidget,
      );
      await verTexto(tester, 'La del teléfono');
      expect(find.text('Voces del teléfono'), findsOneWidget);
    });

    testWidgets('el título dice que son voces con IA, antes y después de descargarlas', (tester) async {
      for (final estado in [EstadoDescarga.noDescargadas, EstadoDescarga.listas]) {
        final semantica = tester.ensureSemantics();
        try {
          await abrir(tester, estado: estado);
          await verTexto(tester, 'Voces con IA');
          expect(find.text('Voces con IA'), findsOneWidget, reason: '$estado');
          expect(find.byIcon(Icons.auto_awesome), findsOneWidget, reason: '$estado');
          expect(
            tester.getSemantics(find.text('Voces con IA')),
            isSemantics(label: 'Voces con inteligencia artificial', isHeader: true),
            reason: 'el lector de pantalla no deletrea "IA" ni lee el ícono',
          );
          expect(find.textContaining('oces naturales'), findsNothing, reason: '$estado');
        } finally {
          semantica.dispose();
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Descargar pide confirmar y solo con Descargar empieza a bajar', (tester) async {
      final d = await abrir(tester);
      await verTexto(tester, 'Descargar voces con IA');
      await tester.tap(find.text('Descargar voces con IA'));
      await tester.pumpAndSettle();
      expect(
        find.text('Se descargarán 145 MB. Mejor con Wi-Fi, para no gastar tus datos. Después funcionan sin internet.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(d.descarga.descargas, 0);
      await tester.tap(find.text('Descargar voces con IA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descargar'));
      await tester.pump();
      expect(d.descarga.descargas, 1);
    });

    testWidgets('mientras descarga muestra cuánto lleva y se puede cancelar', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.descargando, bytesListos: 54000000);
      await verTexto(tester, 'Cancelar descarga');
      expect(find.text('Descargando: 54 de 145 MB'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Cancelar descarga'));
      await tester.pumpAndSettle();
      expect(d.descarga.cancelaciones, 1);
    });

    testWidgets('si falla dice por qué y Reintentar vuelve a bajar', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.error, error: ErrorDescarga.sinEspacio);
      await verTexto(tester, 'Reintentar');
      expect(find.text('No hay espacio suficiente en el teléfono. Se necesitan 145 MB.'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(d.descarga.descargas, 1);
    });

    testWidgets('al terminar avisa que quedó Mujer 1 y muestra las voces naturales', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.descargando);
      d.motor.voces = [...vocesNaturales, ...d.motor.voces];
      d.descarga.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Listo. Ahora reza con la voz Mujer 1. Toca otra voz para cambiarla.'), findsOneWidget);
      await verTexto(tester, 'Mujer 1');
      expect(find.text('Mujer 1'), findsOneWidget);
    });

    testWidgets('con las voces descargadas, el primer cuadro ya muestra las naturales aunque el teléfono tarde', (tester) async {
      final motor = _MotorLento();
      await tester.pumpWidget(envolver(
        const ConfiguracionScreen(),
        preferencias: await preferenciasDePrueba(),
        servicios: serviciosDePrueba(voz: motor, descargaVoces: DescargaVocesFalsa(estado: EstadoDescarga.listas)),
      ));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Mujer 1'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Mujer 1'), findsOneWidget);
      expect(find.text('Descargar voces con IA'), findsNothing);
      expect(find.text('Voces del teléfono'), findsNothing);
      motor.lectura.complete([...vocesNaturales, ...motor.voces]);
      await tester.pumpAndSettle();
      expect(find.text('Mujer 1'), findsOneWidget);
    });

    testWidgets('descargadas: las 10 en su sección, la nota discreta y las del teléfono plegadas', (tester) async {
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      for (final nombre in ['Mujer 1', 'Mujer 5', 'Hombre 1', 'Hombre 5']) {
        await verTexto(tester, nombre);
        expect(find.text(nombre), findsOneWidget);
      }
      await verTexto(tester, 'Creadas con inteligencia artificial.');
      expect(
        tester.getSize(find.text('Creadas con inteligencia artificial.')).height,
        lessThan(tester.getSize(find.text('Hombre 5')).height),
        reason: 'la nota va en letra más chica',
      );
      await verTexto(tester, 'Ver voces del teléfono (3)');
      expect(find.text('La del teléfono'), findsNothing);
      await tester.tap(find.text('Ver voces del teléfono (3)'));
      await tester.pumpAndSettle();
      await verTexto(tester, 'La del teléfono');
      expect(find.text('La del teléfono'), findsOneWidget);
    });

    testWidgets('sin voces naturales, la leyenda del teléfono sale al final de sus voces', (tester) async {
      await abrir(tester);
      await verTexto(tester, 'Vienen instaladas en tu teléfono.');
      expect(find.text('Vienen instaladas en tu teléfono.'), findsOneWidget);
      final leyenda = tester.getTopLeft(find.text('Vienen instaladas en tu teléfono.')).dy;
      expect(leyenda, greaterThanOrEqualTo(tester.getBottomLeft(find.byType(RadioListTile<String>).last).dy));
    });

    testWidgets('con voces naturales, la leyenda sale al abrir las voces del teléfono, con el estilo de la nota', (tester) async {
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      expect(find.text('Vienen instaladas en tu teléfono.'), findsNothing);
      await verTexto(tester, 'Ver voces del teléfono (3)');
      await tester.tap(find.text('Ver voces del teléfono (3)'));
      await tester.pumpAndSettle();
      await verTexto(tester, 'Vienen instaladas en tu teléfono.');
      final leyenda = tester.widget<Text>(find.text('Vienen instaladas en tu teléfono.'));
      final nota = tester.widget<Text>(find.text('Creadas con inteligencia artificial.'));
      expect(leyenda.style?.fontSize, nota.style?.fontSize);
      expect(leyenda.style?.color, nota.style?.color);
      expect(leyenda.style?.color, isNotNull);
      expect(
        tester.getTopLeft(find.text('Vienen instaladas en tu teléfono.')).dx,
        tester.getTopLeft(find.text('Creadas con inteligencia artificial.')).dx,
        reason: 'alineada a la izquierda, como la nota de las naturales',
      );
    });

    testWidgets('el lector de pantalla lee cada leyenda en su lugar', (tester) async {
      final semantica = tester.ensureSemantics();
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      await verTexto(tester, 'Ver voces del teléfono (3)');
      await tester.tap(find.text('Ver voces del teléfono (3)'));
      await tester.pumpAndSettle();
      await verTexto(tester, 'Vienen instaladas en tu teléfono.');
      expect(
        tester.getSemantics(find.text('Vienen instaladas en tu teléfono.')).label,
        'Vienen instaladas en tu teléfono.',
      );
      await verTexto(tester, 'Creadas con inteligencia artificial.');
      expect(tester.getSemantics(find.text('Creadas con inteligencia artificial.')).label, 'Creadas con inteligencia artificial.');
      semantica.dispose();
    });

    testWidgets('sin voz en español no sale la leyenda', (tester) async {
      final motor = MotorVozFalso()..voces = const [];
      await tester.pumpWidget(envolver(
        const ConfiguracionScreen(),
        preferencias: await preferenciasDePrueba(),
        servicios: serviciosDePrueba(voz: motor, descargaVoces: DescargaVocesFalsa()),
      ));
      await tester.pumpAndSettle();
      await verTexto(tester, avisoSinVozEnEspanol);
      expect(find.text('Vienen instaladas en tu teléfono.'), findsNothing);
    });

    testWidgets('si la voz elegida es del teléfono, sus voces se ven abiertas', (tester) async {
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'es-mx-x-voz1-local|es-MX'});
      await verTexto(tester, 'Voz 1');
      expect(find.text('Voz 1'), findsOneWidget);
    });

    testWidgets('elegir una voz natural la guarda y Escuchar dice la muestra con ella', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.listas);
      await verTexto(tester, 'Hombre 2');
      await tester.tap(find.text('Hombre 2'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, (nombre: 'natural-hombre-2', idioma: 'es'));
      final semantica = tester.ensureSemantics();
      try {
        tester.semantics.tap(find.semantics.byLabel('Escuchar Hombre 2'));
        await tester.pumpAndSettle();
        expect(d.motor.usadas.last, vocesNaturales[6]);
        expect(d.motor.dichos.last, muestraDeVoz);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('Borrar pide confirmar, borra y la voz pasa a la del teléfono', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      await verTexto(tester, 'Borrar voces con IA');
      await tester.tap(find.text('Borrar voces con IA'));
      await tester.pumpAndSettle();
      expect(find.text('Se liberarán 145 MB. Podrás descargarlas otra vez.'), findsOneWidget);
      await tester.tap(find.widgetWithText(BotonDestructivo, 'Borrar'));
      await tester.pumpAndSettle();
      expect(d.descarga.borrados, 1);
      expect(d.motor.soltadas, greaterThanOrEqualTo(1));
      expect(d.preferencias.voz, isNull);
    });

    testWidgets('restablecer con las voces descargadas deja Mujer 1 y Normal', (tester) async {
      final d = await abrir(
        tester,
        estado: EstadoDescarga.listas,
        guardado: {'pref_voz': 'natural-hombre-3|es', 'pref_voz_velocidad': 'lenta'},
      );
      await verTexto(tester, 'Restablecer configuración');
      await tocar(tester, find.text('Restablecer configuración'));
      await tester.tap(find.widgetWithText(BotonDestructivo, 'Restablecer'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, vozNaturalPorOmision.clave);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.normal);
    });

    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      final d = await abrir(tester);
      d.motor.avisosDePrueba.add('La voz con IA no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      // El aviso llega en un cuadro y el mensaje se construye en el siguiente.
      await tester.pump();
      expect(find.text('La voz con IA no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });
  });

  group('Acerca de', () {
    const resumen = 'Tus oraciones, rosarios, recordatorios y preferencias se guardan en este teléfono, y también en '
        'la copia de seguridad del teléfono si la tienes activada. La app no pide cuentas ni muestra anuncios. Usa '
        'internet para descargar las voces con IA, solo cuando tú lo pides. La lectura con la cámara envía a '
        'Google datos técnicos de diagnóstico y estadísticas de uso, nunca tus fotos ni tus textos.';
    const lineaLicencia = 'Al descargarlas aceptas su licencia de uso, que prohíbe usarlas para engañar, suplantar a '
        'otras personas o causar daño.';

    /// Baja hasta el final de la lista, donde "Licencias" queda a la vista y se puede tocar.
    Future<void> irALicencias(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.text('Restablecer configuración'), 200);
      await tester.pumpAndSettle();
    }

    Future<void> abrir(WidgetTester tester, [Map<String, Object> guardado = const {}]) async {
      final preferencias = await preferenciasDePrueba(guardado);
      await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: preferencias));
      await tester.pumpAndSettle();
    }

    testWidgets('"Acerca de" muestra la versión y el resumen de privacidad', (tester) async {
      await abrir(tester);
      await tester.scrollUntilVisible(find.text('Licencias'), 200);
      expect(find.text('Acerca de'), findsOneWidget);
      expect(find.text('Santo Rosario'), findsOneWidget);
      expect(find.text('Versión 1.0.0'), findsOneWidget);
      expect(find.text(resumen), findsOneWidget);
    });

    testWidgets('"Licencias" abre la página de licencias', (tester) async {
      await abrir(tester);
      await irALicencias(tester);
      await tester.tap(find.text('Licencias'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });

    testWidgets('el diálogo de descarga menciona la licencia y deja leerla', (tester) async {
      await abrir(tester);
      await tester.scrollUntilVisible(find.text('Descargar voces con IA'), 200);
      await tocar(tester, find.text('Descargar voces con IA'));
      expect(find.text(lineaLicencia), findsOneWidget);
      await tocar(tester, find.text('Leer la licencia'));
      expect(find.byType(LicenciaVocesScreen), findsOneWidget);
      expect(find.textContaining('Use Restrictions'), findsWidgets);
    });

    testWidgets('con letra al 200 % "Acerca de" y el diálogo no se desbordan', (tester) async {
      await abrir(tester, {'pref_text_scale': 2.0});
      await irALicencias(tester);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Descargar voces con IA'), -200);
      await tocar(tester, find.text('Descargar voces con IA'));
      expect(find.text(lineaLicencia), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
