import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/editor_parte_libre_screen.dart';
import 'package:app_resar_rosario/screens/mis_oraciones_screen.dart';
import 'package:app_resar_rosario/screens/oracion_form_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<ParteLibre?> resultados;
  late BibliotecaService biblioteca;
  final base = ParteLibre(
    id: 'p',
    nombre: 'Inicio',
    elementos: [
      ElementoParte(id: 'e1', oracionId: idDeApp('gloria')),
      ElementoParte(id: 'e2', oracionId: idDeApp('avemaria'), veces: 10),
    ],
    misterios: const SinMisterios(),
  );

  setUp(() {
    resultados = [];
    var n = 0;
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(), nuevoId: () => 'nuevo${n++}');
  });

  Widget anfitrion(Future<void> Function(BuildContext context) alTocar) => Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () => alTocar(context), child: const Text('Abrir')),
        ),
      );

  Future<void> abrir(WidgetTester tester, {ParteLibre? parte, bool nueva = false}) async {
    await tester.pumpWidget(envolver(
      anfitrion((context) async => resultados.add(await EditorParteLibreScreen.abrir(context, parte ?? base, nueva: nueva))),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
  }

  Future<void> guardar(WidgetTester tester) => tocar(tester, find.text('Guardar'));

  Finder enTarjeta(String id, Finder objetivo) => find.descendant(of: find.byKey(ValueKey('elemento-$id')), matching: objetivo);

  Finder enRepetir(Finder objetivo) => find.descendant(of: find.byKey(const ValueKey('repetir')), matching: objetivo);

  IconButton boton(WidgetTester tester, Finder tooltip) =>
      tester.widget<IconButton>(find.ancestor(of: tooltip, matching: find.byType(IconButton)));

  testWidgets('la parte necesita un nombre', (tester) async {
    await abrir(tester);
    expect(find.text('Editar oraciones'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '  ');
    await guardar(tester);
    expect(find.text('Escribe un nombre'), findsOneWidget);
    expect(resultados, isEmpty);
  });

  testWidgets('el nombre se guarda sin espacios sobrantes y la parte conserva su id', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).first, ' Oraciones de la mañana ');
    await guardar(tester);
    expect(resultados.single!.nombre, 'Oraciones de la mañana');
    expect(resultados.single!.id, 'p');
  });

  testWidgets('cambiar las veces de una oración', (tester) async {
    await abrir(tester);
    await tocar(tester, enTarjeta('e1', find.byTooltip('Más')));
    await guardar(tester);
    expect(resultados.single!.elementos.first.veces, 2);
    expect(resultados.single!.elementos.last.veces, 10);
  });

  testWidgets('las veces van de 1 a 99', (tester) async {
    await abrir(tester, parte: base.copyWith(elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('gloria'), veces: 99)]));
    expect(boton(tester, enTarjeta('e1', find.byTooltip('Más'))).onPressed, isNull);
    expect(boton(tester, enTarjeta('e1', find.byTooltip('Menos'))).onPressed, isNotNull);
  });

  testWidgets('mover una oración con el menú', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Ave María'));
    expect(find.text('Mover abajo'), findsNothing);
    await tocar(tester, find.text('Mover arriba'));
    await guardar(tester);
    expect(resultados.single!.elementos.map((e) => e.id), ['e2', 'e1']);
  });

  testWidgets('quitar una oración y guardar la quita', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Gloria'));
    await tocar(tester, find.text('Quitar'));
    await guardar(tester);
    expect(resultados.single!.elementos.map((e) => e.id), ['e2']);
  });

  testWidgets('quitar una oración y descartar deja la parte como estaba', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Gloria'));
    await tocar(tester, find.text('Quitar'));
    expect(find.text('Gloria'), findsNothing);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tocar(tester, find.text('Descartar'));
    expect(resultados, [null]);
  });

  testWidgets('agregar una oración de la biblioteca', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Agregar oración'));
    expect(find.text('Elegir oración'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'salve');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Una Salve a la Virgen'));
    expect(find.text('Una Salve a la Virgen'), findsOneWidget);
    await guardar(tester);
    final agregado = resultados.single!.elementos.last;
    expect(agregado.oracionId, idDeApp('salve'));
    expect(agregado.id, startsWith('nuevo'));
    expect(agregado.veces, 1);
  });

  testWidgets('agregar una oración nueva escrita en el momento', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Agregar oración'));
    await tocar(tester, find.byType(FloatingActionButton));
    await tocar(tester, find.text('Escribir'));
    await tester.enterText(find.byType(TextFormField).at(0), 'Por mi familia');
    await tester.enterText(find.byType(TextFormField).at(1), 'Señor, cuida a mi familia.');
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Editar oraciones'), findsOneWidget);
    expect(find.text('Por mi familia'), findsOneWidget);
    await guardar(tester);
    expect(resultados.single!.elementos.last.oracionId, biblioteca.oracionesPropias.single.id);
  });

  testWidgets('repetir la parte de 1 a 20 veces', (tester) async {
    await abrir(tester);
    await tocar(tester, enRepetir(find.byTooltip('Más')));
    await guardar(tester);
    expect((resultados.single!.misterios as SinMisterios).vueltas, 2);
  });

  testWidgets('no se repite más de 20 veces', (tester) async {
    await abrir(tester, parte: base.copyWith(misterios: const SinMisterios(vueltas: 20)));
    expect(boton(tester, enRepetir(find.byTooltip('Más'))).onPressed, isNull);
  });

  testWidgets('una parte de una plantilla muestra lo que anuncia y lo conserva', (tester) async {
    const meditaciones = MeditacionesPropias(['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco', 'Seis', 'Siete']);
    await abrir(tester, parte: base.copyWith(misterios: meditaciones));
    expect(find.byKey(const ValueKey('repetir')), findsNothing);
    expect(find.text('Tiene 7 meditaciones, una por vuelta.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Los siete dolores');
    await guardar(tester);
    expect(resultados.single!.misterios, same(meditaciones));
    expect(resultados.single!.nombre, 'Los siete dolores');
  });

  testWidgets('Ver abre el detalle y desde ahí se edita una oración propia', (tester) async {
    final propia = await biblioteca.guardarOracion(titulo: 'Mi intención', texto: 'Por mi familia');
    await abrir(tester, parte: base.copyWith(elementos: [ElementoParte(id: 'e1', oracionId: propia.id)]));
    await tocar(tester, find.byTooltip('Opciones de Mi intención'));
    await tocar(tester, find.text('Ver'));
    expect(tester.widget<OracionDetalleScreen>(find.byType(OracionDetalleScreen)).oracionId, propia.id);
    await tocar(tester, find.text('Editar'));
    expect(tester.widget<OracionFormScreen>(find.byType(OracionFormScreen)).oracion?.id, propia.id);
  });

  testWidgets('una parte nueva sin cambios no se agrega', (tester) async {
    await abrir(tester, parte: const ParteLibre(id: 'n', nombre: '', elementos: [], misterios: SinMisterios()), nueva: true);
    expect(find.text('Agregar oraciones'), findsOneWidget);
    expect(find.text('Todavía no hay oraciones en esta parte.'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsNothing);
    expect(resultados, [null]);
  });

  testWidgets('con 50 oraciones ya no se agregan más y se explica', (tester) async {
    await abrir(tester, parte: base.copyWith(elementos: [
      for (var i = 0; i < 50; i++) ElementoParte(id: 'e$i', oracionId: idDeApp('gloria')),
    ]));
    expect(find.text('Agregar oración'), findsNothing);
    expect(find.text('Llegaste al máximo de 50 oraciones.'), findsOneWidget);
  });

  testWidgets('un doble toque en Guardar no cierra la pantalla de abajo', (tester) async {
    await tester.pumpWidget(envolver(
      anfitrion((context) => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (host) => Scaffold(
              body: TextButton(
                onPressed: () async => resultados.add(await EditorParteLibreScreen.abrir(host, base)),
                child: const Text('Editor'),
              ),
            ),
          ))),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
    await tocar(tester, find.text('Editor'));
    await tocar(tester, enRepetir(find.byTooltip('Más')));
    final alGuardar = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar')).onPressed!;
    alGuardar();
    await tester.pump(const Duration(milliseconds: 50));
    alGuardar();
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    expect(resultados, hasLength(1));
    expect((resultados.single!.misterios as SinMisterios).vueltas, 2);
  });
}
