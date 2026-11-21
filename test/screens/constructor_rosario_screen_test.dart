import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/constructor_rosario_screen.dart';
import 'package:app_resar_rosario/screens/editor_bloque_screen.dart';
import 'package:app_resar_rosario/screens/editor_parte_libre_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/widgets/camino_cuentas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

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

  ParteLibre libre(String id, String nombre, [List<ElementoParte>? elementos]) => ParteLibre(
        id: id,
        nombre: nombre,
        elementos: elementos ?? [ElementoParte(id: 'e-$id', oracionId: idDeApp('gloria'))],
        misterios: const SinMisterios(),
      );

  Future<Rosario> conPartes(List<ParteRosario> partes) async {
    final r = await biblioteca.crearRosario('De mi familia');
    final con = r.copyWith(partes: partes);
    await biblioteca.guardarRosario(con);
    return con;
  }

  Future<Rosario> conDosPartes() => conPartes([libre('p1', 'Inicio'), libre('p2', 'Final')]);

  List<String> nombresGuardados(String id) => [for (final p in biblioteca.rosarioPorId(id)!.partes) p.nombre];

  testWidgets('cada parte es una tarjeta con su nombre y lo que reza en palabras', (tester) async {
    final r = await conPartes([
      libre('p1', 'Inicio', [
        ElementoParte(id: 'e1', oracionId: idDeApp('gloria')),
        ElementoParte(id: 'e2', oracionId: idDeApp('avemaria'), veces: 10),
      ]),
      BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), jaculatorias: [idDeApp('oh_jesus')]),
    ]);
    await mostrar(tester, r.id);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Gloria, Ave María (10 veces)'), findsOneWidget);
    expect(find.text('Misterios del día'), findsOneWidget);
    expect(find.text('5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: Oh, Jesús mío'), findsOneWidget);
    expect(find.text('Editar'), findsNWidgets(2));
  });

  testWidgets('las tarjetas van unidas por un camino que el lector de pantalla no anuncia', (tester) async {
    final r = await conPartes([libre('p1', 'Inicio'), libre('p2', 'Medio'), libre('p3', 'Final')]);
    await mostrar(tester, r.id);
    expect(find.byType(EnlaceCuentas), findsNWidgets(2));
    expect(find.descendant(of: find.byType(EnlaceCuentas), matching: find.byType(ExcludeSemantics)), findsNWidgets(2));
  });

  testWidgets('el lector de pantalla anuncia la posición de cada tarjeta', (tester) async {
    final r = await conDosPartes();
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester, r.id);
      expect(find.bySemanticsLabel(RegExp('Parte 1\u00A0de\u00A02: Inicio')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Parte 2\u00A0de\u00A02: Final')), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('Editar de una parte libre abre su editor y guarda lo que cambia', (tester) async {
    final r = await conPartes([libre('p1', 'Inicio')]);
    await mostrar(tester, r.id);
    await tocar(tester, find.text('Editar'));
    expect(find.byType(EditorParteLibreScreen), findsOneWidget);
    await tocar(tester, find.descendant(of: find.byKey(const ValueKey('repetir')), matching: find.byTooltip('Más')));
    await tocar(tester, find.text('Guardar'));
    expect(((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).misterios as SinMisterios).vueltas, 2);
    expect(find.text('Gloria · Se repite 2 veces'), findsOneWidget);
  });

  testWidgets('Editar de un bloque abre el editor de misterios', (tester) async {
    final r = await conPartes([BloqueMisterios(id: 'b')]);
    await mostrar(tester, r.id);
    expect(find.text('Misterios'), findsOneWidget);
    await tocar(tester, find.text('Editar'));
    expect(find.byType(EditorBloqueScreen), findsOneWidget);
    await tocar(tester, find.text('Los del día'));
    await tocar(tester, find.text('Guardar'));
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as BloqueMisterios).anuncio, isA<AnuncioDelDia>());
    expect(find.text('Misterios del día'), findsOneWidget);
  });

  testWidgets('Editar se activa con el lector de pantalla', (tester) async {
    final r = await conPartes([libre('p1', 'Inicio')]);
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester, r.id);
      tester.semantics.tap(find.semantics.byLabel('Editar Inicio'));
      await tester.pumpAndSettle();
      expect(find.byType(EditorParteLibreScreen), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('Agregar oraciones crea la parte solo al guardar', (tester) async {
    final r = await biblioteca.crearRosario('Nuevo');
    await mostrar(tester, r.id);
    await tocar(tester, find.text('Agregar oraciones'));
    expect(find.byType(EditorParteLibreScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(biblioteca.rosarioPorId(r.id)!.partes, isEmpty);
    await tocar(tester, find.text('Agregar oraciones'));
    await tester.enterText(find.byType(TextFormField).first, 'Oraciones de la mañana');
    await tocar(tester, find.text('Guardar'));
    expect(nombresGuardados(r.id), ['Oraciones de la mañana']);
    expect(find.text('Oraciones de la mañana'), findsOneWidget);
  });

  testWidgets('Agregar misterios agrega un bloque de 5 misterios', (tester) async {
    final r = await biblioteca.crearRosario('Nuevo');
    await mostrar(tester, r.id);
    await tocar(tester, find.text('Agregar misterios'));
    expect(find.byType(EditorBloqueScreen), findsOneWidget);
    await tocar(tester, find.text('Guardar'));
    final bloque = biblioteca.rosarioPorId(r.id)!.partes.single as BloqueMisterios;
    expect(bloque.avesMarias, 10);
    expect(bloque.anuncio, isA<SinAnuncio>());
  });

  testWidgets('al llegar a 30 partes ya no se agregan más y se explica', (tester) async {
    final r = await conPartes([for (var i = 0; i < LimitesBiblioteca.partes; i++) libre('p$i', 'Parte $i')]);
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Parte 0'));
    expect(find.text('Duplicar'), findsNothing);
    expect(find.text('Eliminar'), findsOneWidget);
    Navigator.of(tester.element(find.text('Eliminar'))).pop();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Llegaste al máximo de 30 partes'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Agregar misterios'), findsNothing);
    expect(find.text('Agregar oraciones'), findsNothing);
  });

  testWidgets('eliminar una parte se puede deshacer', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Eliminar'));
    expect(nombresGuardados(r.id), ['Final']);
    await tocar(tester, find.text('Deshacer'));
    expect(nombresGuardados(r.id), ['Inicio', 'Final']);
  });

  testWidgets('deshacer devuelve solo la parte eliminada y conserva los cambios hechos después', (tester) async {
    final r = await conPartes([libre('p1', 'Inicio'), libre('p2', 'Medio'), libre('p3', 'Final')]);
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Eliminar'));
    expect(nombresGuardados(r.id), ['Medio', 'Final']);
    await tocar(tester, find.byTooltip('Opciones de Final'));
    await tocar(tester, find.text('Mover arriba'));
    expect(nombresGuardados(r.id), ['Final', 'Medio']);
    await tocar(tester, find.text('Deshacer'));
    expect(nombresGuardados(r.id), ['Inicio', 'Final', 'Medio']);
  });

  Future<void> eliminarInicio(WidgetTester tester, String id) async {
    await mostrar(tester, id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('Deshacer'), findsOneWidget);
  }

  testWidgets('el aviso de Deshacer dura 10 segundos', (tester) async {
    final r = await conDosPartes();
    await eliminarInicio(tester, r.id);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5, milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Deshacer'), findsNothing);
  });

  testWidgets('con navegación accesible el aviso de Deshacer dura 20 segundos', (tester) async {
    final r = await conDosPartes();
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
          child: ConstructorRosarioScreen(rosarioId: r.id),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5, milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Deshacer'), findsNothing);
  });

  testWidgets('duplicar una parte pone la copia justo después, con identificadores nuevos', (tester) async {
    final r = await conPartes([libre('p1', 'Inicio'), BloqueMisterios(id: 'b', avesMarias: 7), libre('p2', 'Final')]);
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Duplicar'));
    expect(nombresGuardados(r.id), ['Inicio', 'Inicio', 'Misterios', 'Final']);
    final partes = biblioteca.rosarioPorId(r.id)!.partes;
    expect(partes[1].id, isNot('p1'));
    expect((partes[1] as ParteLibre).elementos.single.id, isNot('e-p1'));
    await tocar(tester, find.byTooltip('Opciones de Misterios'));
    await tocar(tester, find.text('Duplicar'));
    final copia = biblioteca.rosarioPorId(r.id)!.partes[3] as BloqueMisterios;
    expect(copia.id, isNot('b'));
    expect(copia.avesMarias, 7);
  });

  testWidgets('mover una parte con el menú', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    expect(find.text('Mover arriba'), findsNothing);
    await tocar(tester, find.text('Mover abajo'));
    expect(nombresGuardados(r.id), ['Final', 'Inicio']);
  });

  testWidgets('arrastrar el asa de una parte la cambia de lugar', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tester.drag(find.byIcon(Icons.drag_indicator).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Final', 'Inicio']);
  });

  testWidgets('el asa de arrastre mide 48 dp', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    // `byType` no incluye a ReorderableDelayedDragStartListener (la tarjeta entera): solo las asas.
    expect(tester.getSize(find.byType(ReorderableDragStartListener).first), const Size(48, 48));
  });

  testWidgets('mantener presionada una tarjeta también permite arrastrarla', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    final gesto = await tester.startGesture(tester.getCenter(find.text('Inicio')));
    await tester.pump(const Duration(seconds: 1));
    await gesto.moveBy(const Offset(0, 400));
    await tester.pump();
    await gesto.up();
    await tester.pumpAndSettle();
    expect(nombresGuardados(r.id), ['Final', 'Inicio']);
  });

  testWidgets('tocar el título cambia el nombre del rosario', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tocar(tester, find.text('De mi familia'));
    expect(find.text('Nombre del rosario'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Del barrio');
    await tocar(tester, find.text('Guardar'));
    expect(biblioteca.rosarioPorId(r.id)!.nombre, 'Del barrio');
    expect(find.text('Del barrio'), findsOneWidget);
  });

  testWidgets('el título se activa con el lector de pantalla', (tester) async {
    final r = await conDosPartes();
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester, r.id);
      tester.semantics.tap(find.semantics.byLabel('De mi familia. Cambiar nombre'));
      await tester.pumpAndSettle();
      expect(find.text('Nombre del rosario'), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('el Rosario tradicional se ve en tarjetas de solo lectura', (tester) async {
    await mostrar(tester, rosarioTradicional.id);
    expect(find.text('Oraciones iniciales'), findsOneWidget);
    expect(find.text('Señal de la Cruz, Acto de contrición, Invocaciones'), findsOneWidget);
    expect(
      find.text('5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: María, Madre de gracia, Sagrado Corazón, Oh, Jesús mío'),
      findsOneWidget,
    );
    expect(find.text('Editar'), findsNothing);
    expect(find.byTooltip('Opciones de Oraciones iniciales'), findsNothing);
    expect(find.byIcon(Icons.drag_indicator), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.text('Agregar misterios'), findsNothing);
    expect(find.text('Crear mi versión'), findsOneWidget);
  });

  testWidgets('Crear mi versión copia el rosario y abre la copia para editarla', (tester) async {
    await mostrar(tester, rosarioTradicional.id);
    await tocar(tester, find.text('Crear mi versión'));
    await tocar(tester, find.text('Crear'));
    expect(biblioteca.rosariosPropios.single.partes, hasLength(3));
    expect(find.text('Crear mi versión'), findsNothing);
    expect(find.text('Editar'), findsWidgets);
  });

  testWidgets('Rezar comienza ese rosario', (tester) async {
    final r = await conPartes([
      libre('p1', 'Inicio', [
        ElementoParte(id: 'e1', oracionId: idDeApp('gloria')),
        ElementoParte(id: 'e2', oracionId: idDeApp('avemaria'), veces: 10),
      ]),
    ]);
    await mostrar(tester, r.id);
    await tester.tap(find.text('Rezar'));
    await tester.pumpAndSettle();
    expect(sesion.enInicio, isFalse);
    expect(sesion.pasos, hasLength(11));
  });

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

  group('el motivo de no rezar', () {
    const motivoVacio = 'Agrega al menos una oración para poder rezar.';

    Future<Rosario> muyLargo() => conPartes([
          for (var i = 0; i < LimitesBiblioteca.partes; i++)
            libre('p$i', 'Parte $i', [ElementoParte(id: 'e$i', oracionId: idDeApp('gloria'), veces: LimitesBiblioteca.veces)]),
        ]);

    testWidgets('un rosario vacío explica qué falta y no deja rezar', (tester) async {
      final r = await biblioteca.crearRosario('Nuevo');
      await mostrar(tester, r.id);
      expect(find.text(motivoVacio), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Rezar')).onPressed, isNull);
    });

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

    testWidgets('con varios bloques largos Rezar se desactiva y explica por qué', (tester) async {
      final r = await conPartes([BloqueMisterios(id: 'b1', avesMarias: 99), BloqueMisterios(id: 'b2', avesMarias: 99)]);
      await mostrar(tester, r.id);
      expect(find.textContaining('Este rosario es muy largo: tiene 1010 pasos'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Rezar')).onPressed, isNull);
    });

    testWidgets('si se puede rezar, Rezar no tiene tooltip', (tester) async {
      final r = await conDosPartes();
      await mostrar(tester, r.id);
      expect(
        find.ancestor(of: find.widgetWithText(FilledButton, 'Rezar'), matching: find.byType(Tooltip)),
        findsNothing,
      );
    });
  });

  group('los misterios en su tarjeta', () {
    BloqueMisterios unico(String id) => biblioteca.rosarioPorId(id)!.partes.whereType<BloqueMisterios>().single;

    Future<Rosario> conBloque(BloqueMisterios bloque) async {
      final r = await biblioteca.crearRosario('Mío');
      await biblioteca.guardarRosario(r.copyWith(partes: [bloque]));
      return r;
    }

    testWidgets('un rosario en blanco muestra sus 5 misterios del día numerados', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('Mío', anunciarMisteriosDelDia: true);
      await mostrar(tester, r.id);
      expect(find.text('Hoy, lunes: gozosos'), findsOneWidget);
      for (final nombre in misteriosPorTipo[TipoMisterio.gozosos]!) {
        expect(find.text(nombre), findsOneWidget);
      }
      expect(find.text('5.'), findsOneWidget);
    });

    testWidgets('sin anuncio, Agregar otro misterio suma el Misterio 6', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('Mío', anunciarMisteriosDelDia: false);
      await mostrar(tester, r.id);
      expect(find.text('Misterio 5'), findsOneWidget);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('Misterio 6'), findsOneWidget);
      expect(unico(r.id).cantidad, 6);
    });

    testWidgets('con los del día completos explica el límite y puede abrir el editor', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('Mío', anunciarMisteriosDelDia: true);
      await mostrar(tester, r.id);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('Los misterios del día son 5.'), findsOneWidget);
      await tocar(tester, find.text('Cancelar'));
      expect(unico(r.id).cantidad, 5);
      await tocar(tester, find.text('Agregar otro misterio'));
      await tocar(tester, find.text('Cambiar el anuncio'));
      expect(find.byType(EditorBloqueScreen), findsOneWidget);
    });

    testWidgets('con un grupo fijo completo nombra el grupo', (tester) async {
      final r = await conBloque(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.dolorosos)));
      await mostrar(tester, r.id);
      expect(find.text(misteriosPorTipo[TipoMisterio.dolorosos]!.first), findsOneWidget);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('Los misterios dolorosos son 5.'), findsOneWidget);
    });

    testWidgets('con meditaciones pide qué se medita y lo agrega', (tester) async {
      final r = await conBloque(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Por la paz'])));
      await mostrar(tester, r.id);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('¿Qué se medita en el misterio 2?'), findsOneWidget);
      await tocar(tester, find.text('Agregar'));
      expect(find.text('Escribe qué se medita en este misterio'), findsOneWidget);
      await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'Por los enfermos');
      await tocar(tester, find.text('Agregar'));
      expect(find.text('Por los enfermos'), findsOneWidget);
      expect(unico(r.id).cantidad, 2);
    });

    testWidgets('con 20 misterios ya no ofrece agregar otro y lo explica', (tester) async {
      final r = await conBloque(BloqueMisterios(id: 'b', cantidad: 20));
      await mostrar(tester, r.id);
      await tester.scrollUntilVisible(
        find.text('Llegaste al máximo de 20 misterios.'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Agregar otro misterio'), findsNothing);
    });

    testWidgets('un doble toque en Agregar otro misterio agrega uno solo', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('Mío', anunciarMisteriosDelDia: false);
      await mostrar(tester, r.id);
      final boton = tester.widget<ButtonStyleButton>(
        find.ancestor(of: find.text('Agregar otro misterio'), matching: find.byWidgetPredicate((w) => w is OutlinedButton)),
      );
      boton.onPressed!();
      boton.onPressed!();
      await tester.pumpAndSettle();
      expect(unico(r.id).cantidad, 6);
    });

    testWidgets('el pie ofrece Agregar misterios solo cuando no hay misterios', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('Mío', anunciarMisteriosDelDia: false);
      await mostrar(tester, r.id);
      expect(find.text('Agregar misterios'), findsNothing);
      expect(find.text('Agregar oraciones'), findsOneWidget);
      await biblioteca.guardarRosario(biblioteca.rosarioPorId(r.id)!.copyWith(partes: const []));
      await tester.pumpAndSettle();
      expect(find.text('Agregar misterios'), findsOneWidget);
    });

    testWidgets('el tradicional muestra sus misterios sin botón para agregar', (tester) async {
      await mostrar(tester, rosarioTradicional.id);
      expect(find.text('Hoy, lunes: gozosos'), findsOneWidget);
      expect(find.text('Agregar otro misterio'), findsNothing);
    });
  });
}
