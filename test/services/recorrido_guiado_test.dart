import 'package:app_resar_rosario/logic/recorrido.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/recorrido_guiado.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferencesService prefs;
  late RosarioSession sesion;
  late RecorridoGuiado recorrido;

  Future<void> abrir(WidgetTester tester) async {
    prefs = await preferenciasDePrueba({'pref_recorrido_visto': false, 'pref_rosario_inicio': 'mio'});
    sesion = RosarioSession(reloj: () => lunes);
    final navegador = GlobalKey<NavigatorState>();
    recorrido = RecorridoGuiado(
      preferencias: prefs,
      sesion: sesion,
      navegador: navegador,
      pantallas: {
        for (final lugar in LugarRecorrido.values.skip(2))
          lugar: () => MaterialPageRoute<void>(builder: (_) => Text(lugar.name)),
      },
    );
    addTearDown(recorrido.dispose);
    addTearDown(sesion.dispose);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navegador,
      home: ListenableBuilder(
        listenable: sesion,
        builder: (_, _) => Text(sesion.enInicio ? 'inicio' : 'rezo'),
      ),
    ));
  }

  Future<void> avanzar(WidgetTester tester) async {
    await tester.pump(RecorridoGuiado.pausa);
    recorrido.siguiente();
    await tester.pumpAndSettle();
  }

  void enSuLugar(PasoRecorrido paso) {
    expect(recorrido.paso, paso);
    expect(find.text(paso.lugar.name), findsOneWidget, reason: paso.id);
    expect(sesion.enInicio, paso.lugar != LugarRecorrido.rezo, reason: paso.id);
    if (!sesion.enInicio) expect(sesion.indice, paso.indiceRezo, reason: paso.id);
  }

  testWidgets('recorre los 15 pasos y cada uno queda en su pantalla; de regreso también', (tester) async {
    await abrir(tester);
    recorrido.empezar();
    for (final paso in PasoRecorrido.values) {
      enSuLugar(paso);
      if (paso != PasoRecorrido.fin) await avanzar(tester);
    }
    for (final paso in PasoRecorrido.values.reversed.skip(1).take(13)) {
      await tester.pump(RecorridoGuiado.pausa);
      recorrido.anterior();
      await tester.pumpAndSettle();
      enSuLugar(paso);
    }
    await tester.pump(RecorridoGuiado.pausa);
  });

  testWidgets('saltar desde cualquier paso deja Inicio, sin rezo y sin pantallas encima', (tester) async {
    await abrir(tester);
    for (final hasta in PasoRecorrido.values) {
      recorrido.empezar();
      await tester.pumpAndSettle();
      while (recorrido.paso != hasta) {
        await avanzar(tester);
      }
      recorrido.saltar();
      await tester.pumpAndSettle();
      expect(recorrido.activo, isFalse, reason: hasta.id);
      expect(sesion.enInicio, isTrue, reason: hasta.id);
      expect(find.text('inicio'), findsOneWidget, reason: hasta.id);
    }
  });

  testWidgets('queda visto en cuanto empieza', (tester) async {
    await abrir(tester);
    expect(prefs.recorridoVisto, isFalse);
    recorrido.empezar();
    expect(prefs.recorridoVisto, isTrue);
    await tester.pump(RecorridoGuiado.pausa);
  });

  testWidgets('reza el tradicional y no cambia el rosario elegido para Inicio', (tester) async {
    await abrir(tester);
    recorrido.empezar();
    while (recorrido.paso != PasoRecorrido.rezoContinuar) {
      await avanzar(tester);
    }
    expect(sesion.pasos, hasLength(93));
    recorrido.saltar();
    expect(prefs.rosarioDeInicio, 'mio');
  });

  testWidgets('un doble toque avanza un solo paso, y saltar no espera', (tester) async {
    await abrir(tester);
    recorrido.empezar();
    await tester.pump(RecorridoGuiado.pausa);
    recorrido
      ..siguiente()
      ..siguiente();
    expect(recorrido.paso, PasoRecorrido.inicioMisterios);
    recorrido.saltar();
    expect(recorrido.activo, isFalse);
  });

  testWidgets('en el saludo y en el primer paso, regresar lo cierra; en el final, seguir también', (tester) async {
    await abrir(tester);
    for (final conSaludo in [true, false]) {
      recorrido.empezar(conSaludo: conSaludo);
      expect(recorrido.paso, conSaludo ? PasoRecorrido.saludo : PasoRecorrido.inicioMisterios);
      await tester.pump(RecorridoGuiado.pausa);
      recorrido.anterior();
      expect(recorrido.activo, isFalse);
    }
    recorrido.empezar();
    while (recorrido.activo) {
      await avanzar(tester);
    }
    expect(find.text('inicio'), findsOneWidget);
  });
}
