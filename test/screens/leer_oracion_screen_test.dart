import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/screens/leer_oracion_screen.dart';
import 'package:app_resar_rosario/screens/oracion_form_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/selector_imagen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late LectorFalso lector;
  late SelectorFalso selector;
  late List<Oracion?> resultados;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    lector = LectorFalso();
    selector = SelectorFalso();
    resultados = [];
  });

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultados.add(await LeerOracionScreen.abrir(context)),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(lector: lector, selector: selector),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('explica cómo tomar la foto y que la letra impresa se lee mejor', (tester) async {
    await abrir(tester);
    expect(find.textContaining('buena luz'), findsOneWidget);
    expect(find.textContaining('impreso'), findsOneWidget);
  });

  testWidgets('lee, deja revisar y guarda solo al confirmar', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(find.text('Oración de prueba'), findsOneWidget); // título sugerido
    expect(biblioteca.oracionesPropias, isEmpty);

    await tester.enterText(find.byType(TextFormField).at(1), 'Texto corregido');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(biblioteca.oracionesPropias.single.titulo, 'Oración de prueba');
    expect(biblioteca.oracionesPropias.single.texto, 'Texto corregido');
    expect(resultados.single, isNotNull);
  });

  testWidgets('la foto temporal se borra después de leerla', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(selector.descartadas, ['foto.jpg']);
  });

  testWidgets('la foto se borra aunque la lectura falle', (tester) async {
    lector.fallar = true;
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(selector.descartadas, ['foto.jpg']);
    expect(find.textContaining('No se pudo leer'), findsOneWidget);
  });

  testWidgets('agregar otra foto suma el texto al anterior', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    lector.bloques = [
      ['Segunda página'],
    ];
    await tester.ensureVisible(find.text('Agregar otra foto'));
    await tester.tap(find.text('Agregar otra foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    final texto = tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text;
    expect(texto, contains('Señor, escúchame.'));
    expect(texto, endsWith('Segunda página'));
  });

  testWidgets('sin texto en la foto explica qué hacer', (tester) async {
    lector.bloques = const [];
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se encontró texto'), findsOneWidget);
    expect(find.text('Tomar foto'), findsOneWidget);
  });

  testWidgets('cancelar la cámara deja todo como estaba', (tester) async {
    selector.ruta = null;
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(find.text('Tomar foto'), findsOneWidget);
    expect(selector.descartadas, isEmpty);
  });

  testWidgets('recupera una foto si Android cerró la app con la cámara abierta', (tester) async {
    selector.perdida = 'perdida.jpg';
    await abrir(tester);
    expect(find.text('Oración de prueba'), findsOneWidget);
    expect(selector.descartadas, ['perdida.jpg']);
  });

  testWidgets('cerrar con texto leído pregunta antes de descartar', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
  });

  testWidgets('sin texto ofrece escribir a mano y abre el formulario sobre la pantalla', (tester) async {
    lector.bloques = const [];
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escribir a mano'));
    await tester.pumpAndSettle();
    expect(find.byType(OracionFormScreen), findsOneWidget);
  });

  testWidgets('escribir a mano y guardar devuelve la oración a quien abrió la pantalla', (tester) async {
    lector.bloques = const [];
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escribir a mano'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Mi oración');
    await tester.enterText(find.byType(TextFormField).at(1), 'Texto a mano');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.byType(LeerOracionScreen), findsNothing);
    expect(find.byType(OracionFormScreen), findsNothing);
    expect(resultados.single, isNotNull);
    expect(resultados.single!.titulo, 'Mi oración');
    expect(biblioteca.oracionesPropias.single.texto, 'Texto a mano');
  });

  testWidgets('cancelar el formulario a mano regresa a la lectura sin cerrarla', (tester) async {
    lector.bloques = const [];
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escribir a mano'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byType(OracionFormScreen), findsNothing);
    expect(find.byType(LeerOracionScreen), findsOneWidget);
    expect(find.text('Tomar foto'), findsOneWidget);
    expect(resultados, isEmpty);
  });

  testWidgets('si la segunda foto falla vuelve a elegir y explica por qué', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    lector.fallar = true;
    await tester.ensureVisible(find.text('Agregar otra foto'));
    await tester.tap(find.text('Agregar otra foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudo leer'), findsOneWidget);
    expect(find.text('Volver al texto'), findsOneWidget);
    expect(find.text('Escribir a mano'), findsOneWidget);
  });

  testWidgets('si recuperar la foto perdida falla, sigue en el primer paso', (tester) async {
    final falso = _SelectorQueFallaAlRecuperar();
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultados.add(await LeerOracionScreen.abrir(context)),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(lector: lector, selector: falso),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Tomar foto'), findsOneWidget);
    expect(find.text('Elegir de la galería'), findsOneWidget);
    expect(falso.descartadas, isEmpty);
  });

  testWidgets('la pantalla se llama como la opción: Desde una foto', (tester) async {
    await abrir(tester);
    expect(find.text('Desde una foto'), findsOneWidget);
  });
}

class _SelectorQueFallaAlRecuperar extends SelectorFalso {
  @override
  Future<String?> recuperarPerdida() async => throw PlatformException(code: 'error');

  @override
  Future<String?> elegir(OrigenFoto origen) async => null;
}
