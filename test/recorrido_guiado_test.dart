import 'dart:async';

import 'package:app_resar_rosario/app.dart';
import 'package:app_resar_rosario/logic/recorrido.dart';
import 'package:app_resar_rosario/screens/inicio_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/notifications_gateway.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/recorrido_guiado.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/capa_recorrido.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/fake_notifications_gateway.dart';
import 'support/recorridos_app.dart';
import 'support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> abrir(
    WidgetTester tester, {
    FakeNotificationsGateway? gateway,
    TextoRecibidoFalso? recibido,
  }) async {
    await tester.pumpWidget(await appDePrueba(
      preferencias: sinRecorrido,
      gateway: gateway,
      servicios: serviciosDePrueba(textoRecibido: recibido),
    ));
    await tester.pumpAndSettle();
    await tester.pump(RecorridoGuiado.pausa);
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
    await tester.pump(RecorridoGuiado.pausa);
  }

  final tarjeta = find.byType(TarjetaRecorrido);
  PasoRecorrido paso(WidgetTester tester) => tester.widget<TarjetaRecorrido>(tarjeta).paso;
  Rect hueco(WidgetTester tester) => (tester
          .widget<CustomPaint>(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorVelo))
          .painter! as PintorVelo)
      .hueco!;
  Future<void> llegarA(WidgetTester tester, PasoRecorrido destino) async {
    while (paso(tester) != destino) {
      await avanzarRecorrido(tester);
    }
  }

  Future<bool?> guardado() async => (await SharedPreferences.getInstance()).getBool('pref_recorrido_visto');

  group('una sola vez', () {
    for (final (nombre, hasta) in [
      ('en el saludo', PasoRecorrido.saludo),
      ('a la mitad', PasoRecorrido.rezoVoz),
      ('al final', PasoRecorrido.fin),
    ]) {
      testWidgets('cerrar la app $nombre: al reabrirla no sale nada, cinco veces', (tester) async {
        await abrir(tester);
        expect(find.text('¿Te enseño la app?'), findsOneWidget);
        await llegarA(tester, hasta);
        for (var i = 1; i <= 5; i++) {
          await reabrir(tester);
          expect(tarjeta, findsNothing, reason: 'reapertura $i');
          expect(find.text('Comenzar a Rezar'), findsOneWidget);
        }
      });
    }

    testWidgets('"Ahora no" lo cierra y no vuelve', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(tarjeta, findsNothing);
      await reabrir(tester);
      expect(tarjeta, findsNothing);
    });

    testWidgets('después, usar la app entera no saca ninguna explicación', (tester) async {
      await abrir(tester);
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle(RecorridoGuiado.pausa);
      await tester.pump(RecorridoGuiado.pausa);
      await tocar(tester, find.text('Comenzar a Rezar'));
      for (var i = 0; i < 5; i++) {
        expect(find.text('Entendido'), findsNothing);
        await tocar(tester, find.text('Continuar'));
      }
      expect(tarjeta, findsNothing);
    });
  });

  group('cuándo sale', () {
    testWidgets('si la abrió un aviso, esa vez no sale; sale la siguiente', (tester) async {
      await abrir(tester, gateway: FakeNotificationsGateway()..launchedApp = true);
      expect(tarjeta, findsNothing);
      expect(await guardado(), isFalse);
      await reabrir(tester);
      expect(tarjeta, findsOneWidget);
    });

    testWidgets('si se abrió con un texto compartido, esa vez no sale; sale la siguiente', (tester) async {
      await abrir(tester, recibido: TextoRecibidoFalso()..textoInicial = 'Señor, escúchame');
      expect(find.text('Nueva oración'), findsOneWidget);
      expect(tarjeta, findsNothing);
      expect(await guardado(), isFalse);
      await reabrir(tester);
      expect(tarjeta, findsOneWidget);
    });

    testWidgets('un texto que llega mientras se consulta el inicial abre solo Nueva oración', (tester) async {
      final recibido = TextoRecibidoFalso();
      final inicial = Completer<String?>();
      recibido.inicialPendiente = inicial.future;
      await abrir(tester, recibido: recibido);
      recibido.controlador.add('Señor, escúchame');
      await tester.pumpAndSettle();
      inicial.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Nueva oración'), findsOneWidget);
      expect(tarjeta, findsNothing);
      expect(await guardado(), isFalse);
    });

    testWidgets('si no se puede consultar el texto inicial, sale', (tester) async {
      await abrir(tester, recibido: TextoRecibidoFalso()..errorInicial = StateError('sin texto'));
      expect(tarjeta, findsOneWidget);
    });

    testWidgets('un texto compartido a la mitad lo cierra y abre Nueva oración', (tester) async {
      final recibido = TextoRecibidoFalso();
      await abrir(tester, recibido: recibido);
      await llegarA(tester, PasoRecorrido.oracionesCrear);
      recibido.controlador.add('Señor, escúchame');
      await tester.pumpAndSettle();
      expect(tarjeta, findsNothing);
      expect(find.text('Nueva oración'), findsOneWidget);
      expect(await guardado(), isTrue);
    });

    testWidgets('desde el menú se repite, empezando en el paso 1', (tester) async {
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Cómo usar la app'));
      expect(paso(tester), PasoRecorrido.inicioMisterios);
      expect(find.byType(Drawer), findsNothing);
    });
  });

  group('no toca nada de la app', () {
    testWidgets('Agendar no pide permiso durante el recorrido, y sí al entrar por cuenta propia', (tester) async {
      final gateway = FakeNotificationsGateway()
        ..permissions = const NotificationPermissions(notifications: false, exactAlarms: true);
      await abrir(tester, gateway: gateway);
      await llegarA(tester, PasoRecorrido.recordatoriosNuevo);
      expect(gateway.permissions.notifications, isFalse, reason: 'el doble lo concede en cuanto se pide');
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Agendar Rosario'));
      expect(gateway.permissions.notifications, isTrue);
    });

    testWidgets('tocar el control iluminado en un paso de ver no lo activa; fuera del hueco tampoco', (tester) async {
      await abrir(tester);
      await llegarA(tester, PasoRecorrido.inicioMisterios);
      await tester.tapAt(hueco(tester).center);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(paso(tester), PasoRecorrido.inicioMisterios);
      await llegarA(tester, PasoRecorrido.inicioComenzar);
      await tester.tapAt(const Offset(4, 300));
      await tester.pumpAndSettle();
      expect(paso(tester), PasoRecorrido.inicioComenzar);
    });

    testWidgets('en los pasos de tocar, tocar el control avanza', (tester) async {
      await abrir(tester);
      for (final p in PasoRecorrido.values.where((p) => p.seToca)) {
        await llegarA(tester, p);
        await tester.tapAt(hueco(tester).center);
        await tester.pumpAndSettle();
        await tester.pump(RecorridoGuiado.pausa);
        expect(paso(tester), PasoRecorrido.values[p.index + 1], reason: p.id);
        expect(find.byType(Dialog), findsNothing);
      }
    });
  });

  testWidgets('el hueco rodea al control de cada paso con 8 dp', (tester) async {
    tester.view.physicalSize = const Size(411, 914) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await abrir(tester);
    for (final p in PasoRecorrido.values.where((p) => p.numero != null)) {
      await llegarA(tester, p);
      final control = tester.getRect(find.byWidgetPredicate((w) => w is AnclaRecorrido && w.paso == p));
      final esperado = control.inflate(8).intersect(const Rect.fromLTWH(0, 0, 411, 914));
      expect(hueco(tester), rectMoreOrLessEquals(esperado, epsilon: .5), reason: p.id);
    }
  });

  testWidgets('con las animaciones apagadas el hueco salta, sin viaje ni latidos', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrir(tester);
    await llegarA(tester, PasoRecorrido.inicioCambiar);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump();
    final control = tester.getRect(
      find.byWidgetPredicate((w) => w is AnclaRecorrido && w.paso == PasoRecorrido.inicioComenzar),
    );
    expect(hueco(tester).center.dy, moreOrLessEquals(control.center.dy, epsilon: 5));
    final quieto = hueco(tester);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(hueco(tester), quieto);
      expect(
        tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<PintorVelo>()
            .single
            .pulso,
        0,
      );
    }
  });

  for (final (tamano, letra) in const [(Size(360, 780), 1.0), (Size(411, 914), 1.3)]) {
    testWidgets('al girar varias veces en ${tamano.width.round()} dp la luz sigue al control y la tarjeta cabe', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = tamano;
      await abrir(tester);
      await llegarA(tester, PasoRecorrido.inicioMisterios);
      for (final pantalla in [tamano.flipped, tamano, tamano.flipped, tamano]) {
        tester.view.physicalSize = pantalla;
        await tester.pumpAndSettle();
        final todo = Offset.zero & pantalla;
        for (final boton in ['Saltar', 'Atrás', 'Siguiente']) {
          final lugar = tester.getRect(find.text(boton));
          expect(todo.contains(lugar.topLeft) && todo.contains(lugar.bottomRight), isTrue, reason: '$pantalla $boton $lugar');
        }
        final control = tester.getRect(
          find.byWidgetPredicate((w) => w is AnclaRecorrido && w.paso == PasoRecorrido.inicioMisterios),
        );
        expect(hueco(tester).overlaps(control), isTrue, reason: '$pantalla');
        expect(hueco(tester).height, greaterThan(40), reason: '$pantalla');
      }
    });
  }

  testWidgets('acostado se leen el título y dos renglones completos', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(780, 360);
    addTearDown(tester.view.reset);
    await abrir(tester);
    await llegarA(tester, PasoRecorrido.inicioMisterios);
    final titulo = tester.getSize(find.text(PasoRecorrido.inicioMisterios.titulo)).height;
    final texto = find.descendant(of: tarjeta, matching: find.byType(SingleChildScrollView));
    final renglon = AppTokens.textoNormal * AppTokens.interlineado;
    expect(tester.getSize(texto).height, greaterThanOrEqualTo(titulo + AppTokens.espacioXS + renglon * 2 - 1));
  });

  testWidgets('un doble toque al cerrar no llega a la app', (tester) async {
    await abrir(tester);
    // El segundo toque cae en el mismo lugar, sobre la tarjeta de los misterios.
    final lugar = tester.getCenter(find.text('Ver los 5 misterios'));
    await tester.tap(find.text('Ahora no'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tapAt(lugar);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    await tester.pump(RecorridoGuiado.pausa);
    await tester.pump();
    await tester.tapAt(lugar);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('si el control no aparece, a los 2 segundos sale la tarjeta y se puede seguir', (tester) async {
    await abrir(tester);
    await llegarA(tester, PasoRecorrido.inicioMisterios);
    // Como si la pantalla no tuviera ese control.
    final contexto = tester.element(find.byType(InicioScreen));
    final recorrido = contexto.read<RecorridoGuiado>();
    final ancla = recorrido.anclaDe(PasoRecorrido.inicioCambiar)!;
    recorrido.soltar(PasoRecorrido.inicioCambiar, ancla);
    recorrido.siguiente();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tarjeta, findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(paso(tester), PasoRecorrido.inicioCambiar);
    await avanzarRecorrido(tester);
    expect(paso(tester), PasoRecorrido.inicioComenzar);
  });

  group('Atrás', () {
    testWidgets('retrocede un paso, también entre pantallas; en el saludo lo cierra', (tester) async {
      await abrir(tester);
      for (final (desde, a) in [
        (PasoRecorrido.rezoContinuar, PasoRecorrido.inicioComenzar),
        (PasoRecorrido.rosariosCrear, PasoRecorrido.inicioMenu),
      ]) {
        await llegarA(tester, desde);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.pump(RecorridoGuiado.pausa);
        expect(paso(tester), a);
      }
      await llegarA(tester, PasoRecorrido.fin);
      await avanzarRecorrido(tester);
      expect(tarjeta, findsNothing);
    });

    testWidgets('Android sabe que lo atiende la app mientras dura, y deja de saberlo al terminar', (tester) async {
      final avisos = <bool>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
        if (llamada.method == 'SystemNavigator.setFrameworkHandlesBack') avisos.add(llamada.arguments as bool);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        await abrir(tester);
        expect(avisos.last, isTrue);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tarjeta, findsNothing);
        expect(avisos.last, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  testWidgets('el lector de pantalla solo encuentra la tarjeta y oye el paso completo', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester);
    await llegarA(tester, PasoRecorrido.inicioComenzar);
    expect(
      find.semantics.byLabel('Paso 3 de 13. Empieza a rezar. Toca el botón. Vamos a probar; no se guarda nada.'),
      findsOne,
    );
    expect(find.semantics.byLabel('Comenzar a Rezar'), findsNothing);
    for (final boton in ['Saltar', 'Atrás', 'Siguiente']) {
      expect(find.semantics.byLabel(boton), findsOne);
    }
    await tester.tap(find.text('Saltar'));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Comenzar a Rezar'), findsOne);
    semantica.dispose();
  });
}
