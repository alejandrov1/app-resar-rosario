import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/oracion_form_screen.dart';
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
  late List<Oracion?> resultados;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    compartir = CompartirFalso();
    resultados = [];
  });

  Future<void> abrir(WidgetTester tester, {Oracion? oracion, String textoInicial = ''}) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                resultados.add(await OracionFormScreen.abrir(context, oracion: oracion, textoInicial: textoInicial)),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(compartir: compartir),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('sin título ni texto no guarda y lo indica', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un título'), findsOneWidget);
    expect(find.text('Escribe el texto de la oración'), findsOneWidget);
    expect(biblioteca.oracionesPropias, isEmpty);
  });

  testWidgets('guarda una oración nueva', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Por la paz');
    await tester.enterText(find.byType(TextFormField).at(1), 'Señor, danos tu paz.');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(resultados.single!.titulo, 'Por la paz');
    expect(biblioteca.oracionesPropias.single.texto, 'Señor, danos tu paz.');
  });

  testWidgets('Pegar agrega el texto del portapapeles', (tester) async {
    compartir.portapapeles = 'Texto copiado';
    await abrir(tester);
    await tester.tap(find.text('Pegar'));
    await tester.pumpAndSettle();
    expect(find.text('Texto copiado'), findsOneWidget);
  });

  testWidgets('Pegar sin texto lo avisa', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Pegar'));
    await tester.pumpAndSettle();
    expect(find.text('No hay texto para pegar'), findsOneWidget);
  });

  testWidgets('avisa cuántos rosarios se actualizarán al editar', (tester) async {
    final o = await biblioteca.guardarOracion(titulo: 'Uno', texto: 'Texto');
    final r = await biblioteca.crearRosario('Mío');
    await biblioteca.guardarRosario(r.copyWith(partes: [
      ParteRosario(id: 'p', nombre: 'P', elementos: [ElementoParte(id: 'e', oracionId: o.id)], misterios: const SinMisterios()),
    ]));
    await abrir(tester, oracion: o);
    expect(find.text('Editar oración'), findsOneWidget);
    expect(find.text('Se actualizará en 1 rosario.'), findsOneWidget);
  });

  testWidgets('cerrar con cambios pregunta; sin cambios no', (tester) async {
    await abrir(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsNothing);
    expect(resultados, [null]);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Algo');
    await tester.pump();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
  });

  testWidgets('un texto recibido cuenta como cambio y queda cargado', (tester) async {
    await abrir(tester, textoInicial: 'Texto recibido');
    expect(find.text('Texto recibido'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
  });
}
