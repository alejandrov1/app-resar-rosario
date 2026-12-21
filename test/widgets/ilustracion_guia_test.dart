import 'package:app_resar_rosario/widgets/ilustracion_guia.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> mostrar(WidgetTester tester, Ilustracion tipo, {double ancho = 280}) async {
    await tester.pumpWidget(envolver(
      Center(child: SizedBox(width: ancho, child: IlustracionGuia(tipo))),
      preferencias: await preferenciasDePrueba(),
    ));
  }

  for (final tipo in Ilustracion.values) {
    testWidgets('${tipo.name}: se mueve menos de 5 segundos y queda quieta', (tester) async {
      await mostrar(tester, tipo);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('si el teléfono pide quitar animaciones, ninguna se mueve', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final tipo in Ilustracion.values) {
      await mostrar(tester, tipo);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse, reason: tipo.name);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('son decorativas: el lector de pantalla no oye nada de ellas', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      for (final tipo in Ilustracion.values) {
        await tester.pumpWidget(envolver(
          Semantics(container: true, label: 'Marco', child: IlustracionGuia(tipo)),
          preferencias: await preferenciasDePrueba(),
        ));
        final nodo = tester.getSemantics(find.bySemanticsLabel('Marco'));
        expect(nodo.label, 'Marco', reason: tipo.name);
        expect(nodo.childrenCount, 0, reason: tipo.name);
        // Todo el dibujo cuelga de un ExcludeSemantics: si se quitara, esta línea falla aunque hoy el dibujo no
        // tenga etiquetas que leer.
        // (Los íconos traen el suyo por dentro; el que importa es el más externo, el primero.)
        final excluido =
            find.descendant(of: find.byType(IlustracionGuia), matching: find.byType(ExcludeSemantics)).first;
        expect(find.descendant(of: excluido, matching: find.byType(FittedBox)), findsOneWidget, reason: tipo.name);
      }
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('no tienen texto, miden 160 de alto y caben en poco ancho', (tester) async {
    for (final tipo in Ilustracion.values) {
      for (final ancho in [280.0, 120.0]) {
        await mostrar(tester, tipo, ancho: ancho);
        final ilustracion = find.byType(IlustracionGuia);
        expect(find.descendant(of: ilustracion, matching: find.byType(Text)), findsNothing);
        expect(tester.getSize(ilustracion).height, IlustracionGuia.alto);
        expect(tester.getSize(ilustracion).width, lessThanOrEqualTo(ancho));
        expect(tester.takeException(), isNull, reason: '${tipo.name} en $ancho');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
