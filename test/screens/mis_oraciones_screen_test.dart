import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/mis_oraciones_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late CompartirFalso compartir;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    compartir = CompartirFalso();
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.pumpWidget(envolver(
      const MisOracionesScreen(),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(compartir: compartir),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('busca sin importar acentos ni mayúsculas', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'AVE MARIA');
    await tester.pumpAndSettle();
    expect(find.text('Ave María'), findsOneWidget);
    expect(find.text('Padre Nuestro'), findsNothing);
  });

  testWidgets('el filtro Mías muestra solo las propias', (tester) async {
    await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Señor, danos paz.');
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    expect(find.text('Por la paz'), findsOneWidget);
    expect(find.text('Ave María'), findsNothing);
  });

  testWidgets('sin oraciones propias invita a crear una', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no tienes oraciones propias.'), findsOneWidget);
  });

  testWidgets('una oración de la app se comparte y se copia, y no se edita', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'ave maria');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ave María'));
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Crear mi versión'), findsOneWidget);

    await tester.tap(find.text('Compartir'));
    await tester.pump();
    expect(compartir.compartidos, ['Ave María']);
    await tester.tap(find.text('Copiar'));
    await tester.pumpAndSettle();
    expect(compartir.copiados, ['Ave María']);
    expect(find.text('Oración copiada'), findsOneWidget);
  });

  testWidgets('crear mi versión deja una oración propia', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'ave maria');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ave María'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear mi versión'));
    await tester.pumpAndSettle();
    expect(biblioteca.oracionesPropias.single.titulo, 'Ave María (mi versión)');
    expect(find.text('Editar'), findsOneWidget);
  });

  testWidgets('eliminar una oración en uso pide confirmación y nombra los rosarios', (tester) async {
    final o = await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Texto');
    await biblioteca.crearRosario('De mi familia').then((r) => biblioteca.guardarRosario(r.copyWith(partes: [
          ParteRosario(id: 'p', nombre: 'P', elementos: [ElementoParte(id: 'e', oracionId: o.id)], misterios: const SinMisterios()),
        ])));
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por la paz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('De mi familia'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(biblioteca.oracionesPropias, isEmpty);
  });

  testWidgets('Nueva ofrece escribir y pegar', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Nueva'));
    await tester.pumpAndSettle();
    expect(find.text('Escribir'), findsOneWidget);
    expect(find.text('Pegar'), findsOneWidget);
  });
}
