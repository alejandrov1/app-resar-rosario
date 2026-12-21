import 'package:app_resar_rosario/screens/guia_screen.dart';
import 'package:app_resar_rosario/screens/inicio_screen.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

/// Los siete pasos, con los textos exactos del diseño.
const _pasos = [
  (
    'Bienvenido a Santo Rosario',
    'Te mostramos en un minuto cómo usar la app. Puedes saltar esta guía cuando quieras y volver a verla desde el '
        'menú.',
  ),
  (
    'Reza paso a paso',
    'Toca «Comenzar a Rezar». La app te muestra cada oración en orden: toca «Continuar» para avanzar y la flecha '
        'para regresar. La barra de arriba te dice cuánto llevas.',
  ),
  (
    'Reza en voz alta',
    'Toca la bocina para que la app rece contigo. En Configuración eliges la voz y la velocidad; las voces con IA '
        'suenan más naturales.',
  ),
  (
    'Tus rosarios',
    'En «Mis rosarios» puedes crear tu propia versión: agrega partes y oraciones y cambia su orden. También eliges '
        'qué rosario empieza al tocar «Comenzar a Rezar».',
  ),
  (
    'Tus oraciones',
    'En «Mis oraciones» guardas tus oraciones: escríbelas, pégalas o léelas de una hoja impresa con la cámara. '
        'También puedes copiarlas y compartirlas.',
  ),
  (
    'Recordatorios',
    'En «Agendar Rosario» programas un aviso o una alarma para rezar a tu hora, los días que tú elijas.',
  ),
  (
    'A tu medida',
    'Elige aquí el tamaño de la letra. En Configuración también puedes activar alto contraste, botones grandes y el '
        'tema oscuro.',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Abre la guía sobre una pantalla cualquiera, como la abren Inicio y el menú.
  Future<PreferencesService> abrirGuia(WidgetTester tester) async {
    final preferencias = await preferenciasDePrueba({'pref_guia_vista': false});
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GuiaScreen())),
              child: const Text('Abrir guía'),
            ),
          ),
        ),
      ),
      preferencias: preferencias,
    ));
    await tocar(tester, find.text('Abrir guía'));
    return preferencias;
  }

  testWidgets('los siete pasos dicen lo que dice el diseño, en orden', (tester) async {
    await abrirGuia(tester);
    for (var i = 0; i < _pasos.length; i++) {
      final (titulo, texto) = _pasos[i];
      expect(find.text(titulo), findsOneWidget, reason: 'paso ${i + 1}');
      expect(find.text(texto), findsOneWidget, reason: 'paso ${i + 1}');
      if (i < _pasos.length - 1) await tocar(tester, find.text('Siguiente'));
    }
  });

  testWidgets('Atrás aparece desde el paso 2 y regresa; el último paso dice Empezar', (tester) async {
    await abrirGuia(tester);
    expect(find.text('Atrás'), findsNothing);
    expect(find.text('Saltar'), findsOneWidget);
    await tocar(tester, find.text('Siguiente'));
    expect(find.text('Reza paso a paso'), findsOneWidget);
    await tocar(tester, find.text('Atrás'));
    expect(find.text('Bienvenido a Santo Rosario'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tocar(tester, find.text('Siguiente'));
    }
    expect(find.text('Siguiente'), findsNothing);
    expect(find.text('Empezar'), findsOneWidget);
  });

  testWidgets('deslizar cambia de paso', (tester) async {
    await abrirGuia(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Reza paso a paso'), findsOneWidget);
    expect(find.text('Atrás'), findsOneWidget);
  });

  testWidgets('el lector de pantalla oye "Paso N de 7" y cada título como encabezado', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await abrirGuia(tester);
      expect(find.bySemanticsLabel('Paso 1\u00A0de\u00A07'), findsOneWidget);
      // Es una región viva: el lector anuncia el paso nuevo al cambiar sin que la persona lo busque.
      expect(
        tester.getSemantics(find.bySemanticsLabel('Paso 1\u00A0de\u00A07')),
        isSemantics(label: 'Paso 1\u00A0de\u00A07', isLiveRegion: true),
      );
      expect(
        tester.getSemantics(find.text('Bienvenido a Santo Rosario')),
        isSemantics(label: 'Bienvenido a Santo Rosario', isHeader: true),
      );
      await tocar(tester, find.text('Siguiente'));
      expect(find.bySemanticsLabel('Paso 2\u00A0de\u00A07'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Reza paso a paso')),
        isSemantics(label: 'Reza paso a paso', isHeader: true),
      );
    } finally {
      semantica.dispose();
    }
  });

  group('al cerrarla queda vista', () {
    testWidgets('con Saltar', (tester) async {
      final preferencias = await abrirGuia(tester);
      expect(preferencias.guiaVista, isFalse);
      await tocar(tester, find.text('Saltar'));
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });

    testWidgets('con Empezar', (tester) async {
      final preferencias = await abrirGuia(tester);
      for (var i = 0; i < 6; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
      await tocar(tester, find.text('Empezar'));
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });

    testWidgets('dos toques seguidos en Saltar cierran solo la guía', (tester) async {
      await abrirGuia(tester);
      await tester.tap(find.text('Saltar'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Saltar'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(GuiaScreen), findsNothing);
      expect(find.text('Abrir guía'), findsOneWidget);
    });

    testWidgets('con el botón Atrás del sistema', (tester) async {
      final preferencias = await abrirGuia(tester);
      await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });
  });

  testWidgets('si el teléfono pide quitar animaciones, el paso cambia de golpe', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrirGuia(tester);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.text('Reza paso a paso'), findsOneWidget);
    expect(find.text('Bienvenido a Santo Rosario'), findsNothing);
  });

  group('un doble toque no se salta pasos', () {
    testWidgets('sin animaciones, dos toques seguidos en Siguiente avanzan un solo paso', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final semantica = tester.ensureSemantics();
      try {
        await abrirGuia(tester);
        await tester.tap(find.text('Siguiente'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('Siguiente'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.bySemanticsLabel('Paso 2\u00A0de\u00A07'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('en el paso 6, un doble toque no cierra la guía antes del último', (tester) async {
      final preferencias = await abrirGuia(tester);
      for (var i = 0; i < 5; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
      await tester.tap(find.text('Siguiente'));
      await tester.pump(); // el primer cuadro solo marca el inicio de la animación
      await tester.pump(const Duration(milliseconds: 100));
      // A los 100 ms el botón ya dice «Empezar»: el segundo toque cae en el mismo botón.
      await tester.tap(find.byType(FilledButton));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(GuiaScreen), findsOneWidget);
      expect(find.text('A tu medida'), findsOneWidget);
      expect(preferencias.guiaVista, isFalse);
    });

    testWidgets('pasada la pausa, el toque siguiente sí avanza', (tester) async {
      await abrirGuia(tester);
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Reza en voz alta'), findsOneWidget);
    });
  });

  group('el control de letra del último paso', () {
    Future<void> hastaElUltimo(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
    }

    testWidgets('es el de Configuración y cambia la misma preferencia', (tester) async {
      final preferencias = await abrirGuia(tester);
      expect(find.byType(Slider), findsNothing);
      await hastaElUltimo(tester);
      expect(find.text('Tamaño del texto'), findsOneWidget);
      expect(find.text('100 %'), findsOneWidget);
      tester.widget<Slider>(find.byType(Slider)).onChanged!(1.5);
      await tester.pumpAndSettle();
      expect(preferencias.textScaleFactor, 1.5);
      expect(find.text('150 %'), findsOneWidget);
    });

    testWidgets('al moverlo, la guía cambia de tamaño en ese momento', (tester) async {
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(InicioScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const GuiaScreen()),
      );
      await tester.pumpAndSettle();
      await hastaElUltimo(tester);
      double escala() => MediaQuery.textScalerOf(tester.element(find.text('A tu medida'))).scale(10) / 10;
      expect(escala(), closeTo(1.0, 0.001));
      tester.widget<Slider>(find.byType(Slider)).onChanged!(1.5);
      await tester.pump();
      expect(escala(), closeTo(1.5, 0.001));
    });
  });
}
