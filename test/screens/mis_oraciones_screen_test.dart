import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/screens/leer_oracion_screen.dart';
import 'package:app_resar_rosario/screens/mis_oraciones_screen.dart';
import 'package:app_resar_rosario/screens/oracion_form_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/widgets/boton_destructivo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late CompartirFalso compartir;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    compartir = CompartirFalso();
  });

  Future<void> mostrar(WidgetTester tester) async {
    await tester.pumpWidget(envolver(
      const MisOracionesScreen(),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(compartir: compartir),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('busca sin importar acentos ni mayúsculas', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'AVE MARIA');
    await tester.pumpAndSettle();
    expect(find.text('Ave María'), findsOneWidget);
    expect(find.text('Padre Nuestro'), findsNothing);
  });

  testWidgets('el filtro Mías muestra solo las propias', (tester) async {
    await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Señor, danos paz.');
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    expect(find.text('Por la paz'), findsOneWidget);
    expect(find.text('Ave María'), findsNothing);
  });

  testWidgets('sin oraciones propias invita a crear una', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    expect(find.text('Todavía no tienes oraciones propias.'), findsOneWidget);
  });

  testWidgets('una oración de la app se comparte y se copia, y no se edita', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'ave maria');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ave María'));
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Crear mi versión'), findsOneWidget);

    await tester.tap(find.text('Compartir'));
    await tester.pump();
    expect(compartir.compartidos, ['Ave María']);
    await tester.tap(find.text('Copiar'));
    await tester.pumpAndSettle();
    expect(compartir.copiados, ['Ave María']);
    expect(find.text('Oración copiada'), findsOneWidget);
  });

  testWidgets('crear mi versión deja una oración propia', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'ave maria');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ave María'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear mi versión'));
    await tester.pumpAndSettle();
    expect(biblioteca.oracionesPropias.single.titulo, 'Ave María (mi versión)');
    expect(find.text('Editar'), findsOneWidget);
  });

  testWidgets('eliminar una oración en uso pide confirmación y nombra los rosarios', (tester) async {
    final o = await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Texto');
    await biblioteca.crearRosario('De mi familia').then((r) => biblioteca.guardarRosario(r.copyWith(partes: [
          ParteLibre(id: 'p', nombre: 'P', elementos: [ElementoParte(id: 'e', oracionId: o.id)], misterios: const SinMisterios()),
        ])));
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por la paz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('De mi familia'), findsOneWidget);
    await tester.tap(find.widgetWithText(BotonDestructivo, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(biblioteca.oracionesPropias, isEmpty);
  });

  testWidgets('Crear oración ofrece escribir y desde una foto, sin pegar', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear oración'));
    await tester.pumpAndSettle();
    expect(find.text('Escribir'), findsOneWidget);
    expect(find.text('Desde una foto'), findsOneWidget);
    expect(find.text('Toma una foto o elige una imagen'), findsOneWidget);
    expect(find.text('Pegar'), findsNothing);
  });

  testWidgets('Desde una foto abre la lectura de la oración', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear oración'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desde una foto'));
    await tester.pumpAndSettle();
    expect(find.byType(LeerOracionScreen), findsOneWidget);
  });

  testWidgets('un doble toque en Crear oración abre una sola hoja', (tester) async {
    await mostrar(tester);
    final boton = tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    boton.onPressed!();
    boton.onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Escribir'), findsOneWidget);
  });

  testWidgets('en el detalle, un doble toque en Eliminar abre un solo aviso', (tester) async {
    await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Texto');
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por la paz'));
    await tester.pumpAndSettle();
    final eliminar = tester.widget<ButtonStyleButton>(
      find.ancestor(of: find.text('Eliminar'), matching: find.byWidgetPredicate((w) => w is TextButton)),
    );
    eliminar.onPressed!();
    eliminar.onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('en el detalle, un doble toque en Editar abre un solo formulario', (tester) async {
    await biblioteca.guardarOracion(titulo: 'Por la paz', texto: 'Texto');
    await mostrar(tester);
    await tester.tap(find.text('Mías'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por la paz'));
    await tester.pumpAndSettle();
    final editar = tester.widget<ButtonStyleButton>(
      find.ancestor(of: find.text('Editar'), matching: find.byWidgetPredicate((w) => w is OutlinedButton)),
    );
    editar.onPressed!();
    editar.onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(OracionFormScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets('una búsqueda sin resultados dice qué hacer', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'zzzzqq');
    await tester.pumpAndSettle();
    expect(find.text('No se encontraron oraciones. Prueba con otra palabra o crea una oración nueva.'), findsOneWidget);
  });

  testWidgets('al elegir una jaculatoria arriba están las tres del Rosario tradicional', (tester) async {
    // Con la cabecera fija la lista queda más baja: una pantalla alta deja ver las dos secciones.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Oracion? elegida;
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => elegida = await MisOracionesScreen.elegirJaculatoria(context),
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
    expect(find.text('Elegir jaculatoria'), findsOneWidget);
    final arriba = tester.getTopLeft(find.text('Del Rosario tradicional')).dy;
    expect(tester.getTopLeft(find.text('Todas las oraciones')).dy, greaterThan(arriba));
    expect(tester.getTopLeft(find.text('Sagrado Corazón').first).dy, lessThan(tester.getTopLeft(find.text('Todas las oraciones')).dy));
    await tester.tap(find.text('Sagrado Corazón').first);
    await tester.pumpAndSettle();
    expect(elegida?.id, idDeApp('sagrado_corazon'));
  });

  testWidgets('elegir una oración común no muestra la sección del tradicional', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () => MisOracionesScreen.elegirOracion(context), child: const Text('Abrir')),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(compartir: compartir),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Elegir oración'), findsOneWidget);
    expect(find.text('Del Rosario tradicional'), findsNothing);
  });

  testWidgets('el buscador y el filtro siguen a la vista al desplazar la lista', (tester) async {
    await mostrar(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(find.text('De la app').hitTestable(), findsOneWidget);
  });

  testWidgets('la búsqueda se conserva al cambiar el filtro', (tester) async {
    await mostrar(tester);
    await tester.enterText(find.byType(TextField), 'credo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('De la app'));
    await tester.pumpAndSettle();
    expect(find.text('Credo'), findsOneWidget);
  });

  testWidgets('con letra muy grande en una pantalla baja, la cabecera se desplaza con la lista', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mostrar(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsNothing);
  });

  for (final escala in [1.0, 2.0]) {
    testWidgets('con letra $escala y el teclado abierto el buscador conserva el foco y busca', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = escala;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mostrar(tester);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      // El teclado ocupa unos 300 dp.
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pumpAndSettle();
      final editable = tester.state<EditableTextState>(find.byType(EditableText));
      expect(editable.widget.focusNode.hasFocus, isTrue);
      await tester.enterText(find.byType(TextField), 'AVE MARIA');
      await tester.pumpAndSettle();
      expect(tester.state<EditableTextState>(find.byType(EditableText)).widget.focusNode.hasFocus, isTrue);
      expect(find.text('Ave María', skipOffstage: false), findsOneWidget);
    });
  }

  group('Escuchar una oración', () {
    late MotorVozFalso motor;

    setUp(() => motor = MotorVozFalso());

    Future<void> abrirAveMaria(WidgetTester tester) async {
      await tester.pumpWidget(envolver(
        const MisOracionesScreen(),
        preferencias: await preferenciasDePrueba({'pref_voz_velocidad': 'lenta'}),
        biblioteca: biblioteca,
        servicios: serviciosDePrueba(compartir: compartir, voz: motor),
      ));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ave maria');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ave María'));
      await tester.pumpAndSettle();
    }

    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      await abrirAveMaria(tester);
      motor.avisosDePrueba.add('La voz con IA no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      // El aviso llega en un cuadro y el mensaje se construye en el siguiente.
      await tester.pump();
      expect(find.text('La voz con IA no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });

    testWidgets('Escuchar va arriba del texto y lee la oración completa, frase por frase', (tester) async {
      await abrirAveMaria(tester);
      final texto = oracionesDeLaApp[idDeApp('avemaria')]!.texto;
      expect(tester.getRect(find.text('Escuchar')).bottom, lessThanOrEqualTo(tester.getRect(find.text(texto)).top));
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(motor.velocidades.last, VelocidadVoz.lenta);
      expect(motor.dichos, [texto.split('\n').first]);
      expect(find.text('Detener'), findsOneWidget);
      motor.terminar();
      await tester.pumpAndSettle();
      expect(motor.dichos, texto.split('\n'));
      motor.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Escuchar'), findsOneWidget);
      expect(find.text('Detener'), findsNothing);
    });

    testWidgets('Detener calla la oración, y salir de la pantalla también', (tester) async {
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Detener'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
      expect(find.text('Escuchar'), findsOneWidget);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
    });

    testWidgets('sin voz en español lo explica y no dice nada', (tester) async {
      motor.voces = const [];
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(find.text(avisoSinVozEnEspanol), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(motor.dichos, isEmpty);
      expect(find.text('Escuchar'), findsOneWidget);
    });

    testWidgets('al crear mi versión la voz calla', (tester) async {
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear mi versión'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
    });
  });
}
