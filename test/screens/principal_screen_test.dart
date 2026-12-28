import 'dart:async';

import 'package:app_resar_rosario/app.dart';
import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/screens/principal_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/dibujo_rosario.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/fake_notifications_gateway.dart';
import '../support/recorridos_app.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('inicio muestra el día y el misterio, y empieza a rezar', (tester) async {
    await tester.pumpWidget(envolver(const PrincipalScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    expect(find.text('Lunes'), findsOneWidget);
    expect(find.text('Misterios Gozosos'), findsOneWidget);

    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pumpAndSettle();
    expect(find.text('Oraciones iniciales · 1\u00A0de\u00A03'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver al inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });

  testWidgets('la tarjeta del día abre los 5 misterios', (tester) async {
    await tester.pumpWidget(envolver(const PrincipalScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver los 5 misterios'));
    await tester.tap(find.text('Ver los 5 misterios'));
    await tester.pumpAndSettle();
    for (final misterio in misteriosPorTipo[TipoMisterio.gozosos]!) {
      expect(find.text(misterio), findsOneWidget);
    }
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('La Encarnación del Hijo de Dios'), findsNothing);
  });

  testWidgets('la tarjeta del día se activa con el lector de pantalla', (tester) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(envolver(const PrincipalScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver los 5 misterios'));
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel(RegExp('Ver los 5 misterios')));
    await tester.pumpAndSettle();
    expect(find.text('Entendido'), findsOneWidget);
    semantica.dispose();
  });

  for (final escala in [1.0, 1.5]) {
    testWidgets('en 360×640 con texto al ${(escala * 100).round()} % los dos botones se ven sin desplazar', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144); // barras de estado y de navegación
      addTearDown(tester.view.reset);

      await tester.pumpWidget(await appDePrueba(preferencias: {'pref_text_scale': escala}));
      await tester.pumpAndSettle();
      for (final texto in ['Comenzar a Rezar', 'Mis rosarios']) {
        final boton = tester.getRect(find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first);
        expect(boton.top, greaterThanOrEqualTo(24), reason: '$texto empieza en ${boton.top}');
        expect(boton.bottom, lessThanOrEqualTo(640 - 48), reason: '$texto termina en ${boton.bottom}');
      }
    });
  }

  testWidgets('un texto recibido con la app cerrada abre Nueva oración sin guardar nada', (tester) async {
    final recibido = TextoRecibidoFalso()..textoInicial = 'Oración a San José\n\nGlorioso patriarca';
    final biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    await tester.pumpWidget(await appDePrueba(biblioteca: biblioteca, servicios: serviciosDePrueba(textoRecibido: recibido)));
    await tester.pumpAndSettle();
    expect(find.text('Nueva oración'), findsOneWidget);
    expect(find.text('Oración a San José'), findsOneWidget);
    expect(biblioteca.oracionesPropias, isEmpty);
    expect(recibido.limpiezas, 1);
  });

  testWidgets('un texto recibido con la app abierta también abre Nueva oración', (tester) async {
    final recibido = TextoRecibidoFalso();
    await tester.pumpWidget(await appDePrueba(servicios: serviciosDePrueba(textoRecibido: recibido)));
    await tester.pumpAndSettle();
    recibido.controlador.add('Señor, escúchame');
    await tester.pumpAndSettle();
    expect(find.text('Nueva oración'), findsOneWidget);
    expect(find.text('Señor, escúchame'), findsNWidgets(2)); // título sugerido y texto
  });

  testWidgets('un texto muy largo se recorta al límite', (tester) async {
    final recibido = TextoRecibidoFalso()..textoInicial = 'a' * (LimitesBiblioteca.textoOracion + 50);
    await tester.pumpWidget(await appDePrueba(servicios: serviciosDePrueba(textoRecibido: recibido)));
    await tester.pumpAndSettle();
    final texto = tester.widget<TextFormField>(find.byType(TextFormField).at(1)).controller!.text;
    expect(texto.length, LimitesBiblioteca.textoOracion);
  });

  testWidgets('inicio ofrece Mis rosarios', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mis rosarios'));
    await tester.pumpAndSettle();
    expect(find.text('Rosario tradicional'), findsOneWidget);
  });

  group('imagen y zona de desplazamiento del inicio', () {
    Future<void> abrirInicio(WidgetTester tester, Size tamano, double escala) async {
      tester.view.physicalSize = tamano * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await appDePrueba(preferencias: {'pref_text_scale': escala}));
      await tester.pumpAndSettle();
    }

    double altoDeLaImagen(WidgetTester tester) => tester.getSize(find.byType(DibujoRosario)).height;

    ScrollPosition desplazamiento(WidgetTester tester) => tester
        .state<ScrollableState>(find.descendant(of: find.byType(SingleChildScrollView).first, matching: find.byType(Scrollable)).first)
        .position;

    // En 360×640 la fuente de pruebas, el doble de ancha, ya no cabe: ese tamaño se comprueba en el teléfono (R11).
    for (final tamano in const [Size(411, 914), Size(800, 1280)]) {
      testWidgets('en ${tamano.width.round()}×${tamano.height.round()} con letra al 100 % todo se ve sin deslizar', (tester) async {
        await abrirInicio(tester, tamano, 1.0);
        expect(desplazamiento(tester).maxScrollExtent, 0);
        final zona = tester.getRect(find.byType(SingleChildScrollView).first);
        final frase = tester.getRect(find.textContaining('El Rosario es la oración más hermosa'));
        expect(frase.top, greaterThanOrEqualTo(zona.top));
        expect(frase.bottom, lessThanOrEqualTo(zona.bottom), reason: '$frase fuera de $zona');
        for (final texto in ['Comenzar a Rezar', 'Mis rosarios']) {
          final boton = tester.getRect(find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first);
          expect(boton.bottom, lessThanOrEqualTo(tamano.height - 48), reason: texto);
        }
        expect(altoDeLaImagen(tester), greaterThan(AppTokens.imagenInicioMinima));
      });
    }

    const acomodos = [(Size(640, 360), true), (Size(1280, 800), false), (Size(411, 914), false)];
    for (final (tamano, ladoALado) in acomodos) {
      testWidgets('en ${tamano.width.round()}×${tamano.height.round()} los dos botones de abajo van '
          '${ladoALado ? 'lado a lado' : 'uno sobre otro'}', (tester) async {
        await abrirInicio(tester, tamano, 1.0);
        final cambiar = tester.getCenter(find.textContaining('Cambiar')).dy;
        final rosarios = tester.getCenter(find.text('Mis rosarios')).dy;
        expect((rosarios - cambiar).abs() < 1, ladoALado);
      });
    }

    testWidgets('la imagen nunca mide menos de 96 ni más de 320', (tester) async {
      for (final tamano in const [Size(360, 640), Size(411, 914), Size(640, 360), Size(800, 1280)]) {
        for (final escala in const [1.0, 2.0]) {
          await abrirInicio(tester, tamano, escala);
          expect(
            altoDeLaImagen(tester),
            inInclusiveRange(AppTokens.imagenInicioMinima, AppTokens.imagenInicioMaxima),
            reason: '$tamano al ${(escala * 100).round()} %',
          );
        }
      }
    });

    testWidgets('con letra más grande la imagen se achica', (tester) async {
      await abrirInicio(tester, const Size(411, 914), 1.0);
      final a100 = altoDeLaImagen(tester);
      await abrirInicio(tester, const Size(411, 914), 1.5);
      final a150 = altoDeLaImagen(tester);
      await abrirInicio(tester, const Size(411, 914), 2.0);
      final a200 = altoDeLaImagen(tester);
      expect(a150, lessThan(a100));
      expect(a200, lessThanOrEqualTo(a150));
    });

    testWidgets('en horizontal la imagen es menor que en vertical', (tester) async {
      await abrirInicio(tester, const Size(411, 914), 1.0);
      final vertical = altoDeLaImagen(tester);
      await abrirInicio(tester, const Size(914, 411), 1.0);
      expect(altoDeLaImagen(tester), lessThan(vertical));
    });

    for (final escala in [1.0, 1.5]) {
      testWidgets('sobre el botón fijo queda zona de desplazamiento al ${(escala * 100).round()} %', (tester) async {
        await abrirInicio(tester, const Size(360, 640), escala);
        final zona = tester.getSize(find.byType(SingleChildScrollView).first);
        expect(zona.height, greaterThanOrEqualTo(96), reason: 'la zona mide ${zona.height}');
      });
    }
  });

  testWidgets('el nombre "Santo Rosario" usa la letra de las oraciones en el inicio y en el menú', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    final nombres = tester.widgetList<Text>(find.text('Santo Rosario'));
    expect(nombres, hasLength(2));
    for (final nombre in nombres) {
      expect(nombre.style?.fontFamily, 'Lora');
    }
  });

  group('la guía de la primera vez', () {
    const bienvenida = 'Bienvenido a Santo Rosario';

    Future<void> abrirPorPrimeraVez(
      WidgetTester tester, {
      FakeNotificationsGateway? gateway,
      TextoRecibidoFalso? recibido,
    }) async {
      await tester.pumpWidget(await appDePrueba(
        preferencias: {'pref_guia_vista': false},
        gateway: gateway,
        servicios: serviciosDePrueba(textoRecibido: recibido),
      ));
      await tester.pumpAndSettle();
    }

    /// Cierra la app y la vuelve a abrir con lo que quedó guardado.
    Future<void> reabrir(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      final biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
      await biblioteca.cargar();
      await tester.pumpWidget(SantoRosarioApp(
        preferencias: PreferencesService(await SharedPreferences.getInstance()),
        notificaciones: await notificacionesDePrueba(FakeNotificationsGateway()),
        biblioteca: biblioteca,
        servicios: serviciosDePrueba(),
        reloj: () => lunes,
      ));
      await tester.pumpAndSettle();
    }

    Future<bool?> guardada() async => (await SharedPreferences.getInstance()).getBool('pref_guia_vista');

    testWidgets('sale sola la primera vez; saltarla regresa a Inicio y no vuelve a salir', (tester) async {
      await abrirPorPrimeraVez(tester);
      expect(find.text(bienvenida), findsOneWidget);
      await tocar(tester, find.text('Saltar'));
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      expect(await guardada(), isTrue);
      await reabrir(tester);
      expect(find.text(bienvenida), findsNothing);
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
    });

    testWidgets('terminarla con Empezar la deja vista', (tester) async {
      await abrirPorPrimeraVez(tester);
      for (var i = 0; i < 6; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
      await tocar(tester, find.text('Empezar'));
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      expect(await guardada(), isTrue);
    });

    testWidgets('cerrarla con el botón Atrás del sistema la deja vista', (tester) async {
      await abrirPorPrimeraVez(tester);
      await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pumpAndSettle();
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      expect(await guardada(), isTrue);
    });

    testWidgets('si la app se abrió con un texto compartido, esa vez no sale; sale la siguiente', (tester) async {
      await abrirPorPrimeraVez(tester, recibido: TextoRecibidoFalso()..textoInicial = 'Señor, escúchame');
      expect(find.text('Nueva oración'), findsOneWidget);
      expect(find.text(bienvenida), findsNothing);
      expect(await guardada(), isFalse);
      await reabrir(tester);
      expect(find.text(bienvenida), findsOneWidget);
    });

    testWidgets('un texto compartido con la guía abierta abre Nueva oración encima', (tester) async {
      final recibido = TextoRecibidoFalso();
      await abrirPorPrimeraVez(tester, recibido: recibido);
      expect(find.text(bienvenida), findsOneWidget);
      recibido.controlador.add('Señor, escúchame');
      await tester.pumpAndSettle();
      expect(find.text('Nueva oración'), findsOneWidget);
    });

    testWidgets('un texto que llega mientras se consulta el inicial abre solo Nueva oración', (tester) async {
      final recibido = TextoRecibidoFalso();
      final inicial = Completer<String?>();
      recibido.inicialPendiente = inicial.future;
      await tester.pumpWidget(await appDePrueba(
        preferencias: {'pref_guia_vista': false},
        servicios: serviciosDePrueba(textoRecibido: recibido),
      ));
      await tester.pump();
      recibido.controlador.add('Señor, escúchame');
      await tester.pumpAndSettle();
      inicial.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Nueva oración'), findsOneWidget);
      expect(find.text(bienvenida), findsNothing);
      expect(await guardada(), isFalse);
    });

    testWidgets('si no se puede consultar el texto inicial, Inicio sale y la guía se abre', (tester) async {
      final recibido = TextoRecibidoFalso()..errorInicial = StateError('sin texto');
      await abrirPorPrimeraVez(tester, recibido: recibido);
      expect(find.text(bienvenida), findsOneWidget);
      await tocar(tester, find.text('Saltar'));
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
    });

    testWidgets('si la abrió un aviso, esa vez no sale y tampoco queda vista', (tester) async {
      await abrirPorPrimeraVez(tester, gateway: FakeNotificationsGateway()..launchedApp = true);
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      expect(find.text(bienvenida), findsNothing);
      expect(await guardada(), isFalse);
    });
  });
}
