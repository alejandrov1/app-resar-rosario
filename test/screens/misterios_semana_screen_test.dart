import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/screens/misterios_semana_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> mostrar(WidgetTester tester, DateTime dia) async {
    await tester.pumpWidget(envolver(
      const MisteriosSemanaScreen(),
      preferencias: await preferenciasDePrueba(),
      sesion: RosarioSession(reloj: () => dia),
    ));
    await tester.pumpAndSettle();
  }

  test('los días de cada grupo', () {
    expect(diasDe(TipoMisterio.gozosos), 'Lunes y sábado');
    expect(diasDe(TipoMisterio.luminosos), 'Jueves');
    expect(diasDe(TipoMisterio.dolorosos), 'Martes y viernes');
    expect(diasDe(TipoMisterio.gloriosos), 'Miércoles y domingo');
  });

  testWidgets('muestra los 4 grupos en el orden de siempre, con sus días y sus 5 misterios', (tester) async {
    await mostrar(tester, lunes);
    final titulos = ['Misterios gozosos', 'Misterios luminosos', 'Misterios dolorosos', 'Misterios gloriosos'];
    final alturas = [for (final t in titulos) tester.getTopLeft(find.text(t)).dy];
    expect(alturas, [...alturas]..sort());
    expect(find.text('Lunes y sábado'), findsOneWidget);
    for (final tipo in TipoMisterio.values) {
      for (final nombre in misteriosPorTipo[tipo]!) {
        expect(find.text(nombre), findsOneWidget);
      }
    }
  });

  testWidgets('marca el grupo de hoy', (tester) async {
    await mostrar(tester, lunes);
    final tarjeta = find.ancestor(of: find.text('Hoy'), matching: find.byType(Card));
    expect(find.descendant(of: tarjeta, matching: find.text('Misterios gozosos')), findsOneWidget);
  });

  testWidgets('abre desplazada hasta el grupo de hoy', (tester) async {
    await mostrar(tester, DateTime(2026, 11, 15, 8)); // domingo: gloriosos, la última tarjeta
    expect(find.text('Misterios gloriosos').hitTestable(), findsOneWidget);
    expect(find.text('Misterios gozosos').hitTestable(), findsNothing);
  });

  testWidgets('se abre desde el menú y Atrás vuelve a Inicio', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Qué se medita cada día'), findsOneWidget);
    await tocar(tester, find.text('Misterios de la semana'));
    expect(find.byType(MisteriosSemanaScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });
}
