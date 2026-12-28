import 'dart:io';

import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/selector_opciones.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 296 es lo que queda dentro de una tarjeta en un teléfono de 360 dp.
Future<void> _mostrar(WidgetTester tester, {double ancho = 296, double escala = 1, ValueChanged<int>? onCambio}) {
  return tester.pumpWidget(MaterialApp(
    theme: AppTheme.claro(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: ancho,
            child: SelectorOpciones<int>(
              opciones: const {0: 'Sistema', 1: 'Claro', 2: 'Oscuro'},
              iconos: const {0: Icons.brightness_auto, 1: Icons.light_mode, 2: Icons.dark_mode},
              seleccion: 2,
              onCambio: onCambio ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  ));
}

/// La letra de las pruebas es mucho más ancha que la real y mandaría siempre a columna.
Future<void> _cargarRoboto() async {
  final carpeta = Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  final cargador = FontLoader('Roboto');
  for (final archivo in carpeta.listSync().whereType<File>()) {
    if (RegExp(r'roboto-(regular|medium)\.ttf$', caseSensitive: false).hasMatch(archivo.path)) {
      cargador.addFont(archivo.readAsBytes().then((bytes) => ByteData.sublistView(bytes)));
    }
  }
  await cargador.load();
}

Axis _direccion(WidgetTester tester) => tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>)).direction;

void main() {
  setUpAll(_cargarRoboto);

  for (final (ancho, escala) in [(296.0, 1.0), (347.0, 1.0), (600.0, 1.0), (296.0, 1.3), (296.0, 2.0)]) {
    testWidgets('$ancho dp con letra al $escala: ninguna opción se encoge', (tester) async {
      await _mostrar(tester, ancho: ancho, escala: escala);
      expect(tester.takeException(), isNull);
      for (final texto in ['Sistema', 'Claro', 'Oscuro']) {
        final caja = find.ancestor(of: find.text(texto), matching: find.byType(FittedBox));
        expect(tester.getSize(caja).width, greaterThanOrEqualTo(tester.getSize(find.text(texto)).width), reason: texto);
      }
    });
  }

  testWidgets('en fila si caben, también en un teléfono de 360 dp, y en columna si no', (tester) async {
    await _mostrar(tester);
    expect(_direccion(tester), Axis.horizontal);
    await _mostrar(tester, escala: 2);
    expect(_direccion(tester), Axis.vertical);
  });

  testWidgets('en columna cada opción mide al menos 48 y responde', (tester) async {
    int? elegida;
    await _mostrar(tester, escala: 2, onCambio: (valor) => elegida = valor);
    expect(tester.getCenter(find.text('Claro')).dy - tester.getCenter(find.text('Sistema')).dy, greaterThanOrEqualTo(48));
    await tester.tap(find.text('Claro'));
    expect(elegida, 1);
  });
}
