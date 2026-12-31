# Etapa 6b — Parte 2: pantallas y cierre (V3, V4, V5)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Índice y reglas:** `docs/superpowers/plans/2026-11-21-rezo-con-voz.md` (Global Constraints, las 17 reglas aprendidas y los ajustes valen para cada tarea). **Spec:** `docs/superpowers/specs/2026-11-21-rezo-con-voz-design.md`, secciones 2, 3 y 5. Cada tarea con pantallas empieza invocando `frontend-design:frontend-design`.

**Espacios duros:** `lib/widgets/barra_rezo.dart` y `lib/screens/rezo_screen.dart` ya tienen contadores con espacios duros ("1 de 3"). En esos dos archivos **no se reescribe el archivo completo**: solo se hacen los reemplazos indicados, y las funciones `avanceSeccion` y `tituloOracion` no se tocan.

---

### Task V3: La bocina y los controles de la voz en el rezo

**Files:**
- Modify: `lib/app.dart`
- Modify: `test/support/app_harness.dart`
- Modify: `lib/widgets/barra_rezo.dart`
- Modify: `lib/widgets/paso_oracion_layout.dart`
- Modify: `lib/screens/rezo_screen.dart`
- Test: `test/widgets/barra_rezo_test.dart`, `test/screens/rezo_screen_test.dart`

**Interfaces:**
- Consumes: `RezoConVoz`, `EstadoVoz`, `InicioVoz` (V2b); `VelocidadVoz`, `avisoSinVozEnEspanol` (V2a, `lib/models/voz.dart`); `ServiciosDispositivo.voz` y `.pantalla`; `MotorVozFalso` y `PantallaFalsa` (V2a).
- Produces:
  - `SantoRosarioApp` y `envolver(...)` proveen un `RezoConVoz` (creado con la sesión, la voz y la pantalla de los servicios y las preferencias).
  - `BarraRezo` gana `final VoidCallback? onRezarConVoz`: con valor, la bocina "Rezar con voz" al final de la fila; con `null`, no hay bocina.
  - `lib/widgets/paso_oracion_layout.dart`: `class ControlesVoz` (`enPausa`, `velocidad`, `onPausarOReanudar`, `onVelocidad`, `onDetener`) y `PasoOracionLayout` gana `final ControlesVoz? voz`.
  - `RezoScreen` pasa a `StatefulWidget` (mismo constructor `const RezoScreen({super.key})`).

**Diseño (decidido con Frontend Design al escribir el plan):**

```
Voz apagada                              Voz activa (alto suficiente)
┌──────────────────────────────────┐     ┌──────────────────────────────────┐
│ ⌂  Oraciones iniciales · 1 de 3 🔊│     │ ⌂  Oraciones iniciales · 1 de 3   │
│ ▬▬▬▬░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │     │ ▬▬▬▬░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │
│ Señal de la Cruz                  │     │ Señal de la Cruz                  │
│ Por la señal de la Santa Cruz…    │     │ Por la señal de la Santa Cruz…    │
│                                   │     │ ⏲ Velocidad: Normal  ⏹ Detener voz │
│ [‹]  [ Continuar              › ] │     │ [‹]  [ ‖ Pausar          ]  [›]   │
└──────────────────────────────────┘     └──────────────────────────────────┘
```

- La bocina (`Icons.volume_up_outlined`, color `colores.acento`, tooltip "Rezar con voz") va al final de la fila de la barra, en espejo con la casita. Con la voz activa se oculta.
- La fila de la voz: dos `TextButton.icon` con `colores.acento`, "Velocidad: Normal" (`Icons.speed`) a la izquierda y "Detener voz" (`Icons.stop_circle_outlined`) a la derecha; cada uno en un `Flexible` para que su etiqueta se reduzca si no cabe. Va fija sobre los botones cuando la barra es fija; con poco alto (cuando la barra se desplaza con el texto), va dentro del texto que se desplaza, debajo de la barra.
- Abajo: "Paso anterior" (cuadrado, como hoy), el principal `FilledButton.icon` "Pausar" (`Icons.pause`) o "Reanudar" (`Icons.play_arrow`) con `colores.boton` / `colores.sobreBoton`, y "Continuar" como `IconButton.outlined` cuadrado (`Icons.chevron_right`) con el tooltip del texto de siempre ("Continuar" o "Terminar Rosario").
- "Velocidad" abre el diálogo "Velocidad de la voz" (`AlertDialog`, `RadioGroup` con Lenta, Normal y Rápida; al elegir se cierra; "Cancelar").
- Sin voz en español: `AlertDialog` sin título, con `avisoSinVozEnEspanol` y `FilledButton` "Entendido".
- Si el motor falla: `SnackBar(persist: false)` "La voz se detuvo. Toca la bocina para seguir.".

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con este alcance: la bocina en la barra del rezo, la fila "Velocidad" / "Detener voz", los botones de abajo con la voz activa y los diálogos "Velocidad de la voz" y "sin voz en español". Restricciones duras: el diseño de arriba ya está aprobado; **no cambia ningún color, texto, ícono ni el orden de los elementos**; solo puede ajustar espacios con tokens de `AppTokens`. Lo que proponga además se anota en la bitácora y no se aplica.

- [ ] **Step 2: Proveer `RezoConVoz` en la app y en `envolver`**

En `lib/app.dart`, agregar el import `import 'services/rezo_con_voz.dart';` (en orden alfabético, después de `services/preferences_service.dart`) y, en `providers:`, después de la línea de `RosarioSession`:

```dart
        ChangeNotifierProvider<RezoConVoz>(
          create: (context) {
            final dispositivo = context.read<ServiciosDispositivo>();
            return RezoConVoz(
              sesion: context.read<RosarioSession>(),
              motor: dispositivo.voz,
              pantalla: dispositivo.pantalla,
              preferencias: preferencias,
            );
          },
        ),
```

En `test/support/app_harness.dart`, agregar el import `import 'package:app_resar_rosario/services/rezo_con_voz.dart';` y reemplazar la función `envolver` completa por:

```dart
/// Pone [hijo] dentro de una MaterialApp con los proveedores que usan las pantallas.
Widget envolver(
  Widget hijo, {
  required PreferencesService preferencias,
  RosarioSession? sesion,
  NotificationService? notificaciones,
  BibliotecaService? biblioteca,
  ServiciosDispositivo? servicios,
  ThemeData? tema,
}) {
  final laSesion = sesion ?? RosarioSession(reloj: () => lunes);
  final dispositivo = servicios ?? serviciosDePrueba();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PreferencesService>.value(value: preferencias),
      ChangeNotifierProvider<RosarioSession>.value(value: laSesion),
      ChangeNotifierProvider<BibliotecaService>.value(
        value: biblioteca ?? BibliotecaService(almacen: AlmacenEnMemoria()),
      ),
      Provider<ServiciosDispositivo>.value(value: dispositivo),
      ChangeNotifierProvider<RezoConVoz>(
        create: (_) => RezoConVoz(
          sesion: laSesion,
          motor: dispositivo.voz,
          pantalla: dispositivo.pantalla,
          preferencias: preferencias,
        ),
      ),
      if (notificaciones != null) ChangeNotifierProvider<NotificationService>.value(value: notificaciones),
    ],
    child: MaterialApp(theme: tema ?? AppTheme.claro(), home: hijo),
  );
}
```

Run: `flutter test`
Expected: todas pasan (todavía nadie lee `RezoConVoz`).

- [ ] **Step 3: Escribir las pruebas de la barra**

En `test/widgets/barra_rezo_test.dart`, al final de `main()`:

```dart
  testWidgets('la bocina "Rezar con voz" va al final de la barra, mide 48 y avisa al tocarla', (tester) async {
    var toques = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Scaffold(
        body: BarraRezo(
          paso: pasos[3],
          tipo: TipoMisterio.gozosos,
          progreso: 0.25,
          colores: SeccionesTema.claro.misterio,
          onSalir: () {},
          onRezarConVoz: () => toques++,
        ),
      ),
    ));
    final bocina = find.byTooltip('Rezar con voz');
    expect(bocina, findsOneWidget);
    expect(tester.getSize(bocina), const Size(48, 48));
    expect(tester.getRect(bocina).left, greaterThan(tester.getRect(find.byTooltip('Volver al inicio')).right));
    await tester.tap(bocina);
    expect(toques, 1);
  });

  testWidgets('sin onRezarConVoz no hay bocina', (tester) async {
    await mostrar(tester);
    expect(find.byTooltip('Rezar con voz'), findsNothing);
  });
```

Run: `flutter test test/widgets/barra_rezo_test.dart`
Expected: FAIL al compilar (`onRezarConVoz` no existe).

- [ ] **Step 4: La bocina en la barra**

En `lib/widgets/barra_rezo.dart` (sin reescribir el archivo):

1. En el constructor de `BarraRezo`, después de `required this.onSalir,`, agregar `this.onRezarConVoz,`.
2. Después de `final VoidCallback onSalir;`, agregar:

```dart

  /// La bocina "Rezar con voz". Con `null` (la voz ya está activa) no se muestra.
  final VoidCallback? onRezarConVoz;
```

3. En la `Row` de arriba, después del `Expanded` que tiene el texto de la sección, agregar como últimos hijos:

```dart
            if (onRezarConVoz != null) ...[
              const SizedBox(width: AppTokens.espacioXS),
              IconButton(
                onPressed: onRezarConVoz,
                icon: const Icon(Icons.volume_up_outlined),
                tooltip: 'Rezar con voz',
                color: colores.acento,
                // En espejo con la casita: al ras del borde derecho, con 48 dp de área de toque.
                alignment: AlignmentDirectional.centerEnd,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.botonNormal),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
```

Run: `flutter test test/widgets/barra_rezo_test.dart`
Expected: PASS.

- [ ] **Step 5: Escribir las pruebas del rezo con voz**

En `test/screens/rezo_screen_test.dart`, agregar estos imports:

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';

import '../support/servicios_falsos.dart';
```

Y al final de `main()`:

```dart
  group('rezar con voz', () {
    final senal = oracionesDeLaApp[idDeApp('inicio')]!.texto;
    Finder principal(String texto) =>
        find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is FilledButton));

    Future<({RosarioSession sesion, MotorVozFalso motor, PantallaFalsa pantalla, PreferencesService preferencias})>
        conVoz(WidgetTester tester, {List<VozDisponible>? voces}) async {
      final sesion = RosarioSession(reloj: () => lunes)..comenzar();
      final motor = MotorVozFalso();
      if (voces != null) motor.voces = voces;
      final pantalla = PantallaFalsa();
      final preferencias = await preferenciasDePrueba();
      await tester.pumpWidget(envolver(
        const RezoScreen(),
        preferencias: preferencias,
        sesion: sesion,
        servicios: serviciosDePrueba(voz: motor, pantalla: pantalla),
      ));
      await tester.pumpAndSettle();
      return (sesion: sesion, motor: motor, pantalla: pantalla, preferencias: preferencias);
    }

    Future<void> tocarBocina(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pumpAndSettle();
    }

    testWidgets('la bocina empieza a rezar desde el paso actual y cambia los botones', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      expect(d.motor.dichos, [senal]);
      expect(d.pantalla.encendida, isTrue);
      expect(principal('Pausar'), findsOneWidget);
      expect(find.text('Velocidad: Normal'), findsOneWidget);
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
      expect(d.pantalla.encendida, isFalse);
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
      expect(d.pantalla.encendida, isFalse);
    });

    testWidgets('Velocidad: elegir Rápida la guarda y la muestra', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.text('Velocidad: Normal'));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsOneWidget);
      await tester.tap(find.text('Rápida'));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsNothing);
      expect(find.text('Velocidad: Rápida'), findsOneWidget);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.rapida);
      expect(d.motor.velocidades.last, VelocidadVoz.rapida);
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
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.tap(find.byTooltip('Rezar con voz'));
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
  });
```

Run: `flutter test test/screens/rezo_screen_test.dart`
Expected: FAIL (no hay bocina ni controles de voz).

- [ ] **Step 6: Los controles de la voz en `PasoOracionLayout`**

Reemplazar `lib/widgets/paso_oracion_layout.dart` completo por (este archivo no tiene espacios duros):

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import 'etiqueta_boton.dart';

/// Los controles de abajo mientras la voz reza o está en pausa.
@immutable
class ControlesVoz {
  const ControlesVoz({
    required this.enPausa,
    required this.velocidad,
    required this.onPausarOReanudar,
    required this.onVelocidad,
    required this.onDetener,
  });

  final bool enPausa;

  /// La velocidad actual: "Lenta", "Normal" o "Rápida".
  final String velocidad;
  final VoidCallback onPausarOReanudar;
  final VoidCallback onVelocidad;
  final VoidCallback onDetener;
}

/// Estructura de cada paso del rezo: el fondo de la sección y una tarjeta con la [barra] arriba,
/// el [cuerpo] que se desplaza y los botones fijos abajo.
class PasoOracionLayout extends StatelessWidget {
  const PasoOracionLayout({
    super.key,
    required this.colores,
    required this.barra,
    required this.cuerpo,
    required this.onSiguiente,
    this.onAnterior,
    this.textoSiguiente = 'Continuar',
    this.claveCuerpo,
    this.voz,
  });

  /// Con menos alto que esto (horizontal con letra grande), la barra se desplaza junto con el cuerpo
  /// para que los botones nunca se corten.
  static const double altoMinimoBarraFija = 400;

  /// Hasta esta escala de letra el mínimo es [altoMinimoBarraFija]. Por encima crece en proporción a la letra,
  /// porque la barra (con su contador sin partir) ocupa más líneas.
  static const double escalaSinAjusteBarra = 2;

  final SeccionColores colores;
  final Widget barra;

  /// Contenido del paso. No debe tener su propio desplazamiento: el layout ya lo da.
  final Widget cuerpo;
  final VoidCallback onSiguiente;

  /// Si es `null`, no se muestra el botón para retroceder.
  final VoidCallback? onAnterior;
  final String textoSiguiente;

  /// Cambia en cada paso para que el cuerpo empiece arriba.
  final Key? claveCuerpo;

  /// Con la voz activa: "Pausar" o "Reanudar" pasa a ser la acción principal, "Continuar" queda como botón cuadrado y
  /// aparecen "Velocidad" y "Detener voz".
  final ControlesVoz? voz;

  @override
  Widget build(BuildContext context) {
    // El fondo cambia con la variante (degradado saturado, blanco o negro): los iconos se eligen según el color
    // real de arriba (barra de estado) y de abajo (barra de navegación).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloBarras(iconosSobre(colores.fondo.first), iconosNavegacion: iconosSobre(colores.fondo.last)),
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colores.fondo),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.espacioM),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      key: const ValueKey('relleno-tarjeta-rezo'),
                      padding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioL),
                      child: LayoutBuilder(
                        builder: (context, limites) {
                          final escala = MediaQuery.textScalerOf(context).scale(1);
                          final factor = escala > escalaSinAjusteBarra ? escala / escalaSinAjusteBarra : 1.0;
                          final barraFija = limites.maxHeight >= altoMinimoBarraFija * factor;
                          final voz = this.voz;
                          final tira = voz == null ? null : _TiraVoz(colores: colores, voz: voz);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (barraFija) ...[barra, const SizedBox(height: AppTokens.espacioM)],
                              Expanded(
                                child: SingleChildScrollView(
                                  key: claveCuerpo,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (!barraFija) ...[barra, const SizedBox(height: AppTokens.espacioM)],
                                      // Con poco alto, la fila de la voz se desplaza con el texto para que el botón
                                      // principal siempre quepa.
                                      if (!barraFija && tira != null) ...[tira, const SizedBox(height: AppTokens.espacioM)],
                                      cuerpo,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTokens.espacioM),
                              if (barraFija && tira != null) ...[tira, const SizedBox(height: AppTokens.espacioS)],
                              _Botones(
                                colores: colores,
                                onAnterior: onAnterior,
                                onSiguiente: onSiguiente,
                                texto: textoSiguiente,
                                voz: voz,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Velocidad" y "Detener voz" en una fila. Si no caben, sus etiquetas se reducen.
class _TiraVoz extends StatelessWidget {
  const _TiraVoz({required this.colores, required this.voz});

  final SeccionColores colores;
  final ControlesVoz voz;

  @override
  Widget build(BuildContext context) {
    final estilo = TextButton.styleFrom(
      foregroundColor: colores.acento,
      minimumSize: const Size(AppTokens.botonNormal, AppTokens.botonNormal),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: TextButton.icon(
            onPressed: voz.onVelocidad,
            style: estilo,
            icon: const Icon(Icons.speed),
            label: EtiquetaBoton('Velocidad: ${voz.velocidad}'),
          ),
        ),
        const SizedBox(width: AppTokens.espacioS),
        Flexible(
          child: TextButton.icon(
            onPressed: voz.onDetener,
            style: estilo,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const EtiquetaBoton('Detener voz'),
          ),
        ),
      ],
    );
  }
}

/// Botón cuadrado para retroceder y botón principal que ocupa el resto. Las etiquetas no se parten:
/// si no caben, se reducen. Con la voz activa, el principal es "Pausar" o "Reanudar" y "Continuar" queda cuadrado.
class _Botones extends StatelessWidget {
  const _Botones({
    required this.colores,
    required this.onAnterior,
    required this.onSiguiente,
    required this.texto,
    required this.voz,
  });

  final SeccionColores colores;
  final VoidCallback? onAnterior;
  final VoidCallback onSiguiente;
  final String texto;
  final ControlesVoz? voz;

  @override
  Widget build(BuildContext context) {
    final alto =
        Theme.of(context).filledButtonTheme.style?.minimumSize?.resolve(const <WidgetState>{})?.height ??
            AppTokens.botonNormal;
    final cuadrado = IconButton.styleFrom(
      minimumSize: Size.square(alto),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radioM)),
    );
    final colorPrincipal = FilledButton.styleFrom(backgroundColor: colores.boton, foregroundColor: colores.sobreBoton);
    final voz = this.voz;
    return Row(
      children: [
        if (onAnterior != null) ...[
          IconButton.outlined(
            onPressed: onAnterior,
            tooltip: 'Paso anterior',
            icon: const Icon(Icons.chevron_left),
            style: cuadrado,
          ),
          const SizedBox(width: AppTokens.espacioM),
        ],
        Expanded(
          child: voz == null
              ? FilledButton(
                  onPressed: onSiguiente,
                  style: colorPrincipal,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(texto, maxLines: 1),
                        const SizedBox(width: AppTokens.espacioS),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                )
              : FilledButton.icon(
                  onPressed: voz.onPausarOReanudar,
                  style: colorPrincipal,
                  icon: Icon(voz.enPausa ? Icons.play_arrow : Icons.pause),
                  label: EtiquetaBoton(voz.enPausa ? 'Reanudar' : 'Pausar'),
                ),
        ),
        if (voz != null) ...[
          const SizedBox(width: AppTokens.espacioM),
          IconButton.outlined(
            onPressed: onSiguiente,
            tooltip: texto,
            icon: const Icon(Icons.chevron_right),
            style: cuadrado,
          ),
        ],
      ],
    );
  }
}
```

- [ ] **Step 7: La voz en `RezoScreen`**

En `lib/screens/rezo_screen.dart` (sin reescribir el archivo; `tituloAnuncio`, `tituloOracion`, `_Cuerpo` y `_RecordatorioMisterio` no cambian):

1. Agregar `import 'dart:async';` como primera línea, seguida de una línea en blanco.
2. Agregar estos imports a los del proyecto, en orden alfabético:

```dart
import '../models/voz.dart';
import '../services/rezo_con_voz.dart';
import '../widgets/etiqueta_boton.dart';
```

3. Reemplazar la clase `RezoScreen` completa (desde `/// Pantalla única para todo el recorrido del rosario.` hasta la llave que cierra la clase, antes de `/// Título del anuncio`) por:

```dart
/// Pantalla única para todo el recorrido del rosario.
class RezoScreen extends StatefulWidget {
  const RezoScreen({super.key});

  @override
  State<RezoScreen> createState() => _RezoScreenState();
}

class _RezoScreenState extends State<RezoScreen> {
  StreamSubscription<void>? _fallos;

  /// Evita abrir dos veces el aviso o el diálogo de la velocidad.
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _fallos = context.read<RezoConVoz>().fallos.listen((_) => _avisarFallo());
  }

  @override
  void dispose() {
    _fallos?.cancel();
    super.dispose();
  }

  void _avisarFallo() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(persist: false, content: Text('La voz se detuvo. Toca la bocina para seguir.')),
    );
  }

  Future<void> _rezarConVoz(RezoConVoz voz) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final inicio = await voz.empezar();
      if (!mounted || inicio != InicioVoz.sinVozEnEspanol) return;
      await showDialog<void>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          content: const Text(avisoSinVozEnEspanol),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Entendido')),
          ],
        ),
      );
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _elegirVelocidad(RezoConVoz voz) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final elegida = await showDialog<VelocidadVoz>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('Velocidad de la voz'),
          content: RadioGroup<VelocidadVoz>(
            groupValue: voz.velocidad,
            onChanged: (valor) => Navigator.pop(dialogo, valor),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final velocidad in VelocidadVoz.values)
                  RadioListTile<VelocidadVoz>(value: velocidad, title: Text(velocidad.nombre)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Cancelar')),
          ],
        ),
      );
      if (!mounted || elegida == null) return;
      await voz.cambiarVelocidad(elegida);
    } finally {
      _ocupado = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<RosarioSession>();
    final voz = context.watch<RezoConVoz>();
    // Durante la transición de salida la sesión ya volvió al inicio.
    if (sesion.enInicio) return const Scaffold();

    final paso = sesion.pasoActual;
    final colores = context.coloresDe(paso.seccion);
    final enPausa = voz.estado == EstadoVoz.enPausa;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) sesion.anterior();
      },
      child: PasoOracionLayout(
        colores: colores,
        barra: BarraRezo(
          paso: paso,
          tipo: sesion.tipoMisterio,
          progreso: sesion.progreso,
          colores: colores,
          onSalir: sesion.reiniciar,
          onRezarConVoz: voz.activa ? null : () => _rezarConVoz(voz),
        ),
        cuerpo: _Cuerpo(paso: paso, sesion: sesion, colores: colores),
        claveCuerpo: ValueKey(sesion.indice),
        onAnterior: sesion.indice > 0 ? sesion.anterior : null,
        onSiguiente: () {
          HapticFeedback.selectionClick();
          sesion.siguiente();
        },
        textoSiguiente: sesion.esUltimo ? 'Terminar Rosario' : 'Continuar',
        voz: voz.activa
            ? ControlesVoz(
                enPausa: enPausa,
                velocidad: voz.velocidad.nombre,
                onPausarOReanudar: enPausa ? voz.reanudar : voz.pausar,
                onVelocidad: () => _elegirVelocidad(voz),
                onDetener: voz.detener,
              )
            : null,
      ),
    );
  }
}
```

- [ ] **Step 8: Ver que pasan**

Run: `flutter test test/screens/rezo_screen_test.dart test/widgets/barra_rezo_test.dart test/widgets/letanias_widget_test.dart`
Expected: PASS.

- [ ] **Step 9: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan, incluida la auditoría y la matriz (la voz empieza apagada: los recorridos de siempre no cambian).

Comprobar por bytes (Git Bash):

```bash
grep -c -F "$(printf '\xc2\xa0')" lib/app.dart test/support/app_harness.dart lib/widgets/paso_oracion_layout.dart lib/screens/rezo_screen.dart test/screens/rezo_screen_test.dart test/widgets/barra_rezo_test.dart lib/widgets/barra_rezo.dart
```

Expected: `0` en todos salvo `lib/widgets/barra_rezo.dart`, que debe dar lo mismo que antes de la tarea (`git show HEAD:lib/widgets/barra_rezo.dart | grep -c -F "$(printf '\xc2\xa0')"`).

- [ ] **Step 10: Commit**

```bash
git add lib/app.dart test/support/app_harness.dart lib/widgets/barra_rezo.dart lib/widgets/paso_oracion_layout.dart lib/screens/rezo_screen.dart test/widgets/barra_rezo_test.dart test/screens/rezo_screen_test.dart
git commit -m "feat: rezar con voz desde la bocina, con pausa, velocidad y detener" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task V4: La tarjeta "Voz para rezar" en Configuración

**Files:**
- Modify: `lib/screens/configuracion_screen.dart`
- Test: `test/screens/configuracion_screen_test.dart`

**Interfaces:**
- Consumes: `MotorVoz` (`vocesEnEspanol`, `usarVoz`, `fijarVelocidad`, `hablar`, `detener`) por `ServiciosDispositivo.voz`; `VozDisponible`, `avisoSinVozEnEspanol` (`lib/models/voz.dart`); `nombresDeVoces`, `regionDeVoz` (`lib/logic/voces_telefono.dart`); `PreferencesService.voz`, `.velocidadVoz`, `.elegirVoz`, `.resetToDefaults` (V2a); `MotorVozFalso` (sus voces por omisión: "Voz 1" de `es-MX` y "Femenina" de `es-ES`).
- Produces: `ConfiguracionScreen` con la sección "Voz para rezar" entre "Apariencia" y "Restablecer configuración"; `const String muestraDeVoz = 'Dios te salve, María, llena eres de gracia.'`.

**Diseño (decidido con Frontend Design al escribir el plan):**

```
Voz para rezar                      (TituloSeccion)
┌──────────────────────────────────────┐
│ (•) La del teléfono       ▶ Escuchar │
│ ( ) Voz 1                 ▶ Escuchar │
│     Español de México                │
│ ( ) Femenina              ▶ Escuchar │
│     Español de España                │
└──────────────────────────────────────┘
Con letra por encima de 150 %:
│ ( ) Voz 1                            │
│     Español de México                │
│   ▶ Escuchar                         │
```

- Misma tarjeta que "Texto" y "Apariencia" (`Card(margin: EdgeInsets.zero)` con las opciones directas, sin relleno extra).
- Cada opción es un `RadioListTile<String>` (dentro de un solo `RadioGroup<String>`) con el nombre y, en las voces, la región como subtítulo; "Escuchar" es un `TextButton.icon` (`Icons.play_arrow`) con el color del tema y, para el lector de pantalla, la etiqueta "Escuchar <nombre>".
- Sin voces en español: la tarjeta muestra solo `avisoSinVozEnEspanol` con `AppTheme.resumen`.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con el alcance "Configuración: la tarjeta nueva «Voz para rezar» junto a «Texto» y «Apariencia»". Restricciones duras: el diseño de arriba ya está aprobado; ningún color ni texto nuevo; solo puede ajustar espacios con tokens de `AppTokens`. Lo que proponga además se anota en la bitácora y no se aplica.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/configuracion_screen_test.dart`, agregar estos imports:

```dart
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';

import '../support/servicios_falsos.dart';
```

En la prueba existente `'restablecer pide confirmación y vuelve a los valores por defecto'`, después de `await tocar(tester, find.text('Restablecer configuración'));`, agregar:

```dart
    expect(
      find.text('El tamaño del texto, el contraste, los botones, el tema y la voz vuelven a sus valores iniciales.'),
      findsOneWidget,
    );
```

Y al final de `main()`:

```dart
  group('Voz para rezar', () {
    String marcada(WidgetTester tester) => tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue!;

    Future<({MotorVozFalso motor, PreferencesService preferencias})> abrir(
      WidgetTester tester, {
      Map<String, Object> guardado = const {},
      List<VozDisponible>? voces,
    }) async {
      final motor = MotorVozFalso();
      if (voces != null) motor.voces = voces;
      final preferencias = await preferenciasDePrueba(guardado);
      await tester.pumpWidget(
        envolver(const ConfiguracionScreen(), preferencias: preferencias, servicios: serviciosDePrueba(voz: motor)),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Voz para rezar'), 200);
      await tester.pumpAndSettle();
      return (motor: motor, preferencias: preferencias);
    }

    testWidgets('lista las voces en español con su región y marca la del teléfono', (tester) async {
      await abrir(tester);
      expect(find.text('La del teléfono'), findsOneWidget);
      expect(find.text('Voz 1'), findsOneWidget);
      expect(find.text('Español de México'), findsOneWidget);
      expect(find.text('Femenina'), findsOneWidget);
      expect(find.text('Español de España'), findsOneWidget);
      expect(find.text('Escuchar'), findsNWidgets(3));
      expect(marcada(tester), '');
    });

    testWidgets('elegir una voz la guarda y la marca', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Voz 1'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, d.motor.voces[0].clave);
      expect(marcada(tester), 'es-mx-x-voz1-local|es-MX');
      await tester.tap(find.text('La del teléfono'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, isNull);
    });

    testWidgets('Escuchar dice la muestra con esa voz y la velocidad guardada', (tester) async {
      final d = await abrir(tester, guardado: {'pref_voz_velocidad': 'lenta'});
      await tester.tap(find.text('Escuchar').at(2)); // la de "Femenina"
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, d.motor.voces[1]);
      expect(d.motor.velocidades.last, VelocidadVoz.lenta);
      expect(d.motor.dichos.last, 'Dios te salve, María, llena eres de gracia.');
      await tester.tap(find.text('Escuchar').first); // la del teléfono
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, isNull);
      expect(d.preferencias.voz, isNull, reason: 'escuchar no elige la voz');
    });

    testWidgets('cada Escuchar le dice al lector de pantalla de qué voz es', (tester) async {
      final semantica = tester.ensureSemantics();
      try {
        final d = await abrir(tester);
        expect(find.bySemanticsLabel('Escuchar La del teléfono'), findsOneWidget);
        expect(find.bySemanticsLabel('Escuchar Voz 1'), findsOneWidget);
        expect(find.bySemanticsLabel('Escuchar Femenina'), findsOneWidget);
        tester.semantics.tap(find.semantics.byLabel('Escuchar Voz 1'));
        await tester.pumpAndSettle();
        expect(d.motor.usadas.last, d.motor.voces[0]);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('una voz guardada que ya no está en el teléfono marca la del teléfono', (tester) async {
      await abrir(tester, guardado: {'pref_voz': 'ya-no-existe|es-AR'});
      expect(marcada(tester), '');
    });

    testWidgets('sin voces en español lo explica', (tester) async {
      await abrir(tester, voces: const []);
      expect(find.text(avisoSinVozEnEspanol), findsOneWidget);
      expect(find.text('Escuchar'), findsNothing);
      expect(find.text('La del teléfono'), findsNothing);
    });

    testWidgets('restablecer vuelve a la del teléfono y a la velocidad normal', (tester) async {
      final d = await abrir(tester, guardado: {'pref_voz': 'es-mx-x-voz1-local|es-MX', 'pref_voz_velocidad': 'rapida'});
      expect(marcada(tester), 'es-mx-x-voz1-local|es-MX');
      await tocar(tester, find.text('Restablecer configuración'));
      await tester.tap(find.text('Restablecer'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, isNull);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.normal);
      expect(marcada(tester), '');
    });

    testWidgets('al salir de Configuración calla la muestra', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      expect(d.motor.hablando, isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(d.motor.hablando, isFalse);
    });

    testWidgets('Escuchar va junto al nombre y, con letra grande, debajo', (tester) async {
      await abrir(tester);
      expect(tester.getRect(find.text('Escuchar').at(1)).left, greaterThan(tester.getRect(find.text('Voz 1')).right));

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Escuchar').at(1), 200);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Escuchar').at(1)).top, greaterThan(tester.getRect(find.text('Voz 1')).bottom));
    });
  });
```

Run: `flutter test test/screens/configuracion_screen_test.dart`
Expected: FAIL (no existe la sección "Voz para rezar" y el diálogo dice el texto viejo).

- [ ] **Step 3: Escribir la sección**

Reemplazar `lib/screens/configuracion_screen.dart` completo por (este archivo no tiene espacios duros):

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';
import '../services/motor_voz.dart';
import '../services/preferences_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/titulo_seccion.dart';

/// Lo que dice "Escuchar" con cada voz.
const String muestraDeVoz = 'Dios te salve, María, llena eres de gracia.';

/// Accesibilidad, apariencia y la voz para rezar.
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final porcentaje = '${(prefs.textScaleFactor * 100).round()} %';

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        // El margen centra el contenido en tabletas y el inferior respeta la barra de navegación.
        padding: EdgeInsets.fromLTRB(
          AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
          AppTokens.espacioM,
          AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
          AppTokens.espacioM + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const TituloSeccion('Texto'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: const Text('Tamaño del texto'),
                  trailing: Text(porcentaje),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
                  child: Slider(
                    value: prefs.textScaleFactor,
                    min: PreferencesService.minTextScale,
                    max: PreferencesService.maxTextScale,
                    divisions: 12,
                    label: porcentaje,
                    semanticFormatterCallback: (v) => '${(v * 100).round()} por ciento',
                    onChanged: prefs.updateTextScaleFactor,
                  ),
                ),
                // La vista previa va directo sobre la tarjeta, sin otra tarjeta dentro.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.dentroDeTarjeta,
                    0,
                    AppTokens.dentroDeTarjeta,
                    AppTokens.dentroDeTarjeta,
                  ),
                  child: Text('Padre nuestro, que estás en el cielo…', style: AppTheme.oracion(context)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Apariencia'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.contrast),
                  title: const Text('Alto contraste'),
                  subtitle: const Text('Colores más marcados para leer mejor'),
                  value: prefs.useHighContrast,
                  onChanged: (_) => prefs.toggleHighContrast(),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.touch_app_outlined),
                  title: const Text('Botones grandes'),
                  subtitle: const Text('Facilita tocar los botones'),
                  value: prefs.useLargeButtons,
                  onChanged: (_) => prefs.toggleLargeButtons(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.dentroDeTarjeta,
                    AppTokens.espacioS,
                    AppTokens.dentroDeTarjeta,
                    AppTokens.dentroDeTarjeta,
                  ),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: EtiquetaBoton('Sistema'),
                        icon: Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment(value: ThemeMode.light, label: EtiquetaBoton('Claro'), icon: Icon(Icons.light_mode)),
                      ButtonSegment(value: ThemeMode.dark, label: EtiquetaBoton('Oscuro'), icon: Icon(Icons.dark_mode)),
                    ],
                    selected: {prefs.themeMode},
                    onSelectionChanged: (seleccion) => prefs.updateThemeMode(seleccion.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Voz para rezar'),
          const _TarjetaVoz(),
          const SizedBox(height: AppTokens.entreTarjetas),
          // Acción secundaria, fuera de las tarjetas.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _confirmarRestablecer(context, prefs),
              icon: const Icon(Icons.restore),
              label: const EtiquetaBoton('Restablecer configuración'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarRestablecer(BuildContext context, PreferencesService prefs) async {
    final mensajero = ScaffoldMessenger.of(context);
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('¿Restablecer configuración?'),
        content: const Text('El tamaño del texto, el contraste, los botones, el tema y la voz vuelven a sus valores iniciales.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Restablecer')),
        ],
      ),
    );
    if (confirmado ?? false) {
      prefs.resetToDefaults();
      mensajero.showSnackBar(const SnackBar(content: Text('Configuración restablecida')));
    }
  }
}

/// Clave de "La del teléfono" en el grupo de opciones.
const String _delTelefono = '';

String _claveDe(({String nombre, String idioma}) voz) => '${voz.nombre}|${voz.idioma}';

/// La voz para rezar: "La del teléfono" o una de las voces en español del teléfono, cada una con "Escuchar".
class _TarjetaVoz extends StatefulWidget {
  const _TarjetaVoz();

  @override
  State<_TarjetaVoz> createState() => _TarjetaVozState();
}

class _TarjetaVozState extends State<_TarjetaVoz> {
  late final MotorVoz _motor;

  /// `null` mientras se leen las voces del teléfono.
  List<VozDisponible>? _voces;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  @override
  void dispose() {
    // Si "Escuchar" seguía hablando, calla al salir de Configuración.
    unawaited(_motor.detener());
    super.dispose();
  }

  Future<void> _escuchar(VozDisponible? voz) async {
    final velocidad = context.read<PreferencesService>().velocidadVoz;
    await _motor.detener();
    await _motor.usarVoz(voz);
    await _motor.fijarVelocidad(velocidad);
    if (!mounted) return;
    unawaited(_motor.hablar(muestraDeVoz));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final voces = _voces;
    if (voces != null && voces.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
          child: Text(avisoSinVozEnEspanol, style: AppTheme.resumen(context)),
        ),
      );
    }
    final lista = voces ?? const <VozDisponible>[];
    final nombres = nombresDeVoces(lista);
    final guardada = prefs.voz;
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está en el teléfono marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !lista.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    return Card(
      margin: EdgeInsets.zero,
      child: RadioGroup<String>(
        groupValue: marcada,
        onChanged: (clave) => prefs.elegirVoz(lista.where((v) => _claveDe(v.clave) == clave).firstOrNull),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OpcionVoz(clave: _delTelefono, titulo: 'La del teléfono', onEscuchar: () => _escuchar(null)),
            for (var i = 0; i < lista.length; i++)
              _OpcionVoz(
                clave: _claveDe(lista[i].clave),
                titulo: nombres[i],
                subtitulo: regionDeVoz(lista[i].idioma),
                onEscuchar: () => _escuchar(lista[i]),
              ),
          ],
        ),
      ),
    );
  }
}

/// Una voz con su botón "Escuchar". Con letra grande, el botón baja debajo del nombre para no apretarlo.
class _OpcionVoz extends StatelessWidget {
  const _OpcionVoz({required this.clave, required this.titulo, required this.onEscuchar, this.subtitulo});

  /// Con más letra que esto, "Escuchar" va debajo del nombre.
  static const double escalaApilada = 1.5;

  final String clave;
  final String titulo;
  final String? subtitulo;
  final VoidCallback onEscuchar;

  @override
  Widget build(BuildContext context) {
    final opcion = RadioListTile<String>(
      value: clave,
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
    );
    // Todos los botones dicen "Escuchar": el lector de pantalla oye también de qué voz es.
    final escuchar = Semantics(
      label: 'Escuchar $titulo',
      button: true,
      excludeSemantics: true,
      onTap: onEscuchar,
      child: TextButton.icon(
        onPressed: onEscuchar,
        icon: const Icon(Icons.play_arrow),
        label: const EtiquetaBoton('Escuchar'),
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > escalaApilada) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          opcion,
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppTokens.espacioS, bottom: AppTokens.espacioS),
            child: escuchar,
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: opcion),
        Padding(padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS), child: escuchar),
      ],
    );
  }
}
```

- [ ] **Step 4: Ver que pasan**

Run: `flutter test test/screens/configuracion_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan, incluida la matriz (Configuración tiene ahora la tarjeta de voz con las voces falsas).

Comprobar por bytes (Git Bash): `grep -c -F "$(printf '\xc2\xa0')" lib/screens/configuracion_screen.dart test/screens/configuracion_screen_test.dart` debe dar `0` en ambos.

- [ ] **Step 6: Commit**

```bash
git add lib/screens/configuracion_screen.dart test/screens/configuracion_screen_test.dart
git commit -m "feat: tarjeta Voz para rezar en Configuración, con Escuchar" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task V5: Recorridos, auditorías, matriz y revisión de la etapa

**Files:**
- Modify: `test/support/recorridos_app.dart`
- Modify: `test/accesibilidad/auditoria_contraste_test.dart`
- Modify: `test/responsivo_test.dart`

**Interfaces:**
- Consumes: todo lo de V1 a V4; `serviciosDePrueba`, `MotorVozFalso` (V2a); `appDePrueba(servicios: ...)` (ya existe).
- Produces: `Recorrido` gana `final ServiciosDispositivo Function()? servicios`; recorridos nuevos "rezo con voz" y "sin voz en español"; el de Configuración revisa también la tarjeta de voz.

- [ ] **Step 1: Los recorridos de la voz**

En `test/support/recorridos_app.dart`:

1. Agregar los imports:

```dart
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';

import 'servicios_falsos.dart';
```

(el primero con los demás `package:`; el segundo con los imports relativos, en orden alfabético).

2. Reemplazar la clase `Recorrido` por:

```dart
/// Un camino por la app, desde el inicio recién abierto, que pasa por varias pantallas.
class Recorrido {
  const Recorrido(this.nombre, this.recorrer, {this.gateway, this.biblioteca, this.servicios});

  final String nombre;
  final Future<void> Function(WidgetTester tester, Revisar revisar) recorrer;

  /// Doble del sistema de notificaciones para este recorrido (p. ej. sin permisos).
  final FakeNotificationsGateway Function()? gateway;

  /// Biblioteca para este recorrido (p. ej. una recién instalada, que agrega los rosarios incluidos).
  final BibliotecaService Function()? biblioteca;

  /// Servicios del teléfono para este recorrido (p. ej. sin voces en español).
  final ServiciosDispositivo Function()? servicios;
}
```

3. En el recorrido `'configuración y acerca de'`, después de `await revisar('selector de tema');`, agregar:

```dart
    await tester.scrollUntilVisible(find.text('Voz para rezar'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await revisar('voz para rezar');
```

4. Después del recorrido `'rezo completo'`, agregar:

```dart
  Recorrido('rezo con voz', (tester, revisar) async {
    await tocar(tester, find.text('Comenzar a Rezar'));
    await tocar(tester, find.byTooltip('Rezar con voz'));
    await revisar('rezando con voz');
    await tocar(tester, find.text('Velocidad: Normal'));
    await revisar('velocidad de la voz');
    await tocar(tester, find.text('Lenta'));
    await tocar(tester, find.byTooltip('Continuar'));
    await revisar('rezando con voz, segundo paso');
    await tocar(tester, find.text('Pausar'));
    await revisar('voz en pausa');
    await tocar(tester, find.text('Detener voz'));
    await revisar('voz detenida');
  }),
  Recorrido(
    'sin voz en español',
    (tester, revisar) async {
      await tocar(tester, find.text('Comenzar a Rezar'));
      await tocar(tester, find.byTooltip('Rezar con voz'));
      await revisar('aviso sin voz en español');
      await tocar(tester, find.text('Entendido'));
      await tocar(tester, find.byTooltip('Volver al inicio'));
      await tocar(tester, find.text('Salir'));
      await _abrirDesdeMenu(tester, 'Configuración');
      await tester.scrollUntilVisible(find.text('Voz para rezar'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await revisar('configuración sin voz en español');
    },
    servicios: () => serviciosDePrueba(voz: MotorVozFalso()..voces = const []),
  ),
```

- [ ] **Step 2: Pasar los servicios en la auditoría y en la matriz**

En `test/accesibilidad/auditoria_contraste_test.dart`, reemplazar la línea del `pumpWidget` por:

```dart
        await tester.pumpWidget(await appDePrueba(
          preferencias: preferencias,
          gateway: recorrido.gateway?.call(),
          biblioteca: recorrido.biblioteca?.call(),
          servicios: recorrido.servicios?.call(),
        ));
```

En `test/responsivo_test.dart`:

1. Reemplazar el `appDePrueba(...)` del `pumpWidget` de la matriz por:

```dart
              await appDePrueba(
                preferencias: {'pref_text_scale': escalaApp},
                gateway: recorrido.gateway?.call(),
                biblioteca: recorrido.biblioteca?.call(),
                servicios: recorrido.servicios?.call(),
              ),
```

2. Cambiar la lista de botones que deben quedar dentro del área útil a:

```dart
              for (final texto in ['Continuar', 'Terminar Rosario', 'Guardar', 'Pausar', 'Reanudar']) {
```

- [ ] **Step 3: Correr la auditoría y la matriz**

Run: `flutter test test/accesibilidad/ test/responsivo_test.dart`
Expected: PASS en las 4 variantes de tema y en los 4 tamaños × 3 escalas, también en "rezo con voz" y "sin voz en español".

Si algo falla, resolverlo en el código de la pantalla (V3 o V4), nunca relajando la prueba: por ejemplo, si "Pausar" se sale del área útil en horizontal con letra grande, revisar que la fila de la voz se esté desplazando con el texto (`barraFija` en `PasoOracionLayout`). Lo que no se pueda resolver así se anota para el teléfono (regla 13).

- [ ] **Step 4: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan. Anotar el total en la bitácora.

Comprobar que el tradicional sigue igual. En Git Bash:

```bash
PLAN=$(git log --format=%h -1 -- docs/superpowers/plans/2026-11-21-rezo-con-voz.md)
git diff "$PLAN"..HEAD --stat -- lib/logic/rosario_session.dart lib/data/ test/logic/pasos_tradicional_test.dart test/fixtures/ test/support/resumen_pasos.dart
```

Expected: sin salida (ningún cambio).

Comprobar por bytes (Git Bash): `grep -c -F "$(printf '\xc2\xa0')" test/support/recorridos_app.dart test/accesibilidad/auditoria_contraste_test.dart test/responsivo_test.dart` debe dar `0` en los tres.

- [ ] **Step 5: Commit**

```bash
git add test/support/recorridos_app.dart test/accesibilidad/auditoria_contraste_test.dart test/responsivo_test.dart
git commit -m "test: recorridos de la voz en la auditoría y la matriz" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 6: Revisión de la etapa**

Con **superpowers:requesting-code-review**, revisar el diff completo de la etapa (desde el commit de este plan hasta HEAD) contra el spec de 6b y estos puntos:

1. Cada criterio de aceptación del spec (sección 7) tiene su prueba.
2. Ninguna vuelta vieja del ciclo de `RezoConVoz` puede avanzar un paso, hablar o encender la pantalla después de una pausa, un salto, un fallo o el fin.
3. La pantalla nunca queda encendida con la voz apagada o en pausa (revisar cada camino que cambia `_estado`).
4. Ningún `await` en un `State` usa `context` sin comprobar `mounted`; cada diálogo nuevo tiene su bandera contra el doble toque.
5. Ningún color fuera de `lib/theme/`; toda etiqueta de botón con `EtiquetaBoton`; todo `AlertDialog` con `scrollable: true`.
6. Los textos de la interfaz coinciden con el spec y con el índice del plan (ajustes 5, 7, 8 y 13).

Corregir lo que encuentre, cada corrección con su prueba, y cerrar con `flutter analyze` y `flutter test` limpios. Commit por corrección:

```bash
git add <rutas de cada archivo corregido>
git commit -m "fix: <qué se corrigió>" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
