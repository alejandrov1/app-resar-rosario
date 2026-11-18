import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/editor_parte_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<ParteRosario?> resultados;
  const base = ParteRosario(id: 'p', nombre: 'Decenas', elementos: [], misterios: SinMisterios());

  setUp(() => resultados = []);

  Future<void> abrir(WidgetTester tester, {ParteRosario parte = base}) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultados.add(await EditorParteScreen.abrir(context, parte)),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> guardar(WidgetTester tester) async {
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
  }

  testWidgets('sin misterios se eligen las vueltas', (tester) async {
    await abrir(tester);
    await tester.tap(find.byTooltip('Más'));
    await tester.pump();
    await guardar(tester);
    expect(resultados.single!.misterios.vueltas, 2);
    expect(resultados.single!.misterios, isA<SinMisterios>());
  });

  testWidgets('misterios del día deja 5 vueltas fijas', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Misterios del día'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Más'), findsNothing);
    expect(find.text('5 vueltas, una por cada misterio.'), findsOneWidget);
    await guardar(tester);
    expect(resultados.single!.misterios, isA<MisteriosDelDia>());
  });

  testWidgets('un grupo fijo se puede elegir', (tester) async {
    await abrir(tester, parte: base.copyWith(misterios: const GrupoMisterios(TipoMisterio.dolorosos)));
    expect(find.text('Dolorosos'), findsOneWidget);
    await guardar(tester);
    expect((resultados.single!.misterios as GrupoMisterios).tipo, TipoMisterio.dolorosos);
  });

  testWidgets('mis meditaciones usa un renglón por vuelta', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Mis meditaciones'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'Por la paz\n\nPor los enfermos\n');
    await guardar(tester);
    expect((resultados.single!.misterios as MeditacionesPropias).textos, ['Por la paz', 'Por los enfermos']);
  });

  testWidgets('mis meditaciones vacías no se guardan', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Mis meditaciones'));
    await tester.pumpAndSettle();
    await guardar(tester);
    expect(find.text('Escribe al menos una meditación'), findsOneWidget);
    expect(resultados, isEmpty);
  });

  testWidgets('más de 20 meditaciones no se guardan', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Mis meditaciones'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), List.generate(21, (i) => 'Meditación $i').join('\n'));
    await guardar(tester);
    expect(find.text('El máximo es de 20 meditaciones'), findsOneWidget);
  });

  testWidgets('la parte necesita un nombre', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).first, '  ');
    await guardar(tester);
    expect(find.text('Escribe un nombre'), findsOneWidget);
  });

  testWidgets('cerrar con cambios pregunta antes de descartar', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Misterios del día'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
  });

  testWidgets('un doble toque en Guardar no cierra la pantalla de abajo', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (host) => Scaffold(
                body: TextButton(
                  onPressed: () async => resultados.add(await EditorParteScreen.abrir(host, base)),
                  child: const Text('Abrir'),
                ),
              ),
            )),
            child: const Text('Base'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
    ));
    await tester.tap(find.text('Base'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más'));
    await tester.pump();
    final guardar = find.widgetWithText(FilledButton, 'Guardar');
    final alGuardar = tester.widget<FilledButton>(guardar).onPressed!;
    alGuardar();
    await tester.pump(const Duration(milliseconds: 50));
    alGuardar();
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(resultados, hasLength(1));
    expect(resultados.single!.misterios.vueltas, 2);
  });
}
