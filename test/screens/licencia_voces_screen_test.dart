import 'package:app_resar_rosario/screens/licencia_voces_screen.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('en un teléfono de 360 dp el texto de la licencia no toca las orillas', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(envolver(const LicenciaVocesScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    final texto = tester.getRect(find.byType(SelectableText));
    expect(texto.left, greaterThanOrEqualTo(AppTokens.espacioM));
    expect(360 - texto.right, greaterThanOrEqualTo(AppTokens.espacioM));
  });
}
