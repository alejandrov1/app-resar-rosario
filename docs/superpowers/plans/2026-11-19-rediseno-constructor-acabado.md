# Etapa 3b — Parte 3: Inicio, biblioteca pulida y cierre (R9–R11)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. En la R9 y la R10 aplicar **frontend-design:frontend-design** (pulir el estilo actual, sin colores nuevos, sección 6 del diseño). El Step 8 de la R11 lo hacen **el controlador y el usuario** en el teléfono; los implementadores nunca usan el teléfono.

**Goal:** Que Inicio quepa sin deslizar, que la biblioteca de oraciones tenga el mismo acabado que el constructor (con "Desde una foto"), y cerrar la etapa con la auditoría de contraste, la matriz responsiva, el recorrido completo y la revisión en el teléfono.

**Architecture:** Inicio mide su contenido con `IntrinsicHeight` dentro de un `SingleChildScrollView` con alto mínimo: si todo cabe, la ilustración toma el alto que sobra (entre 96 y 320); si no, queda en 96 y la pantalla se desliza. Las demás pantallas solo cambian de estilo y de textos.

**Tech Stack:** Flutter 3.47.9, provider, adb (solo el controlador), Graphify.

**Spec:** `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` (secciones 6 y 9) · **Índice:** `docs/superpowers/plans/2026-11-19-rediseno-constructor.md`

## Global Constraints

Se aplican todas las del índice, incluida la sección "Reglas aprendidas en este proyecto". Recordar la regla 13: la fuente de pruebas es casi el doble de ancha que la real.

---

### Task R9: Inicio que cabe sin deslizar

**Files:**
- Modify: `lib/theme/app_tokens.dart`, `lib/screens/inicio_screen.dart`, `lib/widgets/app_drawer.dart`
- Test: `test/screens/principal_screen_test.dart`

**Interfaces:**
- Consumes: `AppTheme.nombreApp`, `AppTheme.letraOraciones`, `AppTokens.dentroDeTarjeta` (R4); `RosaryImageWidget`; `MisteriosDelDiaDialog`.
- Produces: `AppTokens.imagenInicioMinima = 96`, `AppTokens.imagenInicioMaxima = 320`. Inicio conserva sus textos ("Santo Rosario", la tarjeta del día, la frase, "Comenzar a Rezar", "Mis rosarios") y su etiqueta semántica de la tarjeta del día.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 6 del diseño ("Inicio"). Dirección: la misma composición de hoy, más compacta (espacios de 16), con Lora en "Santo Rosario" y la ilustración como lo que se ajusta. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/principal_screen_test.dart`, agregar el import `import 'package:app_resar_rosario/theme/app_tokens.dart';`.

Reemplazar el bucle `for (final escala in [1.0, 1.5]) { testWidgets('en 360×640 con texto al … "Comenzar a Rezar" se ve sin desplazar', …) }` por:

```dart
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
```

Reemplazar el `group('imagen y zona de desplazamiento del inicio', …)` completo por:

```dart
  group('imagen y zona de desplazamiento del inicio', () {
    Future<void> abrirInicio(WidgetTester tester, Size tamano, double escala) async {
      tester.view.physicalSize = tamano * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await appDePrueba(preferencias: {'pref_text_scale': escala}));
      await tester.pumpAndSettle();
    }

    double altoDeLaImagen(WidgetTester tester) => tester.getSize(find.byType(RosaryImageWidget)).height;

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
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/principal_screen_test.dart`
Expected: FAIL (`AppTokens.imagenInicioMinima` no existe; con el diseño actual la frase de 411×914 no cabe sin deslizar y el nombre no usa Lora).

- [ ] **Step 4: Agregar los tokens**

En `lib/theme/app_tokens.dart`, agregar después de `elevacionTarjeta`:

```dart
  /// Alto de la ilustración de Inicio: toma lo que sobra en la pantalla, entre estos dos valores.
  static const double imagenInicioMinima = 96;
  static const double imagenInicioMaxima = 320;
```

- [ ] **Step 5: Reescribir Inicio**

Reemplazar `lib/screens/inicio_screen.dart` completo:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import '../widgets/app_drawer.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/misterios_del_dia_modal.dart';
import '../widgets/rosary_image_widget.dart';
import 'mis_rosarios_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  late final Animation<double> _aparecer =
      CurvedAnimation(parent: _animacion, curve: const Interval(0, 0.6, curve: Curves.easeOut));
  late final Animation<Offset> _subir = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
      .animate(CurvedAnimation(parent: _animacion, curve: const Interval(0.3, 1, curve: Curves.easeOutCubic)));

  @override
  void dispose() {
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<RosarioSession>();
    final secciones = context.secciones;
    final colores = secciones.iniciales;
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: secciones.tituloInicio,
        elevation: 0,
        scrolledUnderElevation: 0,
        // El fondo es un degradado que cambia con el tema: los iconos de la barra de estado también.
        systemOverlayStyle: estiloBarras(iconosParaTema(Theme.of(context).brightness)),
      ),
      drawer: const AppDrawer(),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: secciones.fondoInicio,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
              // Los botones quedan fijos abajo: con letra grande nunca se esconden tras el desplazamiento.
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, limites) => SingleChildScrollView(
                        child: ConstrainedBox(
                          // Si todo cabe, la columna mide lo que la pantalla y la ilustración toma el alto que sobra.
                          // Si no cabe (letra grande o poca altura), la ilustración queda en su mínimo y se desliza.
                          constraints: BoxConstraints(minHeight: limites.maxHeight),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppTokens.espacioL,
                                AppTokens.espacioM,
                                AppTokens.espacioL,
                                AppTokens.espacioM,
                              ),
                              child: FadeTransition(
                                opacity: _aparecer,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Santo Rosario',
                                      textAlign: TextAlign.center,
                                      style: AppTheme.nombreApp(context).copyWith(color: secciones.tituloInicio),
                                    ),
                                    const SizedBox(height: AppTokens.espacioM),
                                    Flexible(child: SlideTransition(position: _subir, child: const _Ilustracion())),
                                    const SizedBox(height: AppTokens.espacioM),
                                    _MisterioDelDia(dia: nombreDelDia(sesion.hoy), tipo: sesion.tipoMisterio, colores: colores),
                                    const SizedBox(height: AppTokens.espacioM),
                                    Text(
                                      '"El Rosario es la oración más hermosa que podemos ofrecer a la Virgen María"',
                                      textAlign: TextAlign.center,
                                      style: textos.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: secciones.tituloInicio),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppTokens.espacioL, AppTokens.espacioS, AppTokens.espacioL, AppTokens.espacioS),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            sesion.comenzar();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: colores.boton,
                            foregroundColor: colores.sobreBoton,
                          ),
                          // La etiqueta no se parte: si no cabe con letra grande, se reduce.
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.favorite_rounded),
                                SizedBox(width: AppTokens.espacioS),
                                Text('Comenzar a Rezar', maxLines: 1),
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => const MisRosariosScreen()),
                          ),
                          style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                          child: const EtiquetaBoton('Mis rosarios'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La foto del rosario ocupa el alto que sobra, entre [AppTokens.imagenInicioMinima] y [AppTokens.imagenInicioMaxima].
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTokens.imagenInicioMinima, maxHeight: AppTokens.imagenInicioMaxima),
      // Un Stack sin hijos fuera de Positioned no pide alto propio: así la foto no empuja a lo demás al medir.
      child: const Stack(
        children: [
          Positioned.fill(
            child: RosaryImageWidget(
              width: double.infinity,
              height: double.infinity,
              imagePath: 'assets/images/imagen-rosario.png',
            ),
          ),
        ],
      ),
    );
  }
}

class _MisterioDelDia extends StatelessWidget {
  const _MisterioDelDia({required this.dia, required this.tipo, required this.colores});

  final String dia;
  final TipoMisterio tipo;
  final SeccionColores colores;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    void abrir() => showDialog<void>(context: context, builder: (_) => MisteriosDelDiaDialog(tipo: tipo, dia: dia));
    return Card(
      margin: EdgeInsets.zero,
      child: Semantics(
        button: true,
        label: '$dia: Misterios ${tipo.nombre}. Ver los 5 misterios',
        onTap: abrir,
        excludeSemantics: true,
        child: InkWell(
          onTap: abrir,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 20, color: colores.acento),
                    const SizedBox(width: AppTokens.espacioS),
                    Flexible(
                      child: Text(dia, textAlign: TextAlign.center, style: textos.titleMedium?.copyWith(color: colores.acento)),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.espacioS),
                DecoratedBox(
                  decoration: BoxDecoration(color: colores.boton, borderRadius: BorderRadius.circular(999)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL, vertical: AppTokens.espacioS),
                    // La píldora conserva su forma: el texto se reduce en vez de partirse.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Misterios ${tipo.nombre}',
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: textos.titleLarge?.copyWith(color: colores.sobreBoton, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.espacioS),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Ver los 5 misterios',
                        textAlign: TextAlign.center,
                        style: textos.labelLarge?.copyWith(color: colores.acento),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: colores.acento),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

En `lib/widgets/app_drawer.dart`, agregar el import `import '../theme/app_theme.dart';` y en la cabecera cambiar el estilo de `'Santo Rosario'` por:

```dart
                                  style: textos.titleLarge?.copyWith(
                                    fontFamily: AppTheme.letraOraciones,
                                    color: colores.sobreBoton,
                                    fontWeight: FontWeight.bold,
                                  ),
```

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/screens/principal_screen_test.dart test/pulido_test.dart`
Expected: `All tests passed!`

- [ ] **Step 7: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (la matriz recorre Inicio en los 4 tamaños y las 3 escalas).

```bash
git add lib/theme/app_tokens.dart lib/screens/inicio_screen.dart lib/widgets/app_drawer.dart test/screens/principal_screen_test.dart
git commit -m "feat: Inicio cabe sin deslizar y el nombre usa la letra de las oraciones" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R10: Mis oraciones, detalle, formulario y "Desde una foto"

**Files:**
- Modify (reescribir): `lib/screens/mis_oraciones_screen.dart`
- Modify: `lib/screens/oracion_form_screen.dart`, `lib/screens/leer_oracion_screen.dart`
- Test: `test/screens/mis_oraciones_screen_test.dart`, `test/screens/leer_oracion_screen_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes: `MisOracionesScreen.elegirJaculatoria` y `_TarjetaOracion` (R5); `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `AppTokens.entreTarjetas`, `AppTokens.dentroDeTarjeta`, `TituloSeccion` (R4).
- Produces: en Mis oraciones el botón principal dice "Crear oración" y la hoja ofrece "Escribir", "Pegar" y "Desde una foto" (aclaración "Toma una foto o elige una imagen"); la lectura se titula "Desde una foto". Las firmas públicas (`MisOracionesScreen`, `elegirOracion`, `elegirJaculatoria`, `OracionDetalleScreen`, `OracionFormScreen.abrir`, `LeerOracionScreen.abrir`) no cambian.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 6 del diseño (alcance: Mis oraciones y su detalle, el formulario de oración y la lectura de fotos). Dirección: el mismo estilo de tarjetas que el constructor, verbos claros, errores que dicen qué pasó y qué hacer. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/mis_oraciones_screen_test.dart`, agregar el import `import 'package:app_resar_rosario/screens/leer_oracion_screen.dart';`, reemplazar la prueba 'Nueva ofrece escribir y pegar' completa por:

```dart
  testWidgets('Crear oración ofrece escribir, pegar y desde una foto', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear oración'));
    await tester.pumpAndSettle();
    expect(find.text('Escribir'), findsOneWidget);
    expect(find.text('Pegar'), findsOneWidget);
    expect(find.text('Desde una foto'), findsOneWidget);
    expect(find.text('Toma una foto o elige una imagen'), findsOneWidget);
    expect(find.text('Con la cámara'), findsNothing);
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
```

En `test/screens/leer_oracion_screen_test.dart`, agregar al final de `main()`:

```dart
  testWidgets('la pantalla se llama como la opción: Desde una foto', (tester) async {
    await abrir(tester);
    expect(find.text('Desde una foto'), findsOneWidget);
  });
```

En `test/support/recorridos_app.dart`:
- en `Recorrido('mis oraciones', …)`, cambiar `await tocar(tester, find.text('Nueva'));` por `await tocar(tester, find.text('Crear oración'));`;
- reemplazar `Recorrido('leer con la cámara', (tester, revisar) async {` por `Recorrido('leer desde una foto', (tester, revisar) async {`, y dentro de ese recorrido cambiar `await tocar(tester, find.text('Nueva'));` por `await tocar(tester, find.text('Crear oración'));` y `await tocar(tester, find.text('Con la cámara'));` por `await tocar(tester, find.text('Desde una foto'));`.

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart test/screens/leer_oracion_screen_test.dart`
Expected: FAIL ("Crear oración" y "Desde una foto" no existen; el doble toque abre dos hojas y dos avisos).

- [ ] **Step 4: Reescribir Mis oraciones y su detalle**

Reemplazar `lib/screens/mis_oraciones_screen.dart` completo:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../services/biblioteca_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/letanias_widget.dart';
import '../widgets/titulo_seccion.dart';
import 'leer_oracion_screen.dart';
import 'oracion_form_screen.dart';

enum _Filtro { todas, app, mias }

/// Las tres formas de crear una oración.
enum _Origen { escribir, pegar, foto }

/// Para buscar sin importar acentos ni mayúsculas.
String _normalizar(String texto) {
  const conAcento = 'áéíóúüñ';
  const sinAcento = 'aeiouun';
  final minusculas = texto.toLowerCase();
  return String.fromCharCodes(minusculas.runes.map((c) {
    final i = conAcento.runes.toList().indexOf(c);
    return i < 0 ? c : sinAcento.runes.elementAt(i);
  }));
}

/// La biblioteca de oraciones. Con [elegir], tocar una oración la devuelve.
class MisOracionesScreen extends StatefulWidget {
  const MisOracionesScreen({super.key, this.elegir = false, this.jaculatoria = false});

  final bool elegir;

  /// Al elegir una jaculatoria, arriba se ofrecen las del Rosario tradicional.
  final bool jaculatoria;

  static Future<Oracion?> elegirOracion(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true)));

  /// Para un bloque de misterios: arriba las tres jaculatorias del Rosario tradicional y debajo toda la biblioteca.
  static Future<Oracion?> elegirJaculatoria(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true, jaculatoria: true)));

  @override
  State<MisOracionesScreen> createState() => _MisOracionesScreenState();
}

class _MisOracionesScreenState extends State<MisOracionesScreen> {
  String _busqueda = '';
  _Filtro _filtro = _Filtro.todas;

  /// Hay una oración nueva en camino: un segundo toque no abre otra hoja ni otro formulario.
  bool _creando = false;

  Future<void> _nuevaOracion() async {
    if (_creando) return;
    _creando = true;
    try {
      await _flujoNueva();
    } finally {
      _creando = false;
    }
  }

  Future<void> _flujoNueva() async {
    final servicios = context.read<ServiciosDispositivo>();
    final navegador = Navigator.of(context);
    final origen = await showModalBottomSheet<_Origen>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Escribir'),
                onTap: () => Navigator.pop(hoja, _Origen.escribir),
              ),
              ListTile(
                leading: const Icon(Icons.content_paste),
                title: const Text('Pegar'),
                subtitle: const Text('Usa el texto que copiaste'),
                onTap: () => Navigator.pop(hoja, _Origen.pegar),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Desde una foto'),
                subtitle: const Text('Toma una foto o elige una imagen'),
                onTap: () => Navigator.pop(hoja, _Origen.foto),
              ),
            ],
          ),
        ),
      ),
    );
    if (origen == null || !mounted) return;
    final Oracion? guardada;
    if (origen == _Origen.foto) {
      guardada = await LeerOracionScreen.abrir(context);
    } else {
      final texto = origen == _Origen.pegar ? (await servicios.compartir.pegar())?.trim() ?? '' : '';
      if (!mounted) return;
      guardada = await OracionFormScreen.abrir(context, textoInicial: texto);
    }
    if (guardada == null || !mounted || !widget.elegir) return;
    navegador.pop(guardada);
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final consulta = _normalizar(_busqueda.trim());
    final oraciones = [
      if (_filtro != _Filtro.app) ...biblioteca.oracionesPropias,
      if (_filtro != _Filtro.mias) ...biblioteca.oracionesApp,
    ].where((o) => consulta.isEmpty || _normalizar('${o.titulo} ${o.texto}').contains(consulta)).toList();
    final destacadas = [
      if (widget.jaculatoria)
        for (final id in jaculatoriasTradicionales)
          if (biblioteca.mapaOraciones[id] case final o?) o,
    ];

    void alTocar(Oracion o) {
      if (widget.elegir) {
        Navigator.pop(context, o);
      } else {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OracionDetalleScreen(oracionId: o.id)));
      }
    }

    List<Widget> tarjetas(List<Oracion> lista) => [
          for (var i = 0; i < lista.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaOracion(oracion: lista[i], onTap: () => alTocar(lista[i])),
          ],
        ];

    return Scaffold(
      appBar: AppBar(title: Text(widget.jaculatoria ? 'Elegir jaculatoria' : widget.elegir ? 'Elegir oración' : 'Mis oraciones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevaOracion,
        icon: const Icon(Icons.add),
        label: const EtiquetaBoton('Crear oración'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (destacadas.isNotEmpty) ...[
            const TituloSeccion('Del Rosario tradicional'),
            ...tarjetas(destacadas),
            const SizedBox(height: AppTokens.entreTarjetas),
            const TituloSeccion('Todas las oraciones'),
          ],
          TextField(
            onChanged: (valor) => setState(() => _busqueda = valor),
            decoration: const InputDecoration(
              labelText: 'Buscar oración',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppTokens.espacioM),
          SegmentedButton<_Filtro>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _Filtro.todas, label: EtiquetaBoton('Todas')),
              ButtonSegment(value: _Filtro.app, label: EtiquetaBoton('De la app')),
              ButtonSegment(value: _Filtro.mias, label: EtiquetaBoton('Mías')),
            ],
            selected: {_filtro},
            onSelectionChanged: (seleccion) => setState(() => _filtro = seleccion.first),
          ),
          const SizedBox(height: AppTokens.entreTarjetas),
          if (oraciones.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioXL),
              child: Text(
                _filtro == _Filtro.mias && consulta.isEmpty
                    ? 'Todavía no tienes oraciones propias.'
                    : 'No se encontraron oraciones.',
                textAlign: TextAlign.center,
                style: AppTheme.resumen(context),
              ),
            ),
          ...tarjetas(oraciones),
        ],
      ),
    );
  }
}

/// Una oración de la lista, con el mismo estilo de tarjeta que el constructor.
class _TarjetaOracion extends StatelessWidget {
  const _TarjetaOracion({required this.oracion, required this.onTap});

  final Oracion oracion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioXS),
        leading: Icon(
          oracion.esDeLaApp ? Icons.lock_outline : Icons.person_outline,
          color: esquema.primary,
          semanticLabel: oracion.esDeLaApp ? 'Oración de la app' : 'Oración propia',
        ),
        title: Text(oracion.titulo, style: AppTheme.tituloTarjeta(context)),
        subtitle: Text(oracion.texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.resumen(context)),
        onTap: onTap,
      ),
    );
  }
}

/// Una oración con sus acciones.
class OracionDetalleScreen extends StatefulWidget {
  const OracionDetalleScreen({super.key, required this.oracionId});

  final String oracionId;

  @override
  State<OracionDetalleScreen> createState() => _OracionDetalleScreenState();
}

class _OracionDetalleScreenState extends State<OracionDetalleScreen> {
  late String _id = widget.oracionId;

  /// Hay una copia o un borrado en curso: un segundo toque no lo repite.
  bool _ocupado = false;

  Future<void> _unaVez(Future<void> Function() accion) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      await accion();
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _copiar(Oracion o) async {
    final mensajero = ScaffoldMessenger.of(context);
    await context.read<ServiciosDispositivo>().compartir.copiar(titulo: o.titulo, texto: o.texto);
    if (!mounted) return;
    mensajero.showSnackBar(const SnackBar(content: Text('Oración copiada')));
  }

  Future<void> _crearMiVersion(Oracion o) => _unaVez(() async {
        final copia = await context.read<BibliotecaService>().crearMiVersion(o);
        if (mounted) setState(() => _id = copia.id);
      });

  Future<void> _eliminar(Oracion o) => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final navegador = Navigator.of(context);
        final enUso = biblioteca.rosariosQueUsan(o.id).map((r) => r.nombre).toList();
        final confirmado = await showDialog<bool>(
          context: context,
          builder: (dialogo) => AlertDialog(
            scrollable: true,
            title: const Text('Eliminar oración'),
            content: Text(enUso.isEmpty
                ? '¿Quieres eliminar "${o.titulo}"?'
                : 'También se quitará de estos rosarios: ${enUso.join(', ')}.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Eliminar')),
            ],
          ),
        );
        if (!mounted || !(confirmado ?? false)) return;
        await biblioteca.eliminarOracion(o.id);
        if (!mounted) return;
        navegador.pop();
      });

  @override
  Widget build(BuildContext context) {
    final oracion = context.watch<BibliotecaService>().mapaOraciones[_id];
    if (oracion == null) return const Scaffold();
    final compartir = context.read<ServiciosDispositivo>().compartir;
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);

    return Scaffold(
      appBar: AppBar(title: Text(oracion.titulo)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioL + margen,
          AppTokens.espacioM,
          AppTokens.espacioL + margen,
          AppTokens.espacioL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (oracion.formato == FormatoOracion.letanias)
            LetaniasWidget(texto: oracion.texto, colores: context.secciones.iniciales)
          else
            Text(oracion.texto, style: AppTheme.oracion(context)),
          const SizedBox(height: AppTokens.entreTarjetas),
          Wrap(
            spacing: AppTokens.espacioS,
            runSpacing: AppTokens.espacioS,
            children: [
              FilledButton.icon(
                onPressed: () => compartir.compartir(titulo: oracion.titulo, texto: oracion.texto),
                icon: const Icon(Icons.share_outlined),
                label: const EtiquetaBoton('Compartir'),
              ),
              OutlinedButton.icon(
                onPressed: () => _copiar(oracion),
                icon: const Icon(Icons.copy_outlined),
                label: const EtiquetaBoton('Copiar'),
              ),
              if (oracion.esDeLaApp)
                OutlinedButton.icon(
                  onPressed: () => _crearMiVersion(oracion),
                  icon: const Icon(Icons.edit_note),
                  label: const EtiquetaBoton('Crear mi versión'),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: () => OracionFormScreen.abrir(context, oracion: oracion),
                  icon: const Icon(Icons.edit_outlined),
                  label: const EtiquetaBoton('Editar'),
                ),
                TextButton.icon(
                  onPressed: () => _eliminar(oracion),
                  icon: const Icon(Icons.delete_outline),
                  label: const EtiquetaBoton('Eliminar'),
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Pulir el formulario de oración**

En `lib/screens/oracion_form_screen.dart`:

1. Agregar el import `import '../theme/app_theme.dart';`.
2. En `_pegar`, justo después de la línea `final pegado = (await context.read<ServiciosDispositivo>().compartir.pegar())?.trim() ?? '';`, agregar `if (!mounted) return;`.
3. En `_guardar`, justo después de la sentencia `final guardada = await context … .guardarOracion(id: widget.oracion?.id, titulo: _titulo.text, texto: _texto.text);`, agregar `if (!mounted) return;`.
4. En `build`, quitar las líneas `final esquema = Theme.of(context).colorScheme;` y `final textos = Theme.of(context).textTheme;`, y cambiar el estilo del aviso "Se actualizará en…" por `style: AppTheme.resumen(context),`.
5. Cambiar `padding: const EdgeInsets.all(AppTokens.espacioM),` del `SingleChildScrollView` por `padding: const EdgeInsets.symmetric(horizontal: AppTokens.margenFormulario, vertical: AppTokens.espacioM),`.

- [ ] **Step 6: Pulir la lectura de fotos**

En `lib/screens/leer_oracion_screen.dart`:

1. Agregar el import `import '../theme/app_theme.dart';`.
2. En el título de la barra, cambiar `child: Text('Leer oración'),` por `child: Text('Desde una foto'),`.
3. En `_guardar`, justo después de la línea `final guardada = await context.read<BibliotecaService>().guardarOracion(titulo: _titulo.text, texto: _texto.text);`, agregar `if (!mounted) return;`.
4. En `_elegir`, cambiar el ícono `Icons.document_scanner_outlined` por `Icons.photo_camera_outlined`; el estilo de `'Usa buena luz y mantén la hoja derecha.'` por `style: AppTheme.tituloTarjeta(context)`, y el de `'El texto impreso se lee mejor que la letra a mano. Podrás corregirlo antes de guardar.'` por `style: AppTheme.resumen(context)`.
5. En `_revisar`, quitar la línea `final esquema = Theme.of(context).colorScheme;` y cambiar el estilo de `'Revisa el texto y corrige lo que haga falta.'` por `style: AppTheme.resumen(context),`.

- [ ] **Step 7: Ver que pasan**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart test/screens/leer_oracion_screen_test.dart test/screens/oracion_form_screen_test.dart test/screens/editor_parte_libre_screen_test.dart test/screens/editor_bloque_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 8: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`. Si la auditoría o la matriz marcan algo en estas pantallas, corregir la causa en el código como en la R7 (Step 9).

```bash
git add lib/screens/mis_oraciones_screen.dart lib/screens/oracion_form_screen.dart lib/screens/leer_oracion_screen.dart test/screens/mis_oraciones_screen_test.dart test/screens/leer_oracion_screen_test.dart test/support/recorridos_app.dart
git commit -m "feat: biblioteca de oraciones con el nuevo acabado y la opción Desde una foto" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R11: Auditoría de contraste, matriz responsiva, recorrido completo y revisión en el teléfono

**Files:**
- Modify: `test/support/recorridos_app.dart`, `test/responsivo_test.dart`
- Modify (reescribir la primera prueba): `test/constructor_completo_test.dart`
- Modify: los archivos de `lib/` que marquen la auditoría, la matriz o la revisión
- Create: `docs/verificacion-rediseno.md` (Step 8)

**Interfaces:**
- Consumes: `recorridos`, `tocar`, `_tocarOracion`, `appDePrueba`, `AlmacenEnMemoria`; todas las pantallas de las R5 a R10.
- Produces: recorridos que pasan por cada pantalla nueva (en los 4 temas de la auditoría y en los 4 tamaños × 3 escalas de la matriz) y el recorrido de punta a punta de 131 pasos.

- [ ] **Step 1: Agregar el recorrido de bloques y partes**

En `test/support/recorridos_app.dart`, agregar al final de la lista `recorridos`:

```dart
  Recorrido('editar bloques y partes', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis rosarios');
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    await tocar(tester, find.text('Sí'));
    await revisar('constructor con los misterios del día');
    await tocar(tester, find.text('Editar'));
    await revisar('editar misterios');
    await tocar(tester, find.text('Mis meditaciones'));
    await tocar(tester, find.text('Guardar'));
    await revisar('meditaciones sin escribir');
    await tocar(tester, find.text('Los del día'));
    await tocar(tester, find.byTooltip('Menos'));
    await tocar(tester, find.text('Agregar jaculatoria'));
    await revisar('elegir jaculatoria');
    await tocar(tester, find.text('Oh, Jesús mío').first);
    await revisar('misterios con una jaculatoria');
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    await revisar('menú de la jaculatoria');
    Navigator.of(tester.element(find.text('Quitar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Cerrar'));
    await revisar('descartar misterios');
    await tocar(tester, find.text('Seguir editando'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await tocar(tester, find.text('Duplicar'));
    await revisar('dos bloques');
    await tocar(tester, find.byTooltip('Opciones de Misterios del día').first);
    await tocar(tester, find.text('Eliminar'));
    await revisar('aviso para deshacer');
    await tocar(tester, find.text('Deshacer'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de De mi familia'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de De mi familia'));
    await revisar('menú del rosario');
    await tocar(tester, find.text('Eliminar'));
    await revisar('eliminar rosario');
    await tocar(tester, find.text('Cancelar'));
  }),
```

- [ ] **Step 2: Agregar las pruebas de ancho máximo y áreas seguras**

En `test/responsivo_test.dart`, dentro de `group('ancho máximo y áreas seguras en las listas', …)`, agregar:

```dart
    Future<void> abrirMisRosarios(WidgetTester tester, Size tamano) async {
      tester.view.physicalSize = tamano * 3;
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Mis rosarios'));
    }

    testWidgets('Mis rosarios y el constructor miden como máximo 600 dp en tableta', (tester) async {
      await abrirMisRosarios(tester, const Size(800, 1280));
      expect(tester.getSize(find.widgetWithText(Card, 'Rosario tradicional')).width, lessThanOrEqualTo(600));
      await tocar(tester, find.text('Rosario tradicional'));
      expect(tester.getSize(find.widgetWithText(Card, 'Oraciones iniciales')).width, lessThanOrEqualTo(600));
    });

    testWidgets('el constructor deja su última tarjeta sobre los botones de abajo', (tester) async {
      await abrirMisRosarios(tester, const Size(360, 640));
      await tocar(tester, find.text('Rosario tradicional'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      final ultima = tester.getRect(find.widgetWithText(Card, 'Oraciones finales'));
      final rezar = tester.getRect(find.widgetWithText(FilledButton, 'Rezar'));
      expect(ultima.bottom, lessThanOrEqualTo(rezar.top));
    });
```

- [ ] **Step 3: Escribir el recorrido de punta a punta**

En `test/constructor_completo_test.dart`, agregar el import `import 'package:app_resar_rosario/models/rosario.dart';` y reemplazar la primera prueba completa por:

```dart
  testWidgets('armar un rosario con bloques y partes, rezarlo completo y encontrarlo igual al reabrir la app', (tester) async {
    final almacen = AlmacenEnMemoria();
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();

    // Crear en blanco: nombre y anuncio de los misterios del día.
    await tocar(tester, find.text('Mis rosarios'));
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    await tocar(tester, find.text('Sí'));

    // El bloque: 9 Ave Marías y una jaculatoria del tradicional.
    await tocar(tester, find.text('Editar'));
    await tocar(tester, find.byTooltip('Menos'));
    await tocar(tester, find.text('Agregar jaculatoria'));
    await tocar(tester, find.text('Oh, Jesús mío').first);
    await tocar(tester, find.text('Guardar'));
    expect(find.textContaining('9 Ave Marías'), findsOneWidget);

    // Una parte libre con la Señal de la Cruz, que se sube al principio.
    await tester.scrollUntilVisible(find.text('Agregar oraciones'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar oraciones'));
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await tester.enterText(find.byType(TextField).first, 'senal');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Señal de la Cruz'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Mover arriba'));

    // Un segundo bloque con los misterios dolorosos.
    await tester.scrollUntilVisible(find.text('Agregar misterios'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar misterios'));
    await tocar(tester, find.text('Un grupo fijo'));
    await tocar(tester, find.text('Dolorosos'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Misterios dolorosos'), findsOneWidget);

    // Rezarlo completo: 1 + 5 × (1 + 1 + 9 + 1 + 1) + 5 × (1 + 1 + 10 + 1) = 131 pasos.
    await tocar(tester, find.text('Rezar'));
    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(131));
    const hitos = <int, List<String>>{
      0: ['Inicio · 1 de 1', 'Señal de la Cruz'],
      1: ['Misterios Gozosos · 1 de 5', '1.º Misterio Gozoso'],
      3: ['Ave María · 1 de 9'],
      11: ['Ave María · 9 de 9'],
      12: ['Gloria'],
      13: ['Oh, Jesús mío'],
      14: ['Misterios Gozosos · 2 de 5', '2.º Misterio Gozoso'],
      66: ['Misterios Dolorosos · 1 de 5', '1.º Misterio Doloroso'],
      130: ['Misterios Dolorosos · 5 de 5', 'Gloria'],
    };
    for (var paso = 0; paso < 131; paso++) {
      for (final esperado in hitos[paso] ?? const <String>[]) {
        expect(find.text(esperado), findsOneWidget, reason: 'paso $paso: $esperado');
      }
      await tester.tap(find.text(paso == 130 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);

    // La app se vuelve a abrir con los mismos datos guardados.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    await tester.scrollUntilVisible(find.text('De mi familia'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('3 partes, 131 pasos'), findsOneWidget);
    final guardado = almacen.datos.rosarios.single;
    expect(guardado.partes.map((p) => p.nombre), ['Inicio', 'Misterios del día', 'Misterios dolorosos']);
    final bloque = guardado.partes[1] as BloqueMisterios;
    expect(bloque.avesMarias, 9);
    expect(bloque.jaculatorias, ['app:oh_jesus']);
  });
```

La segunda prueba ('Comenzar a Rezar sigue iniciando el tradicional con sus 93 pasos') se queda igual.

- [ ] **Step 4: Correr el recorrido, la auditoría y la matriz**

Run: `flutter test test/constructor_completo_test.dart`
Run: `flutter test test/accesibilidad/`
Run: `flutter test test/responsivo_test.dart`
Expected: puede haber fallas, porque ahora se recorren todas las pantallas nuevas en todos los temas, tamaños y escalas.

- [ ] **Step 5: Corregir cada falla en el código**

Se corrige la causa, nunca la prueba. Patrones frecuentes:
- **Contraste:** usar el par correcto del `ColorScheme` (`onX` sobre `X`) o cambiar `onSurfaceVariant` por `onSurface`. Ningún color nuevo; si hiciera falta uno, va en `lib/theme/` y se consulta antes al usuario.
- **Desborde en una `Row`:** envolver el texto en `Expanded` o `Flexible`.
- **Etiqueta en dos líneas:** usar `EtiquetaBoton`. Si es "Deshacer" del aviso (la acción de `SnackBar` no admite un widget), cambiar el aviso a `SnackBar(persist: false, content: Row(children: [Expanded(child: Text(aviso)), TextButton(onPressed: …, child: const EtiquetaBoton('Deshacer'))]))`, donde `onPressed` oculta el aviso con el `ScaffoldMessenger` y guarda el rosario anterior.
- **Toque sin etiqueta o de menos de 48 dp:** agregar tooltip o etiqueta semántica, o un `ConstrainedBox` de 48.
- **Un botón fijo fuera del área útil con letra grande:** mantener la barra de abajo en una sola fila con `Expanded`.

Si un recorrido supone algo falso sobre la app, corregir el recorrido y explicarlo en el reporte. Recordar la regla 13 del índice sobre la fuente de pruebas: lo que solo falla por el ancho de la fuente de pruebas se anota para revisarlo en el teléfono (Step 8), no se rediseña a ciegas.

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

Run: `git diff --exit-code 5f6a71f -- test/logic/pasos_tradicional_test.dart test/fixtures/pasos_tradicional.json test/support/resumen_pasos.dart lib/data/oraciones.dart`
Expected: sin salida.

Run: `graphify update .`

```bash
git add test/support/recorridos_app.dart test/responsivo_test.dart test/constructor_completo_test.dart
git commit -m "test: auditoría, matriz y recorrido completo del rediseño del constructor" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Si el Step 5 corrigió archivos de `lib/`, agregarlos con su ruta explícita en el mismo `git add`.

- [ ] **Step 7: Revisión del código de la etapa**

Aplicar **superpowers:requesting-code-review** sobre `git diff 5f6a71f...HEAD`, pasando el diseño `2026-11-19-rediseno-constructor-design.md` y este plan. Pedir atención especial a:
- que el tradicional y las plantillas sigan protegidos y sin cambios;
- que un archivo de la versión 1 nunca pierda datos y que la versión 2 se escriba bien;
- `mounted` después de cada `await` y banderas contra el doble toque en los editores y el constructor;
- semántica de las tarjetas, de "Editar", del título editable y del camino decorativo.

Aplicar **superpowers:receiving-code-review**: verificar cada hallazgo contra el código antes de aceptarlo. Corregir los críticos e importantes, cada uno con su prueba, y guardarlos con commits propios (rutas explícitas y la línea de atribución).

- [ ] **Step 8: Revisión en el teléfono (controlador y usuario)**

Lo hace el controlador con el usuario; los implementadores no usan el teléfono. Pedir al usuario que conecte el teléfono con depuración USB.

Run: `flutter build apk --release`
Run: `adb install -r build/app/outputs/flutter-apk/app-release.apk`

`adb install -r` instala encima de la versión que ya tiene el teléfono y conserva sus datos: así se comprueba la lectura de la versión 1 con los rosarios reales del usuario.

Crear `docs/verificacion-rediseno.md` con el dispositivo, la fecha y el resultado (✅/❌ y nota) de cada punto:

```markdown
# Verificación en el teléfono — Rediseño del constructor (Etapa 3b)

Dispositivo: <modelo y versión de Android> · Fecha: <fecha de la prueba>

| # | Prueba | Criterio | Resultado |
|---|---|---|---|
| 1 | "Comenzar a Rezar" inicia el tradicional y se reza igual que antes | 1 | |
| 2 | Al instalar encima, los rosarios y oraciones que ya había siguen ahí y se pueden rezar | 6 | |
| 3 | Crear en blanco: pide el nombre y la pregunta del anuncio sin respuesta marcada; se reza completo | 2 | |
| 4 | En un bloque: cambiar el anuncio, las Ave Marías con − y +, y agregar, quitar y mover jaculatorias | 3 | |
| 5 | Varios bloques y partes libres; moverlos con el menú, con el asa y manteniendo presionada la tarjeta | 4 | |
| 6 | Parte libre: oraciones con sus veces y "Repetir la parte" | 5 | |
| 7 | Inicio con letra al 100 %: la frase, "Comenzar a Rezar" y "Mis rosarios" sin deslizar | 7 | |
| 8 | "Desde una foto" con la cámara y con la galería | 8 | |
| 9 | Modo oscuro, alto contraste y letra al 200 % en las pantallas nuevas | 9 | |
| 10 | Eliminar una parte y usar "Deshacer" | — | |
| 11 | Revisión general del acabado con el usuario | 11 | |
```

Para el punto 7, anotar el alto de la pantalla del teléfono en puntos (`adb shell wm size` y `adb shell wm density`); si mide menos de 640, anotarlo y revisar también en el emulador con un perfil de 360×640.

Revisar las capturas con **frontend-design:frontend-design**. Cada ❌ se analiza con **superpowers:systematic-debugging**, se corrige con su prueba, se vuelve a correr `flutter analyze` y `flutter test`, y se verifica otra vez en el teléfono.

- [ ] **Step 9: Cierre de la etapa**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`

Run: `graphify update .`

```bash
git add docs/verificacion-rediseno.md
git commit -m "docs: verificación en el teléfono del rediseño del constructor" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

No subir la rama sin autorización del usuario. La etapa siguiente es la 6b (voz), con su propio diseño y plan.
