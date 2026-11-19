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

  testWidgets('crear un rosario en blanco, rezarlo completo y encontrarlo igual al reabrir la app', (tester) async {
    final almacen = AlmacenEnMemoria();
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Mis rosarios'));
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    expect(find.text('¿Quieres que se anuncien los misterios del día?'), findsOneWidget);
    await tocar(tester, find.text('Sí'));
    expect(find.text('Misterios del día'), findsOneWidget);
    await tocar(tester, find.text('Rezar'));

    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(65));
    expect(find.text('Misterios Gozosos · 1 de 5'), findsOneWidget);
    expect(find.text('1.º Misterio Gozoso'), findsOneWidget);
    for (var paso = 0; paso < 65; paso++) {
      await tester.tap(find.text(paso == 64 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);

    // La app se vuelve a abrir con los mismos datos guardados.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    await tester.scrollUntilVisible(find.text('De mi familia'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('1 parte, 65 pasos'), findsOneWidget);
  });

  testWidgets('Comenzar a Rezar sigue iniciando el tradicional con sus 93 pasos', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Comenzar a Rezar'));
    final contexto = tester.element(find.text('Continuar'));
    expect(Provider.of<RosarioSession>(contexto, listen: false).pasos, hasLength(93));
  });
}
