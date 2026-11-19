import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('crear un rosario, rezarlo completo y encontrarlo igual al reabrir la app', (tester) async {
    final almacen = AlmacenEnMemoria();
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Mis rosarios'));
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Crear'));
    await tocar(tester, find.text('Agregar oraciones'));
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await tester.enterText(find.byType(TextField).first, 'gloria');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Gloria'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.text('Rezar'));

    expect(find.text('Inicio · 1\u00A0de\u00A01'), findsOneWidget);
    expect(find.text('Gloria'), findsOneWidget);
    await tocar(tester, find.text('Terminar Rosario'));
    expect(find.text('Comenzar a Rezar'), findsOneWidget);

    // La app se vuelve a abrir con los mismos datos guardados.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    await tester.scrollUntilVisible(find.text('De mi familia'), 300);
    expect(find.text('De mi familia'), findsOneWidget);
    expect(find.text('1 parte, 1 paso'), findsOneWidget);
  });

  testWidgets('Comenzar a Rezar sigue iniciando el tradicional con sus 93 pasos', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Comenzar a Rezar'));
    final contexto = tester.element(find.text('Continuar'));
    expect(Provider.of<RosarioSession>(contexto, listen: false).pasos, hasLength(93));
  });
}
