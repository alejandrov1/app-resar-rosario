import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('armar un rosario con bloques y partes, rezarlo completo y encontrarlo igual al reabrir la app', (tester) async {
    final almacen = AlmacenEnMemoria();
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();

    // Crear en blanco: nombre y anuncio de los misterios del día.
    await tocar(tester, find.text('Mis rosarios'));
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    await tocar(tester, find.text('Sí'));

    // El bloque: 9 Ave Marías y una jaculatoria del tradicional.
    await tocar(tester, find.text('Editar'));
    await tocar(tester, find.descendant(of: find.byKey(const ValueKey('selector-aves')), matching: find.byTooltip('Menos')));
    await tocar(tester, find.text('Agregar jaculatoria'));
    await tocar(tester, find.text('Oh, Jesús mío').first);
    await tocar(tester, find.text('Guardar'));
    expect(find.textContaining('9 Ave Marías'), findsOneWidget);

    // Una parte libre con la Señal de la Cruz, que se sube al principio.
    await tester.scrollUntilVisible(find.text('Agregar oraciones'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar oraciones'));
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await tester.enterText(find.byType(TextField).first, 'senal');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Señal de la Cruz'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Mover arriba'));

    // Un segundo conjunto: copia del primero, cambiada a los misterios dolorosos con 10 Ave Marías y sin jaculatorias.
    // (El pie ya no ofrece "Agregar misterios" cuando el rosario tiene uno.)
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de Misterios del día'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await tocar(tester, find.text('Duplicar'));
    // La copia es la última tarjeta y puede no estar construida todavía: se baja hasta el final de la lista.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Editar').last);
    await tocar(tester, find.text('Un grupo fijo'));
    await tocar(tester, find.text('Dolorosos'));
    await tocar(tester, find.descendant(of: find.byKey(const ValueKey('selector-aves')), matching: find.byTooltip('Más')));
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    await tocar(tester, find.text('Quitar'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Misterios dolorosos'), findsOneWidget);

    // Rezarlo completo: 1 + 5 × (1 + 1 + 9 + 1 + 1) + 5 × (1 + 1 + 10 + 1) = 131 pasos.
    await tocar(tester, find.text('Rezar'));
    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(131));
    const hitos = <int, List<String>>{
      0: ['Inicio · 1\u00A0de\u00A01', 'Señal de la Cruz'],
      1: ['Misterios Gozosos · 1\u00A0de\u00A05', '1.º Misterio Gozoso'],
      3: ['Ave María · 1\u00A0de\u00A09'],
      11: ['Ave María · 9\u00A0de\u00A09'],
      12: ['Gloria'],
      13: ['Oh, Jesús mío'],
      14: ['Misterios Gozosos · 2\u00A0de\u00A05', '2.º Misterio Gozoso'],
      66: ['Misterios Dolorosos · 1\u00A0de\u00A05', '1.º Misterio Doloroso'],
      130: ['Misterios Dolorosos · 5\u00A0de\u00A05', 'Gloria'],
    };
    for (var paso = 0; paso < 131; paso++) {
      for (final esperado in hitos[paso] ?? const <String>[]) {
        expect(find.text(esperado), findsOneWidget, reason: 'paso $paso: $esperado');
      }
      await tester.tap(find.text(paso == 130 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);

    // La app se vuelve a abrir con los mismos datos guardados.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    await tester.scrollUntilVisible(find.text('De mi familia'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('3 partes, 131 pasos'), findsOneWidget);
    final guardado = almacen.datos.rosarios.single;
    expect(guardado.partes.map((p) => p.nombre), ['Inicio', 'Misterios del día', 'Misterios dolorosos']);
    final bloque = guardado.partes[1] as BloqueMisterios;
    expect(bloque.avesMarias, 9);
    expect(bloque.jaculatorias, ['app:oh_jesus']);
  });

  testWidgets('Comenzar a Rezar sigue iniciando el tradicional con sus 93 pasos', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Comenzar a Rezar'));
    final contexto = tester.element(find.text('Continuar'));
    expect(Provider.of<RosarioSession>(contexto, listen: false).pasos, hasLength(93));
  });
}
