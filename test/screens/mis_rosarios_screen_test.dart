import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/constructor_rosario_screen.dart';
import 'package:app_resar_rosario/screens/mis_rosarios_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/widgets/boton_destructivo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/palabra_entera.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late RosarioSession sesion;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    sesion = RosarioSession(reloj: () => lunes);
  });

  Future<PreferencesService> mostrar(WidgetTester tester, {Map<String, Object> preferencias = const {}}) async {
    final p = await preferenciasDePrueba(preferencias);
    await tester.pumpWidget(
      envolver(const MisRosariosScreen(), preferencias: p, biblioteca: biblioteca, sesion: sesion),
    );
    await tester.pumpAndSettle();
    return p;
  }

  Future<void> hastaLaPregunta(WidgetTester tester, String nombre) async {
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), nombre);
    await tocar(tester, find.text('Siguiente'));
  }

  testWidgets('el Rosario tradicional siempre está y se puede rezar', (tester) async {
    await mostrar(tester);
    expect(find.text('Rosario tradicional'), findsOneWidget);
    expect(find.text('3 partes, 93 pasos'), findsOneWidget);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.byTooltip('Opciones de Rosario tradicional'), findsNothing);
    await tester.tap(find.text('Rezar').first);
    await tester.pumpAndSettle();
    expect(sesion.pasos, hasLength(93));
  });

  testWidgets('crear en blanco pide el nombre y si se anuncian los misterios del día', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    expect(find.text('¿Quieres que se anuncien los misterios del día?'), findsOneWidget);
    await tocar(tester, find.text('Sí'));
    final creado = biblioteca.rosariosPropios.single;
    expect(creado.nombre, 'De mi familia');
    final bloque = creado.partes.single as BloqueMisterios;
    expect(bloque.anuncio, isA<AnuncioDelDia>());
    expect(bloque.avesMarias, 10);
    expect(bloque.jaculatorias, isEmpty);
    expect(find.byType(ConstructorRosarioScreen), findsOneWidget);
    expect(find.text('Misterios del día'), findsOneWidget);
    expect(find.text('Agregar misterios'), findsNothing);
    expect(find.text('Agregar otro misterio'), findsOneWidget);
  });

  testWidgets('con No el bloque no anuncia nada', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'Sin anuncio');
    await tocar(tester, find.text('No'));
    expect((biblioteca.rosariosPropios.single.partes.single as BloqueMisterios).anuncio, isA<SinAnuncio>());
    expect(find.text('Misterios'), findsOneWidget);
  });

  testWidgets('la pregunta no trae ninguna respuesta marcada', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    final dialogo = find.byType(AlertDialog);
    expect(find.descendant(of: dialogo, matching: find.byType(FilledButton)), findsNothing);
    expect(find.descendant(of: dialogo, matching: find.widgetWithText(OutlinedButton, 'Sí')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.widgetWithText(OutlinedButton, 'No')), findsOneWidget);
  });

  testWidgets('cancelar en cualquier paso no crea nada', (tester) async {
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tester.tapAt(const Offset(10, 10)); // fuera de la hoja
    await tester.pumpAndSettle();
    expect(find.text('Empezar en blanco'), findsNothing);

    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tocar(tester, find.text('Cancelar'));

    await hastaLaPregunta(tester, 'De mi familia');
    await tocar(tester, find.text('Cancelar'));

    expect(biblioteca.rosariosPropios, isEmpty);
    expect(find.byType(ConstructorRosarioScreen), findsNothing);
  });

  testWidgets('un rosario creado en blanco se reza completo', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    await tocar(tester, find.text('Sí'));
    await tester.tap(find.text('Rezar'));
    await tester.pumpAndSettle();
    expect(sesion.pasos, hasLength(65));
    expect(sesion.pasos.first.esAnuncioDeMisterio, isTrue);
  });

  testWidgets('crear desde el tradicional hace una copia editable', (tester) async {
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('A partir de un rosario existente'));
    await tocar(tester, find.text('Rosario tradicional').last);
    await tester.enterText(find.byType(TextField), 'Mi versión');
    await tocar(tester, find.text('Crear'));
    expect(biblioteca.rosariosPropios.single.partes, hasLength(3));
  });


  testWidgets('duplicar y eliminar un rosario propio desde su menú', (tester) async {
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    await tester.scrollUntilVisible(find.byTooltip('Opciones de Mío'), 300, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.byTooltip('Opciones de Mío'));
    await tocar(tester, find.text('Duplicar'));
    expect(biblioteca.rosariosPropios.map((r) => r.nombre), ['Mío', 'Mío (copia)']);

    await tocar(tester, find.byTooltip('Opciones de Mío'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('Eliminar rosario'), findsOneWidget);
    await tocar(tester, find.widgetWithText(BotonDestructivo, 'Eliminar'));
    expect(biblioteca.rosariosPropios.map((r) => r.nombre), ['Mío (copia)']);
  });

  testWidgets('avisa si los datos se recuperaron de un respaldo', (tester) async {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true, incluidos: versionRosariosIncluidos)));
    await biblioteca.cargar();
    await mostrar(tester);
    expect(find.textContaining('dañados'), findsOneWidget);
    expect(find.textContaining('Revisa tus rosarios'), findsOneWidget);
  });

  testWidgets('avisa si no se pudo guardar', (tester) async {
    final almacen = AlmacenEnMemoria()..fallarAlGuardar = true;
    biblioteca = BibliotecaService(almacen: almacen);
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    expect(find.textContaining('No se pudieron guardar'), findsOneWidget);
  });

  testWidgets('A partir de un rosario existente lista el tradicional y todos los propios', (tester) async {
    await biblioteca.crearRosario('De mi familia');
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('A partir de un rosario existente'));
    final dialogo = find.byType(SimpleDialog);
    expect(find.descendant(of: dialogo, matching: find.text('A partir de')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.text('Rosario tradicional')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.text('De mi familia')), findsOneWidget);
  });

  testWidgets('ya no hay sección de plantillas', (tester) async {
    await mostrar(tester);
    expect(find.text('Plantillas'), findsNothing);
    expect(find.text('Partir de una plantilla o del tradicional'), findsNothing);
  });

  testWidgets('con letra al 200 % en 360 dp el nombre de un rosario no se parte a mitad de palabra', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await biblioteca.crearRosario('Divina Esperanza 2');
    await tester.pumpWidget(envolver(
      const MisRosariosScreen(),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.pumpAndSettle();
    expect(palabraEnUnRenglon(tester, find.text('Divina Esperanza 2'), 'Esperanza'), isTrue);
  });

  group('rosario de «Comenzar a Rezar»', () {
    const marca = 'Empieza con «Comenzar a Rezar»';
    const usar = 'Usar en Comenzar a Rezar';
    Finder enLaTarjeta(String nombre, Finder hijo) =>
        find.descendant(of: find.widgetWithText(Card, nombre), matching: hijo);

    testWidgets('sin elegir nada, la marca está en el tradicional y no se ofrece usarlo', (tester) async {
      await mostrar(tester);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('el menú de un rosario propio lo elige; el tradicional ofrece volver', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
      final p = await mostrar(tester);
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      await tocar(tester, find.text(usar));
      expect(p.rosarioDeInicio, r.id);
      expect(enLaTarjeta('De mi familia', find.text(marca)), findsOneWidget);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsNothing);

      // El elegido ya no lo ofrece en su menú; solo queda el botón del tradicional.
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      expect(find.text('Duplicar'), findsOneWidget);
      expect(find.text(usar), findsOneWidget);
      Navigator.of(tester.element(find.text('Duplicar'))).pop();
      await tester.pumpAndSettle();

      await tocar(tester, enLaTarjeta('Rosario tradicional', find.text(usar)));
      expect(p.rosarioDeInicio, isNull);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('un rosario que no se puede rezar no se ofrece', (tester) async {
      await biblioteca.crearRosario('Sin oraciones');
      await mostrar(tester);
      await tocar(tester, find.byTooltip('Opciones de Sin oraciones'));
      expect(find.text('Duplicar'), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('si se borra el elegido, la marca vuelve al tradicional y la elección se guarda', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
      final p = await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      await tocar(tester, find.text('Eliminar'));
      await tocar(tester, find.widgetWithText(BotonDestructivo, 'Eliminar'));
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
      expect(p.rosarioDeInicio, r.id);
    });
  });
}
