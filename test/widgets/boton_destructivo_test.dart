import 'dart:io';

import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/boton_destructivo.dart';
import 'package:app_resar_rosario/widgets/confirmar_descarte.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final MapEntry(key: nombre, value: tema) in {'claro': AppTheme.claro(), 'oscuro': AppTheme.oscuro()}.entries) {
    testWidgets('$nombre: en rojo, sin relleno, y responde al toque', (tester) async {
      var toques = 0;
      await tester.pumpWidget(MaterialApp(
        theme: tema,
        home: Scaffold(body: BotonDestructivo(texto: 'Eliminar', onPressed: () => toques++)),
      ));
      expect(find.widgetWithText(TextButton, 'Eliminar'), findsOneWidget);
      expect(DefaultTextStyle.of(tester.element(find.text('Eliminar'))).style.color, tema.colorScheme.error);
      await tester.tap(find.text('Eliminar'));
      expect(toques, 1);
    });
  }

  testWidgets('al descartar, lo destacado es seguir editando', (tester) async {
    bool? descartado;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => descartado = await confirmarDescarte(context),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Seguir editando'), findsOneWidget);
    await tester.tap(find.widgetWithText(BotonDestructivo, 'Descartar'));
    await tester.pumpAndSettle();
    expect(descartado, isTrue);
  });

  test('ningún aviso destaca la acción que borra', () {
    final relleno = RegExp(r"FilledButton(\.\w+)?\(((?!Button\b)[^;])*?EtiquetaBoton\('(Eliminar|Borrar|Restablecer|Descartar)'\)");
    const ejemplo = "FilledButton.tonal(\n  onPressed: x,\n  child: const EtiquetaBoton('Borrar'))";
    expect(relleno.hasMatch(ejemplo), isTrue);
    for (final archivo in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!archivo.path.endsWith('.dart')) continue;
      expect(relleno.hasMatch(archivo.readAsStringSync()), isFalse, reason: archivo.path);
    }
  });
}
