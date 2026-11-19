import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/constructor_rosario_screen.dart';
import 'package:app_resar_rosario/screens/mis_oraciones_screen.dart';
import 'package:app_resar_rosario/screens/oracion_form_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late RosarioSession sesion;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    sesion = RosarioSession(reloj: () => lunes);
  });

  Future<void> mostrar(WidgetTester tester, String id) async {
    await tester.pumpWidget(envolver(
      ConstructorRosarioScreen(rosarioId: id),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.pumpAndSettle();
  }

  Future<Rosario> conUnaParte() async {
    final r = await biblioteca.crearRosario('De mi familia');
    final con = r.copyWith(partes: [
      ParteLibre(
        id: 'p1',
        nombre: 'Inicio',
        elementos: [
          ElementoParte(id: 'e1', oracionId: idDeApp('gloria')),
          ElementoParte(id: 'e2', oracionId: idDeApp('avemaria'), veces: 10),
        ],
        misterios: const SinMisterios(),
      ),
    ]);
    await biblioteca.guardarRosario(con);
    return con;
  }

  testWidgets('un rosario vacío explica qué falta y no deja rezar', (tester) async {
    final r = await biblioteca.crearRosario('Nuevo');
    await mostrar(tester, r.id);
    expect(find.text('Agrega al menos una oración para poder rezar.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Rezar')).onPressed, isNull);
  });

  testWidgets('agregar una parte la guarda y la deja abierta', (tester) async {
    final r = await biblioteca.crearRosario('Nuevo');
    await mostrar(tester, r.id);
    await tester.tap(find.text('Agregar parte'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Oraciones de la mañana');
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosarioPorId(r.id)!.partes.single.nombre, 'Oraciones de la mañana');
    expect(find.text('Agregar oración'), findsOneWidget);
  });

  testWidgets('abrir una parte muestra sus oraciones y sus veces', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    expect(find.text('Ave María'), findsNothing);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Ave María'), findsOneWidget);
    expect(find.text('10 veces'), findsOneWidget);
  });

  testWidgets('mover una oración con el menú cambia el orden', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Ave María'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mover arriba'));
    await tester.pumpAndSettle();
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos.first.id, 'e2');
  });

  testWidgets('cambiar las veces de una oración', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Gloria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar veces'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más'));
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos.first.veces, 2);
  });

  testWidgets('quitar una oración se puede deshacer', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Gloria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos, hasLength(1));
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos, hasLength(2));
  });

  testWidgets('el aviso de Deshacer desaparece solo', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Gloria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();
    expect(find.text('Deshacer'), findsNothing);
  });

  testWidgets('el Rosario tradicional es de solo lectura', (tester) async {
    await mostrar(tester, rosarioTradicional.id);
    expect(find.text('Agregar parte'), findsNothing);
    expect(find.byTooltip('Cambiar nombre'), findsNothing);
    expect(find.text('Crear mi versión'), findsOneWidget);
    await tester.tap(find.byTooltip('Abrir Oraciones iniciales'));
    await tester.pumpAndSettle();
    expect(find.text('Señal de la Cruz'), findsOneWidget);
    expect(find.text('Agregar oración'), findsNothing);
    expect(find.byTooltip('Opciones de Señal de la Cruz'), findsNothing);
  });

  testWidgets('Rezar comienza ese rosario', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.text('Rezar'));
    await tester.pumpAndSettle();
    expect(sesion.enInicio, isFalse);
    expect(sesion.pasos, hasLength(11));
  });

  testWidgets('Ver abre el detalle de la oración', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Gloria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver'));
    await tester.pumpAndSettle();
    final detalle = tester.widget<OracionDetalleScreen>(find.byType(OracionDetalleScreen));
    expect(detalle.oracionId, idDeApp('gloria'));
  });

  testWidgets('Editar abre el formulario de una oración propia', (tester) async {
    final propia = await biblioteca.guardarOracion(titulo: 'Mi intención', texto: 'Por mi familia');
    final r = await biblioteca.crearRosario('De mi familia');
    await biblioteca.guardarRosario(r.copyWith(partes: [
      ParteLibre(
        id: 'p1',
        nombre: 'Inicio',
        elementos: [ElementoParte(id: 'e1', oracionId: propia.id)],
        misterios: const SinMisterios(),
      ),
    ]));
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Mi intención'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    final formulario = tester.widget<OracionFormScreen>(find.byType(OracionFormScreen));
    expect(formulario.oracion?.id, propia.id);
  });

  testWidgets('una oración de la app no ofrece Editar', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de Gloria'));
    await tester.pumpAndSettle();
    expect(find.text('Ver'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
  });

  Future<Rosario> conDosPartes() async {
    final r = await biblioteca.crearRosario('De mi familia');
    ParteLibre parte(String id, String nombre) => ParteLibre(
          id: id,
          nombre: nombre,
          elementos: [ElementoParte(id: 'e-$id', oracionId: idDeApp('gloria'))],
          misterios: const SinMisterios(),
        );
    final con = r.copyWith(partes: [parte('p1', 'Inicio'), parte('p2', 'Final')]);
    await biblioteca.guardarRosario(con);
    return con;
  }

  List<String> nombresGuardados(String id) => [for (final p in biblioteca.rosarioPorId(id)!.partes) p.nombre];

  testWidgets('un rosario que no existe muestra un aviso y se puede regresar', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ConstructorRosarioScreen(rosarioId: 'no-existe')),
          ),
          child: const Text('Abrir'),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Este rosario ya no existe.'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('el título de la parte anuncia su posición', (tester) async {
    final r = await conDosPartes();
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester, r.id);
      expect(find.bySemanticsLabel(RegExp('Parte 1 de 2: Inicio')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Parte 2 de 2: Final')), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('eliminar una parte se puede deshacer', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar parte'));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Final']);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Inicio', 'Final']);
  });

  testWidgets('duplicar una parte pone la copia justo después', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicar parte'));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Inicio', 'Inicio', 'Final']);
    final partes = biblioteca.rosarioPorId(r.id)!.partes;
    expect(partes[1].id, isNot('p1'));
    expect((partes[1] as ParteLibre).elementos.single.id, isNot('e-p1'));
  });

  testWidgets('mover una parte hacia abajo cambia el orden', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Mover arriba'), findsNothing);
    await tester.tap(find.text('Mover abajo'));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Final', 'Inicio']);
  });

  testWidgets('Editar parte guarda las vueltas', (tester) async {
    final r = await conUnaParte();
    await mostrar(tester, r.id);
    await tester.tap(find.byTooltip('Abrir Inicio'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Editar parte'));
    await tester.tap(find.text('Editar parte'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más'));
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).misterios.vueltas, 2);
  });

  testWidgets('arrastrar el asa de una parte la cambia de lugar', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tester.drag(find.byIcon(Icons.drag_handle).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Final', 'Inicio']);
  });

  group('el motivo de no rezar', () {
    const motivoVacio = 'Agrega al menos una oración para poder rezar.';

    Future<Rosario> muyLargo() async {
      final r = await biblioteca.crearRosario('Larguísimo');
      final con = r.copyWith(partes: [
        for (var i = 0; i < LimitesBiblioteca.partes; i++)
          ParteLibre(
            id: 'p$i',
            nombre: 'Parte $i',
            elementos: [ElementoParte(id: 'e$i', oracionId: idDeApp('gloria'), veces: LimitesBiblioteca.veces)],
            misterios: const SinMisterios(),
          ),
      ]);
      await biblioteca.guardarRosario(con);
      return con;
    }

    testWidgets('tocar Rezar desactivado muestra el motivo en un tooltip', (tester) async {
      final r = await biblioteca.crearRosario('Nuevo');
      await mostrar(tester, r.id);
      expect(find.text(motivoVacio), findsOneWidget); // el aviso de la lista
      await tester.tap(find.widgetWithText(FilledButton, 'Rezar'));
      await tester.pumpAndSettle();
      expect(find.text(motivoVacio), findsNWidgets(2)); // aviso de la lista y tooltip
    });

    testWidgets('con el aviso fuera de la pantalla el tooltip aún lo dice', (tester) async {
      final r = await muyLargo();
      await mostrar(tester, r.id);
      final motivo = find.textContaining('Este rosario es muy largo');
      expect(motivo, findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(motivo, findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Rezar'));
      await tester.pumpAndSettle();
      expect(motivo, findsOneWidget);
    });

    testWidgets('si se puede rezar, Rezar no tiene tooltip', (tester) async {
      final r = await conUnaParte();
      await mostrar(tester, r.id);
      expect(
        find.ancestor(of: find.widgetWithText(FilledButton, 'Rezar'), matching: find.byType(Tooltip)),
        findsNothing,
      );
    });
  });
}
