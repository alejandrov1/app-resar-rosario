import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/editor_bloque_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<BloqueMisterios?> resultados;
  late BibliotecaService biblioteca;

  setUp(() {
    resultados = [];
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
  });

  Future<void> abrir(WidgetTester tester, [BloqueMisterios? bloque]) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultados.add(await EditorBloqueScreen.abrir(context, bloque ?? BloqueMisterios(id: 'b'))),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> guardar(WidgetTester tester) => tocar(tester, find.text('Guardar'));

  Finder enSelector(String clave, String tooltip) =>
      find.descendant(of: find.byKey(ValueKey(clave)), matching: find.byTooltip(tooltip));

  IconButton boton(WidgetTester tester, String tooltip, {String selector = 'selector-aves'}) =>
      tester.widget<IconButton>(find.ancestor(of: enSelector(selector, tooltip), matching: find.byType(IconButton)));

  testWidgets('sin cambios se cierra sin preguntar y no devuelve nada', (tester) async {
    await abrir(tester);
    expect(find.text('Editar misterios'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsNothing);
    expect(resultados, [null]);
  });

  testWidgets('Los del día anuncia los misterios que tocan y conserva el id', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Los del día'));
    await guardar(tester);
    expect(resultados.single!.anuncio, isA<AnuncioDelDia>());
    expect(resultados.single!.id, 'b');
  });

  testWidgets('Un grupo fijo deja elegir el grupo', (tester) async {
    await abrir(tester);
    expect(find.text('Dolorosos'), findsNothing);
    await tocar(tester, find.text('Un grupo fijo'));
    expect(find.text('¿Qué misterios?'), findsOneWidget);
    await tocar(tester, find.text('Dolorosos'));
    await guardar(tester);
    expect((resultados.single!.anuncio as AnuncioGrupo).tipo, TipoMisterio.dolorosos);
  });

  testWidgets('Mis meditaciones pide un texto para cada uno de los 5 misterios', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Mis meditaciones'));
    expect(find.byType(TextFormField), findsNWidgets(6)); // 5 meditaciones y el nombre
    expect(find.text('Misterio 1\u00A0de\u00A05'), findsOneWidget);
    await guardar(tester);
    expect(find.text('Escribe qué se medita en este misterio'), findsNWidgets(5));
    expect(resultados, isEmpty);
    for (var i = 0; i < 5; i++) {
      await tester.enterText(find.byType(TextFormField).at(i), 'Meditación ${i + 1}');
    }
    await guardar(tester);
    expect(
      (resultados.single!.anuncio as AnuncioMeditaciones).textos,
      ['Meditación 1', 'Meditación 2', 'Meditación 3', 'Meditación 4', 'Meditación 5'],
    );
  });

  testWidgets('si falla la validación, el primer campo vacío se muestra en pantalla con su error', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Mis meditaciones'));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final primero = find.byType(TextFormField).first;
    final pantalla = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(tester.getRect(primero).bottom, lessThan(0), reason: 'antes de guardar el campo está arriba, fuera de la vista');
    await guardar(tester);
    expect(resultados, isEmpty);
    final rect = tester.getRect(primero);
    expect(rect.top, greaterThanOrEqualTo(kToolbarHeight));
    expect(rect.bottom, lessThanOrEqualTo(pantalla.height));
    expect(find.text('Escribe qué se medita en este misterio').hitTestable(), findsWidgets);
  });

  testWidgets('las meditaciones guardadas se pueden corregir', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco'])));
    expect(find.text('Tres'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(2), 'Por mi familia');
    await guardar(tester);
    expect((resultados.single!.anuncio as AnuncioMeditaciones).textos[2], 'Por mi familia');
  });

  testWidgets('las Ave Marías van de 1 a 99 y valen para los 5 misterios', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', avesMarias: 1));
    expect(boton(tester, 'Menos').onPressed, isNull);
    await tocar(tester, enSelector('selector-aves', 'Más'));
    await guardar(tester);
    expect(resultados.single!.avesMarias, 2);
  });

  testWidgets('no se pasa de 99 Ave Marías', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', avesMarias: 99));
    expect(boton(tester, 'Más').onPressed, isNull);
    expect(boton(tester, 'Menos').onPressed, isNotNull);
  });

  testWidgets('al agregar una jaculatoria arriba están las del Rosario tradicional', (tester) async {
    await abrir(tester);
    expect(find.textContaining('Sin jaculatorias'), findsOneWidget);
    await tocar(tester, find.text('Agregar jaculatoria'));
    expect(find.text('Elegir jaculatoria'), findsOneWidget);
    expect(find.text('Del Rosario tradicional'), findsOneWidget);
    for (final id in jaculatoriasTradicionales) {
      expect(find.text(oracionesDeLaApp[id]!.titulo), findsWidgets);
    }
    await tocar(tester, find.text('Oh, Jesús mío').first);
    expect(find.text('Oh, Jesús mío'), findsOneWidget);
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [idDeApp('oh_jesus')]);
  });

  testWidgets('una oración propia también puede ser jaculatoria', (tester) async {
    final propia = await biblioteca.guardarOracion(titulo: 'Jesús, en ti confío', texto: 'Jesús, en ti confío.');
    await abrir(tester);
    await tocar(tester, find.text('Agregar jaculatoria'));
    await tester.enterText(find.byType(TextField).first, 'confio');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Jesús, en ti confío'), 200, scrollable: find.byType(Scrollable).last);
    await tocar(tester, find.text('Jesús, en ti confío'));
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [propia.id]);
  });

  testWidgets('las jaculatorias se mueven y se quitan con el menú', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', jaculatorias: [idDeApp('maria_madre'), idDeApp('oh_jesus')]));
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    expect(find.text('Mover abajo'), findsNothing);
    await tocar(tester, find.text('Mover arriba'));
    await tocar(tester, find.byTooltip('Opciones de María, Madre de gracia'));
    await tocar(tester, find.text('Quitar'));
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [idDeApp('oh_jesus')]);
  });

  testWidgets('con 50 jaculatorias ya no se agregan más y se explica', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', jaculatorias: List.filled(50, idDeApp('oh_jesus'))));
    expect(find.text('Agregar jaculatoria'), findsNothing);
    expect(find.text('Llegaste al máximo de 50 jaculatorias.'), findsOneWidget);
  });

  testWidgets('cerrar con cambios pregunta antes de descartar', (tester) async {
    await abrir(tester);
    await tocar(tester, enSelector('selector-aves', 'Más'));
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tocar(tester, find.text('Descartar'));
    expect(resultados, [null]);
  });

  testWidgets('un bloque nuevo se titula Agregar misterios', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => EditorBloqueScreen.abrir(context, BloqueMisterios(id: 'b'), nuevo: true),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
    expect(find.text('Agregar misterios'), findsOneWidget);
  });

  testWidgets('un doble toque en Guardar no cierra la pantalla de abajo', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (host) => Scaffold(
                body: TextButton(
                  onPressed: () async => resultados.add(await EditorBloqueScreen.abrir(host, BloqueMisterios(id: 'b'))),
                  child: const Text('Abrir'),
                ),
              ),
            )),
            child: const Text('Base'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Base'));
    await tocar(tester, find.text('Abrir'));
    await tocar(tester, enSelector('selector-aves', 'Más'));
    final alGuardar = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar')).onPressed!;
    alGuardar();
    await tester.pump(const Duration(milliseconds: 50));
    alGuardar();
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(resultados, hasLength(1));
    expect(resultados.single!.avesMarias, 11);
  });

  group('cuántos misterios', () {
    testWidgets('sin anuncio se eligen de 1 a 20', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 19));
      await tocar(tester, enSelector('selector-misterios', 'Más'));
      expect(boton(tester, 'Más', selector: 'selector-misterios').onPressed, isNull);
      await guardar(tester);
      expect(resultados.single!.cantidad, 20);
    });

    testWidgets('con los del día el máximo es 5', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()));
      expect(boton(tester, 'Más', selector: 'selector-misterios').onPressed, isNull);
      await tocar(tester, enSelector('selector-misterios', 'Menos'));
      await guardar(tester);
      expect(resultados.single!.cantidad, 4);
    });

    testWidgets('al pasar de 8 sin anuncio a los del día baja a 5 y lo avisa', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 8));
      await tocar(tester, find.text('Los del día'));
      expect(find.text('Estos misterios son 5: se rezarán 5.'), findsOneWidget);
      await guardar(tester);
      expect(resultados.single!.cantidad, 5);
    });

    testWidgets('con meditaciones se agregan y se quitan campos, y siempre queda uno', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos'])));
      expect(find.text('Misterio 2\u00A0de\u00A02'), findsOneWidget);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('Misterio 3\u00A0de\u00A03'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), 'Tres');
      await tocar(tester, find.byTooltip('Quitar el misterio 1'));
      await tocar(tester, find.byTooltip('Quitar el misterio 1'));
      expect(find.byTooltip('Quitar el misterio 1'), findsNothing);
      await guardar(tester);
      expect((resultados.single!.anuncio as AnuncioMeditaciones).textos, ['Tres']);
    });

    testWidgets('un doble toque en Quitar el misterio quita un solo campo', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres'])));
      final quitar = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.delete_outline).first);
      quitar.onPressed!();
      quitar.onPressed!();
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(3)); // 2 campos de meditación y el nombre
    });

    testWidgets('al pasar a mis meditaciones aparecen tantos campos como misterios', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 7));
      await tocar(tester, find.text('Mis meditaciones'));
      expect(find.text('Misterio 7\u00A0de\u00A07'), findsOneWidget);
    });

    testWidgets('el nombre de los misterios se guarda con mis meditaciones', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno'])));
      await tester.enterText(find.byType(TextFormField).last, 'Los siete dolores');
      await guardar(tester);
      expect(resultados.single!.nombre, 'Los siete dolores');
    });

    testWidgets('con letra al 200 % en 360 dp la ayuda del nombre se lee completa, sin "…"', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      // La letra de prueba es casi el doble de ancha que Roboto: 1.2 aquí equivale a un 200 % en el teléfono.
      tester.platformDispatcher.textScaleFactorTestValue = 1.2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno'])));
      await tester.ensureVisible(find.byType(TextFormField).last);
      await tester.pumpAndSettle();
      final ayuda = find.text('Si lo dejas vacío, se llaman «Mis meditaciones».');
      expect(ayuda, findsOneWidget);
      expect(tester.renderObject<RenderParagraph>(ayuda).didExceedMaxLines, isFalse);
      expect(find.text('Nombre de los misterios'), findsOneWidget);
      final semantica = tester.ensureSemantics();
      try {
        expect(tester.getSemantics(find.byType(TextFormField).last).label, contains('Nombre de los misterios'));
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('sin meditaciones no hay nombre propio', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno']), nombrePropio: 'Mío'));
      await tocar(tester, find.text('No'));
      expect(find.text('Nombre de los misterios'), findsNothing);
      await guardar(tester);
      expect(resultados.single!.nombrePropio, isNull);
    });
  });
}
