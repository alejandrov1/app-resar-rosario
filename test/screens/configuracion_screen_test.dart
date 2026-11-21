import 'package:app_resar_rosario/screens/configuracion_screen.dart';
import 'package:flutter/material.dart';
import 'package:app_resar_rosario/widgets/titulo_seccion.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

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

    await tocar(tester, find.text('Restablecer configuración'));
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
}
