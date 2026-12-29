import 'package:app_resar_rosario/logic/consejos.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/widgets/consejos_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _a = Consejo.inicioComenzar;
const _b = Consejo.inicioMisterios;

/// Una pantalla con un control abajo ([_a]), otro en una lista ([_b]) y un botón cualquiera arriba.
class _Pantalla extends StatelessWidget {
  const _Pantalla({
    this.consejos = const [_a, _b],
    this.visita,
    this.activo = true,
    this.escondido = false,
    this.antesDeB = 100,
    this.onOtro,
  });

  final List<Consejo> consejos;
  final Object? visita;
  final bool activo;
  final bool escondido;
  final double antesDeB;
  final VoidCallback? onOtro;

  @override
  Widget build(BuildContext context) {
    return ConsejosPantalla(
      consejos: consejos,
      visita: visita,
      activo: activo,
      escondido: escondido,
      child: Scaffold(
        body: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                TextButton(onPressed: onOtro, child: const Text('Otro')),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const AlertDialog(title: Text('Diálogo')),
                  ),
                  child: const Text('Preguntar'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Segunda')))),
                  ),
                  child: const Text('Ir'),
                ),
              ]),
            ),
            Expanded(
              child: ListView(
                children: [
                  SizedBox(height: antesDeB),
                  AnclaConsejo(consejo: _b, builder: (_, usar) => TextButton(onPressed: usar, child: const Text('B'))),
                  const SizedBox(height: 2000),
                ],
              ),
            ),
            EvitarConsejo(
              child: AnclaConsejo(
                consejo: _a,
                builder: (_, usar) => FilledButton(onPressed: usar, child: const Text('A')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Finder _boton(String texto) =>
    find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<PreferencesService> mostrar(
    WidgetTester tester, {
    Widget pantalla = const _Pantalla(),
    PreferencesService? preferencias,
    Map<String, Object> valores = sinConsejosVistos,
    Size tamano = const Size(360, 640),
  }) async {
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = preferencias ?? await preferenciasDePrueba(valores);
    await tester.pumpWidget(envolver(pantalla, preferencias: prefs));
    await tester.pumpAndSettle();
    return prefs;
  }

  final globo = find.byType(GloboConsejo);

  void soloSale(Consejo? consejo) {
    for (final c in Consejo.values) {
      expect(find.text(c.texto), c == consejo ? findsOneWidget : findsNothing, reason: c.id);
    }
  }

  void sinTapar(WidgetTester tester, List<String> controles) {
    final rect = tester.getRect(globo);
    final pantalla = Offset.zero & tester.view.physicalSize;
    expect(pantalla.expandToInclude(rect), pantalla, reason: '$rect');
    for (final c in controles) {
      expect(rect.overlaps(tester.getRect(_boton(c))), isFalse, reason: '$rect tapa $c');
    }
  }

  testWidgets('sale el primero, queda visto y no tapa su control', (tester) async {
    final prefs = await mostrar(tester);
    soloSale(_a);
    expect(prefs.consejosVistos, {_a});
    expect(tester.getSize(globo).width, lessThanOrEqualTo(360 - 32));
    sinTapar(tester, ['A']);
  });

  testWidgets('no sale de golpe: antes hay una espera, y si se sigue de largo no se gasta', (tester) async {
    final prefs = await preferenciasDePrueba(sinConsejosVistos);
    await tester.pumpWidget(envolver(const _Pantalla(), preferencias: prefs));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    soloSale(null);
    await tester.pumpWidget(envolver(const SizedBox(), preferencias: prefs));
    await tester.pumpAndSettle();
    expect(prefs.consejosVistos, isEmpty);
  });

  testWidgets('sin animaciones la espera dura lo mismo', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final prefs = await preferenciasDePrueba(sinConsejosVistos);
    await tester.pumpWidget(envolver(const _Pantalla(), preferencias: prefs));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    soloSale(null);
    expect(prefs.consejosVistos, isEmpty);
  });

  testWidgets('usar el control antes de que salga su consejo lo da por visto', (tester) async {
    final prefs = await preferenciasDePrueba(sinConsejosVistos);
    await tester.pumpWidget(envolver(const _Pantalla(), preferencias: prefs));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    soloSale(null);
    expect(prefs.consejosVistos, {_a});
  });

  testWidgets('Entendido lo cierra y en esa visita no sale otro', (tester) async {
    await mostrar(tester);
    expect(tester.getSize(find.widgetWithText(FilledButton, 'Entendido')).height, greaterThanOrEqualTo(48));
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('usar el control lo cierra', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('usar el control con el lector de pantalla también lo cierra', (tester) async {
    final semantica = tester.ensureSemantics();
    await mostrar(tester);
    tester.semantics.tap(find.semantics.byLabel('A'));
    await tester.pumpAndSettle();
    soloSale(null);
    semantica.dispose();
  });

  testWidgets('no bloquea: un toque fuera hace lo de siempre y el consejo sigue', (tester) async {
    var toques = 0;
    await mostrar(tester, pantalla: _Pantalla(onOtro: () => toques++));
    await tester.tap(find.text('Otro'));
    await tester.pumpAndSettle();
    expect(toques, 1);
    soloSale(_a);
  });

  testWidgets('un diálogo lo esconde y al cerrarlo vuelve; no cuenta como otra visita', (tester) async {
    final prefs = await mostrar(tester);
    await tester.tap(find.text('Preguntar'));
    await tester.pumpAndSettle();
    soloSale(null);
    Navigator.of(tester.element(find.text('Diálogo'))).pop();
    await tester.pumpAndSettle();
    soloSale(_a);
    await tester.tap(find.text('Entendido'));
    await tester.tap(find.text('Preguntar'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Diálogo'))).pop();
    await tester.pumpAndSettle();
    soloSale(null);
    expect(prefs.consejosVistos, {_a});
  });

  testWidgets('abrir otra pantalla lo cierra, y volver es otra visita', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Ir'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    soloSale(_b);
    sinTapar(tester, ['A', 'B']);
    await tester.tap(find.text('Ir'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('si el control no está a la vista sale el siguiente, y sale al verse', (tester) async {
    final prefs = await mostrar(tester, pantalla: const _Pantalla(consejos: [_b, _a], antesDeB: 1500));
    soloSale(_a);
    await tester.pumpWidget(envolver(const _Pantalla(consejos: [_b], antesDeB: 1500, visita: 2), preferencias: prefs));
    await tester.pumpAndSettle();
    soloSale(null);
    await tester.drag(find.byType(ListView), const Offset(0, -1300));
    await tester.pumpAndSettle();
    soloSale(_b);
  });

  testWidgets('sigue a su control al deslizar y se esconde si deja de verse', (tester) async {
    await mostrar(tester, pantalla: const _Pantalla(consejos: [_b]));
    final antes = tester.getRect(globo).top;
    await tester.dragFrom(const Offset(180, 560), const Offset(0, -40));
    await tester.pumpAndSettle();
    expect(tester.getRect(globo).top, lessThan(antes));
    sinTapar(tester, ['A', 'B']);
    await tester.dragFrom(const Offset(180, 560), const Offset(0, -900));
    await tester.pumpAndSettle();
    soloSale(null);
    await tester.dragFrom(const Offset(180, 560), const Offset(0, 2000));
    await tester.pumpAndSettle();
    soloSale(_b);
  });

  testWidgets('cambiar de visita cierra el anterior y saca el que sigue', (tester) async {
    final prefs = await mostrar(tester, pantalla: const _Pantalla(visita: 1));
    soloSale(_a);
    await tester.pumpWidget(envolver(const _Pantalla(visita: 2), preferencias: prefs));
    await tester.pump();
    soloSale(null);
    await tester.pumpAndSettle();
    soloSale(_b);
  });

  testWidgets('inactivo, escondido, sin bienvenida o ya vistos: no sale nada', (tester) async {
    await mostrar(tester, pantalla: const _Pantalla(activo: false));
    soloSale(null);
    await mostrar(tester, pantalla: const _Pantalla(escondido: true));
    soloSale(null);
    await mostrar(tester, valores: {...sinConsejosVistos, 'pref_guia_vista': false});
    soloSale(null);
    await mostrar(tester, valores: const {});
    soloSale(null);
  });

  testWidgets('si deja de tocar en esta pantalla, se cierra', (tester) async {
    final prefs = await mostrar(tester);
    await tester.pumpWidget(envolver(const _Pantalla(consejos: []), preferencias: prefs));
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('al olvidarlos empiezan otra vez en la misma pantalla', (tester) async {
    final prefs = await mostrar(tester);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    prefs.olvidarConsejos();
    await tester.pumpAndSettle();
    soloSale(_a);
  });

  testWidgets('al girar o agrandar la letra se recoloca sin tapar nada', (tester) async {
    final prefs = await mostrar(tester, tamano: const Size(411, 914));
    for (final tamano in const [Size(914, 411), Size(360, 640)]) {
      tester.view.physicalSize = tamano;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      soloSale(_a);
      sinTapar(tester, ['A']);
    }
    expect(prefs.consejosVistos, {_a});
  });

  testWidgets('con letra grande que no cabe es una tarjeta que nombra el control y se desliza', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mostrar(tester, tamano: const Size(360, 420));
    expect(tester.takeException(), isNull);
    soloSale(_a);
    expect(find.descendant(of: globo, matching: find.text(_a.control)), findsOneWidget);
    sinTapar(tester, ['A']);
  });

  testWidgets('sin lugar para leerlo, queda pendiente', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final prefs = await mostrar(tester, tamano: const Size(640, 240));
    soloSale(null);
    expect(prefs.consejosVistos, isEmpty);
    tester.view.physicalSize = const Size(411, 914);
    await tester.pumpAndSettle();
    soloSale(_a);
  });

  testWidgets('el lector de pantalla lo anuncia y Entendido se alcanza', (tester) async {
    final semantica = tester.ensureSemantics();
    await mostrar(tester);
    expect(
      tester.getSemantics(find.text(_a.texto)),
      isSemantics(label: _a.texto, isLiveRegion: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Entendido'));
    await tester.pumpAndSettle();
    soloSale(null);
    semantica.dispose();
  });

  testWidgets('si el teléfono quita las animaciones, sale completo', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final prefs = await preferenciasDePrueba(sinConsejosVistos);
    await tester.pumpWidget(envolver(const _Pantalla(), preferencias: prefs));
    for (var i = 0; i < 60 && globo.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    final desvanecido = find.ancestor(of: globo, matching: find.byType(FadeTransition)).first;
    expect(tester.widget<FadeTransition>(desvanecido).opacity.value, 1);
  });

  testWidgets('sin ConsejosPantalla arriba, el ancla solo muestra su control', (tester) async {
    await mostrar(
      tester,
      pantalla: Scaffold(
        body: AnclaConsejo(consejo: _a, builder: (_, usar) => TextButton(onPressed: usar, child: const Text('Solo'))),
      ),
    );
    await tester.tap(find.text('Solo'));
    expect(tester.takeException(), isNull);
  });
}
