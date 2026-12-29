import 'package:app_resar_rosario/screens/bienvenida_screen.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<PreferencesService> abrirBienvenida(WidgetTester tester) async {
    final preferencias = await preferenciasDePrueba({'pref_guia_vista': false});
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const BienvenidaScreen()),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
      preferencias: preferencias,
    ));
    await tocar(tester, find.text('Abrir'));
    return preferencias;
  }

  testWidgets('es una sola pantalla, con los textos del diseño', (tester) async {
    await abrirBienvenida(tester);
    expect(find.text('Bienvenido a Santo Rosario'), findsOneWidget);
    expect(
      find.text('Elige el tamaño de la letra. Después, la app te irá explicando cada cosa mientras la usas.'),
      findsOneWidget,
    );
    expect(find.text('Siguiente'), findsNothing);
    expect(find.text('Empezar'), findsOneWidget);
  });

  testWidgets('el control cambia el tamaño de la letra en ese momento', (tester) async {
    final preferencias = await abrirBienvenida(tester);
    await tester.drag(find.byType(Slider), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(preferencias.textScaleFactor, 2.0);
    expect(find.text('200 %'), findsOneWidget);
  });

  testWidgets('Empezar la cierra y la deja vista', (tester) async {
    final preferencias = await abrirBienvenida(tester);
    expect(preferencias.guiaVista, isFalse);
    await tocar(tester, find.text('Empezar'));
    expect(find.byType(BienvenidaScreen), findsNothing);
    expect(preferencias.guiaVista, isTrue);
  });

  testWidgets('un doble toque en Empezar no cierra también la pantalla de abajo', (tester) async {
    await abrirBienvenida(tester);
    await tester.tap(find.text('Empezar'));
    await tester.pump();
    await tester.tap(find.text('Empezar'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
  });

  testWidgets('el botón Atrás del sistema la cierra y la deja vista', (tester) async {
    final preferencias = await abrirBienvenida(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BienvenidaScreen), findsNothing);
    expect(preferencias.guiaVista, isTrue);
  });
}
