# Etapa 3b — Parte 2: editores, constructor de tarjetas y creación (R5–R8)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Todas las tareas de esta parte son pantallas: antes de escribirlas, invocar **frontend-design:frontend-design** y seguir la sección 6 del diseño (pulir el estilo actual, sin colores nuevos, letra y espacios desde `lib/theme/`).

**Goal:** Que armar un rosario sea una lista de tarjetas en orden, cada una con un botón "Editar" que abre preguntas sencillas, y que crear uno en blanco ya traiga 5 misterios listos para rezar.

**Architecture:** Dos editores a pantalla completa devuelven la parte editada (`EditorBloqueScreen` → `BloqueMisterios`, `EditorParteLibreScreen` → `ParteLibre`) sin guardar nada; el constructor aplica el resultado con las funciones puras de `edicion_rosario.dart` y lo guarda con `BibliotecaService`. El selector de jaculatorias es la biblioteca de oraciones en un modo nuevo.

**Tech Stack:** Flutter 3.47.9, provider.

**Spec:** `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` (secciones 5 y 6) · **Índice:** `docs/superpowers/plans/2026-11-19-rediseno-constructor.md`

## Global Constraints

Se aplican todas las del índice, incluida la sección "Reglas aprendidas en este proyecto". En estas pantallas pesan sobre todo: `EtiquetaBoton` en cada botón, formularios con el patrón de `recordatorio_form_screen.dart`, `mounted` después de cada `await`, banderas contra el doble toque, `onReorderItem`, asas de 48 dp y espacios duros (` `) en los contadores.

---

### Task R5: Editor de un bloque de misterios y selector de jaculatorias

**Files:**
- Create: `lib/screens/editor_bloque_screen.dart`
- Modify: `lib/screens/mis_oraciones_screen.dart`
- Test: `test/screens/editor_bloque_screen_test.dart`, `test/screens/mis_oraciones_screen_test.dart`

**Interfaces:**
- Consumes: `BloqueMisterios`, `AnuncioMisterios` y sus variantes, `misteriosPorGrupo` (R1); `cambiarAvesMarias`, `agregarJaculatoria`, `quitarJaculatoria`, `moverJaculatoria`, `LimitesBiblioteca.avesMarias`, `LimitesBiblioteca.jaculatorias` (R3); `AppTheme.resumen`, `AppTokens.entreTarjetas`, `TituloSeccion` (R4); `jaculatoriasTradicionales` (R1); `SelectorNumero`, `confirmarDescarte`, `EtiquetaBoton`; `tocar` de `test/support/recorridos_app.dart`.
- Produces:
  - `EditorBloqueScreen({required BloqueMisterios bloque, bool nuevo = false})` y `static Future<BloqueMisterios?> EditorBloqueScreen.abrir(BuildContext, BloqueMisterios, {bool nuevo = false})`. Título "Agregar misterios" si `nuevo`, si no "Editar misterios". Devuelve el bloque con el mismo `id`, o `null` al cerrar.
  - Textos: "¿Se anuncian los misterios?" con "No", "Los del día", "Un grupo fijo", "Mis meditaciones"; "¿Qué misterios?" con los cuatro `TipoMisterio.nombre`; campos "Misterio N de 5"; "Ave Marías por misterio"; "Jaculatorias al final de cada misterio"; "Agregar jaculatoria"; menú con tooltip "Opciones de {jaculatoria}" ("Mover arriba", "Mover abajo", "Quitar").
  - `static Future<Oracion?> MisOracionesScreen.elegirJaculatoria(BuildContext)`: título "Elegir jaculatoria", sección "Del Rosario tradicional" arriba y "Todas las oraciones" debajo.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 5.3 y la sección 6 del diseño. Dirección: pulir el estilo actual, una sola acción principal ("Guardar"), sin colores nuevos. El código de esta tarea ya aplica la escala del tema; el skill sirve para revisar jerarquía y ritmo sin cambiar textos, claves ni semántica que usan las pruebas.

- [ ] **Step 2: Escribir las pruebas del editor**

`test/screens/editor_bloque_screen_test.dart`:

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/editor_bloque_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<BloqueMisterios?> resultados;
  late BibliotecaService biblioteca;

  setUp(() {
    resultados = [];
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
  });

  Future<void> abrir(WidgetTester tester, [BloqueMisterios? bloque]) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => resultados.add(await EditorBloqueScreen.abrir(context, bloque ?? BloqueMisterios(id: 'b'))),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> guardar(WidgetTester tester) => tocar(tester, find.text('Guardar'));

  IconButton boton(WidgetTester tester, String tooltip) =>
      tester.widget<IconButton>(find.ancestor(of: find.byTooltip(tooltip), matching: find.byType(IconButton)));

  testWidgets('sin cambios se cierra sin preguntar y no devuelve nada', (tester) async {
    await abrir(tester);
    expect(find.text('Editar misterios'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsNothing);
    expect(resultados, [null]);
  });

  testWidgets('Los del día anuncia los misterios que tocan y conserva el id', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Los del día'));
    await guardar(tester);
    expect(resultados.single!.anuncio, isA<AnuncioDelDia>());
    expect(resultados.single!.id, 'b');
  });

  testWidgets('Un grupo fijo deja elegir el grupo', (tester) async {
    await abrir(tester);
    expect(find.text('Dolorosos'), findsNothing);
    await tocar(tester, find.text('Un grupo fijo'));
    expect(find.text('¿Qué misterios?'), findsOneWidget);
    await tocar(tester, find.text('Dolorosos'));
    await guardar(tester);
    expect((resultados.single!.anuncio as AnuncioGrupo).tipo, TipoMisterio.dolorosos);
  });

  testWidgets('Mis meditaciones pide un texto para cada uno de los 5 misterios', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Mis meditaciones'));
    expect(find.byType(TextFormField), findsNWidgets(5));
    expect(find.text('Misterio 1 de 5'), findsOneWidget);
    await guardar(tester);
    expect(find.text('Escribe qué se medita en este misterio'), findsNWidgets(5));
    expect(resultados, isEmpty);
    for (var i = 0; i < 5; i++) {
      await tester.enterText(find.byType(TextFormField).at(i), 'Meditación ${i + 1}');
    }
    await guardar(tester);
    expect(
      (resultados.single!.anuncio as AnuncioMeditaciones).textos,
      ['Meditación 1', 'Meditación 2', 'Meditación 3', 'Meditación 4', 'Meditación 5'],
    );
  });

  testWidgets('las meditaciones guardadas se pueden corregir', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco'])));
    expect(find.text('Tres'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(2), 'Por mi familia');
    await guardar(tester);
    expect((resultados.single!.anuncio as AnuncioMeditaciones).textos[2], 'Por mi familia');
  });

  testWidgets('las Ave Marías van de 1 a 99 y valen para los 5 misterios', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', avesMarias: 1));
    expect(boton(tester, 'Menos').onPressed, isNull);
    await tocar(tester, find.byTooltip('Más'));
    await guardar(tester);
    expect(resultados.single!.avesMarias, 2);
  });

  testWidgets('no se pasa de 99 Ave Marías', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', avesMarias: 99));
    expect(boton(tester, 'Más').onPressed, isNull);
    expect(boton(tester, 'Menos').onPressed, isNotNull);
  });

  testWidgets('al agregar una jaculatoria arriba están las del Rosario tradicional', (tester) async {
    await abrir(tester);
    expect(find.textContaining('Sin jaculatorias'), findsOneWidget);
    await tocar(tester, find.text('Agregar jaculatoria'));
    expect(find.text('Elegir jaculatoria'), findsOneWidget);
    expect(find.text('Del Rosario tradicional'), findsOneWidget);
    for (final id in jaculatoriasTradicionales) {
      expect(find.text(oracionesDeLaApp[id]!.titulo), findsWidgets);
    }
    await tocar(tester, find.text('Oh, Jesús mío').first);
    expect(find.text('Oh, Jesús mío'), findsOneWidget);
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [idDeApp('oh_jesus')]);
  });

  testWidgets('una oración propia también puede ser jaculatoria', (tester) async {
    final propia = await biblioteca.guardarOracion(titulo: 'Jesús, en ti confío', texto: 'Jesús, en ti confío.');
    await abrir(tester);
    await tocar(tester, find.text('Agregar jaculatoria'));
    await tester.enterText(find.byType(TextField).first, 'confio');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Jesús, en ti confío'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Jesús, en ti confío'));
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [propia.id]);
  });

  testWidgets('las jaculatorias se mueven y se quitan con el menú', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', jaculatorias: [idDeApp('maria_madre'), idDeApp('oh_jesus')]));
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    expect(find.text('Mover abajo'), findsNothing);
    await tocar(tester, find.text('Mover arriba'));
    await tocar(tester, find.byTooltip('Opciones de María, Madre de gracia'));
    await tocar(tester, find.text('Quitar'));
    await guardar(tester);
    expect(resultados.single!.jaculatorias, [idDeApp('oh_jesus')]);
  });

  testWidgets('con 50 jaculatorias ya no se agregan más y se explica', (tester) async {
    await abrir(tester, BloqueMisterios(id: 'b', jaculatorias: List.filled(50, idDeApp('oh_jesus'))));
    expect(find.text('Agregar jaculatoria'), findsNothing);
    expect(find.text('Llegaste al máximo de 50 jaculatorias.'), findsOneWidget);
  });

  testWidgets('cerrar con cambios pregunta antes de descartar', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Más'));
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tocar(tester, find.text('Descartar'));
    expect(resultados, [null]);
  });

  testWidgets('un bloque nuevo se titula Agregar misterios', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => EditorBloqueScreen.abrir(context, BloqueMisterios(id: 'b'), nuevo: true),
            child: const Text('Abrir'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
    expect(find.text('Agregar misterios'), findsOneWidget);
  });

  testWidgets('un doble toque en Guardar no cierra la pantalla de abajo', (tester) async {
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (host) => Scaffold(
                body: TextButton(
                  onPressed: () async => resultados.add(await EditorBloqueScreen.abrir(host, BloqueMisterios(id: 'b'))),
                  child: const Text('Abrir'),
                ),
              ),
            )),
            child: const Text('Base'),
          ),
        ),
      ),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Base'));
    await tocar(tester, find.text('Abrir'));
    await tocar(tester, find.byTooltip('Más'));
    final alGuardar = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar')).onPressed!;
    alGuardar();
    await tester.pump(const Duration(milliseconds: 50));
    alGuardar();
    await tester.pumpAndSettle();
    expect(find.text('Abrir'), findsOneWidget);
    expect(resultados, hasLength(1));
    expect(resultados.single!.avesMarias, 11);
  });
}
```

En `test/screens/mis_oraciones_screen_test.dart`, agregar los imports

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/oracion.dart';
```

y al final de `main()`:

```dart
  testWidgets('al elegir una jaculatoria arriba están las tres del Rosario tradicional', (tester) async {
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
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/editor_bloque_screen_test.dart test/screens/mis_oraciones_screen_test.dart`
Expected: FAIL al compilar (`EditorBloqueScreen` y `MisOracionesScreen.elegirJaculatoria` no existen).

- [ ] **Step 4: Agregar el modo de jaculatorias a la biblioteca**

En `lib/screens/mis_oraciones_screen.dart`:

1. Agregar los imports `import '../data/rosario_tradicional.dart';` y `import '../widgets/titulo_seccion.dart';`.
2. Reemplazar el encabezado de la clase, desde `/// La biblioteca de oraciones. Con [elegir], tocar una oración la devuelve.` hasta la línea de `elegirOracion` inclusive, por:

```dart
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
```

3. En `build` de `_MisOracionesScreenState`, después de calcular `oraciones`, agregar:

```dart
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
```

4. Cambiar el título de la barra por `appBar: AppBar(title: Text(widget.jaculatoria ? 'Elegir jaculatoria' : widget.elegir ? 'Elegir oración' : 'Mis oraciones')),`.
5. Al principio de `children:` del `ListView`, antes del `TextField`, agregar:

```dart
          if (destacadas.isNotEmpty) ...[
            const TituloSeccion('Del Rosario tradicional'),
            for (final o in destacadas) _TarjetaOracion(oracion: o, onTap: () => alTocar(o)),
            const SizedBox(height: AppTokens.espacioM),
            const TituloSeccion('Todas las oraciones'),
          ],
```

6. Reemplazar el bloque final `for (final o in oraciones) Card(…),` completo por `for (final o in oraciones) _TarjetaOracion(oracion: o, onTap: () => alTocar(o)),`.
7. Agregar al final del archivo:

```dart
/// Una oración de la lista.
class _TarjetaOracion extends StatelessWidget {
  const _TarjetaOracion({required this.oracion, required this.onTap});

  final Oracion oracion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.espacioS),
      child: ListTile(
        leading: Icon(
          oracion.esDeLaApp ? Icons.lock_outline : Icons.person_outline,
          color: esquema.primary,
          semanticLabel: oracion.esDeLaApp ? 'Oración de la app' : 'Oración propia',
        ),
        title: Text(oracion.titulo, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(oracion.texto, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      ),
    );
  }
}
```

- [ ] **Step 5: Implementar el editor**

`lib/screens/editor_bloque_screen.dart`:

```dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../models/oracion.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_numero.dart';
import '../widgets/titulo_seccion.dart';
import 'mis_oraciones_screen.dart';

enum _Anuncio { no, delDia, grupo, meditaciones }

enum _AccionJaculatoria { subir, bajar, quitar }

/// Aumento máximo del texto en la barra superior (título y "Guardar").
const double _escalaMaximaBarra = 1.3;

/// Anuncio, Ave Marías y jaculatorias de un bloque de 5 misterios. Devuelve el bloque editado o `null`; no guarda.
class EditorBloqueScreen extends StatefulWidget {
  const EditorBloqueScreen({super.key, required this.bloque, this.nuevo = false});

  final BloqueMisterios bloque;

  /// El bloque todavía no está en el rosario: se agrega solo si se guarda.
  final bool nuevo;

  static Future<BloqueMisterios?> abrir(BuildContext context, BloqueMisterios bloque, {bool nuevo = false}) {
    return Navigator.of(context).push<BloqueMisterios>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditorBloqueScreen(bloque: bloque, nuevo: nuevo),
    ));
  }

  @override
  State<EditorBloqueScreen> createState() => _EditorBloqueScreenState();
}

class _EditorBloqueScreenState extends State<EditorBloqueScreen> {
  final _formulario = GlobalKey<FormState>();
  late _Anuncio _anuncio = switch (widget.bloque.anuncio) {
    SinAnuncio() => _Anuncio.no,
    AnuncioDelDia() => _Anuncio.delDia,
    AnuncioGrupo() => _Anuncio.grupo,
    AnuncioMeditaciones() => _Anuncio.meditaciones,
  };
  late TipoMisterio _grupo = switch (widget.bloque.anuncio) {
    AnuncioGrupo(:final tipo) => tipo,
    _ => TipoMisterio.gozosos,
  };
  late final List<TextEditingController> _meditaciones = [
    for (var i = 0; i < misteriosPorGrupo; i++)
      TextEditingController(
        text: switch (widget.bloque.anuncio) {
          AnuncioMeditaciones(:final textos) => textos[i],
          _ => '',
        },
      )..addListener(_redibujar),
  ];
  late BloqueMisterios _bloque = widget.bloque;

  /// Ya se guardó o se confirmó el descarte: se puede cerrar sin preguntar.
  bool _cerrando = false;

  /// El selector de jaculatorias está abierto: un segundo toque no abre otro.
  bool _eligiendo = false;

  @override
  void dispose() {
    for (final c in _meditaciones) {
      c.dispose();
    }
    super.dispose();
  }

  void _redibujar() => setState(() {});

  AnuncioMisterios get _anuncioElegido => switch (_anuncio) {
        _Anuncio.no => const SinAnuncio(),
        _Anuncio.delDia => const AnuncioDelDia(),
        _Anuncio.grupo => AnuncioGrupo(_grupo),
        _Anuncio.meditaciones => AnuncioMeditaciones([for (final c in _meditaciones) c.text.trim()]),
      };

  BloqueMisterios get _resultado => _bloque.copyWith(anuncio: _anuncioElegido);

  bool get _hayCambios => jsonEncode(_resultado.toJson()) != jsonEncode(widget.bloque.toJson());

  void _guardar() {
    if (_cerrando) return;
    if (!_formulario.currentState!.validate()) return;
    _cerrando = true;
    Navigator.of(context).pop(_resultado);
  }

  Future<void> _agregarJaculatoria() async {
    if (_eligiendo) return;
    _eligiendo = true;
    try {
      final oracion = await MisOracionesScreen.elegirJaculatoria(context);
      if (oracion == null || !mounted) return;
      setState(() => _bloque = agregarJaculatoria(_bloque, oracion.id));
    } finally {
      _eligiendo = false;
    }
  }

  void _alElegir(int i, _AccionJaculatoria accion) => setState(() {
        _bloque = switch (accion) {
          _AccionJaculatoria.subir => moverJaculatoria(_bloque, i, i - 1),
          _AccionJaculatoria.bajar => moverJaculatoria(_bloque, i, i + 1),
          _AccionJaculatoria.quitar => quitarJaculatoria(_bloque, i),
        };
      });

  @override
  Widget build(BuildContext context) {
    final oraciones = context.watch<BibliotecaService>().mapaOraciones;
    final jaculatorias = _bloque.jaculatorias;
    final apoyo = AppTheme.resumen(context);

    return PopScope<BloqueMisterios>(
      canPop: _cerrando || !_hayCambios,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navegador = Navigator.of(context);
        final descartar = await confirmarDescarte(context);
        if (!mounted || !descartar) return;
        _cerrando = true;
        navegador.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Cerrar', onPressed: () => Navigator.maybePop(context)),
          title: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _escalaMaximaBarra,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(widget.nuevo ? 'Agregar misterios' : 'Editar misterios'),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _escalaMaximaBarra,
                  child: FilledButton(onPressed: _guardar, child: const EtiquetaBoton('Guardar')),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formulario,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.margenFormulario, vertical: AppTokens.espacioM),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Cada misterio se reza con un Padre Nuestro, las Ave Marías y el Gloria. '
                        'Lo que elijas aquí vale para los 5 misterios.',
                        style: apoyo,
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('¿Se anuncian los misterios?'),
                      Card(
                        margin: EdgeInsets.zero,
                        child: RadioGroup<_Anuncio>(
                          groupValue: _anuncio,
                          onChanged: (valor) => setState(() => _anuncio = valor!),
                          child: const Column(
                            children: [
                              RadioListTile<_Anuncio>(value: _Anuncio.no, title: Text('No')),
                              RadioListTile<_Anuncio>(value: _Anuncio.delDia, title: Text('Los del día')),
                              RadioListTile<_Anuncio>(value: _Anuncio.grupo, title: Text('Un grupo fijo')),
                              RadioListTile<_Anuncio>(value: _Anuncio.meditaciones, title: Text('Mis meditaciones')),
                            ],
                          ),
                        ),
                      ),
                      ..._detalleDelAnuncio(),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Ave Marías por misterio'),
                      SelectorNumero(
                        valor: _bloque.avesMarias,
                        minimo: 1,
                        maximo: LimitesBiblioteca.avesMarias,
                        etiqueta: 'Ave Marías por misterio',
                        onCambio: (valor) => setState(() => _bloque = cambiarAvesMarias(_bloque, valor)),
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Jaculatorias al final de cada misterio'),
                      if (jaculatorias.isEmpty)
                        Text('Sin jaculatorias: después del Gloria empieza el siguiente misterio.', style: apoyo)
                      else
                        Card(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < jaculatorias.length; i++)
                                _FilaJaculatoria(
                                  titulo: oraciones[jaculatorias[i]]?.titulo ?? 'Oración no disponible',
                                  puedeSubir: i > 0,
                                  puedeBajar: i < jaculatorias.length - 1,
                                  onAccion: (accion) => _alElegir(i, accion),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: AppTokens.espacioM),
                      if (jaculatorias.length < LimitesBiblioteca.jaculatorias)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: _agregarJaculatoria,
                            icon: const Icon(Icons.add),
                            label: const EtiquetaBoton('Agregar jaculatoria'),
                          ),
                        )
                      else
                        Text('Llegaste al máximo de ${LimitesBiblioteca.jaculatorias} jaculatorias.', style: apoyo),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Lo que se pregunta además según el anuncio elegido.
  List<Widget> _detalleDelAnuncio() => switch (_anuncio) {
        _Anuncio.no || _Anuncio.delDia => const [],
        _Anuncio.grupo => [
            const SizedBox(height: AppTokens.espacioM),
            const TituloSeccion('¿Qué misterios?'),
            Card(
              margin: EdgeInsets.zero,
              child: RadioGroup<TipoMisterio>(
                groupValue: _grupo,
                onChanged: (valor) => setState(() => _grupo = valor!),
                child: Column(
                  children: [
                    for (final tipo in TipoMisterio.values) RadioListTile<TipoMisterio>(value: tipo, title: Text(tipo.nombre)),
                  ],
                ),
              ),
            ),
          ],
        _Anuncio.meditaciones => [
            const SizedBox(height: AppTokens.espacioM),
            const TituloSeccion('Una meditación para cada misterio'),
            for (var i = 0; i < misteriosPorGrupo; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.espacioM),
              TextFormField(
                controller: _meditaciones[i],
                minLines: 1,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Misterio ${i + 1} de $misteriosPorGrupo',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe qué se medita en este misterio' : null,
              ),
            ],
          ],
      };
}

/// Una jaculatoria elegida, con su menú para moverla o quitarla.
class _FilaJaculatoria extends StatelessWidget {
  const _FilaJaculatoria({
    required this.titulo,
    required this.puedeSubir,
    required this.puedeBajar,
    required this.onAccion,
  });

  final String titulo;
  final bool puedeSubir;
  final bool puedeBajar;
  final ValueChanged<_AccionJaculatoria> onAccion;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(titulo),
      trailing: PopupMenuButton<_AccionJaculatoria>(
        tooltip: 'Opciones de $titulo',
        onSelected: onAccion,
        itemBuilder: (_) => [
          if (puedeSubir) const PopupMenuItem(value: _AccionJaculatoria.subir, child: Text('Mover arriba')),
          if (puedeBajar) const PopupMenuItem(value: _AccionJaculatoria.bajar, child: Text('Mover abajo')),
          const PopupMenuItem(value: _AccionJaculatoria.quitar, child: Text('Quitar')),
        ],
      ),
    );
  }
}
```

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/screens/editor_bloque_screen_test.dart test/screens/mis_oraciones_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 7: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`

```bash
git add lib/screens/editor_bloque_screen.dart lib/screens/mis_oraciones_screen.dart test/screens/editor_bloque_screen_test.dart test/screens/mis_oraciones_screen_test.dart
git commit -m "feat: editor de un bloque de misterios y selector de jaculatorias" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R6: Editor de una parte libre

**Files:**
- Create: `lib/screens/editor_parte_libre_screen.dart`
- Test: `test/screens/editor_parte_libre_screen_test.dart`

**Interfaces:**
- Consumes: `ParteLibre`, `ElementoParte`, `FuenteMisterios` (R1); `moverElemento`, `agregarElemento`, `quitarElemento`, `cambiarVeces`, `cambiarVueltas`, `LimitesBiblioteca` (R1, R3); `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `TituloSeccion` (R4); `MisOracionesScreen.elegirOracion`, `OracionDetalleScreen`; `BibliotecaService.nuevoId`.
- Produces:
  - `EditorParteLibreScreen({required ParteLibre parte, bool nueva = false})` y `static Future<ParteLibre?> EditorParteLibreScreen.abrir(BuildContext, ParteLibre, {bool nueva = false})`. Título "Agregar oraciones" si `nueva`, si no "Editar oraciones". Devuelve la parte con el mismo `id` y el nombre sin espacios sobrantes, o `null`.
  - Claves: cada oración es una tarjeta con `ValueKey('elemento-{id}')`; el selector de repeticiones tiene `ValueKey('repetir')`.
  - Textos: "Nombre de la parte"; "Oraciones"; "Veces seguidas"; menú con tooltip "Opciones de {oración}" ("Ver", "Mover arriba", "Mover abajo", "Quitar"); "Agregar oración"; "Repetir la parte" con etiqueta "Veces que se repite la parte".

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con las secciones 5.4 y 6 del diseño, con la misma dirección de la R5.

- [ ] **Step 2: Escribir las pruebas**

`test/screens/editor_parte_libre_screen_test.dart`:

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/editor_parte_libre_screen.dart';
import 'package:app_resar_rosario/screens/mis_oraciones_screen.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<ParteLibre?> resultados;
  late BibliotecaService biblioteca;
  final base = ParteLibre(
    id: 'p',
    nombre: 'Inicio',
    elementos: [
      ElementoParte(id: 'e1', oracionId: idDeApp('gloria')),
      ElementoParte(id: 'e2', oracionId: idDeApp('avemaria'), veces: 10),
    ],
    misterios: const SinMisterios(),
  );

  setUp(() {
    resultados = [];
    var n = 0;
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(), nuevoId: () => 'nuevo${n++}');
  });

  Widget anfitrion(Future<void> Function(BuildContext context) alTocar) => Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () => alTocar(context), child: const Text('Abrir')),
        ),
      );

  Future<void> abrir(WidgetTester tester, {ParteLibre? parte, bool nueva = false}) async {
    await tester.pumpWidget(envolver(
      anfitrion((context) async => resultados.add(await EditorParteLibreScreen.abrir(context, parte ?? base, nueva: nueva))),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
  }

  Future<void> guardar(WidgetTester tester) => tocar(tester, find.text('Guardar'));

  Finder enTarjeta(String id, Finder objetivo) => find.descendant(of: find.byKey(ValueKey('elemento-$id')), matching: objetivo);

  Finder enRepetir(Finder objetivo) => find.descendant(of: find.byKey(const ValueKey('repetir')), matching: objetivo);

  IconButton boton(WidgetTester tester, Finder tooltip) =>
      tester.widget<IconButton>(find.ancestor(of: tooltip, matching: find.byType(IconButton)));

  testWidgets('la parte necesita un nombre', (tester) async {
    await abrir(tester);
    expect(find.text('Editar oraciones'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '  ');
    await guardar(tester);
    expect(find.text('Escribe un nombre'), findsOneWidget);
    expect(resultados, isEmpty);
  });

  testWidgets('el nombre se guarda sin espacios sobrantes y la parte conserva su id', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).first, ' Oraciones de la mañana ');
    await guardar(tester);
    expect(resultados.single!.nombre, 'Oraciones de la mañana');
    expect(resultados.single!.id, 'p');
  });

  testWidgets('cambiar las veces de una oración', (tester) async {
    await abrir(tester);
    await tocar(tester, enTarjeta('e1', find.byTooltip('Más')));
    await guardar(tester);
    expect(resultados.single!.elementos.first.veces, 2);
    expect(resultados.single!.elementos.last.veces, 10);
  });

  testWidgets('las veces van de 1 a 99', (tester) async {
    await abrir(tester, parte: base.copyWith(elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('gloria'), veces: 99)]));
    expect(boton(tester, enTarjeta('e1', find.byTooltip('Más'))).onPressed, isNull);
    expect(boton(tester, enTarjeta('e1', find.byTooltip('Menos'))).onPressed, isNotNull);
  });

  testWidgets('mover una oración con el menú', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Ave María'));
    expect(find.text('Mover abajo'), findsNothing);
    await tocar(tester, find.text('Mover arriba'));
    await guardar(tester);
    expect(resultados.single!.elementos.map((e) => e.id), ['e2', 'e1']);
  });

  testWidgets('quitar una oración y guardar la quita', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Gloria'));
    await tocar(tester, find.text('Quitar'));
    await guardar(tester);
    expect(resultados.single!.elementos.map((e) => e.id), ['e2']);
  });

  testWidgets('quitar una oración y descartar deja la parte como estaba', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byTooltip('Opciones de Gloria'));
    await tocar(tester, find.text('Quitar'));
    expect(find.text('Gloria'), findsNothing);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tocar(tester, find.text('Descartar'));
    expect(resultados, [null]);
  });

  testWidgets('agregar una oración de la biblioteca', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Agregar oración'));
    expect(find.text('Elegir oración'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'salve');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Una Salve a la Virgen'));
    expect(find.text('Una Salve a la Virgen'), findsOneWidget);
    await guardar(tester);
    final agregado = resultados.single!.elementos.last;
    expect(agregado.oracionId, idDeApp('salve'));
    expect(agregado.id, startsWith('nuevo'));
    expect(agregado.veces, 1);
  });

  testWidgets('agregar una oración nueva escrita en el momento', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Agregar oración'));
    await tocar(tester, find.byType(FloatingActionButton));
    await tocar(tester, find.text('Escribir'));
    await tester.enterText(find.byType(TextFormField).at(0), 'Por mi familia');
    await tester.enterText(find.byType(TextFormField).at(1), 'Señor, cuida a mi familia.');
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Editar oraciones'), findsOneWidget);
    expect(find.text('Por mi familia'), findsOneWidget);
    await guardar(tester);
    expect(resultados.single!.elementos.last.oracionId, biblioteca.oracionesPropias.single.id);
  });

  testWidgets('repetir la parte de 1 a 20 veces', (tester) async {
    await abrir(tester);
    await tocar(tester, enRepetir(find.byTooltip('Más')));
    await guardar(tester);
    expect((resultados.single!.misterios as SinMisterios).vueltas, 2);
  });

  testWidgets('no se repite más de 20 veces', (tester) async {
    await abrir(tester, parte: base.copyWith(misterios: const SinMisterios(vueltas: 20)));
    expect(boton(tester, enRepetir(find.byTooltip('Más'))).onPressed, isNull);
  });

  testWidgets('una parte de una plantilla muestra lo que anuncia y lo conserva', (tester) async {
    const meditaciones = MeditacionesPropias(['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco', 'Seis', 'Siete']);
    await abrir(tester, parte: base.copyWith(misterios: meditaciones));
    expect(find.byKey(const ValueKey('repetir')), findsNothing);
    expect(find.text('Tiene 7 meditaciones, una por vuelta.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Los siete dolores');
    await guardar(tester);
    expect(resultados.single!.misterios, same(meditaciones));
    expect(resultados.single!.nombre, 'Los siete dolores');
  });

  testWidgets('Ver abre el detalle y desde ahí se edita una oración propia', (tester) async {
    final propia = await biblioteca.guardarOracion(titulo: 'Mi intención', texto: 'Por mi familia');
    await abrir(tester, parte: base.copyWith(elementos: [ElementoParte(id: 'e1', oracionId: propia.id)]));
    await tocar(tester, find.byTooltip('Opciones de Mi intención'));
    await tocar(tester, find.text('Ver'));
    expect(tester.widget<OracionDetalleScreen>(find.byType(OracionDetalleScreen)).oracionId, propia.id);
    expect(find.text('Editar'), findsOneWidget);
  });

  testWidgets('una parte nueva sin cambios no se agrega', (tester) async {
    await abrir(tester, parte: const ParteLibre(id: 'n', nombre: '', elementos: [], misterios: SinMisterios()), nueva: true);
    expect(find.text('Agregar oraciones'), findsOneWidget);
    expect(find.text('Todavía no hay oraciones en esta parte.'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsNothing);
    expect(resultados, [null]);
  });

  testWidgets('con 50 oraciones ya no se agregan más y se explica', (tester) async {
    await abrir(tester, parte: base.copyWith(elementos: [
      for (var i = 0; i < 50; i++) ElementoParte(id: 'e$i', oracionId: idDeApp('gloria')),
    ]));
    expect(find.text('Agregar oración'), findsNothing);
    expect(find.text('Llegaste al máximo de 50 oraciones.'), findsOneWidget);
  });

  testWidgets('un doble toque en Guardar no cierra la pantalla de abajo', (tester) async {
    await tester.pumpWidget(envolver(
      anfitrion((context) => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (host) => Scaffold(
              body: TextButton(
                onPressed: () async => resultados.add(await EditorParteLibreScreen.abrir(host, base)),
                child: const Text('Editor'),
              ),
            ),
          ))),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
    ));
    await tocar(tester, find.text('Abrir'));
    await tocar(tester, find.text('Editor'));
    await tocar(tester, enRepetir(find.byTooltip('Más')));
    final alGuardar = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar')).onPressed!;
    alGuardar();
    await tester.pump(const Duration(milliseconds: 50));
    alGuardar();
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    expect(resultados, hasLength(1));
    expect((resultados.single!.misterios as SinMisterios).vueltas, 2);
  });
}
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/editor_parte_libre_screen_test.dart`
Expected: FAIL al compilar (`EditorParteLibreScreen` no existe).

- [ ] **Step 4: Implementar el editor**

`lib/screens/editor_parte_libre_screen.dart`:

```dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_numero.dart';
import '../widgets/titulo_seccion.dart';
import 'mis_oraciones_screen.dart';

enum _AccionOracion { ver, subir, bajar, quitar }

/// Aumento máximo del texto en la barra superior (título y "Guardar").
const double _escalaMaximaBarra = 1.3;

/// Qué anuncia en cada vuelta una parte que viene de una plantilla. Las que crea el usuario no anuncian nada.
String _descripcionMisterios(FuenteMisterios fuente) => switch (fuente) {
      SinMisterios() => '',
      MisteriosDelDia() => 'En cada una de sus 5 vueltas se anuncia el misterio del día.',
      GrupoMisterios(:final tipo) => 'En cada una de sus 5 vueltas se anuncia un misterio ${tipo.singular.toLowerCase()}.',
      MeditacionesPropias(:final textos) =>
        textos.length == 1 ? 'Tiene 1 meditación: se reza una vez.' : 'Tiene ${textos.length} meditaciones, una por vuelta.',
    };

/// Nombre, oraciones y repeticiones de una parte libre. Devuelve la parte editada o `null`; no guarda.
class EditorParteLibreScreen extends StatefulWidget {
  const EditorParteLibreScreen({super.key, required this.parte, this.nueva = false});

  final ParteLibre parte;

  /// La parte todavía no está en el rosario: se agrega solo si se guarda.
  final bool nueva;

  static Future<ParteLibre?> abrir(BuildContext context, ParteLibre parte, {bool nueva = false}) {
    return Navigator.of(context).push<ParteLibre>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditorParteLibreScreen(parte: parte, nueva: nueva),
    ));
  }

  @override
  State<EditorParteLibreScreen> createState() => _EditorParteLibreScreenState();
}

class _EditorParteLibreScreenState extends State<EditorParteLibreScreen> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre = TextEditingController(text: widget.parte.nombre);
  late ParteLibre _parte = widget.parte;

  /// Ya se guardó o se confirmó el descarte: se puede cerrar sin preguntar.
  bool _cerrando = false;

  /// La biblioteca o el detalle están abiertos: un segundo toque no abre otra pantalla.
  bool _eligiendo = false;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(_redibujar);
  }

  @override
  void dispose() {
    _nombre
      ..removeListener(_redibujar)
      ..dispose();
    super.dispose();
  }

  void _redibujar() => setState(() {});

  ParteLibre get _resultado => _parte.copyWith(nombre: _nombre.text.trim());

  bool get _hayCambios => jsonEncode(_resultado.toJson()) != jsonEncode(widget.parte.toJson());

  void _guardar() {
    if (_cerrando) return;
    if (!_formulario.currentState!.validate()) return;
    _cerrando = true;
    Navigator.of(context).pop(_resultado);
  }

  Future<void> _unaPantalla(Future<void> Function() abrir) async {
    if (_eligiendo) return;
    _eligiendo = true;
    try {
      await abrir();
    } finally {
      _eligiendo = false;
    }
  }

  Future<void> _agregarOracion() => _unaPantalla(() async {
        final biblioteca = context.read<BibliotecaService>();
        final oracion = await MisOracionesScreen.elegirOracion(context);
        if (oracion == null || !mounted) return;
        setState(() => _parte = agregarElemento(_parte, ElementoParte(id: biblioteca.nuevoId(), oracionId: oracion.id)));
      });

  Future<void> _ver(String oracionId) => _unaPantalla(
        () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OracionDetalleScreen(oracionId: oracionId))),
      );

  void _alElegir(int i, _AccionOracion accion) {
    final elemento = _parte.elementos[i];
    switch (accion) {
      case _AccionOracion.ver:
        _ver(elemento.oracionId);
      case _AccionOracion.subir:
        setState(() => _parte = moverElemento(_parte, i, i - 1));
      case _AccionOracion.bajar:
        setState(() => _parte = moverElemento(_parte, i, i + 1));
      case _AccionOracion.quitar:
        setState(() => _parte = quitarElemento(_parte, elemento.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final oraciones = context.watch<BibliotecaService>().mapaOraciones;
    final elementos = _parte.elementos;
    final misterios = _parte.misterios;
    final apoyo = AppTheme.resumen(context);

    return PopScope<ParteLibre>(
      canPop: _cerrando || !_hayCambios,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navegador = Navigator.of(context);
        final descartar = await confirmarDescarte(context);
        if (!mounted || !descartar) return;
        _cerrando = true;
        navegador.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Cerrar', onPressed: () => Navigator.maybePop(context)),
          title: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _escalaMaximaBarra,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(widget.nueva ? 'Agregar oraciones' : 'Editar oraciones'),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _escalaMaximaBarra,
                  child: FilledButton(onPressed: _guardar, child: const EtiquetaBoton('Guardar')),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formulario,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.margenFormulario, vertical: AppTokens.espacioM),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nombre,
                        maxLength: LimitesBiblioteca.nombre,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de la parte',
                          hintText: 'Por ejemplo: Oraciones iniciales',
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe un nombre' : null,
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Oraciones'),
                      if (elementos.isEmpty) Text('Todavía no hay oraciones en esta parte.', style: apoyo),
                      for (var i = 0; i < elementos.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppTokens.espacioM),
                        _TarjetaElemento(
                          key: ValueKey('elemento-${elementos[i].id}'),
                          titulo: oraciones[elementos[i].oracionId]?.titulo ?? 'Oración no disponible',
                          existe: oraciones.containsKey(elementos[i].oracionId),
                          veces: elementos[i].veces,
                          puedeSubir: i > 0,
                          puedeBajar: i < elementos.length - 1,
                          onVeces: (veces) => setState(() => _parte = cambiarVeces(_parte, elementos[i].id, veces)),
                          onAccion: (accion) => _alElegir(i, accion),
                        ),
                      ],
                      const SizedBox(height: AppTokens.espacioM),
                      if (elementos.length < LimitesBiblioteca.elementos)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: _agregarOracion,
                            icon: const Icon(Icons.add),
                            label: const EtiquetaBoton('Agregar oración'),
                          ),
                        )
                      else
                        Text('Llegaste al máximo de ${LimitesBiblioteca.elementos} oraciones.', style: apoyo),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Repetir la parte'),
                      if (misterios is SinMisterios) ...[
                        Text('Cuántas veces se reza la parte completa, una tras otra.', style: apoyo),
                        const SizedBox(height: AppTokens.espacioS),
                        SelectorNumero(
                          key: const ValueKey('repetir'),
                          valor: misterios.vueltas,
                          minimo: 1,
                          maximo: LimitesBiblioteca.vueltas,
                          etiqueta: 'Veces que se repite la parte',
                          onCambio: (vueltas) => setState(() => _parte = cambiarVueltas(_parte, vueltas)),
                        ),
                      ] else
                        Text(_descripcionMisterios(misterios), style: apoyo),
                    ],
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

/// Una oración de la parte: su nombre, cuántas veces seguidas se reza y su menú.
class _TarjetaElemento extends StatelessWidget {
  const _TarjetaElemento({
    super.key,
    required this.titulo,
    required this.existe,
    required this.veces,
    required this.puedeSubir,
    required this.puedeBajar,
    required this.onVeces,
    required this.onAccion,
  });

  final String titulo;
  final bool existe;
  final int veces;
  final bool puedeSubir;
  final bool puedeBajar;
  final ValueChanged<int> onVeces;
  final ValueChanged<_AccionOracion> onAccion;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(titulo, style: AppTheme.tituloTarjeta(context))),
                PopupMenuButton<_AccionOracion>(
                  tooltip: 'Opciones de $titulo',
                  onSelected: onAccion,
                  itemBuilder: (_) => [
                    if (existe) const PopupMenuItem(value: _AccionOracion.ver, child: Text('Ver')),
                    if (puedeSubir) const PopupMenuItem(value: _AccionOracion.subir, child: Text('Mover arriba')),
                    if (puedeBajar) const PopupMenuItem(value: _AccionOracion.bajar, child: Text('Mover abajo')),
                    const PopupMenuItem(value: _AccionOracion.quitar, child: Text('Quitar')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('Veces seguidas', style: AppTheme.resumen(context)),
            SelectorNumero(
              valor: veces,
              minimo: 1,
              maximo: LimitesBiblioteca.veces,
              etiqueta: 'Veces de $titulo',
              onCambio: onVeces,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Ver que pasan**

Run: `flutter test test/screens/editor_parte_libre_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`

```bash
git add lib/screens/editor_parte_libre_screen.dart test/screens/editor_parte_libre_screen_test.dart
git commit -m "feat: editor de una parte libre con veces, orden y repeticiones" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R7: Constructor de tarjetas con camino de cuentas

**Files:**
- Modify (reescribir): `lib/screens/constructor_rosario_screen.dart`, `lib/widgets/camino_cuentas.dart`
- Delete: `lib/screens/editor_parte_screen.dart`, `test/screens/editor_parte_screen_test.dart`
- Modify (reescribir): `test/screens/constructor_rosario_screen_test.dart`
- Modify: `test/screens/mis_rosarios_screen_test.dart`, `test/constructor_completo_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes: `EditorBloqueScreen.abrir` (R5), `EditorParteLibreScreen.abrir` (R6); `resumenParte`, `insertarDespues`, `moverParte`, `agregarParte`, `reemplazarParte`, `quitarParte`, `motivoParaNoRezar` (R3); `BibliotecaService.copiarParte` (R1); `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `AppTokens.entreTarjetas`, `AppTokens.dentroDeTarjeta` (R4); `pedirNombre`, `EtiquetaBoton`.
- Produces:
  - `ConstructorRosarioScreen({required String rosarioId})` y `void rezarRosario(BuildContext, Rosario)` (mismas firmas).
  - `EnlaceCuentas()` en `lib/widgets/camino_cuentas.dart` (decorativo). `TramoCamino` desaparece.
  - Textos y etiquetas: tarjeta con título y `semanticsLabel` "Parte N de M: {nombre}"; botón "Editar" con etiqueta semántica "Editar {nombre}"; menú con tooltip "Opciones de {nombre}" ("Mover arriba", "Mover abajo", "Duplicar", "Eliminar"); "Agregar misterios", "Agregar oraciones"; "Llegaste al máximo de 30 partes. Para agregar otra, elimina alguna."; título con etiqueta semántica "{nombre}. Cambiar nombre"; "Rezar", "Crear mi versión"; aviso "Se eliminó \"{nombre}\"" con "Deshacer".

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con las secciones 5.2, 5.5 y 6 del diseño. Revisar: tarjetas con el mismo borde y sombra, 24 entre tarjetas y 16 dentro, "Rezar" como única acción principal, el camino de cuentas como sello discreto. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas del constructor**

Reemplazar `test/screens/constructor_rosario_screen_test.dart` completo. Cada prueba del constructor y del editor de parte anteriores queda cubierta (tabla del Step 7).

```dart
import 'package:app_resar_rosario/data/plantillas_rosario.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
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
      expect(find.bySemanticsLabel(RegExp('Parte 1 de 2: Inicio')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Parte 2 de 2: Final')), findsOneWidget);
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

  testWidgets('el aviso de Deshacer desaparece solo', (tester) async {
    final r = await conDosPartes();
    await mostrar(tester, r.id);
    await tocar(tester, find.byTooltip('Opciones de Inicio'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('Deshacer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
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

  testWidgets('una plantilla también se ve de solo lectura', (tester) async {
    await mostrar(tester, plantillasRosario.first.rosario.id);
    expect(find.text('Decenas'), findsOneWidget);
    expect(find.text('Padre Eterno, Por su dolorosa Pasión (10 veces) · Se repite 5 veces'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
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
}
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/constructor_rosario_screen_test.dart`
Expected: FAIL (no existen `EnlaceCuentas`, "Agregar misterios" ni las tarjetas).

- [ ] **Step 4: Reescribir el camino de cuentas**

Reemplazar `lib/widgets/camino_cuentas.dart` completo:

```dart
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';

/// Une dos tarjetas del constructor con un tramo de hilo y una cuenta pequeña, a la altura del asa de arrastre.
/// Es decorativo: el lector de pantalla no lo anuncia.
class EnlaceCuentas extends StatelessWidget {
  const EnlaceCuentas({super.key});

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    return ExcludeSemantics(
      child: SizedBox(
        height: AppTokens.entreTarjetas,
        width: double.infinity,
        child: CustomPaint(
          painter: _PintorEnlace(
            hilo: Theme.of(context).colorScheme.outlineVariant,
            relleno: secciones.cuenta,
            borde: secciones.bordeCuenta,
          ),
        ),
      ),
    );
  }
}

class _PintorEnlace extends CustomPainter {
  const _PintorEnlace({required this.hilo, required this.relleno, required this.borde});

  /// El centro del asa de arrastre de cada tarjeta.
  static const double _x = AppTokens.dentroDeTarjeta + AppTokens.botonNormal / 2;
  static const double _radio = 4;

  final Color hilo;
  final Color relleno;
  final Color borde;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = hilo
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(_x, 0), Offset(_x, size.height), linea);
    final centro = Offset(_x, size.height / 2);
    canvas.drawCircle(centro, _radio, Paint()..color = relleno);
    canvas.drawCircle(
      centro,
      _radio,
      Paint()
        ..color = borde
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PintorEnlace old) => old.hilo != hilo || old.relleno != relleno || old.borde != borde;
}
```

- [ ] **Step 5: Reescribir el constructor**

Reemplazar `lib/screens/constructor_rosario_screen.dart` completo:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/camino_cuentas.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import 'editor_bloque_screen.dart';
import 'editor_parte_libre_screen.dart';

/// Empieza a rezar [rosario] y regresa a la pantalla principal, que muestra el rezo.
void rezarRosario(BuildContext context, Rosario rosario) {
  final oraciones = context.read<BibliotecaService>().mapaOraciones;
  context.read<RosarioSession>().comenzar(rosario: rosario, oraciones: oraciones);
  Navigator.of(context).popUntil((ruta) => ruta.isFirst);
}

enum _AccionParte { subir, bajar, duplicar, eliminar }

/// Un rosario como tarjetas en orden, unidas por un camino de cuentas. Los protegidos se ven sin poder editarse.
class ConstructorRosarioScreen extends StatefulWidget {
  const ConstructorRosarioScreen({super.key, required this.rosarioId});

  final String rosarioId;

  @override
  State<ConstructorRosarioScreen> createState() => _ConstructorRosarioScreenState();
}

class _ConstructorRosarioScreenState extends State<ConstructorRosarioScreen> {
  /// Hay un editor, un diálogo o un guardado en curso: un segundo toque no lo repite.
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

  /// El rosario tal como está guardado ahora: mientras un editor estuvo abierto pudo cambiar (por ejemplo, con
  /// "Deshacer").
  Rosario? _actual() => context.read<BibliotecaService>().rosarioPorId(widget.rosarioId);

  /// Guarda el cambio. Con [aviso], ofrece deshacerlo.
  Future<void> _aplicar(Rosario anterior, Rosario nuevo, {String? aviso}) async {
    final biblioteca = context.read<BibliotecaService>();
    final mensajero = ScaffoldMessenger.of(context);
    await biblioteca.guardarRosario(nuevo);
    if (aviso == null || !mounted) return;
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: Text(aviso),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => biblioteca.guardarRosario(anterior)),
      ));
  }

  Future<void> _renombrar() => _unaVez(() async {
        final inicial = _actual()?.nombre ?? '';
        final nombre = await pedirNombre(context, titulo: 'Nombre del rosario', inicial: inicial);
        if (nombre == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(actual, actual.copyWith(nombre: nombre));
      });

  /// Abre el editor de una parte nueva; la parte se agrega solo si se guarda.
  Future<void> _agregar(Future<ParteRosario?> Function(BibliotecaService biblioteca) abrirEditor) => _unaVez(() async {
        final parte = await abrirEditor(context.read<BibliotecaService>());
        if (parte == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(actual, agregarParte(actual, parte));
      });

  Future<void> _agregarMisterios() => _agregar(
        (biblioteca) => EditorBloqueScreen.abrir(context, BloqueMisterios(id: biblioteca.nuevoId()), nuevo: true),
      );

  Future<void> _agregarOraciones() => _agregar(
        (biblioteca) => EditorParteLibreScreen.abrir(
          context,
          ParteLibre(id: biblioteca.nuevoId(), nombre: '', elementos: const [], misterios: const SinMisterios()),
          nueva: true,
        ),
      );

  Future<void> _editar(ParteRosario parte) => _unaVez(() async {
        final ParteRosario? editada = switch (parte) {
          BloqueMisterios() => await EditorBloqueScreen.abrir(context, parte),
          ParteLibre() => await EditorParteLibreScreen.abrir(context, parte),
        };
        if (editada == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(actual, reemplazarParte(actual, editada));
      });

  void _alElegir(Rosario r, int i, _AccionParte accion) {
    final parte = r.partes[i];
    switch (accion) {
      case _AccionParte.subir:
        _aplicar(r, moverParte(r, i, i - 1));
      case _AccionParte.bajar:
        _aplicar(r, moverParte(r, i, i + 1));
      case _AccionParte.duplicar:
        _aplicar(r, insertarDespues(r, parte.id, context.read<BibliotecaService>().copiarParte(parte)));
      case _AccionParte.eliminar:
        _aplicar(r, quitarParte(r, parte.id), aviso: 'Se eliminó "${parte.nombre}"');
    }
  }

  Future<void> _crearMiVersion(Rosario r) => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final navegador = Navigator.of(context);
        final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: r.nombre, accion: 'Crear');
        if (nombre == null || !mounted) return;
        final copia = await biblioteca.crearRosario(nombre, base: r);
        if (!mounted) return;
        navegador.pushReplacement(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: copia.id)));
      });

  /// Con [motivo], el botón está desactivado y al tocarlo un tooltip dice por qué (aunque el aviso de la lista
  /// haya quedado fuera de la pantalla).
  Widget _botonRezar(BuildContext context, Rosario rosario, String? motivo) {
    final boton = FilledButton(
      onPressed: motivo == null ? () => rezarRosario(context, rosario) : null,
      child: const EtiquetaBoton('Rezar'),
    );
    if (motivo == null) return boton;
    return Tooltip(message: motivo, triggerMode: TooltipTriggerMode.tap, child: boton);
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final rosario = biblioteca.rosarioPorId(widget.rosarioId);
    if (rosario == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.espacioL),
            child: Text(
              'Este rosario ya no existe.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      );
    }
    final editable = !rosario.esProtegido;
    final oraciones = biblioteca.mapaOraciones;
    final motivo = motivoParaNoRezar(rosario, oraciones);
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final partes = rosario.partes;
    final lleno = partes.length >= LimitesBiblioteca.partes;
    final relleno = EdgeInsets.fromLTRB(
      AppTokens.espacioM + margen,
      AppTokens.espacioM,
      AppTokens.espacioM + margen,
      AppTokens.entreTarjetas + MediaQuery.paddingOf(context).bottom,
    );

    // Cada tarjeta, menos la primera, cuelga de la anterior por un tramo del camino.
    Widget tarjeta(int i) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (i > 0) const EnlaceCuentas(),
            _TarjetaParte(
              parte: partes[i],
              indice: i,
              total: partes.length,
              resumen: resumenParte(partes[i], oraciones),
              editable: editable,
              puedeDuplicar: !lleno,
              onEditar: () => _editar(partes[i]),
              onAccion: (accion) => _alElegir(rosario, i, accion),
            ),
          ],
        );

    final aviso = motivo == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.espacioM),
            child: Text(motivo, textAlign: TextAlign.center, style: AppTheme.resumen(context)),
          );

    return Scaffold(
      appBar: AppBar(
        title: editable ? _TituloEditable(nombre: rosario.nombre, onTap: _renombrar) : Text(rosario.nombre),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.espacioM + margen,
            AppTokens.espacioS,
            AppTokens.espacioM + margen,
            AppTokens.espacioS,
          ),
          // Una sola fila: con letra grande y poca altura, dos filas dejarían sin lugar a la lista.
          child: Row(
            children: [
              if (!editable) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _crearMiVersion(rosario),
                    child: const EtiquetaBoton('Crear mi versión'),
                  ),
                ),
                const SizedBox(width: AppTokens.espacioS),
              ],
              Expanded(child: _botonRezar(context, rosario, motivo)),
            ],
          ),
        ),
      ),
      body: editable
          ? ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: relleno,
              header: aviso,
              footer: _Agregar(lleno: lleno, onMisterios: _agregarMisterios, onOraciones: _agregarOraciones),
              itemCount: partes.length,
              onReorderItem: (desde, hasta) => _aplicar(rosario, moverParte(rosario, desde, hasta)),
              // Mantener presionada la tarjeta la arrastra; el asa y el menú son las otras dos formas.
              itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                key: ValueKey(partes[i].id),
                index: i,
                child: tarjeta(i),
              ),
            )
          : ListView(
              padding: relleno,
              children: [
                if (aviso != null) aviso,
                for (var i = 0; i < partes.length; i++) tarjeta(i),
              ],
            ),
    );
  }
}

/// El nombre del rosario en la barra: tocarlo permite cambiarlo.
class _TituloEditable extends StatelessWidget {
  const _TituloEditable({required this.nombre, required this.onTap});

  final String nombre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: '$nombre. Cambiar nombre',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radioS),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.botonNormal),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: AppTokens.espacioS),
              const Icon(Icons.edit_outlined, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una parte del rosario: su nombre, lo que reza en palabras y, si se puede editar, sus acciones.
class _TarjetaParte extends StatelessWidget {
  const _TarjetaParte({
    required this.parte,
    required this.indice,
    required this.total,
    required this.resumen,
    required this.editable,
    required this.puedeDuplicar,
    required this.onEditar,
    required this.onAccion,
  });

  final ParteRosario parte;
  final int indice;
  final int total;
  final String resumen;
  final bool editable;
  final bool puedeDuplicar;
  final VoidCallback onEditar;
  final ValueChanged<_AccionParte> onAccion;

  @override
  Widget build(BuildContext context) {
    final posicion = 'Parte ${indice + 1} de $total';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (editable)
                  ReorderableDragStartListener(
                    index: indice,
                    child: const ExcludeSemantics(
                      child: SizedBox.square(dimension: AppTokens.botonNormal, child: Icon(Icons.drag_indicator)),
                    ),
                  ),
                Expanded(
                  child: Text(parte.nombre, style: AppTheme.tituloTarjeta(context), semanticsLabel: '$posicion: ${parte.nombre}'),
                ),
                if (editable)
                  PopupMenuButton<_AccionParte>(
                    tooltip: 'Opciones de ${parte.nombre}',
                    onSelected: onAccion,
                    itemBuilder: (_) => [
                      if (indice > 0) const PopupMenuItem(value: _AccionParte.subir, child: Text('Mover arriba')),
                      if (indice < total - 1) const PopupMenuItem(value: _AccionParte.bajar, child: Text('Mover abajo')),
                      if (puedeDuplicar) const PopupMenuItem(value: _AccionParte.duplicar, child: Text('Duplicar')),
                      const PopupMenuItem(value: _AccionParte.eliminar, child: Text('Eliminar')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text(resumen, style: AppTheme.resumen(context)),
            if (editable) ...[
              const SizedBox(height: AppTokens.espacioS),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  container: true,
                  button: true,
                  label: 'Editar ${parte.nombre}',
                  onTap: onEditar,
                  excludeSemantics: true,
                  child: TextButton.icon(
                    onPressed: onEditar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const EtiquetaBoton('Editar'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Al final de la lista: agregar un bloque de misterios o una parte de oraciones.
class _Agregar extends StatelessWidget {
  const _Agregar({required this.lleno, required this.onMisterios, required this.onOraciones});

  final bool lleno;
  final VoidCallback onMisterios;
  final VoidCallback onOraciones;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.entreTarjetas),
      child: lleno
          ? Text(
              'Llegaste al máximo de ${LimitesBiblioteca.partes} partes. Para agregar otra, elimina alguna.',
              style: AppTheme.resumen(context),
            )
          : Wrap(
              spacing: AppTokens.espacioS,
              runSpacing: AppTokens.espacioS,
              children: [
                OutlinedButton.icon(onPressed: onMisterios, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar misterios')),
                OutlinedButton.icon(onPressed: onOraciones, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar oraciones')),
              ],
            ),
    );
  }
}
```

Nota: en el tradicional y las plantillas el ícono del lápiz no aparece (`_TituloEditable` solo es editable), y la prueba "solo lectura" lo comprueba con `find.byIcon(Icons.edit_outlined)`.

- [ ] **Step 6: Quitar el editor anterior**

Run: `git rm lib/screens/editor_parte_screen.dart test/screens/editor_parte_screen_test.dart`

- [ ] **Step 7: Confirmar que nada de lo que se verificaba se perdió**

Constructor anterior → dónde queda:

| Prueba anterior | Dónde queda ahora |
|---|---|
| un rosario vacío explica qué falta y no deja rezar | constructor, grupo "el motivo de no rezar" |
| agregar una parte la guarda y la deja abierta | constructor: "Agregar oraciones crea la parte solo al guardar" |
| abrir una parte muestra sus oraciones y sus veces | constructor: "cada parte es una tarjeta…" (el resumen dice las veces) |
| mover una oración con el menú cambia el orden | editor de parte libre: "mover una oración con el menú" |
| cambiar las veces de una oración | editor de parte libre: "cambiar las veces de una oración" y "las veces van de 1 a 99" |
| quitar una oración se puede deshacer | editor de parte libre: "quitar una oración y descartar deja la parte como estaba" |
| el aviso de Deshacer desaparece solo | constructor (al eliminar una parte) |
| el Rosario tradicional es de solo lectura | constructor: "el Rosario tradicional se ve en tarjetas de solo lectura" y "una plantilla también…" |
| Rezar comienza ese rosario | constructor (igual) |
| Ver abre el detalle de la oración | editor de parte libre: "Ver abre el detalle…" |
| Editar abre el formulario de una oración propia | editor de parte libre: "…desde ahí se edita una oración propia" |
| una oración de la app no ofrece Editar | `mis_oraciones_screen_test`: "una oración de la app se comparte y se copia, y no se edita" |
| un rosario que no existe muestra un aviso | constructor (igual) |
| el título de la parte anuncia su posición | constructor: "el lector de pantalla anuncia la posición de cada tarjeta" |
| eliminar una parte se puede deshacer | constructor (por el menú) |
| duplicar una parte pone la copia justo después | constructor (por el menú, también con un bloque) |
| mover una parte hacia abajo cambia el orden | constructor: "mover una parte con el menú" |
| Editar parte guarda las vueltas | constructor: "Editar de una parte libre…" y editor: "repetir la parte de 1 a 20 veces" |
| arrastrar el asa de una parte la cambia de lugar | constructor (igual), más "mantener presionada…" y "el asa mide 48 dp" |
| las tres del grupo "el motivo de no rezar" | constructor (iguales), más "con varios bloques largos…" |

Editor de parte anterior → dónde queda:

| Prueba anterior | Dónde queda ahora |
|---|---|
| sin misterios se eligen las vueltas | editor de parte libre: "repetir la parte de 1 a 20 veces" y "no se repite más de 20 veces" |
| misterios del día deja 5 vueltas fijas | editor de bloque: "Los del día…" (un bloque siempre tiene 5) |
| un grupo fijo se puede elegir | editor de bloque: "Un grupo fijo deja elegir el grupo" |
| mis meditaciones usa un renglón por vuelta | editor de bloque: "Mis meditaciones pide un texto para cada uno de los 5 misterios" |
| mis meditaciones vacías no se guardan | editor de bloque (misma prueba: 5 avisos y nada devuelto) |
| más de 20 meditaciones no se guardan | ya no aplica por diseño: un bloque tiene exactamente 5 (R1: "las meditaciones de un bloque son exactamente 5") |
| la parte necesita un nombre | editor de parte libre (igual) |
| cerrar con cambios pregunta antes de descartar | los dos editores |
| un doble toque en Guardar no cierra la pantalla de abajo | los dos editores |

- [ ] **Step 8: Poner al día Mis rosarios, el recorrido de punta a punta y los recorridos de la matriz**

`test/screens/mis_rosarios_screen_test.dart`: en 'crear un rosario en blanco abre el constructor', cambiar `expect(find.text('Agregar parte'), findsOneWidget);` por `expect(find.text('Agregar misterios'), findsOneWidget);`.

`test/constructor_completo_test.dart`: en la primera prueba, reemplazar desde la línea `await tocar(tester, find.text('Agregar parte'));` hasta la línea `expect(find.text('Inicio · 1 de 1'), findsOneWidget);` inclusive por:

```dart
    await tocar(tester, find.text('Agregar oraciones'));
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await tester.enterText(find.byType(TextField).first, 'gloria');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Gloria'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.text('Rezar'));

    expect(find.text('Inicio · 1 de 1'), findsOneWidget);
```

`test/support/recorridos_app.dart`: reemplazar el `Recorrido('mis rosarios y constructor', …)` completo por:

```dart
  Recorrido('mis rosarios y constructor', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis rosarios');
    await revisar('mis rosarios');
    await tocar(tester, find.text('Rosario tradicional'));
    await revisar('tradicional de solo lectura');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Crear rosario'));
    await revisar('opciones de rosario nuevo');
    await tocar(tester, find.text('Empezar en blanco'));
    await revisar('nombre del rosario');
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Crear'));
    await revisar('constructor vacío');
    // Con letra muy grande el aviso de arriba ocupa la pantalla y los botones de abajo quedan sin construir.
    await tester.scrollUntilVisible(find.text('Agregar oraciones'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar oraciones'));
    await revisar('parte nueva');
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await revisar('elegir oración');
    await _tocarOracion(tester, 'ave maria', 'Ave María');
    await revisar('parte con una oración');
    await tocar(tester, find.byTooltip('Opciones de Ave María'));
    await revisar('menú de la oración');
    Navigator.of(tester.element(find.text('Quitar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar'));
    await revisar('constructor con una parte');
    await tester.scrollUntilVisible(find.text('Agregar misterios'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar misterios'));
    await revisar('misterios nuevos');
    await tocar(tester, find.text('Un grupo fijo'));
    await revisar('misterios de un grupo fijo');
    await tocar(tester, find.text('Mis meditaciones'));
    await revisar('misterios con meditaciones');
    await tocar(tester, find.text('Los del día'));
    await tocar(tester, find.text('Guardar'));
    await revisar('constructor con misterios');
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de Misterios del día'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await revisar('menú de la parte');
    Navigator.of(tester.element(find.text('Eliminar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Rezar'));
    await revisar('rezo del rosario propio');
  }),
```

- [ ] **Step 9: Ver que pasan**

Run: `flutter test test/screens/constructor_rosario_screen_test.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart`
Expected: `All tests passed!`

Run: `flutter test test/accesibilidad/ test/responsivo_test.dart`
Expected: `All tests passed!`. Si algo falla, se corrige la causa en el código, nunca la prueba: contraste con el par correcto del `ColorScheme` (`onX` sobre `X`); desborde en una `Row` con `Expanded` o `Flexible`; etiqueta partida con `EtiquetaBoton`; toque sin etiqueta con su tooltip o etiqueta semántica. Si un recorrido supone algo falso de la app, corregir el recorrido y explicarlo en el reporte (regla 13 del índice).

- [ ] **Step 10: Suite completa y guardar**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

```bash
git add lib/screens/constructor_rosario_screen.dart lib/widgets/camino_cuentas.dart test/screens/constructor_rosario_screen_test.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart test/support/recorridos_app.dart
git commit -m "feat: constructor de tarjetas con camino de cuentas y editores por tipo de parte" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

(El `git rm` del Step 6 ya dejó preparados los dos archivos borrados para este commit.)

---

### Task R8: Crear un rosario con la pregunta del anuncio y Mis rosarios pulido

**Files:**
- Create: `lib/widgets/preguntar_anuncio.dart`
- Modify (reescribir): `lib/screens/mis_rosarios_screen.dart`, `test/screens/mis_rosarios_screen_test.dart`
- Modify: `test/constructor_completo_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes: `BibliotecaService.crearRosarioEnBlanco` (R3), `crearRosario`, `duplicarRosario`, `eliminarRosario`; `rezarRosario`, `ConstructorRosarioScreen` (R7); `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `AppTokens.entreTarjetas`, `AppTokens.dentroDeTarjeta`, `TituloSeccion` (R4); `pedirNombre`, `motivoParaNoRezar`, `construirPasos`.
- Produces:
  - `Future<bool?> preguntarAnuncioDelDia(BuildContext)`: `true` (Sí), `false` (No) o `null` (Cancelar o fuera del diálogo). Título "¿Quieres que se anuncien los misterios del día?".
  - Mis rosarios: hoja "Empezar en blanco" / "Partir de una plantilla o del tradicional" con aclaraciones; en blanco el diálogo del nombre dice "Siguiente"; cada tarjeta con "Rezar" tonal y, en los propios, menú "Opciones de {nombre}" ("Duplicar", "Eliminar"); resumen "N partes, M pasos" igual que hoy.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con las secciones 5.1 y 6 del diseño: una sola acción principal ("Crear rosario"), tarjetas con el mismo estilo, textos con verbos claros. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas**

Reemplazar `test/screens/mis_rosarios_screen_test.dart` completo:

```dart
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/constructor_rosario_screen.dart';
import 'package:app_resar_rosario/screens/mis_rosarios_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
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

  Future<void> mostrar(WidgetTester tester) async {
    await tester.pumpWidget(envolver(
      const MisRosariosScreen(),
      preferencias: await preferenciasDePrueba(),
      biblioteca: biblioteca,
      sesion: sesion,
    ));
    await tester.pumpAndSettle();
  }

  Future<void> hastaLaPregunta(WidgetTester tester, String nombre) async {
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), nombre);
    await tocar(tester, find.text('Siguiente'));
  }

  testWidgets('el Rosario tradicional siempre está y se puede rezar', (tester) async {
    await mostrar(tester);
    expect(find.text('Rosario tradicional'), findsOneWidget);
    expect(find.text('3 partes, 93 pasos'), findsOneWidget);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.byTooltip('Opciones de Rosario tradicional'), findsNothing);
    await tester.tap(find.text('Rezar').first);
    await tester.pumpAndSettle();
    expect(sesion.pasos, hasLength(93));
  });

  testWidgets('crear en blanco pide el nombre y si se anuncian los misterios del día', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    expect(find.text('¿Quieres que se anuncien los misterios del día?'), findsOneWidget);
    await tocar(tester, find.text('Sí'));
    final creado = biblioteca.rosariosPropios.single;
    expect(creado.nombre, 'De mi familia');
    final bloque = creado.partes.single as BloqueMisterios;
    expect(bloque.anuncio, isA<AnuncioDelDia>());
    expect(bloque.avesMarias, 10);
    expect(bloque.jaculatorias, isEmpty);
    expect(find.byType(ConstructorRosarioScreen), findsOneWidget);
    expect(find.text('Misterios del día'), findsOneWidget);
    expect(find.text('Agregar misterios'), findsOneWidget);
  });

  testWidgets('con No el bloque no anuncia nada', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'Sin anuncio');
    await tocar(tester, find.text('No'));
    expect((biblioteca.rosariosPropios.single.partes.single as BloqueMisterios).anuncio, isA<SinAnuncio>());
    expect(find.text('Misterios'), findsOneWidget);
  });

  testWidgets('la pregunta no trae ninguna respuesta marcada', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    final dialogo = find.byType(AlertDialog);
    expect(find.descendant(of: dialogo, matching: find.byType(FilledButton)), findsNothing);
    expect(find.descendant(of: dialogo, matching: find.widgetWithText(OutlinedButton, 'Sí')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.widgetWithText(OutlinedButton, 'No')), findsOneWidget);
  });

  testWidgets('cancelar en cualquier paso no crea nada', (tester) async {
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tester.tapAt(const Offset(10, 10)); // fuera de la hoja
    await tester.pumpAndSettle();
    expect(find.text('Empezar en blanco'), findsNothing);

    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tocar(tester, find.text('Cancelar'));

    await hastaLaPregunta(tester, 'De mi familia');
    await tocar(tester, find.text('Cancelar'));

    expect(biblioteca.rosariosPropios, isEmpty);
    expect(find.byType(ConstructorRosarioScreen), findsNothing);
  });

  testWidgets('un rosario creado en blanco se reza completo', (tester) async {
    await mostrar(tester);
    await hastaLaPregunta(tester, 'De mi familia');
    await tocar(tester, find.text('Sí'));
    await tester.tap(find.text('Rezar'));
    await tester.pumpAndSettle();
    expect(sesion.pasos, hasLength(65));
    expect(sesion.pasos.first.esAnuncioDeMisterio, isTrue);
  });

  testWidgets('crear desde el tradicional hace una copia editable', (tester) async {
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Partir de una plantilla o del tradicional'));
    await tocar(tester, find.text('Rosario tradicional').last);
    await tester.enterText(find.byType(TextField), 'Mi versión');
    await tocar(tester, find.text('Crear'));
    expect(biblioteca.rosariosPropios.single.partes, hasLength(3));
  });

  testWidgets('partir de una plantilla no ofrece los rosarios propios', (tester) async {
    await biblioteca.crearRosario('Solo mío');
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Partir de una plantilla o del tradicional'));
    expect(find.descendant(of: find.byType(SimpleDialog), matching: find.text('Solo mío')), findsNothing);
    expect(find.descendant(of: find.byType(SimpleDialog), matching: find.text('Rosario tradicional')), findsOneWidget);
  });

  testWidgets('duplicar y eliminar un rosario propio desde su menú', (tester) async {
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    await tester.scrollUntilVisible(find.byTooltip('Opciones de Mío'), 300, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.byTooltip('Opciones de Mío'));
    await tocar(tester, find.text('Duplicar'));
    expect(biblioteca.rosariosPropios.map((r) => r.nombre), ['Mío', 'Mío (copia)']);

    await tocar(tester, find.byTooltip('Opciones de Mío'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('Eliminar rosario'), findsOneWidget);
    await tocar(tester, find.widgetWithText(FilledButton, 'Eliminar'));
    expect(biblioteca.rosariosPropios.map((r) => r.nombre), ['Mío (copia)']);
  });

  testWidgets('avisa si los datos se recuperaron de un respaldo', (tester) async {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true)));
    await biblioteca.cargar();
    await mostrar(tester);
    expect(find.textContaining('dañados'), findsOneWidget);
    expect(find.textContaining('Revisa tus rosarios'), findsOneWidget);
  });

  testWidgets('avisa si no se pudo guardar', (tester) async {
    final almacen = AlmacenEnMemoria()..fallarAlGuardar = true;
    biblioteca = BibliotecaService(almacen: almacen);
    await biblioteca.crearRosario('Mío');
    await mostrar(tester);
    expect(find.textContaining('No se pudieron guardar'), findsOneWidget);
  });
}
```

En `test/constructor_completo_test.dart`, reemplazar la primera prueba completa por:

```dart
  testWidgets('crear un rosario en blanco, rezarlo completo y encontrarlo igual al reabrir la app', (tester) async {
    final almacen = AlmacenEnMemoria();
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Mis rosarios'));
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    expect(find.text('¿Quieres que se anuncien los misterios del día?'), findsOneWidget);
    await tocar(tester, find.text('Sí'));
    expect(find.text('Misterios del día'), findsOneWidget);
    await tocar(tester, find.text('Rezar'));

    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(65));
    expect(find.text('Misterios Gozosos · 1 de 5'), findsOneWidget);
    expect(find.text('1.º Misterio Gozoso'), findsOneWidget);
    for (var paso = 0; paso < 65; paso++) {
      await tester.tap(find.text(paso == 64 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);

    // La app se vuelve a abrir con los mismos datos guardados.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    await tester.scrollUntilVisible(find.text('De mi familia'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('1 parte, 65 pasos'), findsOneWidget);
  });
```

En `test/support/recorridos_app.dart`, dentro de `Recorrido('mis rosarios y constructor', …)`, reemplazar las dos líneas

```dart
    await tocar(tester, find.text('Crear'));
    await revisar('constructor vacío');
```

por

```dart
    await tocar(tester, find.text('Siguiente'));
    await revisar('¿se anuncian los misterios del día?');
    await tocar(tester, find.text('No'));
    await revisar('constructor con un bloque');
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart`
Expected: FAIL (no hay "Siguiente" ni pregunta, y "Duplicar" no está en un menú).

- [ ] **Step 4: Implementar la pregunta**

`lib/widgets/preguntar_anuncio.dart`:

```dart
import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Pregunta si un rosario nuevo anuncia los misterios del día. "Sí" y "No" se ven iguales: ninguna respuesta viene
/// marcada. Devuelve `true` (sí), `false` (no) o `null` si la persona cancela.
Future<bool?> preguntarAnuncioDelDia(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      scrollable: true,
      title: const Text('¿Quieres que se anuncien los misterios del día?'),
      content: const Text('Al empezar cada misterio, la app dice cuál toca según el día. Después puedes cambiarlo con «Editar».'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Cancelar')),
        OutlinedButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('No')),
        OutlinedButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Sí')),
      ],
    ),
  );
}
```

- [ ] **Step 5: Reescribir Mis rosarios**

Reemplazar `lib/screens/mis_rosarios_screen.dart` completo:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import '../widgets/preguntar_anuncio.dart';
import '../widgets/titulo_seccion.dart';
import 'constructor_rosario_screen.dart';

enum _AccionRosario { duplicar, eliminar }

/// El tradicional, las plantillas y los rosarios propios.
class MisRosariosScreen extends StatefulWidget {
  const MisRosariosScreen({super.key});

  @override
  State<MisRosariosScreen> createState() => _MisRosariosScreenState();
}

class _MisRosariosScreenState extends State<MisRosariosScreen> {
  // Evita crear dos rosarios con un doble toque.
  bool _creando = false;

  Future<void> _crear() async {
    if (_creando) return;
    _creando = true;
    try {
      await _flujoCrear();
    } finally {
      _creando = false;
    }
  }

  /// Cancelar en cualquier paso no crea nada.
  Future<void> _flujoCrear() async {
    final biblioteca = context.read<BibliotecaService>();
    final navegador = Navigator.of(context);
    final desdeOtro = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('Empezar en blanco'),
                subtitle: const Text('Con 5 misterios listos para rezar'),
                onTap: () => Navigator.pop(hoja, false),
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Partir de una plantilla o del tradicional'),
                subtitle: const Text('Haz tu versión de un rosario que ya existe'),
                onTap: () => Navigator.pop(hoja, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (desdeOtro == null || !mounted) return;

    final Rosario creado;
    if (desdeOtro) {
      final base = await showDialog<Rosario>(
        context: context,
        builder: (dialogo) => SimpleDialog(
          title: const Text('Partir de'),
          children: [
            for (final r in [rosarioTradicional, ...biblioteca.plantillas])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogo, r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioS),
                  child: Text(r.nombre),
                ),
              ),
          ],
        ),
      );
      if (base == null || !mounted) return;
      final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: base.nombre, accion: 'Crear');
      if (nombre == null || !mounted) return;
      creado = await biblioteca.crearRosario(nombre, base: base);
    } else {
      final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', accion: 'Siguiente');
      if (nombre == null || !mounted) return;
      final anunciar = await preguntarAnuncioDelDia(context);
      if (anunciar == null || !mounted) return;
      creado = await biblioteca.crearRosarioEnBlanco(nombre, anunciarMisteriosDelDia: anunciar);
    }
    if (!mounted) return;
    navegador.push(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: creado.id)));
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final plantillas = biblioteca.plantillas;
    final propios = biblioteca.rosariosPropios;

    List<Widget> tarjetas(List<Rosario> rosarios) => [
          for (var i = 0; i < rosarios.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaRosario(key: ValueKey(rosarios[i].id), rosario: rosarios[i]),
          ],
        ];

    return Scaffold(
      appBar: AppBar(title: const Text('Mis rosarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crear,
        icon: const Icon(Icons.add),
        label: const EtiquetaBoton('Crear rosario'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (biblioteca.datosRecuperados)
            const _Aviso('Tus datos estaban dañados y se recuperó lo que fue posible. Revisa tus rosarios y tus oraciones.'),
          if (biblioteca.errorAlGuardar)
            const _Aviso('No se pudieron guardar tus últimos cambios. Revisa el espacio libre de tu teléfono y vuelve a intentarlo.'),
          _TarjetaRosario(rosario: rosarioTradicional),
          if (plantillas.isNotEmpty) ...[
            const SizedBox(height: AppTokens.entreTarjetas),
            const TituloSeccion('Plantillas'),
            ...tarjetas(plantillas),
          ],
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Mis rosarios'),
          if (propios.isEmpty)
            Text('Toca «Crear rosario» para armar el tuyo.', style: AppTheme.resumen(context))
          else
            ...tarjetas(propios),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      color: esquema.secondaryContainer,
      margin: const EdgeInsets.only(bottom: AppTokens.espacioM),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: esquema.onSecondaryContainer),
            const SizedBox(width: AppTokens.espacioS),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: esquema.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRosario extends StatefulWidget {
  const _TarjetaRosario({super.key, required this.rosario});

  final Rosario rosario;

  @override
  State<_TarjetaRosario> createState() => _TarjetaRosarioState();
}

class _TarjetaRosarioState extends State<_TarjetaRosario> {
  /// Evita abrir dos veces el constructor, duplicar dos veces o pedir dos veces el borrado con un doble toque.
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

  Future<void> _abrir() => _unaVez(() => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: widget.rosario.id)),
      ));

  Future<void> _eliminar() => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final confirmado = await showDialog<bool>(
          context: context,
          builder: (dialogo) => AlertDialog(
            scrollable: true,
            title: const Text('Eliminar rosario'),
            content: Text('¿Quieres eliminar "${widget.rosario.nombre}"?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Eliminar')),
            ],
          ),
        );
        if (!mounted || !(confirmado ?? false)) return;
        await biblioteca.eliminarRosario(widget.rosario.id);
      });

  void _alElegir(_AccionRosario accion) {
    switch (accion) {
      case _AccionRosario.duplicar:
        _unaVez(() => context.read<BibliotecaService>().duplicarRosario(widget.rosario.id));
      case _AccionRosario.eliminar:
        _eliminar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rosario = widget.rosario;
    final biblioteca = context.watch<BibliotecaService>();
    final esquema = Theme.of(context).colorScheme;
    final oraciones = biblioteca.mapaOraciones;
    final pasos = construirPasos(rosario: rosario, oraciones: oraciones).length;
    final partes = rosario.partes.length;
    final resumen = '${partes == 1 ? '1 parte' : '$partes partes'}, ${pasos == 1 ? '1 paso' : '$pasos pasos'}';
    final sePuedeRezar = motivoParaNoRezar(rosario, oraciones) == null;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: _abrir,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // El icono va en un círculo: distingue de un vistazo lo protegido de lo propio.
                  DecoratedBox(
                    decoration: BoxDecoration(color: esquema.primaryContainer, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.espacioS),
                      child: Icon(
                        rosario.esProtegido ? Icons.lock_outline : Icons.favorite_border,
                        color: esquema.onPrimaryContainer,
                        semanticLabel: rosario.esProtegido ? 'Protegido' : 'Propio',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.espacioM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rosario.nombre, style: AppTheme.tituloTarjeta(context)),
                        const SizedBox(height: AppTokens.espacioXS),
                        Text(resumen, style: AppTheme.resumen(context)),
                      ],
                    ),
                  ),
                  if (!rosario.esProtegido)
                    PopupMenuButton<_AccionRosario>(
                      tooltip: 'Opciones de ${rosario.nombre}',
                      onSelected: _alElegir,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: _AccionRosario.duplicar, child: Text('Duplicar')),
                        PopupMenuItem(value: _AccionRosario.eliminar, child: Text('Eliminar')),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.espacioM),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  onPressed: sePuedeRezar ? () => rezarRosario(context, rosario) : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const EtiquetaBoton('Rezar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart`
Expected: `All tests passed!`

Run: `flutter test test/accesibilidad/ test/responsivo_test.dart`
Expected: `All tests passed!`. Si falla, corregir la causa en el código como en la R7 (Step 9).

- [ ] **Step 7: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`

Run: `graphify update .`

```bash
git add lib/widgets/preguntar_anuncio.dart lib/screens/mis_rosarios_screen.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart test/support/recorridos_app.dart
git commit -m "feat: crear un rosario en blanco con 5 misterios y la pregunta del anuncio" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
