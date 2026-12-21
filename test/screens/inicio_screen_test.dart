import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/screens/inicio_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';
import '../support/resumen_pasos.dart';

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
    await tester.pumpWidget(envolver(const InicioScreen(), preferencias: p, biblioteca: biblioteca, sesion: sesion));
    await tester.pumpAndSettle();
    return p;
  }

  void sonLosPasosDeSiempre() {
    final referencia = File('test/fixtures/pasos_tradicional.json').readAsStringSync();
    expect(jsonEncode(resumenPasos(sesion.pasos)), jsonEncode(jsonDecode(referencia)));
  }

  testWidgets('sin elegir nada, dice que empieza el tradicional y da los mismos 93 pasos de siempre', (tester) async {
    await mostrar(tester);
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    expect(sesion.pasos, hasLength(93));
    sonLosPasosDeSiempre();
  });

  testWidgets('empieza el rosario elegido, como «Rezar» en Mis rosarios', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    expect(sesion.pasos, hasLength(65)); // 5 misterios: anuncio, Padre Nuestro, 10 Ave Marías y Gloria
    expect(sesion.pasos.first.nombreParte, 'Misterios del día');
  });

  testWidgets('si el elegido se borró, vuelve al tradicional sin olvidar la elección', (tester) async {
    final p = await mostrar(tester, preferencias: {'pref_rosario_inicio': 'ya-no-existe'});
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    sonLosPasosDeSiempre();
    expect(p.rosarioDeInicio, 'ya-no-existe');
  });

  testWidgets('si el elegido quedó vacío, vuelve al tradicional', (tester) async {
    final r = await biblioteca.crearRosario('Sin oraciones');
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
  });

  testWidgets('si el elegido se vacía y luego se deshace, vuelve a ser el que empieza', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    await biblioteca.guardarRosario(r.copyWith(partes: const []));
    await tester.pump();
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await biblioteca.guardarRosario(r);
    await tester.pump();
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
  });

  testWidgets('la línea cambia en cuanto se elige otro rosario', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: false);
    final p = await mostrar(tester);
    p.elegirRosarioDeInicio(r.id);
    await tester.pump();
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
  });

  group('Cambiar', () {
    setUp(() => biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())));

    testWidgets('lista el tradicional y los rosarios que se pueden rezar, en orden, con el elegido marcado',
        (tester) async {
      await biblioteca.cargar();
      await biblioteca.crearRosario('Sin oraciones');
      await mostrar(tester);
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      expect(find.text('Elige qué rosario empieza'), findsOneWidget);
      final nombres = ['Rosario tradicional', 'Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos'];
      final alturas = [for (final n in nombres) tester.getRect(find.widgetWithText(ListTile, n)).top];
      expect(alturas, [...alturas]..sort());
      expect(find.text('Sin oraciones'), findsNothing);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Rosario tradicional')).selected, isTrue);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Divina Misericordia')).selected, isFalse);
    });

    testWidgets('tocar uno lo guarda y cierra la hoja; el tradicional vuelve a "sin elección"', (tester) async {
      await biblioteca.cargar();
      final divina = biblioteca.rosariosPropios.firstWhere((r) => r.nombre == 'Divina Misericordia');
      final p = await mostrar(tester);
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      await tocar(tester, find.text('Divina Misericordia'));
      expect(find.text('Elige qué rosario empieza'), findsNothing);
      expect(p.rosarioDeInicio, divina.id);
      expect(find.text('Divina Misericordia · Cambiar'), findsOneWidget);

      await tocar(tester, find.text('Divina Misericordia · Cambiar'));
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Divina Misericordia')).selected, isTrue);
      await tocar(tester, find.text('Rosario tradicional'));
      expect(p.rosarioDeInicio, isNull);
      expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    });
  });

  testWidgets('la línea mide 48 dp o más, y el lector de pantalla la lee y la activa', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester);
      final linea = find.ancestor(of: find.text('Rosario tradicional · Cambiar'), matching: find.byType(TextButton));
      expect(tester.getSize(linea).height, greaterThanOrEqualTo(48));
      const lectura = 'Rosario que empieza: Rosario tradicional. Cambiar';
      expect(find.bySemanticsLabel(lectura), findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(lectura));
      await tester.pumpAndSettle();
      expect(find.text('Elige qué rosario empieza'), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });
}
