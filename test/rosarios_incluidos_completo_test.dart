import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('una instalación nueva trae los tres rosarios; Siete Dolores se reza en 77 pasos', (tester) async {
    final almacen = AlmacenEnMemoria(inicial: const DatosUsuario());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    for (final nombre in ['Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos']) {
      await tester.scrollUntilVisible(find.text(nombre), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(nombre), findsOneWidget);
    }

    await tocar(tester, find.text('Siete Dolores de María'));
    expect(find.text('Los siete dolores'), findsOneWidget);
    expect(find.text('La profecía de Simeón'), findsOneWidget);
    expect(find.text('7.'), findsOneWidget);

    await tocar(tester, find.text('Rezar'));
    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(77));
    const hitos = <int, List<String>>{
      0: ['Señal de la Cruz'],
      2: ['Meditación 1', 'La profecía de Simeón'],
      4: ['Ave María · 1\u00A0de\u00A07'],
      62: ['Meditación 7', 'La sepultura de Jesús'],
      76: ['Oración de Nuestra Señora de los Dolores'],
    };
    for (var paso = 0; paso < 77; paso++) {
      for (final esperado in hitos[paso] ?? const <String>[]) {
        expect(find.text(esperado), findsWidgets, reason: 'paso $paso: $esperado');
      }
      await tester.tap(find.text(paso == 76 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });

  testWidgets('un rosario incluido borrado no vuelve al abrir la app otra vez', (tester) async {
    final almacen = AlmacenEnMemoria(inicial: const DatosUsuario());
    final primera = BibliotecaService(almacen: almacen);
    await primera.cargar();
    await primera.eliminarRosario(primera.rosariosPropios.last.id);
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    expect(find.text('Por los difuntos'), findsNothing);
    await tester.scrollUntilVisible(find.text('Siete Dolores de María'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Siete Dolores de María'), findsOneWidget);
  });
}
