import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/screens/mis_rosarios_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late RosarioSession sesion;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    sesion = RosarioSession(reloj: () => lunes);
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.pumpWidget(envolver(
      const MisRosariosScreen(),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('el Rosario tradicional siempre está y se puede rezar', (tester) async {
    await mostrar(tester);
    expect(find.text('Rosario tradicional'), findsOneWidget);
    expect(find.text('3 partes, 93 pasos'), findsOneWidget);
    expect(find.text('Eliminar'), findsNothing);
    await tester.tap(find.text('Rezar').first);
    await tester.pumpAndSettle();
    expect(sesion.pasos, hasLength(93));
  });

  testWidgets('crear un rosario en blanco abre el constructor', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear rosario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar en blanco'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosariosPropios.single.nombre, 'De mi familia');
    expect(find.text('Agregar misterios'), findsOneWidget);
  });

  testWidgets('crear desde el tradicional hace una copia editable', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear rosario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partir de una plantilla o del tradicional'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rosario tradicional').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mi versión');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosariosPropios.single.partes, hasLength(3));
  });

  testWidgets('partir de una plantilla no ofrece los rosarios propios', (tester) async {
    await biblioteca.crearRosario('Solo mío');
    await mostrar(tester);
    await tester.tap(find.text('Crear rosario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partir de una plantilla o del tradicional'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(SimpleDialog), matching: find.text('Solo mío')), findsNothing);
    expect(find.descendant(of: find.byType(SimpleDialog), matching: find.text('Rosario tradicional')), findsOneWidget);
  });

  testWidgets('duplicar y eliminar un rosario propio', (tester) async {
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    await tester.scrollUntilVisible(find.text('Duplicar'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicar'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosariosPropios, hasLength(2));

    await tester.ensureVisible(find.text('Eliminar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar').first);
    await tester.pumpAndSettle();
    expect(find.text('Eliminar rosario'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosariosPropios, hasLength(1));
  });

  testWidgets('avisa si los datos se recuperaron de un respaldo', (tester) async {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true)));
    await biblioteca.cargar();
    await mostrar(tester);
    expect(find.textContaining('dañados'), findsOneWidget);
  });

  testWidgets('avisa si no se pudo guardar', (tester) async {
    final almacen = AlmacenEnMemoria()..fallarAlGuardar = true;
    biblioteca = BibliotecaService(almacen: almacen);
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    expect(find.textContaining('No se pudieron guardar'), findsOneWidget);
  });
}
