import 'package:app_resar_rosario/logic/consejos.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/widgets/consejos_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/letra_real.dart';
import 'support/recorridos_app.dart';
import 'support/servicios_falsos.dart';

/// Los consejos en la app completa, con la letra real de Android.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarRoboto);
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Santo Rosario',
      packageName: 'com.alejandrovaldez.santorosario',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  /// Abre la app con todos los consejos vistos menos [pendientes] (`null`: ninguno visto).
  Future<void> abrir(
    WidgetTester tester, {
    Set<Consejo>? pendientes,
    Size tamano = const Size(411, 914),
    double escala = 1,
    MotorVozFalso? voz,
    BibliotecaService? biblioteca,
  }) async {
    tester.view.physicalSize = tamano * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await appDePrueba(
      preferencias: {
        'pref_text_scale': escala,
        'pref_aviso_voces_naturales': true,
        'pref_consejos_vistos': [
          if (pendientes != null)
            for (final c in Consejo.values)
              if (!pendientes.contains(c)) c.id,
        ],
      },
      biblioteca: biblioteca,
      servicios: serviciosDePrueba(voz: voz),
    ));
    await tester.pumpAndSettle();
  }

  void soloSale(Consejo? consejo) {
    for (final c in Consejo.values) {
      expect(find.text(c.texto), c == consejo ? findsOneWidget : findsNothing, reason: c.id);
    }
  }

  Finder boton(String texto) =>
      find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first;

  /// El globo queda dentro de la pantalla útil y no tapa ninguno de [controles].
  void sinTapar(WidgetTester tester, List<Finder> controles) {
    final globo = tester.getRect(find.byType(GloboConsejo));
    final util = tester.view.physicalSize / 3;
    expect(globo.top, greaterThanOrEqualTo(24));
    expect(globo.bottom, lessThanOrEqualTo(util.height - 48));
    expect(globo.left, greaterThanOrEqualTo(16));
    expect(globo.right, lessThanOrEqualTo(util.width - 16));
    for (final c in controles) {
      final control = tester.getRect(c);
      expect(globo.overlaps(control), isFalse, reason: 'el globo $globo tapa $control');
    }
  }

  Future<void> entendido(WidgetTester tester) async {
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    soloSale(null);
  }

  Future<void> abrirDelMenu(WidgetTester tester, String opcion) async {
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tocar(tester, find.text(opcion).last);
  }

  /// Va a "Misterios de la semana" y vuelve: otra visita a Inicio.
  Future<void> irYVolver(WidgetTester tester) async {
    await abrirDelMenu(tester, 'Misterios de la semana');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  // El control que señala cada consejo de Inicio y del rezo.
  final senalados = <Consejo, Finder>{
    Consejo.inicioComenzar: boton('Comenzar a Rezar'),
    Consejo.inicioMisterios: find.ancestor(of: find.text('Ver los 5 misterios'), matching: find.byType(Card)),
    Consejo.inicioCambiar: boton('Rosario tradicional · Cambiar'),
    Consejo.inicioMenu: find.byType(DrawerButton),
    Consejo.rezoContinuar: boton('Continuar'),
    Consejo.rezoAnterior: find.byTooltip('Paso anterior'),
    Consejo.rezoVoz: find.byTooltip('Rezar con voz'),
    Consejo.rezoAvance: find.byType(LinearProgressIndicator),
  };

  for (final tamano in const [Size(360, 640), Size(411, 914)]) {
    for (final escala in const [1.0, 1.5, 2.0]) {
      testWidgets('${tamano.width.round()}×${tamano.height.round()} al ${(escala * 100).round()} %: los de Inicio '
          'salen uno por visita y los del rezo uno por paso, sin tapar nada', (tester) async {
        await abrir(tester, tamano: tamano, escala: escala);
        // Con letra grande la tarjeta del día puede quedar fuera de la vista: sale el siguiente y ella queda pendiente.
        final deInicio = <Consejo>{};
        for (var visita = 0; visita < 4; visita++) {
          final sale = [
            for (final c in Consejo.values)
              if (find.text(c.texto).evaluate().isNotEmpty) c,
          ];
          if (sale.isEmpty) break;
          expect(sale, hasLength(1));
          expect(deInicio.add(sale.single), isTrue);
          sinTapar(tester, [
            boton('Comenzar a Rezar'),
            // Con letra grande la tarjeta sigue más abajo de lo que se ve, y ahí su rectángulo cruza los botones.
            if (sale.single != Consejo.inicioMisterios || escala == 1) senalados[sale.single]!,
          ]);
          await entendido(tester);
          await irYVolver(tester);
        }
        expect(deInicio.first, Consejo.inicioComenzar);
        expect(deInicio, containsAll([Consejo.inicioCambiar, Consejo.inicioMenu]));
        if (escala == 1) expect(deInicio, contains(Consejo.inicioMisterios));

        await tester.tap(find.text('Comenzar a Rezar'));
        await tester.pumpAndSettle();
        for (final c in [Consejo.rezoContinuar, Consejo.rezoAnterior, Consejo.rezoVoz, Consejo.rezoAvance]) {
          soloSale(c);
          sinTapar(tester, [senalados[c]!, boton('Continuar')]);
          await tester.tap(find.text('Continuar'));
          await tester.pumpAndSettle();
        }
        soloSale(null);
        final vistos = (await SharedPreferences.getInstance()).getStringList('pref_consejos_vistos')!;
        expect(vistos.toSet(), {
          for (final c in {
            ...deInicio,
            Consejo.rezoContinuar,
            Consejo.rezoAnterior,
            Consejo.rezoVoz,
            Consejo.rezoAvance,
          })
            c.id,
        });
      });
    }
  }

  testWidgets('acostado, los del rezo se leen completos sin deslizar', (tester) async {
    await abrir(tester, tamano: const Size(923, 411));
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pumpAndSettle();
    for (final c in [Consejo.rezoContinuar, Consejo.rezoAnterior, Consejo.rezoVoz, Consejo.rezoAvance]) {
      soloSale(c);
      sinTapar(tester, [senalados[c]!, boton('Continuar')]);
      final texto = find.descendant(of: find.byType(GloboConsejo), matching: find.byType(Scrollable));
      expect(tester.state<ScrollableState>(texto).position.maxScrollExtent, 0, reason: '${c.id} queda cortado');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('volver de rezar cuenta como otra visita a Inicio', (tester) async {
    await abrir(tester);
    soloSale(Consejo.inicioComenzar);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pumpAndSettle();
    soloSale(Consejo.rezoContinuar);
    await tester.tap(find.byTooltip('Volver al inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    soloSale(Consejo.inicioMisterios);
  });

  testWidgets('volver un paso no repite el consejo', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    soloSale(Consejo.rezoAnterior);
    await tester.tap(find.byTooltip('Paso anterior'));
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('el menú abierto esconde el consejo; tocar el menú cierra el suyo', (tester) async {
    await abrir(tester, pendientes: {Consejo.inicioMenu});
    soloSale(Consejo.inicioMenu);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    soloSale(null);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).closeDrawer();
    await tester.pumpAndSettle();
    soloSale(null);
  });

  testWidgets('la tarjeta del día y «Cambiar» cierran su consejo al usarlos', (tester) async {
    for (final (consejo, toque) in [
      (Consejo.inicioMisterios, find.text('Ver los 5 misterios')),
      (Consejo.inicioCambiar, find.text('Rosario tradicional · Cambiar')),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await abrir(tester, pendientes: {consejo});
      soloSale(consejo);
      await tester.tap(toque);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      soloSale(null);
    }
  });

  testWidgets('Mis rosarios, Mis oraciones, Agendar y Configuración: cada una el suyo, una sola vez', (tester) async {
    await abrir(tester, pendientes: {
      Consejo.rosariosCrear,
      Consejo.oracionesCrear,
      Consejo.recordatoriosNuevo,
      Consejo.configuracionLetra,
    });
    for (final (opcion, consejo, control) in [
      ('Mis rosarios', Consejo.rosariosCrear, find.byType(FloatingActionButton)),
      ('Mis oraciones', Consejo.oracionesCrear, find.byType(FloatingActionButton)),
      ('Agendar Rosario', Consejo.recordatoriosNuevo, find.byType(FloatingActionButton)),
      ('Configuración', Consejo.configuracionLetra, find.byType(Slider).first),
    ]) {
      await abrirDelMenu(tester, opcion);
      soloSale(consejo);
      sinTapar(tester, [control]);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await abrirDelMenu(tester, opcion);
      soloSale(null);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('usar el botón que señala lo cierra en las listas', (tester) async {
    await abrir(tester, pendientes: {Consejo.rosariosCrear, Consejo.oracionesCrear});
    for (final (opcion, texto) in [('Mis rosarios', 'Crear rosario'), ('Mis oraciones', 'Crear oración')]) {
      await abrirDelMenu(tester, opcion);
      await tester.tap(find.text(texto));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      soloSale(null);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });

  for (final (tamano, escala) in const [(Size(360, 640), 1.0), (Size(360, 640), 2.0), (Size(923, 411), 1.0)]) {
    testWidgets('el de la letra también sale en ${tamano.width.round()}×${tamano.height.round()} al '
        '${(escala * 100).round()} %, sin tapar el deslizador', (tester) async {
      await abrir(tester, pendientes: {Consejo.configuracionLetra}, tamano: tamano, escala: escala);
      await abrirDelMenu(tester, 'Configuración');
      soloSale(Consejo.configuracionLetra);
      sinTapar(tester, [find.byType(Slider).first]);
    });
  }

  testWidgets('mover el control de la letra cierra su consejo', (tester) async {
    await abrir(tester, pendientes: {Consejo.configuracionLetra});
    await abrirDelMenu(tester, 'Configuración');
    soloSale(Consejo.configuracionLetra);
    // La frase de muestra enseña el tamaño que se elige: tampoco se tapa.
    sinTapar(tester, [find.byType(Slider).first, find.textContaining('Padre nuestro, que')]);
    await tester.drag(find.byType(Slider).first, const Offset(60, 0));
    await tester.pumpAndSettle();
    soloSale(null);
  });

  group('constructor', () {
    Future<BibliotecaService> conPartes(int partes) async {
      final biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
      await biblioteca.cargar();
      var r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
      for (var i = 1; i < partes; i++) {
        r = r.copyWith(partes: [...r.partes, biblioteca.copiarParte(r.partes.first)]);
      }
      await biblioteca.guardarRosario(r);
      return biblioteca;
    }

    List<String> orden(BibliotecaService biblioteca) =>
        [for (final p in biblioteca.rosariosPropios.last.partes) p.id];

    testWidgets('con una parte no sale; con dos, señala el asa sin taparla ni a «Rezar»', (tester) async {
      await abrir(tester, pendientes: {Consejo.constructorOrden}, biblioteca: await conPartes(1));
      await abrirDelMenu(tester, 'Mis rosarios');
      await tocar(tester, find.text('De mi familia'));
      soloSale(null);

      await tester.pumpWidget(const SizedBox());
      await abrir(tester, pendientes: {Consejo.constructorOrden}, biblioteca: await conPartes(2));
      await abrirDelMenu(tester, 'Mis rosarios');
      await tocar(tester, find.text('Rosario tradicional')); // protegido: no se ordena
      soloSale(null);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('De mi familia'));
      soloSale(Consejo.constructorOrden);
      sinTapar(tester, [find.byIcon(Icons.drag_indicator).first, boton('Rezar')]);
    });

    testWidgets('arrastrar desde el asa con el globo abierto lo cierra y cambia el orden', (tester) async {
      final biblioteca = await conPartes(2);
      final antes = orden(biblioteca);
      await abrir(tester, pendientes: {Consejo.constructorOrden}, biblioteca: biblioteca);
      await abrirDelMenu(tester, 'Mis rosarios');
      await tocar(tester, find.text('De mi familia'));
      soloSale(Consejo.constructorOrden);
      final gesto = await tester.startGesture(tester.getCenter(find.byIcon(Icons.drag_indicator).first));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 12; i++) {
        await gesto.moveBy(const Offset(0, 50));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesto.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      soloSale(null);
      expect(orden(biblioteca), antes.reversed);
    });
  });

  group('con la voz', () {
    /// Empieza a rezar y toca la bocina.
    Future<MotorVozFalso> conVoz(
      WidgetTester tester, {
      Set<Consejo>? pendientes,
      Size? tamano,
      double escala = 1,
    }) async {
      final motor = MotorVozFalso();
      await abrir(tester, pendientes: pendientes, voz: motor, tamano: tamano ?? const Size(411, 914), escala: escala);
      await tester.tap(find.text('Comenzar a Rezar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pumpAndSettle();
      return motor;
    }

    /// Deja que la voz avance sola hasta [paso] de 3.
    Future<void> avanzaSola(WidgetTester tester, MotorVozFalso motor, int paso) async {
      for (var i = 0; i < 60 && find.textContaining('$paso\u00A0de\u00A03').evaluate().isEmpty; i++) {
        motor.terminar();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('$paso\u00A0de\u00A03'), findsOneWidget);
    }

    testWidgets('sale el de los controles en su renglón, cierra el que había y no flota', (tester) async {
      await conVoz(tester);
      soloSale(Consejo.vozControles);
      expect(find.byType(GloboConsejo), findsNothing);
      final consejo = tester.getRect(find.byType(TextoConsejo));
      final tira = tester.getRect(find.byKey(const ValueKey('tira-voz')));
      expect(consejo.bottom, lessThanOrEqualTo(tira.top));
      for (final texto in [find.text('Pausar'), find.textContaining('Por la señal')]) {
        expect(consejo.overlaps(tester.getRect(texto)), isFalse);
      }
    });

    testWidgets('no sale otro mientras reza, aunque la voz avance sola, y el suyo sigue', (tester) async {
      final motor = await conVoz(tester);
      await avanzaSola(tester, motor, 2);
      soloSale(Consejo.vozControles);
    });

    for (final (nombre, accion) in <(String, Future<void> Function(WidgetTester))>[
      ('Entendido', (t) => t.tap(find.text('Entendido'))),
      ('Detener voz', (t) => t.tap(find.text('Detener voz'))),
      ('Velocidad', (t) async {
        await t.tap(find.byKey(const ValueKey('velocidad-voz')));
        await t.pumpAndSettle();
        await t.tap(find.text('Cancelar'));
      }),
      ('el paso siguiente', (t) => t.tap(find.byTooltip('Continuar'))),
    ]) {
      testWidgets('se cierra con $nombre y no vuelve', (tester) async {
        await conVoz(tester, pendientes: {Consejo.vozControles});
        soloSale(Consejo.vozControles);
        await accion(tester);
        await tester.pumpAndSettle();
        soloSale(null);
        if (find.byTooltip('Rezar con voz').evaluate().isNotEmpty) {
          await tester.tap(find.byTooltip('Rezar con voz'));
          await tester.pumpAndSettle();
          soloSale(null);
        }
      });
    }

    testWidgets('detenerla en un paso al que llegó sola tampoco saca otro ahí', (tester) async {
      final motor = await conVoz(tester);
      await avanzaSola(tester, motor, 3);
      soloSale(Consejo.vozControles);
      await tester.tap(find.text('Detener voz'));
      await tester.pumpAndSettle();
      soloSale(null);
    });

    testWidgets('si la voz falla al empezar, el consejo no se gasta', (tester) async {
      final motor = await conVoz(tester, pendientes: {Consejo.vozControles});
      motor.fallar();
      await tester.pumpAndSettle();
      soloSale(null);
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pumpAndSettle();
      soloSale(Consejo.vozControles);
    });

    testWidgets('el lector lo anuncia una vez, no en cada paso que la voz avanza', (tester) async {
      final semantica = tester.ensureSemantics();
      final motor = await conVoz(tester, pendientes: {Consejo.vozControles});
      bool anuncia() =>
          tester.getSemantics(find.text(Consejo.vozControles.texto)).getSemanticsData().flagsCollection.isLiveRegion;
      expect(anuncia(), isTrue);
      await avanzaSola(tester, motor, 2);
      expect(anuncia(), isFalse);
      semantica.dispose();
    });

    testWidgets('acostado, «Entendido» va al lado del texto y los controles de la voz se ven enteros', (tester) async {
      await conVoz(tester, pendientes: {Consejo.vozControles}, tamano: const Size(640, 360));
      final texto = tester.getRect(find.text(Consejo.vozControles.texto));
      expect(tester.getRect(boton('Entendido')).left, greaterThanOrEqualTo(texto.right));
      final ventana = find.ancestor(of: find.byType(TextoConsejo), matching: find.byType(SingleChildScrollView)).first;
      final tira = tester.getRect(find.byKey(const ValueKey('tira-voz')));
      expect(tira.bottom, lessThanOrEqualTo(tester.getRect(ventana).bottom));
    });

    testWidgets('en horizontal al 300 % su texto empieza a la vista', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await conVoz(tester, pendientes: {Consejo.vozControles}, tamano: const Size(640, 360), escala: 2);
      final consejo = find.byType(TextoConsejo);
      final ventana = tester.getRect(find.ancestor(of: consejo, matching: find.byType(SingleChildScrollView)).first);
      expect(tester.getRect(consejo).top, closeTo(ventana.top, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('al detener la voz no sale otro consejo en el mismo paso', (tester) async {
      await conVoz(tester, pendientes: {Consejo.vozControles, Consejo.rezoAnterior, Consejo.rezoContinuar});
      await tester.tap(find.text('Detener voz'));
      await tester.pumpAndSettle();
      soloSale(null);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      soloSale(Consejo.rezoAnterior);
    });

    for (final (tamano, escala) in const [
      (Size(360, 640), 1.0),
      (Size(360, 640), 2.0),
      (Size(640, 360), 2.0),
      (Size(411, 914), 2.0),
    ]) {
      testWidgets('en $tamano al ${(escala * 100).round()} % no se desborda y el botón principal queda a la vista',
          (tester) async {
        await conVoz(tester, pendientes: {Consejo.vozControles}, tamano: tamano, escala: escala);
        expect(tester.takeException(), isNull);
        soloSale(Consejo.vozControles);
        final pausar = tester.getRect(boton('Pausar'));
        expect(pausar.bottom, lessThanOrEqualTo(tamano.height - 48));
        // Con poco alto el consejo va dentro del texto que se desliza: se compara lo que se ve.
        final consejo = find.byType(TextoConsejo);
        final ventana = find.ancestor(of: consejo, matching: find.byType(SingleChildScrollView));
        expect(tester.getRect(ventana.evaluate().isEmpty ? consejo : ventana.first).overlaps(pausar), isFalse);
      });
    }

    testWidgets('en un teléfono chico, con el consejo, el texto conserva al menos 100 dp', (tester) async {
      await conVoz(tester, pendientes: {Consejo.vozControles}, tamano: const Size(360, 640));
      final zona = tester.getSize(find.byType(SingleChildScrollView).first);
      expect(zona.height, greaterThanOrEqualTo(100));
    });
  });

  group('volver a ver los consejos', () {
    testWidgets('desde el menú empiezan otra vez por el primero', (tester) async {
      await abrir(tester, pendientes: {});
      soloSale(null);
      await abrirDelMenu(tester, 'Cómo usar la app');
      soloSale(Consejo.inicioComenzar);
      expect(find.text('Los consejos volverán a aparecer.'), findsOneWidget);
    });

    testWidgets('con uno escondido bajo el menú, sale solo el primero', (tester) async {
      await abrir(tester, pendientes: {Consejo.inicioCambiar});
      soloSale(Consejo.inicioCambiar);
      await abrirDelMenu(tester, 'Cómo usar la app');
      soloSale(Consejo.inicioComenzar);
      await entendido(tester);
      await irYVolver(tester);
      soloSale(Consejo.inicioMisterios);
    });
  });

  testWidgets('tras la bienvenida sale el primero; antes, ninguno', (tester) async {
    await tester.pumpWidget(await appDePrueba(preferencias: {...sinConsejosVistos, 'pref_guia_vista': false}));
    await tester.pumpAndSettle();
    soloSale(null);
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    soloSale(Consejo.inicioComenzar);
  });

  testWidgets('un texto compartido al abrir no gasta el consejo de Inicio', (tester) async {
    await tester.pumpWidget(await appDePrueba(
      preferencias: sinConsejosVistos,
      servicios: serviciosDePrueba(textoRecibido: TextoRecibidoFalso()..textoInicial = 'Señor, escúchame'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Nueva oración'), findsOneWidget);
    soloSale(null);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    soloSale(Consejo.inicioComenzar);
  });
}
