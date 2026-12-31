# Ronda 3c — Parte 3: acabado y cierre (C8–C12)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Índice y reglas:** `docs/superpowers/plans/2026-11-20-ronda-3c.md` (Global Constraints y las 17 reglas aprendidas valen para cada tarea). **Spec:** `docs/superpowers/specs/2026-11-20-ronda-3c-design.md`, sección 7 ("Acabado de 3b en toda la app").

**Qué es "el acabado de 3b"** (spec 3b, sección 6), para las tareas C8 a C10:
- Títulos de tarjeta con `AppTheme.tituloTarjeta(context)` (20, seminegrita); textos secundarios con `AppTheme.resumen(context)`; encabezados de sección con `TituloSeccion`; texto normal en `bodyLarge` (17).
- `Card(margin: EdgeInsets.zero)` con relleno `AppTokens.dentroDeTarjeta` (16) y `AppTokens.entreTarjetas` (24) entre tarjetas.
- Listas con `AppTokens.margenLateral(ancho)` a los lados y `MediaQuery.paddingOf(context).bottom` abajo; contenido hasta `AppTokens.anchoMaximo`.
- Una sola acción principal por pantalla; las demás, botones de texto, contorneados o el menú ⋮. `EtiquetaBoton` en toda etiqueta de botón.
- Mismos colores (ninguno nuevo), misma Configuración, sin mayúsculas sostenidas.

---

### Task C8: Acabado del rezo

**Files:**
- Modify: `lib/screens/rezo_screen.dart`, `lib/widgets/paso_oracion_layout.dart`
- Modify (solo si Frontend Design lo pide y sin cambiar textos): `lib/widgets/barra_rezo.dart`
- Test: `test/screens/rezo_screen_test.dart`

**Interfaces:**
- Consumes: `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `AppTheme.oracion`, `AppTokens` (3b); `SeccionColores` (sin cambios).
- Produces: la misma pantalla de rezo (mismos textos, mismos botones, mismos colores por sección) con la letra, los espacios y la jerarquía de 3b. `tituloAnuncio`, `tituloOracion`, `nombreSeccion` y `avanceSeccion` no cambian.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con este alcance: la tarjeta del rezo sobre el fondo degradado de cada sección (azul, morado, verde), la barra de arriba, el cuerpo (anuncio de misterio, recordatorio del misterio, título de la oración, cuentas y texto en Lora) y los botones de abajo. Restricción dura: **no cambia ningún color, ningún texto ni el orden de los elementos**; solo letra, espacios y jerarquía.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/rezo_screen_test.dart` (su ayudante `mostrarEnPaso(tester, indice)` empieza el tradicional y avanza `indice` pasos), agregar el import `import 'package:app_resar_rosario/theme/app_tokens.dart';` si falta y, al final de `main()`:

```dart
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
```

Si `AppTheme.tituloTarjeta` no usa `FontWeight.w600` (ver `lib/theme/app_theme.dart`), comparar contra el peso que sí usa.

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/rezo_screen_test.dart`
Expected: FAIL (el título usa `titleLarge`, el relleno es de 24 en todos lados y la invitación usa `bodyLarge`).

- [ ] **Step 4: Aplicar el acabado**

En `lib/screens/rezo_screen.dart`, dentro de `_Cuerpo.build`:
1. Cambiar `final titulo = textos.titleLarge?.copyWith(fontWeight: FontWeight.w600);` por `final titulo = AppTheme.tituloTarjeta(context);` (y quitar `textos` si queda sin uso).
2. En el anuncio, el título del misterio usa `titulo.copyWith(color: colores.acento)`.
3. La invitación (`'Dedica un momento a meditar.'` / `'Medita en este misterio.'`) usa `AppTheme.resumen(context).copyWith(fontStyle: FontStyle.italic)`.

En `_RecordatorioMisterio`, cambiar `Theme.of(context).textTheme.bodyMedium?.copyWith(color: colores.acento)` por `Theme.of(context).textTheme.bodyLarge?.copyWith(color: colores.acento)`.

En `lib/widgets/paso_oracion_layout.dart`, cambiar el relleno interior de la tarjeta, `padding: const EdgeInsets.all(AppTokens.espacioL),`, por:

```dart
                      key: const ValueKey('relleno-tarjeta-rezo'),
                      padding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioL),
```

Lo que Frontend Design proponga además (por ejemplo, espacios entre el recordatorio y el título) se aplica solo con tokens de `AppTokens`, sin colores ni textos nuevos.

- [ ] **Step 5: Ver que pasan**

Run: `flutter test test/screens/rezo_screen_test.dart test/widgets/barra_rezo_test.dart test/logic/`
Expected: `All tests passed!`

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (la auditoría de contraste revisa el rezo en los 4 temas con el recorrido "rezo completo"; si marca algo, corregir la causa).

```bash
git add lib/screens/rezo_screen.dart lib/widgets/paso_oracion_layout.dart test/screens/rezo_screen_test.dart
git commit -m "feat: el rezo con el acabado de la app" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

(Agregar `lib/widgets/barra_rezo.dart` si cambió.)

---

### Task C9: Acabado de Agendar Rosario y del recordatorio

**Files:**
- Modify: `lib/screens/agendar_rosario_screen.dart`, `lib/screens/recordatorio_form_screen.dart`
- Test: `test/screens/agendar_rosario_screen_test.dart`, `test/screens/recordatorio_form_screen_test.dart`

**Interfaces:**
- Consumes: `AppTheme.tituloTarjeta`, `AppTheme.resumen`, `TituloSeccion`, `EtiquetaBoton`, `AppTokens` (3b).
- Produces: las mismas pantallas, textos y acciones, con el acabado de 3b. Los textos que usan los recorridos ("Nuevo", "Guardar", "Editar", "Eliminar", los tooltips de los días) no cambian.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con el alcance "Mis recordatorios (lista, avisos de permisos, lista vacía y tarjeta de recordatorio) y el formulario de recordatorio". El formulario ya sigue el patrón de formularios del proyecto: solo se ajustan letra, encabezados y espacios.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/agendar_rosario_screen_test.dart` (sus ayudantes son `mostrar(tester)` y `crearRecordatorioDelLunes(tester)`), agregar los imports `import 'package:app_resar_rosario/theme/app_tokens.dart';` y `import 'package:app_resar_rosario/widgets/etiqueta_boton.dart';` si faltan y, al final de `main()`:

```dart
  testWidgets('la tarjeta de un recordatorio usa el título del tema y no tiene margen propio', (tester) async {
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    final tarjeta = find.byType(Card).last;
    final textos = tester.widgetList<Text>(find.descendant(of: tarjeta, matching: find.byType(Text)));
    expect(textos.any((t) => t.style?.fontSize == AppTokens.tituloTarjeta), isTrue);
    expect(tester.widget<Card>(tarjeta).margin, EdgeInsets.zero);
  });

  testWidgets('el botón Nuevo usa la etiqueta que no se parte', (tester) async {
    await mostrar(tester);
    expect(find.descendant(of: find.byType(FloatingActionButton), matching: find.byType(EtiquetaBoton)), findsOneWidget);
  });
```

En `test/screens/recordatorio_form_screen_test.dart` (su ayudante es `abrir(tester)`), agregar el import `import 'package:app_resar_rosario/widgets/titulo_seccion.dart';` y, al final de `main()`:

```dart
  testWidgets('los encabezados del formulario son encabezados de sección', (tester) async {
    await abrir(tester);
    expect(find.descendant(of: find.byType(TituloSeccion), matching: find.text('Plantillas')), findsOneWidget);
  });
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/agendar_rosario_screen_test.dart test/screens/recordatorio_form_screen_test.dart`
Expected: FAIL.

- [ ] **Step 4: Aplicar el acabado**

En `lib/screens/agendar_rosario_screen.dart`:
1. El `FloatingActionButton.extended` usa `label: const EtiquetaBoton('Nuevo'),`.
2. `_TarjetaRecordatorio`: `Card(margin: EdgeInsets.zero, …)`; relleno `AppTokens.dentroDeTarjeta`; el título del recordatorio con `AppTheme.tituloTarjeta(context)`; días y descripción con `AppTheme.resumen(context)`. La hora grande se queda como el dato principal de la tarjeta.
3. En la lista, entre dos tarjetas `const SizedBox(height: AppTokens.entreTarjetas)` (como en Mis rosarios); relleno con `AppTokens.margenLateral` y `MediaQuery.paddingOf(context).bottom` (conservar el espacio del botón flotante que ya calcula).
4. `_SinRecordatorios`: título con `AppTheme.tituloTarjeta(context)` y explicación con `AppTheme.resumen(context)`.
5. `_Aviso`: relleno `AppTokens.dentroDeTarjeta`.

En `lib/screens/recordatorio_form_screen.dart`:
1. Reemplazar la clase privada `_Titulo` por `TituloSeccion` (importar `../widgets/titulo_seccion.dart`) en todos sus usos y borrar `_Titulo`.
2. Los textos de ayuda y de apoyo usan `AppTheme.resumen(context)`.
3. Entre secciones, `AppTokens.entreTarjetas`.

- [ ] **Step 5: Ver que pasan**

Run: `flutter test test/screens/agendar_rosario_screen_test.dart test/screens/recordatorio_form_screen_test.dart`
Expected: `All tests passed!`

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (los recorridos "recordatorios" y "eliminar un recordatorio" pasan por estas pantallas en la auditoría y la matriz).

```bash
git add lib/screens/agendar_rosario_screen.dart lib/screens/recordatorio_form_screen.dart test/screens/agendar_rosario_screen_test.dart test/screens/recordatorio_form_screen_test.dart
git commit -m "feat: recordatorios con el acabado de la app" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C10: Acabado de Configuración y Acerca de

**Files:**
- Modify: `lib/screens/configuracion_screen.dart`, `lib/widgets/app_drawer.dart` (`mostrarAcercaDe`)
- Test: `test/screens/configuracion_screen_test.dart`, `test/widgets/app_drawer_test.dart`

**Interfaces:**
- Consumes: `TituloSeccion`, `AppTheme.letraOraciones`, `AppTheme.resumen`, `AppTokens` (3b); `escalaMaximaAcercaDe` (sin cambios).
- Produces: Configuración con encabezados `TituloSeccion` y sus ajustes agrupados en tarjetas; "Acerca de" con el nombre "Santo Rosario" en Lora y sus textos con el estilo de la app. Mismos ajustes, mismos textos y mismo diálogo de Flutter (con "Ver licencias").

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con el alcance "Configuración (tamaño del texto con su vista previa, alto contraste, botones grandes, tema y restablecer) y el diálogo Acerca de". Dirección: tarjetas por grupo ("Texto" y "Apariencia"), "Restablecer configuración" fuera de las tarjetas como acción secundaria; ningún ajuste nuevo.

- [ ] **Step 2: Escribir las pruebas**

En `test/screens/configuracion_screen_test.dart`, agregar los imports `import 'package:app_resar_rosario/widgets/titulo_seccion.dart';` si falta y, al final de `main()`:

```dart
  testWidgets('los grupos de ajustes tienen encabezados de sección y van en tarjetas', (tester) async {
    await tester.pumpWidget(envolver(const ConfiguracionScreen(), preferencias: await preferenciasDePrueba()));
    await tester.pumpAndSettle();
    expect(find.byType(TituloSeccion), findsAtLeastNWidgets(2));
    expect(find.ancestor(of: find.text('Alto contraste'), matching: find.byType(Card)), findsOneWidget);
  });
```

En `test/widgets/app_drawer_test.dart` (su `setUp` ya simula `PackageInfo` y su ayudante es `abrirMenu(tester)`), agregar el import `import 'package:app_resar_rosario/theme/app_theme.dart';` si falta y, al final de `main()`:

```dart
  testWidgets('Acerca de muestra el nombre de la app en la letra de las oraciones', (tester) async {
    await abrirMenu(tester);
    await tester.tap(find.text('Acerca de'));
    await tester.pumpAndSettle();
    final nombre = tester.widget<Text>(find.descendant(of: find.byType(AboutDialog), matching: find.text('Santo Rosario')));
    expect(nombre.style?.fontFamily, AppTheme.letraOraciones);
  });
```

Agregar también, en la prueba `'el menú muestra las opciones, sin repetir el misterio del día'`, `'Misterios de la semana'` a la lista de opciones que espera (la C7 lo agregó al menú).

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/screens/configuracion_screen_test.dart test/widgets/app_drawer_test.dart`
Expected: FAIL.

- [ ] **Step 4: Aplicar el acabado**

En `lib/screens/configuracion_screen.dart`:
1. Reemplazar la clase privada `_Titulo` por `TituloSeccion` y borrar `_Titulo`.
2. Agrupar: "Texto" (tamaño del texto, deslizador y vista previa) y "Apariencia" (alto contraste, botones grandes y tema), cada grupo en una `Card(margin: EdgeInsets.zero)` con `AppTokens.entreTarjetas` entre ellos. Los `ListTile`/`SwitchListTile` conservan sus textos y su alto mínimo.
3. La vista previa de la oración deja de ser una tarjeta dentro de otra: dentro de la tarjeta "Texto" se muestra con su fondo sutil actual o sin tarjeta, según proponga Frontend Design, siempre con `AppTheme.oracion(context)`.
4. Relleno de la lista con `AppTokens.margenLateral` y `MediaQuery.paddingOf(context).bottom` (conservar lo que ya calcula).

En `lib/widgets/app_drawer.dart`, dentro de `mostrarAcercaDe`, envolver el `AboutDialog` en un `Builder` que aplique Lora al nombre de la app:

```dart
    builder: (_) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: escalaMaximaAcercaDe,
      child: Builder(
        builder: (contexto) {
          final tema = Theme.of(contexto);
          // El diálogo de Flutter escribe el nombre de la app con headlineSmall: ahí se pone la letra de las oraciones.
          return Theme(
            data: tema.copyWith(
              textTheme: tema.textTheme.copyWith(
                headlineSmall: tema.textTheme.headlineSmall?.copyWith(fontFamily: AppTheme.letraOraciones),
              ),
            ),
            child: AboutDialog(
              applicationName: 'Santo Rosario',
              applicationVersion: '${info.version} (${info.buildNumber})',
              applicationIcon: Image.asset('assets/icons/icono-rosario.png', width: 48, height: 48),
              children: [
                Text('Una aplicación para rezar el Santo Rosario de manera guiada.', style: tema.textTheme.bodyLarge),
                const SizedBox(height: AppTokens.espacioM),
                Text('Desarrollada con amor y devoción.', style: AppTheme.resumen(contexto)),
              ],
            ),
          );
        },
      ),
    ),
```

Si en Flutter 3.47 el `AboutDialog` no usa `headlineSmall` para el nombre (la prueba del Step 2 lo dice), usar el estilo que sí use y anotarlo en el reporte.

- [ ] **Step 5: Ver que pasan**

Run: `flutter test test/screens/configuracion_screen_test.dart test/widgets/app_drawer_test.dart`
Expected: `All tests passed!`

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (el recorrido "configuración y acerca de" pasa por ambas en la auditoría y la matriz, incluida la escala limitada de "Acerca de").

```bash
git add lib/screens/configuracion_screen.dart lib/widgets/app_drawer.dart test/screens/configuracion_screen_test.dart test/widgets/app_drawer_test.dart
git commit -m "feat: Configuración y Acerca de con el acabado de la app" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C11: Auditorías, matriz, recorrido completo y revisión de la etapa

**Files:**
- Modify: `test/support/recorridos_app.dart` (campo `biblioteca` en `Recorrido` y un recorrido nuevo)
- Modify: `test/accesibilidad/auditoria_contraste_test.dart`, `test/responsivo_test.dart` (pasar la biblioteca del recorrido)
- Create: `test/rosarios_incluidos_completo_test.dart`
- Modify: los archivos de `lib/` que marquen la auditoría o la matriz

**Interfaces:**
- Consumes: todo lo de C1 a C10; `appDePrueba(biblioteca:)`, `AlmacenEnMemoria(inicial:)`, `DatosUsuario()`.
- Produces: `Recorrido(…, {FakeNotificationsGateway Function()? gateway, BibliotecaService Function()? biblioteca})`; el recorrido "rosarios incluidos" revisado en los 4 temas y en la matriz; la prueba de punta a punta de Siete Dolores (77 pasos) y de un rosario incluido borrado que no vuelve.

- [ ] **Step 1: Recorridos con su propia biblioteca**

En `test/support/recorridos_app.dart`:
1. Agregar los imports `import 'package:app_resar_rosario/services/almacen_rosarios.dart';`, `import 'package:app_resar_rosario/services/biblioteca_service.dart';` y `import 'almacen_en_memoria.dart';`.
2. En `Recorrido`, cambiar el constructor a `const Recorrido(this.nombre, this.recorrer, {this.gateway, this.biblioteca});` y agregar:

```dart
  /// Biblioteca para este recorrido (p. ej. una recién instalada, que agrega los rosarios incluidos).
  final BibliotecaService Function()? biblioteca;
```

3. Agregar a la lista `recorridos`:

```dart
  Recorrido(
    'rosarios incluidos',
    (tester, revisar) async {
      await _abrirDesdeMenu(tester, 'Mis rosarios');
      await revisar('mis rosarios con los incluidos');
      await tester.scrollUntilVisible(find.text('Siete Dolores de María'), 200, scrollable: find.byType(Scrollable).first);
      await tocar(tester, find.text('Siete Dolores de María'));
      await revisar('constructor de los siete dolores');
      await tocar(tester, find.text('Rezar'));
      await revisar('rezo de los siete dolores');
    },
    biblioteca: () => BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())),
  ),
```

(Si tocar el nombre del rosario no abre el constructor en Mis rosarios, usar el mismo gesto que el recorrido "mis rosarios y constructor" usa para abrir el tradicional.)

En `test/accesibilidad/auditoria_contraste_test.dart` y `test/responsivo_test.dart`, donde se llama `appDePrueba(…, gateway: recorrido.gateway?.call())`, agregar `biblioteca: recorrido.biblioteca?.call(),`. Si `appDePrueba` llama `cargar()` sobre la biblioteca que recibe (lo hace `dependenciasDePrueba`), no hace falta nada más.

- [ ] **Step 2: Punta a punta de los rosarios incluidos**

Crear `test/rosarios_incluidos_completo_test.dart`:

```dart
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/almacen_en_memoria.dart';
import 'support/app_harness.dart';
import 'support/recorridos_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('una instalación nueva trae los tres rosarios; Siete Dolores se reza en 77 pasos', (tester) async {
    final almacen = AlmacenEnMemoria(inicial: const DatosUsuario());
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    for (final nombre in ['Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos']) {
      await tester.scrollUntilVisible(find.text(nombre), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(nombre), findsOneWidget);
    }

    await tocar(tester, find.text('Siete Dolores de María'));
    expect(find.text('Los siete dolores'), findsOneWidget);
    expect(find.text('La profecía de Simeón'), findsOneWidget);
    expect(find.text('7.'), findsOneWidget);

    await tocar(tester, find.text('Rezar'));
    final sesion = Provider.of<RosarioSession>(tester.element(find.text('Continuar')), listen: false);
    expect(sesion.pasos, hasLength(77));
    const hitos = <int, List<String>>{
      0: ['Señal de la Cruz'],
      2: ['Meditación 1', 'La profecía de Simeón'],
      4: ['Ave María · 1\u00A0de\u00A07'],
      62: ['Meditación 7', 'La sepultura de Jesús'],
      76: ['Oración de Nuestra Señora de los Dolores'],
    };
    for (var paso = 0; paso < 77; paso++) {
      for (final esperado in hitos[paso] ?? const <String>[]) {
        expect(find.text(esperado), findsWidgets, reason: 'paso $paso: $esperado');
      }
      await tester.tap(find.text(paso == 76 ? 'Terminar Rosario' : 'Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });

  testWidgets('un rosario incluido borrado no vuelve al abrir la app otra vez', (tester) async {
    final almacen = AlmacenEnMemoria(inicial: const DatosUsuario());
    final primera = BibliotecaService(almacen: almacen);
    await primera.cargar();
    await primera.eliminarRosario(primera.rosariosPropios.last.id);
    await tester.pumpWidget(await appDePrueba(biblioteca: BibliotecaService(almacen: almacen)));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Mis rosarios'));
    expect(find.text('Por los difuntos'), findsNothing);
    await tester.scrollUntilVisible(find.text('Siete Dolores de María'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Siete Dolores de María'), findsOneWidget);
  });
}
```

Los hitos salen de la estructura: paso 0 Señal de la Cruz, 1 Acto de contrición, 2 el anuncio del dolor 1, 3 Padre Nuestro, 4 a 10 las 7 Ave Marías, 11 Gloria; el dolor N empieza en el paso 2 + 10 × (N − 1) (el 7.º en el 62); 72 a 74 las 3 Ave Marías, 75 Virgen dolorosísima, 76 la oración final. Si el título del anuncio no es "Meditación 1" (lo da `tituloAnuncio` para meditaciones), usar el que muestre la app y anotarlo.

- [ ] **Step 3: Correr el recorrido, la auditoría y la matriz**

Run: `flutter test test/rosarios_incluidos_completo_test.dart test/accesibilidad/ test/responsivo_test.dart test/constructor_completo_test.dart test/recorrido_completo_test.dart`
Expected: `All tests passed!` Si algo falla, seguir el Step 4.

- [ ] **Step 4: Corregir cada falla en el código**

Cada falla de contraste, desborde, toque pequeño o botón fuera del área útil se corrige en `lib/` (nunca relajando la prueba). Reglas: colores solo de `lib/theme/`, tokens de `AppTokens`, `EtiquetaBoton` en botones; lo que dependa solo de la fuente cuadrada de pruebas (regla 13) se anota para revisarlo en el teléfono en la C12.

- [ ] **Step 5: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`. Comprobar también: `flutter test test/logic/pasos_tradicional_test.dart` sigue en verde y `git diff --stat 34272a4 -- test/logic/pasos_tradicional_test.dart test/fixtures/ test/support/resumen_pasos.dart` no muestra cambios.

```bash
git add test/support/recorridos_app.dart test/accesibilidad/auditoria_contraste_test.dart test/responsivo_test.dart test/rosarios_incluidos_completo_test.dart
git commit -m "test: recorridos, auditoría y punta a punta de la ronda 3c" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

(Agregar con ruta explícita cada archivo de `lib/` corregido en el Step 4.)

- [ ] **Step 6: Revisión del código de la etapa (controlador)**

El controlador pide la revisión final de toda la ronda con superpowers:requesting-code-review sobre `34272a4..HEAD`, con el spec de 3c y este plan como referencia. Lo importante y lo barato se corrige en una ronda de corrección; lo demás se anota en la bitácora con una línea `Ruling:`.

---

### Task C12: Teléfono: release, capturas del rezo y revisión del usuario (controlador)

**Files:**
- Create: `docs/verificacion-ronda-3c.md`

Lo hace el controlador con el usuario. Reglas del teléfono (Infinix X6871, serie `12432254AU103075`, adb en `C:\Users\Alejandro\AppData\Local\Android\Sdk\platform-tools\adb.exe`, en Git Bash con `MSYS_NO_PATHCONV=1`): nunca desinstalar ni borrar datos; instalar solo con `adb install -r` y detenerse si falla; antes de tocar la pantalla, revisar con `uiautomator dump` qué app está al frente y no tomar el control si el usuario la está usando; pedir permiso antes de cambiar un ajuste del teléfono y restaurarlo después. No volver a abrir el emulador.

- [ ] **Step 1: Compilar el release**

Run: `flutter build apk --release`
Expected: `Built build/app/outputs/flutter-apk/app-release.apk`. Anotar el tamaño en la bitácora.

- [ ] **Step 2: Instalar**

Run (Git Bash): `MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 install -r build/app/outputs/flutter-apk/app-release.apk`
Expected: `Success`. Si falla, detenerse y presentar opciones al usuario.

Avisar al usuario: después de esta versión no se debe instalar una anterior (no lee el archivo versión 3).

- [ ] **Step 3: Capturas de los colores del rezo**

Pedir al usuario que elija: (A) que el controlador tome las capturas con `adb exec-out screencap -p` mientras el usuario no usa el teléfono, o (B) que el usuario las tome y las comparta. Se necesitan tres: un paso de oraciones iniciales (azul), un paso de un misterio (morado) y un paso de oraciones finales (verde). Mostrarlas al usuario y preguntar si los tonos se ven agradables; si pide un ajuste, se hace en `lib/theme/seccion_colores.dart` con la auditoría de contraste en verde, como una corrección aparte.

- [ ] **Step 4: Lista para el usuario**

Darle al usuario esta lista para revisar en su teléfono:
1. En Mis rosarios aparecen Divina Misericordia, Siete Dolores de María y Por los difuntos; se pueden abrir, editar, duplicar y borrar.
2. Siete Dolores muestra sus 7 dolores numerados y se reza completo.
3. Un rosario en blanco muestra sus 5 misterios numerados; "Agregar otro misterio" funciona con cada anuncio.
4. En el editor de misterios, el selector "Misterios" y los campos de meditación con "Quitar" y "Agregar otro misterio".
5. "A partir de un rosario existente" lista el tradicional y todos tus rosarios.
6. "Crear oración" ya no tiene "Pegar" (sigue dentro de "Escribir").
7. En Mis oraciones el buscador y el filtro se quedan arriba.
8. "Misterios de la semana" en el menú, con el de hoy marcado.
9. El rezo, los recordatorios, Configuración y Acerca de con el acabado nuevo.

- [ ] **Step 5: Cierre**

Escribir `docs/verificacion-ronda-3c.md` con los resultados del usuario (una tabla como `docs/verificacion-rediseno.md`), correr `graphify update .`, anotar en la bitácora y hacer commit:

```bash
git add docs/verificacion-ronda-3c.md
git commit -m "docs: verificación de la ronda 3c en el teléfono" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Lo que el usuario pida cambiar se convierte en una ronda nueva (diseño corto, luego plan). Después siguen la etapa 6b (voz) y las Tasks 19, 20 y 21. **No** hacer push, PR ni merge sin autorización del usuario.
