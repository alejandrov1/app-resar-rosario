import 'dart:math';

import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/capa_recorrido.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'support/app_harness.dart';
import 'support/recorridos_app.dart';

const _tamanos = <String, Size>{
  'teléfono 360×640': Size(360, 640),
  'teléfono 411×914': Size(411, 914),
  'horizontal 640×360': Size(640, 360),
  'tableta 800×1280': Size(800, 1280),
};

/// Escala de la app × escala del sistema. 300 % es el máximo que permite la app.
const _escalas = <String, (double, double)>{
  'texto 100 %': (1.0, 1.0),
  'texto 200 %': (2.0, 1.0),
  'texto 300 %': (2.0, 1.5),
};

/// Todo botón visible escribe su etiqueta en una sola línea: ninguna palabra se parte.
void _etiquetasEnUnaLinea(WidgetTester tester, String pantalla) {
  for (final boton in find.byWidgetPredicate((w) => w is ButtonStyleButton).evaluate()) {
    // Los botones de los diálogos de Flutter no se pueden reducir: se limita su escala (ver el test de "Acerca de").
    var deFlutter = false;
    boton.visitAncestorElements((e) => !(deFlutter = e.widget is AboutDialog));
    if (deFlutter) continue;
    final parrafos = find.descendant(of: find.byElementPredicate((e) => e == boton), matching: find.byType(RichText));
    for (final parrafo in parrafos.evaluate().map((e) => e.renderObject).whereType<RenderParagraph>()) {
      if (parrafo.text.style?.fontFamily == 'MaterialIcons') continue; // el glifo de un icono no es texto
      final cajas = parrafo.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: parrafo.text.toPlainText().length),
      );
      expect(cajas.map((c) => c.top.round()).toSet(), hasLength(1),
          reason: '$pantalla: la etiqueta "${parrafo.text.toPlainText()}" se parte en varias líneas');
    }
  }
}

/// La tarjeta del recorrido queda dentro de [areaUtil], con sus botones enteros, y si hay lugar no tapa el control que
/// ilumina.
void _laTarjetaCabe(WidgetTester tester, String pantalla, Rect areaUtil) {
  final tarjeta = find.byType(TarjetaRecorrido);
  if (tarjeta.evaluate().isEmpty) return;
  final rect = tester.getRect(tarjeta);
  expect(areaUtil.expandToInclude(rect), areaUtil, reason: '$pantalla: la tarjeta $rect se sale de $areaUtil');
  final botones = find.descendant(of: tarjeta, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  for (final boton in botones.evaluate()) {
    final caja = boton.renderObject! as RenderBox;
    final entero = caja.localToGlobal(Offset.zero) & caja.size;
    expect(rect.expandToInclude(entero), rect, reason: '$pantalla: un botón $entero se sale de la tarjeta $rect');
    expect(entero.height, greaterThanOrEqualTo(47.9), reason: pantalla);
  }
  final velo = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorVelo);
  final hueco = (tester.widget<CustomPaint>(velo).painter! as PintorVelo).hueco;
  final numero = tester.widget<TarjetaRecorrido>(tarjeta).paso.numero;
  expect(hueco == null, numero == null, reason: '$pantalla: no encontró su control');
  if (hueco == null) return;
  final libre = max(hueco.top - areaUtil.top, areaUtil.bottom - hueco.bottom) - 2 * AppTokens.espacioS;
  if (libre < TarjetaRecorrido.altoMinimo(tester.element(tarjeta))) return;
  expect(rect.overlaps(hueco), isFalse, reason: '$pantalla: la tarjeta $rect tapa el control $hueco');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Santo Rosario',
      packageName: 'com.alejandrovaldez.santorosario',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  for (final MapEntry(key: nombreTamano, value: tamano) in _tamanos.entries) {
    for (final MapEntry(key: nombreEscala, value: (escalaApp, escalaSistema)) in _escalas.entries) {
      for (final recorrido in recorridos) {
        testWidgets('$nombreTamano · $nombreEscala · ${recorrido.nombre}', (tester) async {
          tester.view.physicalSize = tamano * 3;
          tester.view.devicePixelRatio = 3.0;
          tester.view.padding = const FakeViewPadding(top: 72, bottom: 144); // barra de estado 24 dp, navegación 48 dp
          tester.platformDispatcher.textScaleFactorTestValue = escalaSistema;
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          final revisarGuias = escalaApp == 1.0 && escalaSistema == 1.0;
          final semantica = revisarGuias ? tester.ensureSemantics() : null;
          // Se libera aunque falle una comprobación: flutter_test verifica los manejadores antes de los addTearDown,
          // y un manejador pendiente taparía la causa real.
          try {
            await tester.pumpWidget(
              await appDePrueba(
                preferencias: {'pref_text_scale': escalaApp, ...recorrido.preferencias},
                gateway: recorrido.gateway?.call(),
                biblioteca: recorrido.biblioteca?.call(),
                servicios: recorrido.servicios?.call(),
              ),
            );
            await tester.pumpAndSettle();
            final areaUtil = Rect.fromLTRB(0, 24, tamano.width, tamano.height - 48);

            await recorrido.recorrer(tester, (pantalla) async {
              expect(tester.takeException(), isNull, reason: pantalla);
              _etiquetasEnUnaLinea(tester, pantalla);
              _laTarjetaCabe(tester, pantalla, areaUtil);
              for (final texto in ['Continuar', 'Terminar Rosario', 'Guardar', 'Pausar', 'Reanudar', 'Empezar']) {
                final boton = find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
                if (boton.evaluate().isEmpty) continue;
                final rect = tester.getRect(boton.first);
                expect(areaUtil.contains(rect.topLeft) && areaUtil.contains(rect.bottomRight), isTrue,
                    reason: '$pantalla: "$texto" $rect se sale de $areaUtil');
              }
              if (revisarGuias) {
                await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: pantalla);
                await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: pantalla);
              }
            });
            expect(tester.takeException(), isNull);
          } finally {
            semantica?.dispose();
          }
        });
      }
    }
  }

  group('ancho máximo y áreas seguras en las listas', () {
    Future<void> abrir(WidgetTester tester, Size tamano, String opcion) async {
      tester.view.physicalSize = tamano * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tocar(tester, find.text(opcion));
    }

    testWidgets('Configuración mide como máximo 600 dp en tableta', (tester) async {
      await abrir(tester, const Size(800, 1280), 'Configuración');
      expect(tester.getSize(find.widgetWithText(ListTile, 'Tamaño del texto')).width, lessThanOrEqualTo(600));
      expect(tester.getSize(find.byType(Slider)).width, lessThanOrEqualTo(600));
    });

    testWidgets('Mis recordatorios mide como máximo 600 dp en tableta', (tester) async {
      await abrir(tester, const Size(800, 1280), 'Agendar Rosario');
      await tocar(tester, find.text('Nuevo'));
      await tocar(tester, find.byTooltip('Lunes'));
      await tocar(tester, find.text('Guardar'));
      expect(tester.getSize(find.byType(Card).first).width, lessThanOrEqualTo(600));
      expect(tester.getSize(find.widgetWithText(Card, 'Rezar el Santo Rosario')).width, lessThanOrEqualTo(600));
    });

    testWidgets('Configuración deja su último elemento sobre la barra de navegación', (tester) async {
      await abrir(tester, const Size(360, 640), 'Configuración');
      await tester.dragUntilVisible(
        find.text('Restablecer configuración'),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.widgetWithText(TextButton, 'Restablecer configuración')).bottom, lessThanOrEqualTo(640 - 48));
    });

    Future<void> abrirMisRosarios(WidgetTester tester, Size tamano) async {
      tester.view.physicalSize = tamano * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Mis rosarios'));
    }

    testWidgets('Mis rosarios y el constructor miden como máximo 600 dp en tableta', (tester) async {
      await abrirMisRosarios(tester, const Size(800, 1280));
      expect(tester.getSize(find.widgetWithText(Card, 'Rosario tradicional')).width, lessThanOrEqualTo(600));
      await tocar(tester, find.text('Rosario tradicional'));
      expect(tester.getSize(find.widgetWithText(Card, 'Oraciones iniciales')).width, lessThanOrEqualTo(600));
    });

    testWidgets('el constructor deja su última tarjeta sobre los botones de abajo', (tester) async {
      await abrirMisRosarios(tester, const Size(360, 640));
      await tocar(tester, find.text('Rosario tradicional'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      final ultima = tester.getRect(find.widgetWithText(Card, 'Oraciones finales'));
      final rezar = tester.getRect(find.widgetWithText(FilledButton, 'Rezar'));
      expect(ultima.bottom, lessThanOrEqualTo(rezar.top));
    });

    testWidgets('Mis recordatorios deja su último elemento sobre la barra de navegación', (tester) async {
      await abrir(tester, const Size(360, 640), 'Agendar Rosario');
      await tocar(tester, find.text('Nuevo'));
      await tocar(tester, find.byTooltip('Lunes'));
      await tocar(tester, find.text('Guardar'));
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.widgetWithText(Card, 'Rezar el Santo Rosario')).bottom, lessThanOrEqualTo(640 - 48));
    });
  });

  // "Botones grandes" agranda también los de texto, los flotantes, los de ícono y los segmentados.
  for (final recorrido in recorridos) {
    testWidgets('botones grandes · 360×640 · texto 200 % · ${recorrido.nombre}', (tester) async {
      tester.view.physicalSize = const Size(360, 640) * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        await appDePrueba(
          preferencias: {'pref_text_scale': 2.0, 'pref_large_buttons': true, ...recorrido.preferencias},
          gateway: recorrido.gateway?.call(),
          biblioteca: recorrido.biblioteca?.call(),
          servicios: recorrido.servicios?.call(),
        ),
      );
      await tester.pumpAndSettle();
      await recorrido.recorrer(tester, (pantalla) async {
        expect(tester.takeException(), isNull, reason: pantalla);
        _etiquetasEnUnaLinea(tester, pantalla);
        _laTarjetaCabe(tester, pantalla, const Rect.fromLTRB(0, 24, 360, 640 - 48));
      });
    });
  }
}
