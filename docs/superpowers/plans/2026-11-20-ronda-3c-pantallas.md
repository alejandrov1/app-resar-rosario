# Ronda 3c — Parte 2: pantallas (C4–C7)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Índice y reglas:** `docs/superpowers/plans/2026-11-20-ronda-3c.md` (Global Constraints y las 17 reglas aprendidas valen para cada tarea). **Spec:** `docs/superpowers/specs/2026-11-20-ronda-3c-design.md`. Cada tarea con pantallas empieza invocando `frontend-design:frontend-design`.

---

### Task C4: Los misterios en su tarjeta y "Agregar otro misterio"

**Files:**
- Create: `lib/widgets/pedir_meditacion.dart`
- Modify: `lib/screens/constructor_rosario_screen.dart`
- Test: `test/screens/constructor_rosario_screen_test.dart`, `test/screens/mis_rosarios_screen_test.dart`, `test/constructor_completo_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes (C1): `puedeAgregarMisterio`, `agregarMisterio`, `nombresMisterios`, `BloqueMisterios.cantidad`, `LimitesBiblioteca.misterios`; `misterioDelDia(DateTime)` y `nombreDelDia(DateTime)` de `lib/logic/rosario_session.dart`; `RosarioSession.hoy`.
- Produces: `Future<String?> pedirMeditacion(BuildContext context, {required int numero})`. En el constructor: la lista numerada dentro de la tarjeta de cada conjunto, el aviso "Hoy, <día>: <grupo>" con "Los del día", el botón "Agregar otro misterio", el diálogo del límite ("Los misterios del día son 5." / "Los misterios <grupo> son 5." con "Cancelar" y "Cambiar el anuncio") y el pie con "Agregar misterios" solo cuando el rosario no tiene ningún conjunto.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con las secciones 6.1 y 6.3 del spec. Dirección: la lista va dentro de la misma tarjeta, debajo del resumen, en `bodyLarge` con el número en su propia columna ("1.", "2.", …); el aviso de hoy en `AppTheme.resumen`; "Agregar otro misterio" como `OutlinedButton.icon` (la acción principal de la pantalla sigue siendo "Rezar"); "Editar" queda al final de la tarjeta como hoy. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas del constructor**

En `test/screens/constructor_rosario_screen_test.dart`, agregar los imports `import 'package:app_resar_rosario/data/oraciones.dart';` y `import 'package:app_resar_rosario/models/prayer_models.dart';` (si no están), y al final de `main()`:

```dart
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
```

En `test/screens/mis_rosarios_screen_test.dart`, en la prueba que termina con `expect(find.text('Agregar misterios'), findsOneWidget);` (línea 66), cambiar esa línea por:

```dart
    expect(find.text('Agregar misterios'), findsNothing);
    expect(find.text('Agregar otro misterio'), findsOneWidget);
```

- [ ] **Step 3: Ajustar los recorridos que usaban "Agregar misterios" con un conjunto ya creado**

En `test/support/recorridos_app.dart`, dentro de `Recorrido('mis rosarios y constructor', …)`, reemplazar:

```dart
    await tester.scrollUntilVisible(find.text('Agregar misterios'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar misterios'));
    await revisar('misterios nuevos');
```

por:

```dart
    // El conjunto está arriba de la parte recién agregada.
    await tester.scrollUntilVisible(find.text('Agregar otro misterio'), -200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar otro misterio'));
    await revisar('constructor con seis misterios');
    await tocar(tester, find.text('Editar').first);
    await revisar('editar misterios');
```

En `test/constructor_completo_test.dart`, reemplazar el bloque que empieza con `// Un segundo bloque con los misterios dolorosos.` hasta `expect(find.text('Misterios dolorosos'), findsOneWidget);` por:

```dart
    // Un segundo conjunto: copia del primero, cambiada a los misterios dolorosos con 10 Ave Marías y sin jaculatorias.
    // (El pie ya no ofrece "Agregar misterios" cuando el rosario tiene uno.)
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de Misterios del día'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await tocar(tester, find.text('Duplicar'));
    await tester.scrollUntilVisible(find.text('Editar').last, 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Editar').last);
    await tocar(tester, find.text('Un grupo fijo'));
    await tocar(tester, find.text('Dolorosos'));
    await tocar(tester, find.byTooltip('Más'));
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    await tocar(tester, find.text('Quitar'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Misterios dolorosos'), findsOneWidget);
```

El resto de la prueba (131 pasos, hitos y reapertura) no cambia: la copia queda justo después del original, con 10 Ave Marías, sin jaculatorias y anunciando los dolorosos.

- [ ] **Step 4: Ver que fallan**

Run: `flutter test test/screens/constructor_rosario_screen_test.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart`
Expected: FAIL (no hay lista en la tarjeta, ni "Agregar otro misterio", y el pie sigue ofreciendo "Agregar misterios").

- [ ] **Step 5: El diálogo que pide la meditación**

Crear `lib/widgets/pedir_meditacion.dart`:

```dart
import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Pide qué se medita en el misterio [numero]. Devuelve el texto sin espacios sobrantes, o `null` si se cancela.
Future<String?> pedirMeditacion(BuildContext context, {required int numero}) {
  return showDialog<String>(context: context, builder: (_) => _DialogoMeditacion(numero: numero));
}

class _DialogoMeditacion extends StatefulWidget {
  const _DialogoMeditacion({required this.numero});

  final int numero;

  @override
  State<_DialogoMeditacion> createState() => _DialogoMeditacionState();
}

class _DialogoMeditacionState extends State<_DialogoMeditacion> {
  final _texto = TextEditingController();
  bool _falta = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _aceptar() {
    final texto = _texto.text.trim();
    if (texto.isEmpty) {
      setState(() => _falta = true);
      return;
    }
    Navigator.pop(context, texto);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('¿Qué se medita en el misterio ${widget.numero}?'),
      content: TextField(
        controller: _texto,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Meditación',
          border: const OutlineInputBorder(),
          errorText: _falta ? 'Escribe qué se medita en este misterio' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const EtiquetaBoton('Cancelar')),
        FilledButton(onPressed: _aceptar, child: const EtiquetaBoton('Agregar')),
      ],
    );
  }
}
```

- [ ] **Step 6: Abrir el editor sin bandera propia**

En `lib/screens/constructor_rosario_screen.dart`, agregar el import `import '../widgets/pedir_meditacion.dart';` y reemplazar `_editar` completo por:

```dart
  Future<void> _editar(ParteRosario parte) => _unaVez(() => _abrirEditor(parte));

  /// Abre el editor de [parte] y guarda lo que devuelva. No usa la bandera: quien lo llama ya la tiene puesta.
  Future<void> _abrirEditor(ParteRosario parte) async {
    final Future<ParteRosario?> abierto = switch (parte) {
      BloqueMisterios() => EditorBloqueScreen.abrir(context, parte),
      ParteLibre() => EditorParteLibreScreen.abrir(context, parte),
    };
    final editada = await abierto;
    if (editada == null || !mounted) return;
    final actual = _actual();
    if (actual == null) return;
    await _aplicar(reemplazarParte(actual, editada));
  }
```

- [ ] **Step 7: Agregar otro misterio**

En la misma clase de estado, después de `_editar`, agregar:

```dart
  /// El conjunto [id] tal como está guardado ahora.
  BloqueMisterios? _conjunto(String id) => _actual()?.partes.whereType<BloqueMisterios>().where((b) => b.id == id).firstOrNull;

  /// Un misterio más al final del conjunto [id]. Con meditaciones pide qué se medita; con un grupo completo explica
  /// el límite y ofrece cambiar el anuncio.
  Future<void> _agregarMisterio(String id) => _unaVez(() async {
        final bloque = _conjunto(id);
        if (bloque == null) return;
        if (!puedeAgregarMisterio(bloque)) {
          final cambiar = await _explicarLimite(bloque);
          if (cambiar && mounted) await _abrirEditor(bloque);
          return;
        }
        var meditacion = '';
        if (bloque.anuncio is AnuncioMeditaciones) {
          final texto = await pedirMeditacion(context, numero: bloque.cantidad + 1);
          if (texto == null || !mounted) return;
          meditacion = texto;
        }
        final actual = _actual();
        final vigente = _conjunto(id);
        if (actual == null || vigente == null) return;
        await _aplicar(reemplazarParte(actual, agregarMisterio(vigente, meditacion: meditacion)));
      });

  /// Un grupo tiene 5 misterios. Devuelve `true` si la persona quiere cambiar el anuncio.
  Future<bool> _explicarLimite(BloqueMisterios bloque) async {
    final titulo = switch (bloque.anuncio) {
      AnuncioGrupo(:final tipo) => 'Los misterios ${tipo.nombre.toLowerCase()} son 5.',
      _ => 'Los misterios del día son 5.',
    };
    final cambiar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: Text(titulo),
        content: const Text('Para agregar otro misterio, cambia el anuncio a «Mis meditaciones» o a «No».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Cambiar el anuncio')),
        ],
      ),
    );
    return cambiar ?? false;
  }
```

- [ ] **Step 8: La lista dentro de la tarjeta**

En `build`, después de `final lleno = partes.length >= LimitesBiblioteca.partes;`, agregar:

```dart
    final hoy = context.read<RosarioSession>().hoy;
    final delDia = misterioDelDia(hoy);
    final avisoHoy = 'Hoy, ${nombreDelDia(hoy).toLowerCase()}: ${delDia.nombre.toLowerCase()}';
```

y en `tarjeta(i)`, cambiar la construcción de `_TarjetaParte` por:

```dart
            _TarjetaParte(
              parte: partes[i],
              indice: i,
              total: partes.length,
              resumen: resumenParte(partes[i], oraciones),
              editable: editable,
              puedeDuplicar: !lleno,
              onEditar: () => _editar(partes[i]),
              onAccion: (accion) => _alElegir(rosario, i, accion),
              misterios: switch (partes[i]) {
                final BloqueMisterios b => nombresMisterios(b, delDia),
                ParteLibre() => const [],
              },
              avisoHoy: switch (partes[i]) {
                BloqueMisterios(anuncio: AnuncioDelDia()) => avisoHoy,
                _ => null,
              },
              onAgregarMisterio: switch (partes[i]) {
                final BloqueMisterios b when editable => () => _agregarMisterio(b.id),
                _ => null,
              },
              maximoMisterios: switch (partes[i]) {
                final BloqueMisterios b => b.cantidad >= LimitesBiblioteca.misterios,
                ParteLibre() => false,
              },
            ),
```

En `_TarjetaParte`, agregar al constructor `this.misterios = const [], this.avisoHoy, this.onAgregarMisterio, this.maximoMisterios = false,` y los campos:

```dart
  /// Los misterios de un conjunto, en orden; vacía en una parte libre.
  final List<String> misterios;

  /// "Hoy, lunes: gozosos" cuando el conjunto anuncia los del día.
  final String? avisoHoy;

  /// `null` si no se puede agregar (parte libre o rosario protegido).
  final VoidCallback? onAgregarMisterio;

  /// El conjunto ya tiene 20 misterios.
  final bool maximoMisterios;
```

En su `build`, justo después de `Text(resumen, style: AppTheme.resumen(context)),`, agregar:

```dart
            if (misterios.isNotEmpty) ...[
              const SizedBox(height: AppTokens.espacioS),
              if (avisoHoy case final aviso?) Text(aviso, style: AppTheme.resumen(context)),
              for (var m = 0; m < misterios.length; m++)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.espacioXS),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${m + 1}.', style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(width: AppTokens.espacioS),
                      Expanded(child: Text(misterios[m], style: Theme.of(context).textTheme.bodyLarge)),
                    ],
                  ),
                ),
            ],
            if (onAgregarMisterio case final agregar?) ...[
              const SizedBox(height: AppTokens.espacioS),
              if (maximoMisterios)
                Text('Llegaste al máximo de ${LimitesBiblioteca.misterios} misterios.', style: AppTheme.resumen(context))
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: agregar,
                    icon: const Icon(Icons.add),
                    label: const EtiquetaBoton('Agregar otro misterio'),
                  ),
                ),
            ],
```

Si Frontend Design propone otro reparto de espacios, se acepta mientras use solo tokens de `AppTokens` y estilos de `AppTheme`, y las pruebas del Step 2 sigan pasando.

- [ ] **Step 9: El pie sin "Agregar misterios" cuando ya hay misterios**

En `_Agregar`, agregar `required this.tieneMisterios` al constructor y el campo `final bool tieneMisterios;`; en su `Wrap`, cambiar la línea del botón "Agregar misterios" por:

```dart
                if (!tieneMisterios)
                  OutlinedButton.icon(onPressed: onMisterios, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar misterios')),
```

y cambiar su comentario a `/// Al final de la lista: agregar oraciones y, si el rosario no tiene misterios, un conjunto de misterios.` En `build` del constructor, cambiar `footer: _Agregar(lleno: lleno, onMisterios: _agregarMisterios, onOraciones: _agregarOraciones),` por:

```dart
              footer: _Agregar(
                lleno: lleno,
                tieneMisterios: partes.any((p) => p is BloqueMisterios),
                onMisterios: _agregarMisterios,
                onOraciones: _agregarOraciones,
              ),
```

- [ ] **Step 10: Ver que pasan**

Run: `flutter test test/screens/constructor_rosario_screen_test.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart`
Expected: `All tests passed!`

- [ ] **Step 11: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`. Si la auditoría de contraste o la matriz responsiva marcan algo en el constructor, corregir la causa en el código (no en la prueba).

```bash
git add lib/widgets/pedir_meditacion.dart lib/screens/constructor_rosario_screen.dart test/screens/constructor_rosario_screen_test.dart test/screens/mis_rosarios_screen_test.dart test/constructor_completo_test.dart test/support/recorridos_app.dart
git commit -m "feat: los misterios se ven en su tarjeta y se agrega otro desde ahí" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C5: Sección "Misterios" en el editor del conjunto

**Files:**
- Modify: `lib/screens/editor_bloque_screen.dart`
- Test: `test/screens/editor_bloque_screen_test.dart`, `test/support/recorridos_app.dart`, `test/constructor_completo_test.dart`

**Interfaces:**
- Consumes (C1): `BloqueMisterios.copyWith(cantidad:, nombrePropio:)`, `AnuncioMisterios.maximo`, `LimitesBiblioteca.misterios`, `LimitesBiblioteca.nombre`.
- Produces: en el editor, la sección "Misterios" con un `SelectorNumero` de clave `ValueKey('selector-misterios')` (etiqueta "Misterios") o, con "Mis meditaciones", un campo por misterio (`'Misterio 1 de 7'`), el botón "Quitar el misterio N" (tooltip) en cada uno si hay más de uno, "Agregar otro misterio" y el campo "Nombre de los misterios". El selector de Ave Marías lleva la clave `ValueKey('selector-aves')`. Aviso "Estos misterios son 5: se rezarán 5." al bajar a 5 por el anuncio.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 6.2 del spec. Orden de la pantalla: texto de apoyo, "¿Se anuncian los misterios?", la elección del grupo (si aplica), "Misterios", "Ave Marías por misterio" y "Jaculatorias al final de cada misterio". Con meditaciones, el campo "Nombre de los misterios" va **después** de los campos y de "Agregar otro misterio" (así el primer campo de la sección sigue siendo la primera meditación). Sin colores nuevos.

- [ ] **Step 2: Ajustar las pruebas existentes a dos selectores**

En `test/screens/editor_bloque_screen_test.dart`:

1. Reemplazar el ayudante `boton` por:

```dart
  Finder enSelector(String clave, String tooltip) =>
      find.descendant(of: find.byKey(ValueKey(clave)), matching: find.byTooltip(tooltip));

  IconButton boton(WidgetTester tester, String tooltip, {String selector = 'selector-aves'}) =>
      tester.widget<IconButton>(find.ancestor(of: enSelector(selector, tooltip), matching: find.byType(IconButton)));
```

2. Cambiar cada `find.byTooltip('Más')` y `find.byTooltip('Menos')` del archivo por `enSelector('selector-aves', 'Más')` y `enSelector('selector-aves', 'Menos')` (hoy están en las líneas 118, 175 y 222).
3. En `'Mis meditaciones pide un texto para cada uno de los 5 misterios'`, cambiar `expect(find.byType(TextFormField), findsNWidgets(5));` por `expect(find.byType(TextFormField), findsNWidgets(6)); // 5 meditaciones y el nombre` (los `.at(i)` no cambian porque el nombre va al final).

En `test/support/recorridos_app.dart`, en `Recorrido('editar bloques y partes', …)`, cambiar `await tocar(tester, find.byTooltip('Menos'));` por:

```dart
    await tocar(tester, find.descendant(of: find.byKey(const ValueKey('selector-aves')), matching: find.byTooltip('Menos')));
```

En `test/constructor_completo_test.dart`, cambiar `await tocar(tester, find.byTooltip('Menos'));` (primer conjunto, 9 Ave Marías) y `await tocar(tester, find.byTooltip('Más'));` (copia, 10 Ave Marías) por la misma forma con `ValueKey('selector-aves')`.

- [ ] **Step 3: Escribir las pruebas nuevas**

Al final de `main()` en `test/screens/editor_bloque_screen_test.dart`:

```dart
  group('cuántos misterios', () {
    testWidgets('sin anuncio se eligen de 1 a 20', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 19));
      await tocar(tester, enSelector('selector-misterios', 'Más'));
      expect(boton(tester, 'Más', selector: 'selector-misterios').onPressed, isNull);
      await guardar(tester);
      expect(resultados.single!.cantidad, 20);
    });

    testWidgets('con los del día el máximo es 5', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()));
      expect(boton(tester, 'Más', selector: 'selector-misterios').onPressed, isNull);
      await tocar(tester, enSelector('selector-misterios', 'Menos'));
      await guardar(tester);
      expect(resultados.single!.cantidad, 4);
    });

    testWidgets('al pasar de 8 sin anuncio a los del día baja a 5 y lo avisa', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 8));
      await tocar(tester, find.text('Los del día'));
      expect(find.text('Estos misterios son 5: se rezarán 5.'), findsOneWidget);
      await guardar(tester);
      expect(resultados.single!.cantidad, 5);
    });

    testWidgets('con meditaciones se agregan y se quitan campos, y siempre queda uno', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos'])));
      expect(find.text('Misterio 2 de 2'), findsOneWidget);
      await tocar(tester, find.text('Agregar otro misterio'));
      expect(find.text('Misterio 3 de 3'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), 'Tres');
      await tocar(tester, find.byTooltip('Quitar el misterio 1'));
      await tocar(tester, find.byTooltip('Quitar el misterio 1'));
      expect(find.byTooltip('Quitar el misterio 1'), findsNothing);
      await guardar(tester);
      expect((resultados.single!.anuncio as AnuncioMeditaciones).textos, ['Tres']);
    });

    testWidgets('al pasar a mis meditaciones aparecen tantos campos como misterios', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', cantidad: 7));
      await tocar(tester, find.text('Mis meditaciones'));
      expect(find.text('Misterio 7 de 7'), findsOneWidget);
    });

    testWidgets('el nombre de los misterios se guarda con mis meditaciones', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno'])));
      await tester.enterText(find.widgetWithText(TextFormField, 'Nombre de los misterios'), 'Los siete dolores');
      await guardar(tester);
      expect(resultados.single!.nombre, 'Los siete dolores');
    });

    testWidgets('sin meditaciones no hay nombre propio', (tester) async {
      await abrir(tester, BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno']), nombrePropio: 'Mío'));
      await tocar(tester, find.text('No'));
      expect(find.text('Nombre de los misterios'), findsNothing);
      await guardar(tester);
      expect(resultados.single!.nombrePropio, isNull);
    });
  });
```

- [ ] **Step 4: Ver que fallan**

Run: `flutter test test/screens/editor_bloque_screen_test.dart`
Expected: FAIL (no existen las claves de los selectores, la sección "Misterios" ni el nombre).

- [ ] **Step 5: Estado del editor**

En `lib/screens/editor_bloque_screen.dart`:

1. Reemplazar las declaraciones de `_meditaciones` y `_llavesMeditaciones` por:

```dart
  /// Cuántos misterios hay con un anuncio que no es de meditaciones.
  late int _cantidad = widget.bloque.cantidad;

  /// Un campo por misterio con "Mis meditaciones"; con otro anuncio guarda lo escrito por si se vuelve.
  late final List<TextEditingController> _meditaciones = [
    for (final texto in switch (widget.bloque.anuncio) {
      AnuncioMeditaciones(:final textos) => textos,
      _ => List.filled(widget.bloque.cantidad, ''),
    })
      _campo(texto),
  ];

  /// Una llave por campo de meditación, para llevar a la vista el primero que falte.
  late final List<GlobalKey> _llavesMeditaciones = [for (final _ in _meditaciones) GlobalKey()];

  late final TextEditingController _nombre = TextEditingController(text: widget.bloque.nombrePropio ?? '')
    ..addListener(_redibujar);

  /// La cantidad bajó a 5 al elegir un grupo: se avisa hasta guardar o cambiar el número.
  bool _recortado = false;

  TextEditingController _campo(String texto) => TextEditingController(text: texto)..addListener(_redibujar);
```

2. En `dispose`, agregar `_nombre.dispose();` antes de `super.dispose();`.
3. Agregar después de `_redibujar`:

```dart
  int _maximoDe(_Anuncio anuncio) => switch (anuncio) {
        _Anuncio.delDia || _Anuncio.grupo => misteriosPorGrupo,
        _Anuncio.no || _Anuncio.meditaciones => LimitesBiblioteca.misterios,
      };

  /// Los misterios que hay ahora, con el anuncio elegido.
  int get _cantidadActual => _anuncio == _Anuncio.meditaciones ? _meditaciones.length : _cantidad;

  void _cambiarAnuncio(_Anuncio nuevo) => setState(() {
        final actual = _cantidadActual;
        _anuncio = nuevo;
        _recortado = false;
        if (nuevo == _Anuncio.meditaciones) {
          _ajustarCampos(actual);
        } else {
          _cantidad = actual.clamp(1, _maximoDe(nuevo));
          _recortado = actual > _maximoDe(nuevo);
        }
      });

  /// Deja [cantidad] campos de meditación: agrega vacíos al final o quita los últimos.
  void _ajustarCampos(int cantidad) {
    while (_meditaciones.length < cantidad) {
      _meditaciones.add(_campo(''));
      _llavesMeditaciones.add(GlobalKey());
    }
    while (_meditaciones.length > cantidad) {
      _quitarCampo(_meditaciones.length - 1);
    }
  }

  /// El campo sigue dibujado hasta el próximo cuadro: se libera después.
  void _quitarCampo(int i) {
    final quitado = _meditaciones.removeAt(i);
    _llavesMeditaciones.removeAt(i);
    WidgetsBinding.instance.addPostFrameCallback((_) => quitado.dispose());
  }

  void _agregarMeditacion() => setState(() {
        _meditaciones.add(_campo(''));
        _llavesMeditaciones.add(GlobalKey());
      });

  void _quitarMeditacion(int i) => setState(() => _quitarCampo(i));
```

4. Cambiar `_resultado` por:

```dart
  BloqueMisterios get _resultado => _bloque.copyWith(
        anuncio: _anuncioElegido,
        cantidad: _cantidad,
        nombrePropio: _anuncio == _Anuncio.meditaciones ? _nombre.text : '',
      );
```

5. En el `RadioGroup<_Anuncio>` de `build`, cambiar `onChanged: (valor) => setState(() => _anuncio = valor!),` por `onChanged: (valor) => _cambiarAnuncio(valor!),`.

- [ ] **Step 6: La sección "Misterios"**

1. Cambiar el texto de apoyo del principio por `'Cada misterio se reza con un Padre Nuestro, las Ave Marías y el Gloria. Lo que elijas aquí vale para todos los misterios.'`.
2. En `_detalleDelAnuncio`, quitar el caso `_Anuncio.meditaciones` completo y dejar `_Anuncio.no || _Anuncio.delDia || _Anuncio.meditaciones => const [],`.
3. En `build`, justo después de `..._detalleDelAnuncio(),`, agregar `..._misterios(apoyo),`.
4. Darle la clave al selector de Ave Marías: `SelectorNumero(key: const ValueKey('selector-aves'), valor: _bloque.avesMarias, …)`.
5. Agregar el método:

```dart
  /// Cuántos misterios hay o, con meditaciones, un campo por misterio y el nombre del conjunto.
  List<Widget> _misterios(TextStyle? apoyo) => [
        const SizedBox(height: AppTokens.entreTarjetas),
        const TituloSeccion('Misterios'),
        if (_anuncio == _Anuncio.meditaciones) ...[
          for (var i = 0; i < _meditaciones.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.espacioM),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: _llavesMeditaciones[i],
                    controller: _meditaciones[i],
                    minLines: 1,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Misterio ${i + 1} de ${_meditaciones.length}',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe qué se medita en este misterio' : null,
                  ),
                ),
                if (_meditaciones.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Quitar el misterio ${i + 1}',
                    onPressed: () => _quitarMeditacion(i),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppTokens.espacioM),
          if (_meditaciones.length < LimitesBiblioteca.misterios)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: _agregarMeditacion,
                icon: const Icon(Icons.add),
                label: const EtiquetaBoton('Agregar otro misterio'),
              ),
            )
          else
            Text('Llegaste al máximo de ${LimitesBiblioteca.misterios} misterios.', style: apoyo),
          const SizedBox(height: AppTokens.espacioM),
          TextFormField(
            controller: _nombre,
            maxLength: LimitesBiblioteca.nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre de los misterios',
              hintText: 'Mis meditaciones',
              helperText: 'Si lo dejas vacío, se llaman «Mis meditaciones».',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ] else ...[
          SelectorNumero(
            key: const ValueKey('selector-misterios'),
            valor: _cantidad,
            minimo: 1,
            maximo: _maximoDe(_anuncio),
            etiqueta: 'Misterios',
            onCambio: (valor) => setState(() {
              _cantidad = valor;
              _recortado = false;
            }),
          ),
          if (_recortado) ...[
            const SizedBox(height: AppTokens.espacioS),
            Text('Estos misterios son 5: se rezarán 5.', style: apoyo),
          ],
        ],
      ];
```

6. Cambiar el comentario de la clase `EditorBloqueScreen` por `/// Anuncio, misterios, Ave Marías y jaculatorias de un conjunto. Devuelve el conjunto editado o `null`; no guarda.`

- [ ] **Step 7: Ver que pasan**

Run: `flutter test test/screens/editor_bloque_screen_test.dart test/screens/constructor_rosario_screen_test.dart test/constructor_completo_test.dart`
Expected: `All tests passed!`

- [ ] **Step 8: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`.

```bash
git add lib/screens/editor_bloque_screen.dart test/screens/editor_bloque_screen_test.dart test/support/recorridos_app.dart test/constructor_completo_test.dart
git commit -m "feat: el editor del conjunto elige cuántos misterios y nombra las meditaciones" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C6: Crear oración sin "Pegar" y Mis oraciones con cabecera fija

**Files:**
- Modify: `lib/screens/mis_oraciones_screen.dart`
- Test: `test/screens/mis_oraciones_screen_test.dart`, `test/support/recorridos_app.dart` (solo si algún recorrido toca "Pegar")

**Interfaces:**
- Consumes: `MisOracionesScreen` y su `build` actual (3b), `OracionFormScreen.abrir(context, textoInicial:)`.
- Produces: la hoja "Crear oración" con "Escribir" y "Desde una foto"; el buscador con un `TextEditingController` propio; la cabecera (buscador y filtro) fija si `MediaQuery.textScalerOf(context).scale(104) + 40` cabe en la mitad del alto disponible, y dentro de la lista si no. Firmas públicas sin cambios.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 7 del spec (Crear oración y Mis oraciones). Dirección: la cabecera fija usa el mismo fondo del `Scaffold` y el mismo margen lateral que la lista; nada de sombras nuevas ni colores nuevos.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/mis_oraciones_screen_test.dart`, reemplazar la prueba `'Crear oración ofrece escribir, pegar y desde una foto'` completa por:

```dart
  testWidgets('Crear oración ofrece escribir y desde una foto, sin pegar', (tester) async {
    await mostrar(tester);
    await tester.tap(find.text('Crear oración'));
    await tester.pumpAndSettle();
    expect(find.text('Escribir'), findsOneWidget);
    expect(find.text('Desde una foto'), findsOneWidget);
    expect(find.text('Toma una foto o elige una imagen'), findsOneWidget);
    expect(find.text('Pegar'), findsNothing);
  });
```

Borrar cualquier otra prueba del archivo que toque la opción "Pegar" de la hoja (no la de `oracion_form_screen_test.dart`, que prueba el botón dentro de "Escribir" y se queda). Agregar al final de `main()`:

```dart
  testWidgets('el buscador y el filtro siguen a la vista al desplazar la lista', (tester) async {
    await mostrar(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Buscar oración').hitTestable(), findsOneWidget);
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
    expect(find.text('Buscar oración').hitTestable(), findsNothing);
  });
```

(En la de "credo": el Credo es una oración "De la app" desde la C3.)

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart`
Expected: FAIL ("Pegar" sigue en la hoja; el buscador se va con la lista).

- [ ] **Step 4: Quitar "Pegar" de la hoja**

En `lib/screens/mis_oraciones_screen.dart`:

1. Quitar el `ListTile` de "Pegar" de la hoja de `_flujoNueva`.
2. Quitar el valor `pegar` del enum `_Origen` (queda `escribir` y `foto`).
3. En `_flujoNueva`, quitar la línea `final servicios = context.read<ServiciosDispositivo>();` y reemplazar el `else` por:

```dart
    } else {
      guardada = await OracionFormScreen.abrir(context);
    }
```

(si `OracionFormScreen.abrir` exige `textoInicial`, pasar `textoInicial: ''`).
4. Si el import de `servicios_dispositivo.dart` queda sin uso, quitarlo.

- [ ] **Step 5: Cabecera fija**

1. Agregar al estado `final _buscador = TextEditingController();` y en `dispose` `_buscador.dispose();` (crear `dispose` si no existe). El `TextField` de búsqueda pasa a usar `controller: _buscador,` y conserva su `onChanged`.
2. En `build`, separar lo que hoy está en `children:` del `ListView` en dos listas:

```dart
    final cabecera = <Widget>[
      // El TextField y el SegmentedButton actuales, sin cambios salvo el controller.
    ];
    final lista = <Widget>[
      if (destacadas.isNotEmpty) ...[
        const TituloSeccion('Del Rosario tradicional'),
        ...tarjetas(destacadas),
        const SizedBox(height: AppTokens.entreTarjetas),
        const TituloSeccion('Todas las oraciones'),
      ],
      // El aviso de lista vacía y ...tarjetas(oraciones), sin cambios.
    ];
```

3. Reemplazar el `body:` por:

```dart
      body: LayoutBuilder(
        builder: (context, restricciones) {
          final lateral = AppTokens.espacioM + margen;
          final inferior =
              MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom;
          // Fija solo si no tapa más de la mitad del alto: con letra muy grande se desplaza con la lista.
          final fija = MediaQuery.textScalerOf(context).scale(104) + 40 <= restricciones.maxHeight / 2;
          if (!fija) {
            return ListView(
              padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioM, lateral, inferior),
              children: [...cabecera, const SizedBox(height: AppTokens.entreTarjetas), ...lista],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioM, lateral, AppTokens.espacioM),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cabecera),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioS, lateral, inferior),
                  children: lista,
                ),
              ),
            ],
          );
        },
      ),
```

- [ ] **Step 6: Recorridos**

Run: `git grep -n "'Pegar'" -- test`
Expected: solo en `test/screens/oracion_form_screen_test.dart` (el botón dentro de "Escribir"). Si algún recorrido de `test/support/recorridos_app.dart` toca "Pegar" en la hoja, cambiarlo por "Escribir".

En `test/support/recorridos_app.dart`, el ayudante `_tocarOracion` arrastra `find.byType(Scrollable).first` para volver arriba; con la cabecera fija la lista es el último `Scrollable` de la pantalla. Si un recorrido falla por eso, cambiar en `_tocarOracion` ese `first` por `last` y anotarlo en el reporte.

- [ ] **Step 7: Ver que pasan**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart test/screens/oracion_form_screen_test.dart test/screens/editor_bloque_screen_test.dart test/screens/editor_parte_libre_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 8: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`.

```bash
git add lib/screens/mis_oraciones_screen.dart test/screens/mis_oraciones_screen_test.dart test/support/recorridos_app.dart
git commit -m "feat: Crear oración sin Pegar y buscador fijo en Mis oraciones" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

(Si `recorridos_app.dart` no cambió, quitarlo del `git add`.)

---

### Task C7: Misterios de la semana

**Files:**
- Create: `lib/screens/misterios_semana_screen.dart`
- Modify: `lib/widgets/app_drawer.dart`
- Test: `test/screens/misterios_semana_screen_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes: `misteriosPorTipo`, `misterioPorDia`, `nombresDias` (`lib/data/oraciones.dart`); `misterioDelDia` (`lib/logic/rosario_session.dart`); `RosarioSession.hoy`; `abrirDesdeMenu` (`lib/widgets/app_drawer.dart`).
- Produces: `const List<TipoMisterio> ordenDeLosMisterios`, `String diasDe(TipoMisterio tipo)`, `class MisteriosSemanaScreen extends StatefulWidget` (`const MisteriosSemanaScreen({super.key})`); en el menú, "Misterios de la semana" con el subtítulo "Qué se medita cada día", después de "Mis oraciones".

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 7 del spec (Misterios de la semana). Dirección: 4 tarjetas con el estilo de Mis rosarios (`Card(margin: EdgeInsets.zero)`, `AppTokens.dentroDeTarjeta`, `AppTokens.entreTarjetas` entre ellas), título con `AppTheme.tituloTarjeta`, días con `AppTheme.resumen`, misterios numerados en `bodyLarge`; la marca "Hoy" es una etiqueta pequeña con `colorScheme.secondaryContainer` y `onSecondaryContainer`. Sin colores nuevos.

- [ ] **Step 2: Escribir las pruebas**

Crear `test/screens/misterios_semana_screen_test.dart`:

```dart
import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/screens/misterios_semana_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> mostrar(WidgetTester tester, DateTime dia) async {
    await tester.pumpWidget(envolver(
      const MisteriosSemanaScreen(),
      preferencias: await preferenciasDePrueba(),
      sesion: RosarioSession(reloj: () => dia),
    ));
    await tester.pumpAndSettle();
  }

  test('los días de cada grupo', () {
    expect(diasDe(TipoMisterio.gozosos), 'Lunes y sábado');
    expect(diasDe(TipoMisterio.luminosos), 'Jueves');
    expect(diasDe(TipoMisterio.dolorosos), 'Martes y viernes');
    expect(diasDe(TipoMisterio.gloriosos), 'Miércoles y domingo');
  });

  testWidgets('muestra los 4 grupos en el orden de siempre, con sus días y sus 5 misterios', (tester) async {
    await mostrar(tester, lunes);
    final titulos = ['Misterios gozosos', 'Misterios luminosos', 'Misterios dolorosos', 'Misterios gloriosos'];
    final alturas = [for (final t in titulos) tester.getTopLeft(find.text(t)).dy];
    expect(alturas, [...alturas]..sort());
    expect(find.text('Lunes y sábado'), findsOneWidget);
    for (final tipo in TipoMisterio.values) {
      for (final nombre in misteriosPorTipo[tipo]!) {
        expect(find.text(nombre), findsOneWidget);
      }
    }
  });

  testWidgets('marca el grupo de hoy', (tester) async {
    await mostrar(tester, lunes);
    final tarjeta = find.ancestor(of: find.text('Hoy'), matching: find.byType(Card));
    expect(find.descendant(of: tarjeta, matching: find.text('Misterios gozosos')), findsOneWidget);
  });

  testWidgets('abre desplazada hasta el grupo de hoy', (tester) async {
    await mostrar(tester, DateTime(2026, 11, 15, 8)); // domingo: gloriosos, la última tarjeta
    expect(find.text('Misterios gloriosos').hitTestable(), findsOneWidget);
    expect(find.text('Misterios gozosos').hitTestable(), findsNothing);
  });

  testWidgets('se abre desde el menú y Atrás vuelve a Inicio', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Qué se medita cada día'), findsOneWidget);
    await tocar(tester, find.text('Misterios de la semana'));
    expect(find.byType(MisteriosSemanaScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });
}
```

En `test/support/recorridos_app.dart`, agregar a la lista `recorridos`, después de `Recorrido('inicio, menú y misterios del día', …)`:

```dart
  Recorrido('misterios de la semana', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Misterios de la semana');
    await revisar('misterios de la semana');
  }),
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/misterios_semana_screen_test.dart`
Expected: FAIL de compilación (`misterios_semana_screen.dart` no existe).

- [ ] **Step 4: Crear la pantalla**

Crear `lib/screens/misterios_semana_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/oraciones.dart';
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Orden de siempre de los grupos de misterios.
const List<TipoMisterio> ordenDeLosMisterios = [
  TipoMisterio.gozosos,
  TipoMisterio.luminosos,
  TipoMisterio.dolorosos,
  TipoMisterio.gloriosos,
];

/// Los días en que se reza [tipo], por ejemplo "Lunes y sábado".
String diasDe(TipoMisterio tipo) {
  final dias = [
    for (var d = DateTime.monday; d <= DateTime.sunday; d++)
      if (misterioPorDia[d] == tipo) nombresDias[d - 1],
  ];
  return [dias.first, ...dias.skip(1).map((d) => d.toLowerCase())].join(' y ');
}

/// Qué se medita cada día de la semana. Es solo de lectura y abre en el grupo de hoy.
class MisteriosSemanaScreen extends StatefulWidget {
  const MisteriosSemanaScreen({super.key});

  @override
  State<MisteriosSemanaScreen> createState() => _MisteriosSemanaScreenState();
}

class _MisteriosSemanaScreenState extends State<MisteriosSemanaScreen> {
  final _hoy = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _hoy.currentContext;
      if (contexto != null) Scrollable.ensureVisible(contexto);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hoy = misterioDelDia(context.read<RosarioSession>().hoy);
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    return Scaffold(
      appBar: AppBar(title: const Text('Misterios de la semana')),
      // Las 4 tarjetas se construyen siempre: así se puede llevar a la vista la de hoy al abrir.
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          AppTokens.entreTarjetas + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < ordenDeLosMisterios.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
              _TarjetaGrupo(
                key: ordenDeLosMisterios[i] == hoy ? _hoy : null,
                tipo: ordenDeLosMisterios[i],
                esHoy: ordenDeLosMisterios[i] == hoy,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TarjetaGrupo extends StatelessWidget {
  const _TarjetaGrupo({super.key, required this.tipo, required this.esHoy});

  final TipoMisterio tipo;
  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme.bodyLarge;
    final misterios = misteriosPorTipo[tipo]!;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Misterios ${tipo.nombre.toLowerCase()}', style: AppTheme.tituloTarjeta(context))),
                if (esHoy) const _MarcaHoy(),
              ],
            ),
            const SizedBox(height: AppTokens.espacioXS),
            Text(diasDe(tipo), style: AppTheme.resumen(context)),
            const SizedBox(height: AppTokens.espacioS),
            for (var m = 0; m < misterios.length; m++)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.espacioXS),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${m + 1}.', style: texto),
                    const SizedBox(width: AppTokens.espacioS),
                    Expanded(child: Text(misterios[m], style: texto)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Etiqueta "Hoy" de la tarjeta del grupo que se reza hoy.
class _MarcaHoy extends StatelessWidget {
  const _MarcaHoy();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: esquema.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radioS),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS, vertical: AppTokens.espacioXS),
        child: Text('Hoy', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: esquema.onSecondaryContainer)),
      ),
    );
  }
}
```

- [ ] **Step 5: La opción del menú**

En `lib/widgets/app_drawer.dart`, agregar el import `import '../screens/misterios_semana_screen.dart';` y, justo después del `ListTile` de "Mis oraciones":

```dart
            ListTile(
              leading: const Icon(Icons.calendar_view_week_outlined),
              title: const Text('Misterios de la semana'),
              subtitle: const Text('Qué se medita cada día'),
              onTap: () => abrirDesdeMenu(context, (_) => const MisteriosSemanaScreen()),
            ),
```

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/screens/misterios_semana_screen_test.dart test/widgets/app_drawer_test.dart`
Expected: `All tests passed!` Si una prueba del menú cuenta sus opciones, sumarle esta.

- [ ] **Step 7: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (la auditoría de contraste y la matriz ya pasan por el recorrido nuevo; si marcan algo, corregir la pantalla).

```bash
git add lib/screens/misterios_semana_screen.dart lib/widgets/app_drawer.dart test/screens/misterios_semana_screen_test.dart test/support/recorridos_app.dart
git commit -m "feat: Misterios de la semana en el menú" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
