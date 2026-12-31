import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/screens/rezo_screen.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/barra_rezo.dart';
import 'package:app_resar_rosario/widgets/rosary_beads_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';
import '../support/voz_natural_falsa.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<RosarioSession> mostrarEnPaso(WidgetTester tester, int indice) async {
    final sesion = RosarioSession(reloj: () => lunes)..comenzar();
    for (var i = 0; i < indice; i++) {
      sesion.siguiente();
    }
    await tester.pumpWidget(envolver(const RezoScreen(), preferencias: await preferenciasDePrueba(), sesion: sesion));
    await tester.pumpAndSettle();
    return sesion;
  }

  test('títulos del anuncio y de la oración', () {
    final pasos = construirPasos();
    expect(tituloAnuncio(pasos[19], TipoMisterio.luminosos), '2.º Misterio Luminoso');
    expect(tituloOracion(pasos[0]), 'Señal de la Cruz');
    expect(tituloOracion(pasos[7]), 'Ave María · 3\u00A0de\u00A010');
    expect(tituloOracion(pasos[7]).contains('3 de'), isFalse);
  });

  testWidgets('primer paso: oraciones iniciales, sin botón para retroceder', (tester) async {
    await mostrarEnPaso(tester, 0);
    expect(find.text('Oraciones iniciales · 1\u00A0de\u00A03'), findsOneWidget);
    expect(find.text('Señal de la Cruz'), findsOneWidget);
    expect(find.byTooltip('Paso anterior'), findsNothing);
  });

  testWidgets('Continuar avanza y aparece el botón para retroceder', (tester) async {
    await mostrarEnPaso(tester, 0);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Acto de contrición'), findsOneWidget);
    await tester.tap(find.byTooltip('Paso anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Señal de la Cruz'), findsOneWidget);
  });

  testWidgets('anuncio del primer misterio: cada dato una vez', (tester) async {
    await mostrarEnPaso(tester, 3);
    expect(find.text('Misterios Gozosos · 1\u00A0de\u00A05'), findsOneWidget);
    expect(find.text('1.º Misterio Gozoso'), findsOneWidget);
    expect(find.text('Medita en este misterio.'), findsOneWidget);
    expect(find.text('La Encarnación del Hijo de Dios'), findsOneWidget);
  });

  testWidgets('Ave María: título con su número, cuentas y el misterio como recordatorio', (tester) async {
    await mostrarEnPaso(tester, 5);
    expect(find.text('Ave María · 1\u00A0de\u00A010'), findsOneWidget);
    expect(find.text('La Encarnación del Hijo de Dios'), findsOneWidget);
    expect(find.byType(RosaryBeadsWidget), findsOneWidget);
  });

  testWidgets('cada paso muestra cada dato una sola vez (los 93)', (tester) async {
    final sesion = await mostrarEnPaso(tester, 0);
    for (var i = 0; i < 93; i++) {
      final paso = sesion.pasoActual;
      expect(find.textContaining(nombreSeccion(paso, sesion.tipoMisterio)), findsOneWidget, reason: 'paso $i: sección');
      expect(find.textContaining(avanceSeccion(paso)), findsOneWidget, reason: 'paso $i: avance');
      if (paso.seccion == SeccionRosario.misterio) {
        expect(find.textContaining(sesion.tituloMisterioActual), findsOneWidget, reason: 'paso $i: misterio');
      }
      if (paso.repeticion != null) {
        expect(find.textContaining('${paso.repeticion! + 1}\u00A0de\u00A010'), findsOneWidget, reason: 'paso $i: Ave María');
      }
      if (i < 92) {
        sesion.siguiente();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('el último paso dice Terminar Rosario y regresa al inicio', (tester) async {
    final sesion = await mostrarEnPaso(tester, 92);
    expect(find.text('Dulce Madre'), findsOneWidget);
    await tester.tap(find.text('Terminar Rosario'));
    await tester.pumpAndSettle();
    expect(sesion.enInicio, isTrue);
  });

  testWidgets('volver al inicio pide confirmación', (tester) async {
    final sesion = await mostrarEnPaso(tester, 10);
    await tester.tap(find.byTooltip('Volver al inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir rezando'));
    await tester.pumpAndSettle();
    expect(sesion.indice, 10);

    await tester.tap(find.byTooltip('Volver al inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(sesion.enInicio, isTrue);
  });

  testWidgets('al avanzar, el texto vuelve arriba', (tester) async {
    // Pantalla chica para que dos pasos contiguos (letanías y Cordero de Dios) desborden.
    tester.view.physicalSize = const Size(360, 480) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final sesion = await mostrarEnPaso(tester, 83);
    ScrollPosition posicion() => tester.state<ScrollableState>(find.byType(Scrollable).first).position;

    expect(posicion().maxScrollExtent, greaterThan(0), reason: 'el paso 83 debe desbordar');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(posicion().pixels, greaterThan(0));

    sesion.siguiente();
    await tester.pumpAndSettle();
    expect(posicion().maxScrollExtent, greaterThan(0), reason: 'el paso 84 debe desbordar, o el tope ocultaría la falla');
    expect(posicion().pixels, 0);
  });

  testWidgets('el botón Atrás del sistema retrocede un paso', (tester) async {
    final sesion = await mostrarEnPaso(tester, 2);
    await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await tester.pumpAndSettle();
    expect(sesion.indice, 1);
  });

  testWidgets('el título de la oración usa el título de tarjeta del tema', (tester) async {
    await mostrarEnPaso(tester, 0); // Señal de la Cruz
    final estilo = tester.widget<Text>(find.text('Señal de la Cruz').last).style;
    expect(estilo?.fontSize, AppTokens.tituloTarjeta);
    expect(estilo?.fontWeight, FontWeight.w600);
  });

  testWidgets('la tarjeta del rezo deja 16 a los lados y 24 arriba y abajo', (tester) async {
    await mostrarEnPaso(tester, 0);
    final relleno = tester.widget<Padding>(find.byKey(const ValueKey('relleno-tarjeta-rezo')));
    expect(relleno.padding, const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioL));
  });

  testWidgets('en el anuncio, la invitación a meditar usa el estilo de resumen en cursiva', (tester) async {
    await mostrarEnPaso(tester, 3); // tras Señal de la Cruz, Acto de contrición e Invocaciones: el 1.er misterio
    final estilo = tester.widget<Text>(find.text('Medita en este misterio.')).style;
    expect(estilo?.fontStyle, FontStyle.italic);
    expect(estilo?.fontSize, AppTokens.textoNormal);
  });

  group('rezar con voz', () {
    final senal = oracionesDeLaApp[idDeApp('inicio')]!.texto;
    Finder principal(String texto) =>
        find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is FilledButton));

    Future<({RosarioSession sesion, MotorVozFalso motor, PantallaFalsa pantalla, PreferencesService preferencias})>
        conVoz(WidgetTester tester,
            {List<VozDisponible>? voces, bool avisoVisto = true, DescargaVoces? descarga, String? vozGuardada}) async {
      final sesion = RosarioSession(reloj: () => lunes)..comenzar();
      final motor = MotorVozFalso();
      if (voces != null) motor.voces = voces;
      final pantalla = PantallaFalsa();
      final preferencias = await preferenciasDePrueba({
        if (avisoVisto) 'pref_aviso_voces_naturales': true,
        'pref_voz': ?vozGuardada,
      });
      await tester.pumpWidget(envolver(
        const RezoScreen(),
        preferencias: preferencias,
        sesion: sesion,
        servicios: serviciosDePrueba(voz: motor, pantalla: pantalla, descargaVoces: descarga),
      ));
      await tester.pumpAndSettle();
      return (sesion: sesion, motor: motor, pantalla: pantalla, preferencias: preferencias);
    }

    Future<void> tocarBocina(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pumpAndSettle();
    }

    testWidgets('sin tocar la bocina, la pantalla se mantiene encendida mientras se reza', (tester) async {
      final d = await conVoz(tester);
      expect(d.pantalla.encendida, isTrue);
    });

    testWidgets('la bocina empieza a rezar desde el paso actual y cambia los botones', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      expect(d.motor.dichos, [senal]);
      expect(d.pantalla.encendida, isTrue);
      expect(principal('Pausar'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('velocidad-voz')), matching: find.text('Normal')), findsOneWidget);
      expect(find.text('Detener voz'), findsOneWidget);
      expect(find.byTooltip('Rezar con voz'), findsNothing);
      expect(find.byTooltip('Continuar'), findsOneWidget);
      expect(find.text('Continuar'), findsNothing);
    });

    testWidgets('al terminar la oración, tras un segundo pasa sola al paso siguiente', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      d.motor.terminar();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(d.sesion.indice, 1);
      expect(find.text('Acto de contrición'), findsOneWidget);
    });

    testWidgets('Pausar y Reanudar', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.text('Pausar'));
      await tester.pumpAndSettle();
      expect(principal('Reanudar'), findsOneWidget);
      expect(d.pantalla.encendida, isTrue);
      await tester.tap(find.text('Reanudar'));
      await tester.pumpAndSettle();
      expect(principal('Pausar'), findsOneWidget);
      expect(d.motor.dichos, [senal, senal]);
    });

    testWidgets('Detener voz vuelve a los botones de siempre', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.text('Detener voz'));
      await tester.pumpAndSettle();
      expect(principal('Continuar'), findsOneWidget);
      expect(find.byTooltip('Rezar con voz'), findsOneWidget);
      expect(find.text('Detener voz'), findsNothing);
      expect(d.pantalla.encendida, isTrue);
    });

    testWidgets('Velocidad: elegir Rápida la guarda y la muestra; el diálogo explica cuándo se oye', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.byKey(const ValueKey('velocidad-voz')));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsOneWidget);
      expect(find.text('El cambio se oye en unos segundos.'), findsOneWidget);
      await tester.tap(find.text('Rápida'));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsNothing);
      expect(find.descendant(of: find.byKey(const ValueKey('velocidad-voz')), matching: find.text('Rápida')), findsOneWidget);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.rapida);
      expect(d.motor.velocidades.last, VelocidadVoz.rapida);
      expect(d.motor.dichos, [senal], reason: 'cambiar la velocidad no repite la oración');
    });

    testWidgets('con una voz natural, el diálogo de velocidad dice que el cambio se oye al instante', (tester) async {
      await conVoz(tester, vozGuardada: 'natural-mujer-1|es');
      await tocarBocina(tester);
      await tester.tap(find.byKey(const ValueKey('velocidad-voz')));
      await tester.pumpAndSettle();
      expect(find.text('El cambio se oye al instante.'), findsOneWidget);
      expect(find.text('El cambio se oye en unos segundos.'), findsNothing);
    });

    testWidgets('el lector de pantalla oye "Velocidad: Normal" y puede abrir el diálogo', (tester) async {
      final semantica = tester.ensureSemantics();
      try {
        await conVoz(tester);
        await tocarBocina(tester);
        expect(find.bySemanticsLabel('Velocidad: Normal'), findsOneWidget);
        tester.semantics.tap(find.semantics.byLabel('Velocidad: Normal'));
        await tester.pumpAndSettle();
        expect(find.text('Velocidad de la voz'), findsOneWidget);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('Velocidad y Detener voz tienen el mismo tamaño de letra', (tester) async {
      await conVoz(tester);
      await tocarBocina(tester);
      final velocidad = find.descendant(of: find.byKey(const ValueKey('velocidad-voz')), matching: find.text('Normal'));
      expect(
        tester.getRect(velocidad).height,
        moreOrLessEquals(tester.getRect(find.text('Detener voz')).height, epsilon: 0.5),
      );
    });

    testWidgets('el botón cuadrado de Continuar mueve la voz al paso siguiente', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.byTooltip('Continuar'));
      await tester.pumpAndSettle();
      expect(d.sesion.indice, 1);
      expect(d.motor.dichos.last, oracionesDeLaApp[idDeApp('contricion')]!.texto);
      expect(principal('Pausar'), findsOneWidget);
      await tester.tap(find.byTooltip('Paso anterior'));
      await tester.pumpAndSettle();
      expect(d.sesion.indice, 0);
      expect(d.motor.dichos.last, senal);
    });

    testWidgets('sin voz en español avisa y no empieza', (tester) async {
      final d = await conVoz(tester, voces: const []);
      await tocarBocina(tester);
      expect(find.text(avisoSinVozEnEspanol), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(find.text(avisoSinVozEnEspanol), findsNothing);
      expect(principal('Continuar'), findsOneWidget);
      expect(d.motor.dichos, isEmpty);
    });

    testWidgets('dos toques en la bocina abren un solo aviso', (tester) async {
      await conVoz(tester, voces: const []);
      final bocina = tester.widget<IconButton>(find.ancestor(of: find.byTooltip('Rezar con voz'), matching: find.byType(IconButton)).first);
      bocina.onPressed!();
      bocina.onPressed!();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('si el motor falla, la voz se detiene y lo avisa', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      d.motor.fallar();
      await tester.pumpAndSettle();
      expect(find.text('La voz se detuvo. Toca la bocina para seguir.'), findsOneWidget);
      expect(find.byTooltip('Rezar con voz'), findsOneWidget);
    });

    testWidgets('salir del rosario detiene la voz', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.byTooltip('Volver al inicio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salir'));
      await tester.pumpAndSettle();
      expect(d.sesion.enInicio, isTrue);
      expect(d.pantalla.encendida, isFalse);
      expect(d.motor.hablando, isFalse);
    });

    testWidgets('con alto suficiente, Velocidad y Detener voz quedan fijas sobre los botones', (tester) async {
      await conVoz(tester);
      await tocarBocina(tester);
      final enElTexto = find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('Detener voz'));
      expect(enElTexto, findsNothing);
      expect(tester.getRect(find.text('Detener voz')).bottom, lessThanOrEqualTo(tester.getRect(find.text('Pausar')).top));
    });

    testWidgets('con poco alto, Velocidad y Detener voz se desplazan con el texto', (tester) async {
      tester.view.physicalSize = const Size(640, 360) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await conVoz(tester);
      await tocarBocina(tester);
      final enElTexto = find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('Detener voz'));
      expect(enElTexto, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la primera vez, la bocina ofrece las voces naturales; Rezar ahora empieza la voz', (tester) async {
      final d = await conVoz(tester, avisoVisto: false);
      await tocarBocina(tester);
      expect(find.text('Voces con IA'), findsOneWidget);
      expect(
        find.text(
          'Hay voces creadas con inteligencia artificial que suenan más naturales. '
          'Puedes descargarlas en Configuración (145 MB, mejor con Wi-Fi).',
        ),
        findsOneWidget,
      );
      expect(d.motor.dichos, isEmpty);
      await tester.tap(find.text('Rezar ahora'));
      await tester.pumpAndSettle();
      expect(d.motor.dichos, [senal]);
      expect(d.preferencias.avisoVocesNaturalesVisto, isTrue);
      await tester.tap(find.text('Detener voz'));
      await tester.pumpAndSettle();
      await tocarBocina(tester);
      expect(find.text('Voces con IA'), findsNothing, reason: 'sale una sola vez');
    });

    testWidgets('Ir a Configuración la abre encima del rezo, sin voz; al volver sigue en el mismo paso', (tester) async {
      final d = await conVoz(tester, avisoVisto: false);
      await tocarBocina(tester);
      await tester.tap(find.text('Ir a Configuración'));
      await tester.pumpAndSettle();
      expect(find.text('Configuración'), findsOneWidget);
      expect(d.motor.dichos, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(d.sesion.indice, 0);
      expect(find.byTooltip('Rezar con voz'), findsOneWidget);
      expect(d.preferencias.avisoVocesNaturalesVisto, isTrue);
    });

    testWidgets('con las voces naturales descargadas o descargándose no ofrece nada', (tester) async {
      final d = await conVoz(tester, avisoVisto: false, descarga: DescargaVocesFalsa(estado: EstadoDescarga.listas));
      await tocarBocina(tester);
      expect(find.text('Voces con IA'), findsNothing);
      expect(d.motor.dichos, [senal]);
    });

    testWidgets('mientras se prepara la voz dice "Preparando la voz…"', (tester) async {
      final d = await conVoz(tester);
      d.motor.empiezaAlHablar = false;
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Preparando la voz…'), findsNothing, reason: 'medio segundo de gracia');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Preparando la voz…'), findsOneWidget);
      expect(find.text('Pausar'), findsOneWidget, reason: 'los controles siguen');
      d.motor.empezar();
      await tester.pump();
      expect(find.text('Preparando la voz…'), findsNothing);
    });

    testWidgets('al aparecer y desaparecer "Preparando la voz…", el botón Velocidad es el mismo elemento', (tester) async {
      final d = await conVoz(tester);
      d.motor.empiezaAlHablar = false;
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pump();
      final antes = tester.element(find.byKey(const ValueKey('velocidad-voz')));
      expect(find.text('Preparando la voz…'), findsNothing);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Preparando la voz…'), findsOneWidget);
      expect(tester.element(find.byKey(const ValueKey('velocidad-voz'))), same(antes));
      d.motor.empezar();
      await tester.pump();
      expect(find.text('Preparando la voz…'), findsNothing);
      expect(tester.element(find.byKey(const ValueKey('velocidad-voz'))), same(antes));
    });

    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      final d = await conVoz(tester);
      d.motor.avisosDePrueba.add('La voz con IA no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      await tester.pump();
      expect(find.text('La voz con IA no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });

    testWidgets('con Configuración encima, un aviso del motor sale una sola vez', (tester) async {
      final d = await conVoz(tester, avisoVisto: false);
      await tocarBocina(tester);
      await tester.tap(find.text('Ir a Configuración'));
      await tester.pumpAndSettle();
      const aviso = 'La voz con IA no pudo arrancar. Se usa la voz del teléfono.';
      d.motor.avisosDePrueba.add(aviso);
      await tester.pump();
      await tester.pump();
      expect(find.text(aviso), findsOneWidget);
      // Si otro aviso esperara en la cola, saldría al cerrar el primero.
      ScaffoldMessenger.of(tester.element(find.text('Configuración').first)).hideCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.text(aviso), findsNothing);
    });
  });
}
