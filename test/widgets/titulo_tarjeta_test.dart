import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/titulo_tarjeta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/palabra_entera.dart';

void main() {
  /// El título en un renglón de 360 dp con un ícono y un menú, como en las tarjetas.
  Future<void> mostrar(WidgetTester tester, String titulo, double escala) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      builder: (context, hijo) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
        child: hijo!,
      ),
      home: Scaffold(
        body: Row(
          children: [
            const SizedBox(width: 60), // la letra de prueba es más ancha que la real
            Expanded(child: TituloTarjeta(titulo)),
          ],
        ),
      ),
    ));
  }

  double tamanoEfectivo(WidgetTester tester, String titulo) {
    final texto = tester.widget<Text>(find.text(titulo));
    final estilo = texto.style!;
    return texto.textScaler!.scale(estilo.fontSize!);
  }

  for (final (titulo, palabra) in [('Mis meditaciones', 'meditaciones'), ('Divina Misericordia 2', 'Misericordia')]) {
    testWidgets('a 200 % "$titulo" no parte "$palabra" y sigue más grande que a escala 1', (tester) async {
      await mostrar(tester, titulo, 2);
      expect(palabraEnUnRenglon(tester, find.text(titulo), palabra), isTrue);
      expect(tamanoEfectivo(tester, titulo), greaterThan(20));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('un título corto a 200 % conserva la escala', (tester) async {
    await mostrar(tester, 'Inicio', 2);
    expect(tamanoEfectivo(tester, 'Inicio'), 40);
  });

  testWidgets('a escala 1 no cambia nada aunque la palabra no quepa', (tester) async {
    await mostrar(tester, 'Anticonstitucionalmente', 1);
    expect(tamanoEfectivo(tester, 'Anticonstitucionalmente'), 20);
  });
}
