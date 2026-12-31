# Guía de la app y rosario de «Comenzar a Rezar» — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Las tareas marcadas **(controlador)** las hace el controlador, no un subagente: usan el emulador, el CI, la carpeta del Escritorio y Google Drive.

**Goal:** La primera vez que se abre la app, una guía animada de 7 pasos explica cómo usarla (y se vuelve a ver desde el menú); «Comenzar a Rezar» empieza el rosario que cada quien elija.

**Architecture:**
- `PreferencesService` gana dos preferencias que "Restablecer configuración" no toca: `pref_guia_vista` y `pref_rosario_inicio`.
- Una función pura (`lib/logic/rosario_de_inicio.dart`) decide qué rosario empieza. Inicio, la hoja "Elige qué rosario empieza" y "Mis rosarios" la usan las tres, así nunca discrepan.
- La guía es `GuiaScreen`: un `PageView` de 7 pasos con dibujos hechos con widgets (`IlustracionGuia`). Al iniciar, después de revisar si llegó un texto compartido, `PrincipalScreen` la abre si no se ha visto. No la abre si la app se abrió con un texto compartido o con un aviso.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, provider 6.1.5, shared_preferences 2.5, flutter_local_notifications 22.3.3. Sin dependencias nuevas.

**Spec:** `docs/superpowers/specs/2026-12-21-guia-y-rosario-de-inicio-design.md` (commit `7c4b5ba`). Leerlo antes de empezar: este plan argumenta desde él.

> Todo el código de las Tasks 1-10 se probó en una copia de la rama en `7c4b5ba`: `flutter analyze` sin avisos y `flutter test` completo en verde (1310 pruebas, 6 min 11 s). Si algo no coincide con lo que ves en el código, el código manda: detente y avisa al controlador.

## Global Constraints

- No new dependencies. No automatic formatter (do not run `dart format`). No `// ignore:`. Max 120 columns. Colors only in `lib/theme/`. Visible text in Mexican Spanish; comments in Spanish.
- Never modify test/logic/pasos_tradicional_test.dart, test/fixtures/pasos_tradicional.json, test/support/resumen_pasos.dart or test/fixtures/datos_version_1.json. The traditional rosary has 93 steps.
- Buttons use `EtiquetaBoton`; tap targets ≥ 48 dp; content limited to `AppTokens.anchoMaximo`; side margins with `AppTokens.margenLateral`; WCAG contrast 4.5:1 (3:1 large text).
- Commits with explicit paths (never `git add -A` / `git add .`); every commit message ends with the line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Never read or touch android/key.properties, *.jks, *.keystore.
- Each task ends with `flutter analyze` clean and its tests green; the full `flutter test` must stay green.

Además, reglas de este proyecto que aplican aquí:

- Rama `constructor-rosarios`. Solo el controlador sube, con `git -c http.sslBackend=schannel push origin constructor-rosarios`. PR y merge solo con autorización del dueño.
- Los comandos son de Git Bash, desde la raíz del repo. `flutter analyze` correcto termina en `No issues found!`; `flutter test` correcto, en `All tests passed!` (la prueba completa tarda unos 6 minutos).
- Los manejadores de semántica de las pruebas se liberan con `try/finally`, no con `addTearDown`.
- Los contadores usan espacios duros: `'Paso 1\u00A0de\u00A07'`.
- La fuente de pruebas es cuadrada y casi el doble de ancha que la real: un desborde que solo sale en pruebas se confirma en el emulador antes de rediseñar.
- Hay líneas viejas de más de 120 columnas: no se tocan. Las líneas nuevas o cambiadas no pasan de 120.
- Las pruebas nuevas que se "agregan al final de `main()`" van antes de su `}` final, separadas de la anterior por una línea en blanco.

## Decisiones que el spec dejó abiertas

El dueño pidió no hacerle preguntas. Cada decisión dice lo que cuesta si es incorrecta.

| # | Decisión | Costo si es incorrecta |
|---|---|---|
| D1 | La guía tampoco sale sola si la app se abrió al tocar un aviso o con una alarma (antimeta del spec). Se sabe con `getNotificationAppLaunchDetails()` del plugin que ya está. Esa vez no se marca como vista. | Quien actualiza y abre la app desde un recordatorio ve la guía en la siguiente apertura normal, no en esa. |
| D2 | Se marca como vista cuando la pantalla de la guía se cierra (un `PopScope` atiende Empezar, Saltar y Atrás). Si el sistema mata la app con la guía abierta, vuelve a salir. | Una aparición más. |
| D3 | "Empezar" solo cierra la guía; no empieza un rosario. | Un toque más en «Comenzar a Rezar». |
| D4 | Cada ilustración da 2 vueltas de 2.4 s (4.8 s) y se queda quieta. Así cumple WCAG 2.2.2 (lo que se mueve solo más de 5 s debe poder detenerse) y `pumpAndSettle` termina en las pruebas. | Se ve menos "viva"; se cambia `IlustracionGuia.vueltas`. |
| D5 | "Saltar" se queda arriba a la derecha en los 7 pasos, también en el último. | En el paso 7 hace lo mismo que "Empezar". |
| D6 | La línea de Inicio es un `TextButton` entre «Comenzar a Rezar» y «Mis rosarios», con `EtiquetaBoton('<nombre> · Cambiar')`: una sola línea que se reduce si no cabe. El lector oye "Rosario que empieza: <nombre>. Cambiar". | Con letra al 300 % un nombre muy largo se ve pequeño; la hoja lo muestra completo. |
| D7 | La hoja "Elige qué rosario empieza" usa `isScrollControlled: true`: con letra al 300 % en horizontal, un nombre de varias líneas no cabía en la altura por omisión y no se podía tocar. | La hoja puede crecer hasta la pantalla entera. |
| D8 | Elegir "Rosario tradicional" guarda `null` (borra la clave); el resolutor también acepta el id `app:tradicional`. | Ninguno funcional. |
| D9 | La marca de "Mis rosarios" es un ícono `play_circle_outline` y el texto en `bodyMedium` seminegrita con `colorScheme.primary`. "Usar en Comenzar a Rezar" va primero en el menú ⋮. El botón del tradicional va junto a "Rezar", en un `Wrap`. | Solo de apariencia. |
| D10 | Los títulos de la guía usan `TituloTarjeta` (con letra muy grande se reduce para no partir una palabra) y el texto, `bodyLarge`. Los dos van alineados a la izquierda y con los colores de texto del tema. La auditoría de contraste los revisa sobre el degradado de Inicio en las 4 variantes. | Solo de apariencia. |
| D11 | "Paso N de 7" se anuncia con espacios duros y como región viva (`liveRegion`): el lector lo dice al cambiar de paso. | Ninguno: se oye igual. |
| D12 | El control de letra del paso 7 se saca de Configuración a `ControlTamanoTexto` y las dos pantallas usan el mismo widget. | Ninguno: el mismo árbol de widgets. |

## Review Focus

1. **La app se abre al tocar un recordatorio y la guía no se ha visto** (quien actualiza desde la versión anterior y tiene avisos): debe verse Inicio, no la guía, y la guía no queda marcada como vista. Prueba en la Task 9 (y la detección, en la Task 8).
2. **Llega un texto compartido con la guía abierta** (la app ya estaba abierta): "Nueva oración" se abre encima de la guía. Prueba en la Task 9.
3. **Dos toques rápidos en "Saltar" o "Empezar"**: solo se cierra la guía; nunca se cierra también la pantalla de abajo. Prueba en la Task 6, con "Saltar"; "Empezar" usa el mismo `Navigator.pop`. En la copia de prueba pasó sin necesidad de un candado.
4. **El rosario elegido se vacía y después vuelve con "Deshacer"**: mientras está vacío empieza el tradicional; al volver, vuelve a ser el elegido, porque la preferencia nunca se borra. Prueba en la Task 3.
5. **Letra al 300 % en 640 × 360 con un nombre largo ("Siete Dolores de María")**: en la hoja se puede tocar cada opción, y en Inicio la línea queda en un renglón sin tapar nada. Prueba en la Task 10 (recorrido en `responsivo_test`); la causa se arregla desde la Task 3 (D7).

## Mapa de archivos

| Archivo | Qué hace | Task |
|---|---|---|
| `lib/services/preferences_service.dart` | `guiaVista`/`marcarGuiaVista`, `rosarioDeInicio`/`elegirRosarioDeInicio` | 1 |
| `test/support/app_harness.dart` | `preferenciasDePrueba` da la guía por vista | 1 |
| `lib/logic/rosario_de_inicio.dart` (nuevo) | `rosarioDeInicio(...)`, `rosariosParaInicio(...)` | 2 |
| `lib/widgets/elegir_rosario_de_inicio.dart` (nuevo) | hoja "Elige qué rosario empieza" | 3 |
| `lib/screens/inicio_screen.dart` | empieza el rosario resuelto; línea "· Cambiar" | 3 |
| `lib/screens/mis_rosarios_screen.dart` | marca, opción del menú, botón del tradicional | 4 |
| `lib/widgets/ilustracion_guia.dart` (nuevo) | los 7 dibujos animados | 5 |
| `lib/screens/guia_screen.dart` (nuevo) | la guía: pasos, botones, puntos, semántica | 6, 7 |
| `lib/widgets/control_tamano_texto.dart` (nuevo) | control de letra compartido | 7 |
| `lib/screens/configuracion_screen.dart` | usa `ControlTamanoTexto` | 7 |
| `lib/services/notifications_gateway.dart`, `lib/services/notification_service.dart` | saber si un aviso abrió la app | 8 |
| `lib/screens/principal_screen.dart` | abre la guía la primera vez | 9 |
| `lib/widgets/app_drawer.dart` | "Cómo usar la app" | 9 |
| `test/support/recorridos_app.dart` | recorridos de la guía y de "Cambiar" | 10 |

---

### Task 1: Preferencias de la guía y del rosario de inicio

**Files:**
- Modify: `lib/services/preferences_service.dart`
- Modify: `test/support/app_harness.dart:22-26`
- Test: `test/services/preferences_service_test.dart`

**Interfaces:**
- Consumes: nada.
- Produces:
  - `bool PreferencesService.guiaVista` y `void PreferencesService.marcarGuiaVista()` (clave `pref_guia_vista`).
  - `String? PreferencesService.rosarioDeInicio` y `void PreferencesService.elegirRosarioDeInicio(String? id)`. La clave es `pref_rosario_inicio`; `null` es el tradicional y borra la clave.
  - `preferenciasDePrueba(valores)` guarda `{'pref_guia_vista': true, ...valores}`: toda prueba abre en Inicio salvo que pase `{'pref_guia_vista': false}`. `appDePrueba`, `dependenciasDePrueba` y `envolver` reciben sus preferencias de aquí.

- [ ] **Step 1: Escribir las pruebas que fallan.** Agregar al final de `main()` en `test/services/preferences_service_test.dart`:

```dart
  group('guía de la app', () {
    test('sin nada guardado no se ha visto; marcada se recuerda y restablecer no la borra', () async {
      SharedPreferences.setMockInitialValues({});
      final p = PreferencesService(await SharedPreferences.getInstance());
      expect(p.guiaVista, isFalse);
      p.marcarGuiaVista();
      expect(p.guiaVista, isTrue);
      p.resetToDefaults();
      expect(p.guiaVista, isTrue);
      expect(PreferencesService(await SharedPreferences.getInstance()).guiaVista, isTrue);
    });

    test('marcarla otra vez no avisa de nuevo', () async {
      SharedPreferences.setMockInitialValues({});
      final p = PreferencesService(await SharedPreferences.getInstance());
      var avisos = 0;
      p.addListener(() => avisos++);
      p
        ..marcarGuiaVista()
        ..marcarGuiaVista();
      expect(avisos, 1);
    });

    test('las pruebas la dan por vista salvo que pidan lo contrario', () async {
      expect((await preferenciasDePrueba()).guiaVista, isTrue);
      expect((await preferenciasDePrueba({'pref_guia_vista': false})).guiaVista, isFalse);
    });
  });

  group('rosario de inicio', () {
    test('por omisión es el tradicional', () async {
      expect((await preferenciasDePrueba()).rosarioDeInicio, isNull);
    });

    test('se guarda y se recupera; null vuelve al tradicional y borra lo guardado', () async {
      final p = await preferenciasDePrueba();
      p.elegirRosarioDeInicio('r1');
      final guardado = await SharedPreferences.getInstance();
      expect(guardado.getString('pref_rosario_inicio'), 'r1');
      expect(PreferencesService(guardado).rosarioDeInicio, 'r1');
      p.elegirRosarioDeInicio(null);
      expect(p.rosarioDeInicio, isNull);
      expect(guardado.containsKey('pref_rosario_inicio'), isFalse);
    });

    test('restablecer la configuración no lo cambia', () async {
      final p = await preferenciasDePrueba({'pref_rosario_inicio': 'r1'});
      p.resetToDefaults();
      expect(p.rosarioDeInicio, 'r1');
      expect(PreferencesService(await SharedPreferences.getInstance()).rosarioDeInicio, 'r1');
    });

    test('lo guardado dañado o vacío vuelve al tradicional', () async {
      for (final guardado in <Map<String, Object>>[
        {'pref_rosario_inicio': 7},
        {'pref_rosario_inicio': ''},
      ]) {
        expect((await preferenciasDePrueba(guardado)).rosarioDeInicio, isNull, reason: '$guardado');
      }
    });

    test('avisa al cambiar y no avisa si se elige el mismo', () async {
      final p = await preferenciasDePrueba();
      var avisos = 0;
      p.addListener(() => avisos++);
      p
        ..elegirRosarioDeInicio('r1')
        ..elegirRosarioDeInicio('r1')
        ..elegirRosarioDeInicio(null);
      expect(avisos, 2);
    });
  });
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/services/preferences_service_test.dart` → FAIL al compilar: `guiaVista`, `marcarGuiaVista`, `rosarioDeInicio` y `elegirRosarioDeInicio` no existen.

- [ ] **Step 3: Implementar.** En `lib/services/preferences_service.dart`:

Al final de la lista del constructor, reemplazar `_avisoVocesNaturales = _prefs.get(_kAvisoVocesNaturales) == true;` por:

```dart
        _avisoVocesNaturales = _prefs.get(_kAvisoVocesNaturales) == true,
        _guiaVista = _prefs.get(_kGuiaVista) == true,
        _rosarioDeInicio = _leerRosarioDeInicio(_prefs);
```

Después de `static const String _kAvisoVocesNaturales = 'pref_aviso_voces_naturales';`:

```dart
  static const String _kGuiaVista = 'pref_guia_vista';
  static const String _kRosarioDeInicio = 'pref_rosario_inicio';
```

Después de `bool _avisoVocesNaturales;`:

```dart
  bool _guiaVista;
  String? _rosarioDeInicio;
```

Antes de `void updateTextScaleFactor(double factor) {`:

```dart
  /// Si ya se vio la guía de la app (terminada, saltada o cerrada con Atrás). "Restablecer configuración" no lo borra.
  bool get guiaVista => _guiaVista;

  void marcarGuiaVista() {
    if (_guiaVista) return;
    _guiaVista = true;
    unawaited(_prefs.setBool(_kGuiaVista, true));
    notifyListeners();
  }

  /// El id del rosario que empieza con «Comenzar a Rezar»; `null` es el tradicional. "Restablecer configuración" no
  /// lo cambia: es una elección sobre qué se reza, no una preferencia de pantalla.
  String? get rosarioDeInicio => _rosarioDeInicio;

  /// Con `null`, vuelve al tradicional.
  void elegirRosarioDeInicio(String? id) {
    if (id == _rosarioDeInicio) return;
    _rosarioDeInicio = id;
    if (id == null) {
      unawaited(_prefs.remove(_kRosarioDeInicio));
    } else {
      unawaited(_prefs.setString(_kRosarioDeInicio, id));
    }
    notifyListeners();
  }

```

Antes de `static VelocidadVoz _leerVelocidad(`:

```dart
  /// Lo que no sea un texto con algo escrito se ignora: empieza el tradicional.
  static String? _leerRosarioDeInicio(SharedPreferences prefs) {
    final valor = prefs.get(_kRosarioDeInicio);
    return valor is String && valor.isNotEmpty ? valor : null;
  }

```

`resetToDefaults` no cambia: sus claves siguen siendo las 6 de hoy.

En `test/support/app_harness.dart`, reemplazar `preferenciasDePrueba` por:

```dart
/// Preferencias de prueba, vacías o con [valores] ya guardados. La guía de la app se da por vista para que la app
/// abra en Inicio; una prueba de la guía pasa `{'pref_guia_vista': false}`.
Future<PreferencesService> preferenciasDePrueba([Map<String, Object> valores = const {}]) async {
  SharedPreferences.setMockInitialValues({'pref_guia_vista': true, ...valores});
  return PreferencesService(await SharedPreferences.getInstance());
}
```

- [ ] **Step 4: Ver que pasan.** `flutter test test/services/preferences_service_test.dart` → PASS.

- [ ] **Step 5: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/services/preferences_service.dart test/support/app_harness.dart test/services/preferences_service_test.dart
git commit -F - <<'EOF'
feat: preferencias de la guía vista y del rosario que empieza con Comenzar a Rezar

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 2: Qué rosario empieza (función pura)

**Files:**
- Create: `lib/logic/rosario_de_inicio.dart`
- Test: `test/logic/rosario_de_inicio_test.dart`

**Interfaces:**
- Consumes: `motivoParaNoRezar(Rosario, Map<String, Oracion>)` de `lib/logic/edicion_rosario.dart`; `rosarioTradicional` de `lib/data/rosario_tradicional.dart`.
- Produces:
  - `Rosario rosarioDeInicio({required String? id, required List<Rosario> propios, required Map<String, Oracion> oraciones})`: devuelve el mismo objeto (`same`) que está en `propios`, o `rosarioTradicional`.
  - `List<Rosario> rosariosParaInicio(List<Rosario> propios, Map<String, Oracion> oraciones)`: el tradicional primero y después los propios que se pueden rezar, en su orden.
  - Quien llama pasa `biblioteca.rosariosPropios` (incluye los rosarios incluidos) y `biblioteca.mapaOraciones`.

- [ ] **Step 1: Escribir la prueba que falla.** Crear `test/logic/rosario_de_inicio_test.dart`:

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_de_inicio.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Rosario conMisterios(String id, String nombre) =>
      Rosario(id: id, nombre: nombre, tipo: TipoRosario.propio, partes: [BloqueMisterios(id: '$id-b')]);

  final propio = conMisterios('r1', 'De mi familia');
  const vacio = Rosario(id: 'r2', nombre: 'Vacío', tipo: TipoRosario.propio, partes: []);
  final largo = Rosario(id: 'r3', nombre: 'Muy largo', tipo: TipoRosario.propio, partes: [
    ParteLibre(
      id: 'p1',
      nombre: 'Glorias',
      elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('gloria'), veces: 99)],
      misterios: const SinMisterios(vueltas: 20),
    ),
  ]);
  final otro = conMisterios('r4', 'Por la paz');

  Rosario resolver(String? id) =>
      rosarioDeInicio(id: id, propios: [propio, vacio, largo, otro], oraciones: oracionesDeLaApp);

  test('sin id empieza el tradicional', () {
    expect(resolver(null), same(rosarioTradicional));
  });

  test('con el id del tradicional empieza el tradicional', () {
    expect(resolver(rosarioTradicional.id), same(rosarioTradicional));
  });

  test('con el id de un rosario propio que se puede rezar empieza ese', () {
    expect(resolver('r1'), same(propio));
    expect(resolver('r4'), same(otro));
  });

  test('si el rosario elegido se borró empieza el tradicional', () {
    expect(resolver('borrado'), same(rosarioTradicional));
  });

  test('si el rosario elegido quedó vacío o es demasiado largo empieza el tradicional', () {
    expect(resolver('r2'), same(rosarioTradicional));
    expect(resolver('r3'), same(rosarioTradicional));
  });

  test('se elige entre el tradicional y los propios que se pueden rezar, en el orden de Mis rosarios', () {
    expect(rosariosParaInicio([propio, vacio, otro, largo], oracionesDeLaApp), [rosarioTradicional, propio, otro]);
    expect(rosariosParaInicio(const [], oracionesDeLaApp), [rosarioTradicional]);
  });
}
```

- [ ] **Step 2: Ver que falla.** `flutter test test/logic/rosario_de_inicio_test.dart` → FAIL al compilar: no existe `package:app_resar_rosario/logic/rosario_de_inicio.dart`.

- [ ] **Step 3: Implementar.** Crear `lib/logic/rosario_de_inicio.dart`:

```dart
import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'edicion_rosario.dart';

/// El rosario que empieza con «Comenzar a Rezar»: el de [id] entre los [propios] si se puede rezar; si no hay [id],
/// si ese rosario ya no existe o si no se puede rezar, el tradicional. Nunca borra la elección: si el rosario vuelve
/// (por ejemplo, con "Deshacer"), vuelve a empezar ese.
Rosario rosarioDeInicio({
  required String? id,
  required List<Rosario> propios,
  required Map<String, Oracion> oraciones,
}) {
  if (id == null) return rosarioTradicional;
  for (final r in propios) {
    if (r.id == id) return motivoParaNoRezar(r, oraciones) == null ? r : rosarioTradicional;
  }
  return rosarioTradicional;
}

/// Los rosarios que se pueden elegir para «Comenzar a Rezar», en el orden de "Mis rosarios": el tradicional y los
/// [propios] que se pueden rezar.
List<Rosario> rosariosParaInicio(List<Rosario> propios, Map<String, Oracion> oraciones) => [
      rosarioTradicional,
      for (final r in propios)
        if (motivoParaNoRezar(r, oraciones) == null) r,
    ];
```

- [ ] **Step 4: Ver que pasa.** `flutter test test/logic/rosario_de_inicio_test.dart` → PASS (6 pruebas).

- [ ] **Step 5: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/logic/rosario_de_inicio.dart test/logic/rosario_de_inicio_test.dart
git commit -F - <<'EOF'
feat: función que decide qué rosario empieza con Comenzar a Rezar

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 3: Inicio empieza el rosario elegido y dice cuál es

**Files:**
- Create: `lib/widgets/elegir_rosario_de_inicio.dart`
- Modify: `lib/screens/inicio_screen.dart:7-15,41-42,122-144`
- Test: `test/screens/inicio_screen_test.dart` (nuevo)

**Interfaces:**
- Consumes: Task 1 (`rosarioDeInicio`, `elegirRosarioDeInicio`), Task 2 (`rosarioDeInicio(...)`, `rosariosParaInicio(...)`).
- Produces:
  - `Future<void> mostrarElegirRosarioDeInicio(BuildContext context)` en `lib/widgets/elegir_rosario_de_inicio.dart`. Su título es "Elige qué rosario empieza" y tiene un `ListTile` por rosario, con `selected: true` en el elegido.
  - En Inicio, el texto visible `'<nombre> · Cambiar'` (por ejemplo `Rosario tradicional · Cambiar`) y la etiqueta para el lector `Rosario que empieza: <nombre>. Cambiar`. Las Tasks 10 y 11 los buscan con ese texto exacto.

- [ ] **Step 1: Escribir la prueba que falla.** Crear `test/screens/inicio_screen_test.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/screens/inicio_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';
import '../support/app_harness.dart';
import '../support/recorridos_app.dart';
import '../support/resumen_pasos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibliotecaService biblioteca;
  late RosarioSession sesion;

  setUp(() {
    biblioteca = BibliotecaService(almacen: AlmacenEnMemoria());
    sesion = RosarioSession(reloj: () => lunes);
  });

  Future<PreferencesService> mostrar(WidgetTester tester, {Map<String, Object> preferencias = const {}}) async {
    final p = await preferenciasDePrueba(preferencias);
    await tester.pumpWidget(envolver(const InicioScreen(), preferencias: p, biblioteca: biblioteca, sesion: sesion));
    await tester.pumpAndSettle();
    return p;
  }

  void sonLosPasosDeSiempre() {
    final referencia = File('test/fixtures/pasos_tradicional.json').readAsStringSync();
    expect(jsonEncode(resumenPasos(sesion.pasos)), jsonEncode(jsonDecode(referencia)));
  }

  testWidgets('sin elegir nada, dice que empieza el tradicional y da los mismos 93 pasos de siempre', (tester) async {
    await mostrar(tester);
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    expect(sesion.pasos, hasLength(93));
    sonLosPasosDeSiempre();
  });

  testWidgets('empieza el rosario elegido, como «Rezar» en Mis rosarios', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    expect(sesion.pasos, hasLength(65)); // 5 misterios: anuncio, Padre Nuestro, 10 Ave Marías y Gloria
    expect(sesion.pasos.first.nombreParte, 'Misterios del día');
  });

  testWidgets('si el elegido se borró, vuelve al tradicional sin olvidar la elección', (tester) async {
    final p = await mostrar(tester, preferencias: {'pref_rosario_inicio': 'ya-no-existe'});
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await tester.tap(find.text('Comenzar a Rezar'));
    await tester.pump();
    sonLosPasosDeSiempre();
    expect(p.rosarioDeInicio, 'ya-no-existe');
  });

  testWidgets('si el elegido quedó vacío, vuelve al tradicional', (tester) async {
    final r = await biblioteca.crearRosario('Sin oraciones');
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
  });

  testWidgets('si el elegido se vacía y luego se deshace, vuelve a ser el que empieza', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
    await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
    await biblioteca.guardarRosario(r.copyWith(partes: const []));
    await tester.pump();
    expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    await biblioteca.guardarRosario(r);
    await tester.pump();
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
  });

  testWidgets('la línea cambia en cuanto se elige otro rosario', (tester) async {
    final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: false);
    final p = await mostrar(tester);
    p.elegirRosarioDeInicio(r.id);
    await tester.pump();
    expect(find.text('De mi familia · Cambiar'), findsOneWidget);
  });

  group('Cambiar', () {
    setUp(() => biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())));

    testWidgets('lista el tradicional y los rosarios que se pueden rezar, en orden, con el elegido marcado',
        (tester) async {
      await biblioteca.cargar();
      await biblioteca.crearRosario('Sin oraciones');
      await mostrar(tester);
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      expect(find.text('Elige qué rosario empieza'), findsOneWidget);
      final nombres = ['Rosario tradicional', 'Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos'];
      final alturas = [for (final n in nombres) tester.getRect(find.widgetWithText(ListTile, n)).top];
      expect(alturas, [...alturas]..sort());
      expect(find.text('Sin oraciones'), findsNothing);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Rosario tradicional')).selected, isTrue);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Divina Misericordia')).selected, isFalse);
    });

    testWidgets('tocar uno lo guarda y cierra la hoja; el tradicional vuelve a "sin elección"', (tester) async {
      await biblioteca.cargar();
      final divina = biblioteca.rosariosPropios.firstWhere((r) => r.nombre == 'Divina Misericordia');
      final p = await mostrar(tester);
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      await tocar(tester, find.text('Divina Misericordia'));
      expect(find.text('Elige qué rosario empieza'), findsNothing);
      expect(p.rosarioDeInicio, divina.id);
      expect(find.text('Divina Misericordia · Cambiar'), findsOneWidget);

      await tocar(tester, find.text('Divina Misericordia · Cambiar'));
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Divina Misericordia')).selected, isTrue);
      await tocar(tester, find.text('Rosario tradicional'));
      expect(p.rosarioDeInicio, isNull);
      expect(find.text('Rosario tradicional · Cambiar'), findsOneWidget);
    });
  });

  testWidgets('la línea mide 48 dp o más, y el lector de pantalla la lee y la activa', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await mostrar(tester);
      final linea = find.ancestor(of: find.text('Rosario tradicional · Cambiar'), matching: find.byType(TextButton));
      expect(tester.getSize(linea).height, greaterThanOrEqualTo(48));
      const lectura = 'Rosario que empieza: Rosario tradicional. Cambiar';
      expect(find.bySemanticsLabel(lectura), findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(lectura));
      await tester.pumpAndSettle();
      expect(find.text('Elige qué rosario empieza'), findsOneWidget);
    } finally {
      semantica.dispose();
    }
  });
}
```

- [ ] **Step 2: Ver que falla.** `flutter test test/screens/inicio_screen_test.dart` → FAIL: `Expected: exactly one matching candidate` para `Rosario tradicional · Cambiar` (y "Comenzar a Rezar" sigue dando el tradicional con un rosario elegido).

- [ ] **Step 3: Implementar.**

Crear `lib/widgets/elegir_rosario_de_inicio.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/rosario_de_inicio.dart';
import '../services/biblioteca_service.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Hoja "Elige qué rosario empieza": el tradicional y los rosarios propios que se pueden rezar, en el orden de
/// "Mis rosarios", con el elegido marcado. Tocar uno lo guarda y cierra la hoja.
Future<void> mostrarElegirRosarioDeInicio(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      // Con letra grande en horizontal, la hoja puede crecer hasta la pantalla entera: un nombre largo ocupa varias
      // líneas y debe caber completo.
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _ElegirRosarioDeInicio(),
    );

class _ElegirRosarioDeInicio extends StatelessWidget {
  const _ElegirRosarioDeInicio();

  @override
  Widget build(BuildContext context) {
    final preferencias = context.watch<PreferencesService>();
    final biblioteca = context.watch<BibliotecaService>();
    final oraciones = biblioteca.mapaOraciones;
    final propios = biblioteca.rosariosPropios;
    final elegido = rosarioDeInicio(id: preferencias.rosarioDeInicio, propios: propios, oraciones: oraciones);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.espacioL, 0, AppTokens.espacioL, AppTokens.espacioS),
              child: Semantics(
                header: true,
                child: Text('Elige qué rosario empieza', style: AppTheme.tituloTarjeta(context)),
              ),
            ),
            for (final r in rosariosParaInicio(propios, oraciones))
              ListTile(
                selected: r.id == elegido.id,
                leading: Icon(r.id == elegido.id ? Icons.check_circle : Icons.circle_outlined),
                title: Text(r.nombre),
                onTap: () {
                  // El tradicional se guarda como "sin elección".
                  preferencias.elegirRosarioDeInicio(r.id == rosarioTradicional.id ? null : r.id);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}
```

En `lib/screens/inicio_screen.dart`:

Imports: reemplazar

```dart
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
```

por

```dart
import '../data/rosario_tradicional.dart';
import '../logic/rosario_de_inicio.dart';
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../services/biblioteca_service.dart';
import '../services/preferences_service.dart';
```

y agregar `import '../widgets/elegir_rosario_de_inicio.dart';` justo antes de `import '../widgets/etiqueta_boton.dart';`.

Al inicio de `build`, reemplazar

```dart
    final sesion = context.watch<RosarioSession>();
    final secciones = context.secciones;
```

por

```dart
    final sesion = context.watch<RosarioSession>();
    final biblioteca = context.watch<BibliotecaService>();
    final oraciones = biblioteca.mapaOraciones;
    final rosario = rosarioDeInicio(
      id: context.watch<PreferencesService>().rosarioDeInicio,
      propios: biblioteca.rosariosPropios,
      oraciones: oraciones,
    );
    final secciones = context.secciones;
```

En el `onPressed` de «Comenzar a Rezar», reemplazar

```dart
                            HapticFeedback.lightImpact();
                            sesion.comenzar();
                          },
```

por

```dart
                            HapticFeedback.lightImpact();
                            // El tradicional empieza exactamente como siempre: los mismos 93 pasos.
                            if (rosario.id == rosarioTradicional.id) {
                              sesion.comenzar();
                            } else {
                              sesion.comenzar(rosario: rosario, oraciones: oraciones);
                            }
                          },
```

Entre el `FilledButton` y el `TextButton` de «Mis rosarios» (es decir, justo antes de `TextButton(` con `onPressed: () => Navigator.push(`), agregar:

```dart
                        // Qué rosario empieza; toda la línea abre la hoja para elegir otro.
                        TextButton(
                          onPressed: () => mostrarElegirRosarioDeInicio(context),
                          style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                          child: Semantics(
                            label: 'Rosario que empieza: ${rosario.nombre}. Cambiar',
                            excludeSemantics: true,
                            child: EtiquetaBoton('${rosario.nombre} · Cambiar'),
                          ),
                        ),
```

El `Semantics` va dentro del botón: así el botón conserva su acción de toque y toma esta etiqueta. La prueba lo activa con `tester.semantics.tap`.

- [ ] **Step 4: Ver que pasa.** `flutter test test/screens/inicio_screen_test.dart` → PASS (9 pruebas).

- [ ] **Step 5: Verificar lo de alrededor.**
  - `flutter test test/screens/principal_screen_test.dart test/pulido_test.dart test/app_test.dart test/constructor_completo_test.dart` → PASS. Son las pruebas de Inicio con letra grande y de los 93 pasos.
  - `flutter test test/responsivo_test.dart test/accesibilidad/auditoria_contraste_test.dart --name "inicio, menú y misterios del día"` → PASS (16).
  - `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/widgets/elegir_rosario_de_inicio.dart lib/screens/inicio_screen.dart test/screens/inicio_screen_test.dart
git commit -F - <<'EOF'
feat: Comenzar a Rezar empieza el rosario elegido e Inicio dice cuál es, con Cambiar para elegir otro

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 4: "Mis rosarios" marca el elegido y deja elegir otro

**Files:**
- Modify: `lib/screens/mis_rosarios_screen.dart`
- Test: `test/screens/mis_rosarios_screen_test.dart`

**Interfaces:**
- Consumes: Task 1 (`rosarioDeInicio`, `elegirRosarioDeInicio`), Task 2 (`rosarioDeInicio(...)`).
- Produces: los textos `Empieza con «Comenzar a Rezar»` (marca) y `Usar en Comenzar a Rezar` (opción del menú ⋮ y botón del tradicional). La Task 10 los usa.

- [ ] **Step 1: Escribir las pruebas que fallan.** En `test/screens/mis_rosarios_screen_test.dart`:

Agregar `import 'package:app_resar_rosario/services/preferences_service.dart';` después del import de `biblioteca_service.dart`.

Reemplazar la función `mostrar` (hoy devuelve `Future<void>`) por esta, que además devuelve las preferencias. Las pruebas que ya existen siguen llamándola igual:

```dart
  Future<PreferencesService> mostrar(WidgetTester tester, {Map<String, Object> preferencias = const {}}) async {
    final p = await preferenciasDePrueba(preferencias);
    await tester.pumpWidget(
      envolver(const MisRosariosScreen(), preferencias: p, biblioteca: biblioteca, sesion: sesion),
    );
    await tester.pumpAndSettle();
    return p;
  }
```

Agregar al final de `main()`:

```dart
  group('rosario de «Comenzar a Rezar»', () {
    const marca = 'Empieza con «Comenzar a Rezar»';
    const usar = 'Usar en Comenzar a Rezar';
    Finder enLaTarjeta(String nombre, Finder hijo) =>
        find.descendant(of: find.widgetWithText(Card, nombre), matching: hijo);

    testWidgets('sin elegir nada, la marca está en el tradicional y no se ofrece usarlo', (tester) async {
      await mostrar(tester);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('el menú de un rosario propio lo elige; el tradicional ofrece volver', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
      final p = await mostrar(tester);
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      await tocar(tester, find.text(usar));
      expect(p.rosarioDeInicio, r.id);
      expect(enLaTarjeta('De mi familia', find.text(marca)), findsOneWidget);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsNothing);

      // El elegido ya no lo ofrece en su menú; solo queda el botón del tradicional.
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      expect(find.text('Duplicar'), findsOneWidget);
      expect(find.text(usar), findsOneWidget);
      Navigator.of(tester.element(find.text('Duplicar'))).pop();
      await tester.pumpAndSettle();

      await tocar(tester, enLaTarjeta('Rosario tradicional', find.text(usar)));
      expect(p.rosarioDeInicio, isNull);
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('un rosario que no se puede rezar no se ofrece', (tester) async {
      await biblioteca.crearRosario('Sin oraciones');
      await mostrar(tester);
      await tocar(tester, find.byTooltip('Opciones de Sin oraciones'));
      expect(find.text('Duplicar'), findsOneWidget);
      expect(find.text(usar), findsNothing);
    });

    testWidgets('si se borra el elegido, la marca vuelve al tradicional y la elección se guarda', (tester) async {
      final r = await biblioteca.crearRosarioEnBlanco('De mi familia', anunciarMisteriosDelDia: true);
      final p = await mostrar(tester, preferencias: {'pref_rosario_inicio': r.id});
      await tocar(tester, find.byTooltip('Opciones de De mi familia'));
      await tocar(tester, find.text('Eliminar'));
      await tocar(tester, find.widgetWithText(FilledButton, 'Eliminar'));
      expect(enLaTarjeta('Rosario tradicional', find.text(marca)), findsOneWidget);
      expect(find.text(usar), findsNothing);
      expect(p.rosarioDeInicio, r.id);
    });
  });
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/screens/mis_rosarios_screen_test.dart` → las 4 pruebas nuevas FAIL (no encuentran la marca ni "Usar en Comenzar a Rezar"); las demás PASS.

- [ ] **Step 3: Implementar.** En `lib/screens/mis_rosarios_screen.dart`:

Imports: agregar `import '../logic/rosario_de_inicio.dart';` después de `import '../logic/edicion_rosario.dart';`, y `import '../services/preferences_service.dart';` después de `import '../services/biblioteca_service.dart';`.

Reemplazar `enum _AccionRosario { duplicar, eliminar }` por:

```dart
enum _AccionRosario { usarEnInicio, duplicar, eliminar }
```

En `_MisRosariosScreenState.build`, reemplazar

```dart
    final propios = biblioteca.rosariosPropios;

    List<Widget> tarjetas(List<Rosario> rosarios) => [
          for (var i = 0; i < rosarios.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaRosario(key: ValueKey(rosarios[i].id), rosario: rosarios[i]),
          ],
        ];
```

por

```dart
    final propios = biblioteca.rosariosPropios;
    final deInicio = rosarioDeInicio(
      id: context.watch<PreferencesService>().rosarioDeInicio,
      propios: propios,
      oraciones: biblioteca.mapaOraciones,
    ).id;

    List<Widget> tarjetas(List<Rosario> rosarios) => [
          for (var i = 0; i < rosarios.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaRosario(key: ValueKey(rosarios[i].id), rosario: rosarios[i], deInicio: rosarios[i].id == deInicio),
          ],
        ];
```

y `_TarjetaRosario(rosario: rosarioTradicional),` por

```dart
          _TarjetaRosario(rosario: rosarioTradicional, deInicio: deInicio == rosarioTradicional.id),
```

En `_TarjetaRosario`, reemplazar

```dart
  const _TarjetaRosario({super.key, required this.rosario});

  final Rosario rosario;
```

por

```dart
  const _TarjetaRosario({super.key, required this.rosario, required this.deInicio});

  final Rosario rosario;

  /// Si es el que empieza con «Comenzar a Rezar».
  final bool deInicio;
```

En `_alElegir`, primer caso del `switch`:

```dart
      case _AccionRosario.usarEnInicio:
        context.read<PreferencesService>().elegirRosarioDeInicio(widget.rosario.id);
```

Debajo del resumen (`Text(resumen, style: AppTheme.resumen(context)),`), dentro de la misma columna:

```dart
                        if (widget.deInicio) ...[
                          const SizedBox(height: AppTokens.espacioXS),
                          const _MarcaDeInicio(),
                        ],
```

Reemplazar el `itemBuilder` del `PopupMenuButton` por:

```dart
                      itemBuilder: (_) => [
                        if (sePuedeRezar && !widget.deInicio)
                          const PopupMenuItem(
                            value: _AccionRosario.usarEnInicio,
                            child: Text('Usar en Comenzar a Rezar'),
                          ),
                        const PopupMenuItem(value: _AccionRosario.duplicar, child: Text('Duplicar')),
                        const PopupMenuItem(value: _AccionRosario.eliminar, child: Text('Eliminar')),
                      ],
```

Reemplazar el `Align(...)` que contiene el `FilledButton.tonalIcon` de "Rezar" por:

```dart
              Wrap(
                spacing: AppTokens.espacioS,
                runSpacing: AppTokens.espacioS,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: sePuedeRezar ? () => rezarRosario(context, rosario) : null,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const EtiquetaBoton('Rezar'),
                  ),
                  // La tarjeta del tradicional no tiene menú: aquí se vuelve a elegir.
                  if (rosario.esProtegido && !widget.deInicio)
                    TextButton(
                      onPressed: () => context.read<PreferencesService>().elegirRosarioDeInicio(null),
                      child: const EtiquetaBoton('Usar en Comenzar a Rezar'),
                    ),
                ],
              ),
```

Al final del archivo:

```dart
/// Marca de la tarjeta del rosario que empieza con «Comenzar a Rezar».
class _MarcaDeInicio extends StatelessWidget {
  const _MarcaDeInicio();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(Icons.play_circle_outline, size: 18, color: color),
        const SizedBox(width: AppTokens.espacioXS),
        Flexible(
          child: Text(
            'Empieza con «Comenzar a Rezar»',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 4: Ver que pasan.** `flutter test test/screens/mis_rosarios_screen_test.dart` → PASS (17).

- [ ] **Step 5: Verificar lo de alrededor.**
  - `flutter test test/screens/constructor_rosario_screen_test.dart test/rosarios_incluidos_completo_test.dart` → PASS.
  - `flutter test test/responsivo_test.dart test/accesibilidad/auditoria_contraste_test.dart --name "mis rosarios y constructor|rosarios incluidos|editar bloques"` → PASS (48): la marca pasa la auditoría de contraste en las 4 variantes.
  - `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/screens/mis_rosarios_screen.dart test/screens/mis_rosarios_screen_test.dart
git commit -F - <<'EOF'
feat: Mis rosarios marca el que empieza con Comenzar a Rezar y deja elegir otro

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 5: Las ilustraciones animadas de la guía

**Files:**
- Create: `lib/widgets/ilustracion_guia.dart`
- Test: `test/widgets/ilustracion_guia_test.dart`

**Interfaces:**
- Consumes: `context.secciones` (`lib/theme/seccion_colores.dart`), `AppTokens`.
- Produces: `enum Ilustracion { bienvenida, rezo, voz, rosarios, oraciones, recordatorios, letra }` (en el orden de los 7 pasos), `IlustracionGuia(Ilustracion tipo)`, `IlustracionGuia.alto == 160`, `IlustracionGuia.vuelta` (2.4 s) e `IlustracionGuia.vueltas` (2).

Cómo es cada una (D4: 4.8 s y quieta; en la fase 0 está en reposo, que es también como se ve sin animaciones):

| Paso | Dibujo | Movimiento |
|---|---|---|
| bienvenida | píldora del color de «Comenzar a Rezar» con un corazón | late (escala 1 → 1.08) |
| rezo | barra de avance, 3 renglones y un botón con flecha | la barra se llena del 30 % al 80 % |
| voz | bocina y 4 barras | las barras suben y bajan como ondas |
| rosarios | dos tarjetas | cambian de lugar |
| oraciones | libro y cámara | destello detrás de la cámara |
| recordatorios | campana y 7 días | la campana se mece |
| letra | ícono de tamaño de letra en un círculo | crece y vuelve |

- [ ] **Step 1: Escribir la prueba que falla.** Crear `test/widgets/ilustracion_guia_test.dart`:

```dart
import 'package:app_resar_rosario/widgets/ilustracion_guia.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> mostrar(WidgetTester tester, Ilustracion tipo, {double ancho = 280}) async {
    await tester.pumpWidget(envolver(
      Center(child: SizedBox(width: ancho, child: IlustracionGuia(tipo))),
      preferencias: await preferenciasDePrueba(),
    ));
  }

  for (final tipo in Ilustracion.values) {
    testWidgets('${tipo.name}: se mueve menos de 5 segundos y queda quieta', (tester) async {
      await mostrar(tester, tipo);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('si el teléfono pide quitar animaciones, ninguna se mueve', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final tipo in Ilustracion.values) {
      await mostrar(tester, tipo);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse, reason: tipo.name);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('son decorativas: el lector de pantalla no oye nada de ellas', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      for (final tipo in Ilustracion.values) {
        await tester.pumpWidget(envolver(
          Semantics(container: true, label: 'Marco', child: IlustracionGuia(tipo)),
          preferencias: await preferenciasDePrueba(),
        ));
        final nodo = tester.getSemantics(find.bySemanticsLabel('Marco'));
        expect(nodo.label, 'Marco', reason: tipo.name);
        expect(nodo.childrenCount, 0, reason: tipo.name);
      }
    } finally {
      semantica.dispose();
    }
  });

  testWidgets('no tienen texto, miden 160 de alto y caben en poco ancho', (tester) async {
    for (final tipo in Ilustracion.values) {
      for (final ancho in [280.0, 120.0]) {
        await mostrar(tester, tipo, ancho: ancho);
        final ilustracion = find.byType(IlustracionGuia);
        expect(find.descendant(of: ilustracion, matching: find.byType(Text)), findsNothing);
        expect(tester.getSize(ilustracion).height, IlustracionGuia.alto);
        expect(tester.getSize(ilustracion).width, lessThanOrEqualTo(ancho));
        expect(tester.takeException(), isNull, reason: '${tipo.name} en $ancho');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
```

- [ ] **Step 2: Ver que falla.** `flutter test test/widgets/ilustracion_guia_test.dart` → FAIL al compilar: no existe `ilustracion_guia.dart`.

- [ ] **Step 3: Implementar.** Crear `lib/widgets/ilustracion_guia.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';

/// Qué dibuja cada paso de la guía.
enum Ilustracion { bienvenida, rezo, voz, rosarios, oraciones, recordatorios, letra }

/// Dibujo animado de un paso de la guía, hecho con formas e íconos en los colores del tema. Es decorativo: el lector
/// de pantalla no lo lee. Se mueve [vueltas] veces (menos de 5 segundos) y queda quieto en su postura de descanso;
/// si el teléfono pide quitar animaciones, no se mueve.
class IlustracionGuia extends StatefulWidget {
  const IlustracionGuia(this.tipo, {super.key});

  final Ilustracion tipo;

  /// Alto que ocupa en la guía. Si no cabe a lo ancho, se reduce entera.
  static const double alto = 160;

  /// 2 vueltas de 2.4 s: 4.8 s, por debajo de los 5 s después de los cuales WCAG pide poder detenerla.
  static const Duration vuelta = Duration(milliseconds: 2400);
  static const int vueltas = 2;

  @override
  State<IlustracionGuia> createState() => _IlustracionGuiaState();
}

class _IlustracionGuiaState extends State<IlustracionGuia> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion =
      AnimationController(vsync: this, duration: IlustracionGuia.vuelta * IlustracionGuia.vueltas);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animacion.value = 1; // al final, la fase es 0: la postura de descanso
    } else if (_animacion.isDismissed) {
      _animacion.forward();
    }
  }

  @override
  void dispose() {
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: IlustracionGuia.alto,
        child: FittedBox(
          child: SizedBox(
            width: 200,
            height: 160,
            child: AnimatedBuilder(
              animation: _animacion,
              // La fase va de 0 a 1 en cada vuelta; en 0 el dibujo está en reposo.
              builder: (context, _) => _dibujo(context, (_animacion.value * IlustracionGuia.vueltas) % 1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dibujo(BuildContext context, double fase) {
    final secciones = context.secciones;
    final esquema = Theme.of(context).colorScheme;
    // 0 en reposo, 1 a mitad de la vuelta.
    final ola = math.sin(math.pi * fase);
    return switch (widget.tipo) {
      // Un botón que late, como «Comenzar a Rezar».
      Ilustracion.bienvenida => Center(
          child: Transform.scale(
            scale: 1 + 0.08 * ola,
            child: _caja(150, 56, secciones.iniciales.boton,
                child: Icon(Icons.favorite_rounded, size: 32, color: secciones.iniciales.sobreBoton)),
          ),
        ),
      // La barra de avance se llena sobre una oración, con el botón para seguir.
      Ilustracion.rezo => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              children: [
                _caja(180, 10, esquema.surfaceContainerHighest),
                _caja(180 * (0.3 + 0.5 * ola), 10, secciones.iniciales.boton),
              ],
            ),
            const SizedBox(height: AppTokens.espacioM),
            for (final ancho in const [160.0, 130.0, 150.0]) ...[
              _caja(ancho, 8, esquema.outlineVariant),
              const SizedBox(height: AppTokens.espacioS),
            ],
            const SizedBox(height: AppTokens.espacioS),
            _caja(72, 32, secciones.iniciales.boton,
                child: Icon(Icons.arrow_forward_rounded, size: 20, color: secciones.iniciales.sobreBoton)),
          ],
        ),
      // Una bocina con ondas de sonido.
      Ilustracion.voz => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.volume_up_rounded, size: 64, color: secciones.iniciales.boton),
            const SizedBox(width: AppTokens.espacioM),
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: AppTokens.espacioS),
              _caja(12, 24 + 56 * math.sin(math.pi * ((fase + i / 4) % 1)), secciones.misterio.boton),
            ],
          ],
        ),
      // Dos tarjetas que cambian de lugar.
      Ilustracion.rosarios => Stack(
          children: [
            for (final (arriba, color) in [
              (16 + 72 * Curves.easeInOut.transform(ola), secciones.iniciales.boton),
              (88 - 72 * Curves.easeInOut.transform(ola), secciones.finales.boton),
            ])
              Positioned(
                left: 20,
                top: arriba,
                child: _caja(
                  160,
                  56,
                  esquema.surface,
                  radio: AppTokens.radioM,
                  borde: esquema.outline,
                  child: Row(
                    children: [
                      const SizedBox(width: AppTokens.espacioM),
                      _caja(28, 28, color),
                      const SizedBox(width: AppTokens.espacioM),
                      _caja(80, 10, esquema.outlineVariant),
                    ],
                  ),
                ),
              ),
          ],
        ),
      // Un libro de oraciones y una cámara con su destello.
      Ilustracion.oraciones => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_rounded, size: 80, color: secciones.iniciales.boton),
            const SizedBox(width: AppTokens.espacioM),
            Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: ola, child: _caja(64, 64, secciones.cuenta)),
                Icon(Icons.photo_camera_rounded, size: 44, color: secciones.misterio.boton),
              ],
            ),
          ],
        ),
      // Una campana que se mece sobre los días de la semana.
      Ilustracion.recordatorios => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.rotate(
              angle: 0.3 * math.sin(2 * math.pi * fase),
              alignment: Alignment.topCenter,
              child: Icon(Icons.notifications_active_rounded, size: 88, color: secciones.misterio.boton),
            ),
            const SizedBox(height: AppTokens.espacioS),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var dia = 0; dia < 7; dia++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _caja(16, 16, dia.isEven ? secciones.finales.boton : esquema.outlineVariant),
                  ),
              ],
            ),
          ],
        ),
      // Letras que crecen.
      Ilustracion.letra => Center(
          child: _caja(
            120,
            120,
            esquema.primaryContainer,
            child: Transform.scale(
              scale: 1 + 0.35 * ola,
              child: Icon(Icons.format_size_rounded, size: 56, color: esquema.onPrimaryContainer),
            ),
          ),
        ),
    };
  }

  /// Un rectángulo de [ancho] × [alto] con las esquinas redondas (por omisión, una píldora) y [child] al centro.
  Widget _caja(double ancho, double alto, Color color, {double radio = 999, Color? borde, Widget? child}) => SizedBox(
        width: ancho,
        height: alto,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radio),
            border: borde == null ? null : Border.all(color: borde),
          ),
          child: child == null ? null : Center(child: child),
        ),
      );
}
```

- [ ] **Step 4: Ver que pasa.** `flutter test test/widgets/ilustracion_guia_test.dart` → PASS (10).

- [ ] **Step 5: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/widgets/ilustracion_guia.dart test/widgets/ilustracion_guia_test.dart
git commit -F - <<'EOF'
feat: ilustraciones animadas de la guía, decorativas y quietas si se piden sin animaciones

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 6: La pantalla de la guía

**Files:**
- Create: `lib/screens/guia_screen.dart`
- Test: `test/screens/guia_screen_test.dart`

**Interfaces:**
- Consumes: Task 1 (`marcarGuiaVista`), Task 5 (`IlustracionGuia`, `Ilustracion`), `TituloTarjeta`, `EtiquetaBoton`.
- Produces:
  - `const GuiaScreen()` en `lib/screens/guia_screen.dart`. Quien la abre hace `push(MaterialPageRoute<void>(builder: (_) => const GuiaScreen()))`. Al cerrarse por cualquier camino, marca la guía como vista.
  - Botones "Saltar", "Atrás" (desde el paso 2), "Siguiente" y, en el paso 7, "Empezar".
  - Etiqueta del lector `Paso N\u00A0de\u00A07`; cada título es encabezado.
  - El paso 7 tiene `ilustracion: Ilustracion.letra`: la Task 7 le agrega el control de letra.

- [ ] **Step 1: Escribir la prueba que falla.** Crear `test/screens/guia_screen_test.dart`:

```dart
import 'package:app_resar_rosario/screens/guia_screen.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/recorridos_app.dart';

/// Los siete pasos, con los textos exactos del diseño.
const _pasos = [
  (
    'Bienvenido a Santo Rosario',
    'Te mostramos en un minuto cómo usar la app. Puedes saltar esta guía cuando quieras y volver a verla desde el '
        'menú.',
  ),
  (
    'Reza paso a paso',
    'Toca «Comenzar a Rezar». La app te muestra cada oración en orden: toca «Continuar» para avanzar y la flecha '
        'para regresar. La barra de arriba te dice cuánto llevas.',
  ),
  (
    'Reza en voz alta',
    'Toca la bocina para que la app rece contigo. En Configuración eliges la voz y la velocidad; las voces con IA '
        'suenan más naturales.',
  ),
  (
    'Tus rosarios',
    'En «Mis rosarios» puedes crear tu propia versión: agrega partes y oraciones y cambia su orden. También eliges '
        'qué rosario empieza al tocar «Comenzar a Rezar».',
  ),
  (
    'Tus oraciones',
    'En «Mis oraciones» guardas tus oraciones: escríbelas, pégalas o léelas de una hoja impresa con la cámara. '
        'También puedes copiarlas y compartirlas.',
  ),
  (
    'Recordatorios',
    'En «Agendar Rosario» programas un aviso o una alarma para rezar a tu hora, los días que tú elijas.',
  ),
  (
    'A tu medida',
    'Elige aquí el tamaño de la letra. En Configuración también puedes activar alto contraste, botones grandes y el '
        'tema oscuro.',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Abre la guía sobre una pantalla cualquiera, como la abren Inicio y el menú.
  Future<PreferencesService> abrirGuia(WidgetTester tester) async {
    final preferencias = await preferenciasDePrueba({'pref_guia_vista': false});
    await tester.pumpWidget(envolver(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const GuiaScreen())),
              child: const Text('Abrir guía'),
            ),
          ),
        ),
      ),
      preferencias: preferencias,
    ));
    await tocar(tester, find.text('Abrir guía'));
    return preferencias;
  }

  testWidgets('los siete pasos dicen lo que dice el diseño, en orden', (tester) async {
    await abrirGuia(tester);
    for (var i = 0; i < _pasos.length; i++) {
      final (titulo, texto) = _pasos[i];
      expect(find.text(titulo), findsOneWidget, reason: 'paso ${i + 1}');
      expect(find.text(texto), findsOneWidget, reason: 'paso ${i + 1}');
      if (i < _pasos.length - 1) await tocar(tester, find.text('Siguiente'));
    }
  });

  testWidgets('Atrás aparece desde el paso 2 y regresa; el último paso dice Empezar', (tester) async {
    await abrirGuia(tester);
    expect(find.text('Atrás'), findsNothing);
    expect(find.text('Saltar'), findsOneWidget);
    await tocar(tester, find.text('Siguiente'));
    expect(find.text('Reza paso a paso'), findsOneWidget);
    await tocar(tester, find.text('Atrás'));
    expect(find.text('Bienvenido a Santo Rosario'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tocar(tester, find.text('Siguiente'));
    }
    expect(find.text('Siguiente'), findsNothing);
    expect(find.text('Empezar'), findsOneWidget);
  });

  testWidgets('deslizar cambia de paso', (tester) async {
    await abrirGuia(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Reza paso a paso'), findsOneWidget);
    expect(find.text('Atrás'), findsOneWidget);
  });

  testWidgets('el lector de pantalla oye "Paso N de 7" y cada título como encabezado', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await abrirGuia(tester);
      expect(find.bySemanticsLabel('Paso 1\u00A0de\u00A07'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Bienvenido a Santo Rosario')),
        isSemantics(label: 'Bienvenido a Santo Rosario', isHeader: true),
      );
      await tocar(tester, find.text('Siguiente'));
      expect(find.bySemanticsLabel('Paso 2\u00A0de\u00A07'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Reza paso a paso')),
        isSemantics(label: 'Reza paso a paso', isHeader: true),
      );
    } finally {
      semantica.dispose();
    }
  });

  group('al cerrarla queda vista', () {
    testWidgets('con Saltar', (tester) async {
      final preferencias = await abrirGuia(tester);
      expect(preferencias.guiaVista, isFalse);
      await tocar(tester, find.text('Saltar'));
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });

    testWidgets('con Empezar', (tester) async {
      final preferencias = await abrirGuia(tester);
      for (var i = 0; i < 6; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
      await tocar(tester, find.text('Empezar'));
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });

    testWidgets('dos toques seguidos en Saltar cierran solo la guía', (tester) async {
      await abrirGuia(tester);
      await tester.tap(find.text('Saltar'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Saltar'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(GuiaScreen), findsNothing);
      expect(find.text('Abrir guía'), findsOneWidget);
    });

    testWidgets('con el botón Atrás del sistema', (tester) async {
      final preferencias = await abrirGuia(tester);
      await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(GuiaScreen), findsNothing);
      expect(preferencias.guiaVista, isTrue);
    });
  });

  testWidgets('si el teléfono pide quitar animaciones, el paso cambia de golpe', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await abrirGuia(tester);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.text('Reza paso a paso'), findsOneWidget);
    expect(find.text('Bienvenido a Santo Rosario'), findsNothing);
  });
}
```

- [ ] **Step 2: Ver que falla.** `flutter test test/screens/guia_screen_test.dart` → FAIL al compilar: no existe `guia_screen.dart`.

- [ ] **Step 3: Implementar.** Crear `lib/screens/guia_screen.dart`. Los textos de los pasos son los del spec, §5.3, letra por letra:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/ilustracion_guia.dart';
import '../widgets/titulo_tarjeta.dart';

/// Un paso de la guía: su dibujo, su título y su texto.
typedef _Paso = ({Ilustracion ilustracion, String titulo, String texto});

const List<_Paso> _pasos = [
  (
    ilustracion: Ilustracion.bienvenida,
    titulo: 'Bienvenido a Santo Rosario',
    texto: 'Te mostramos en un minuto cómo usar la app. Puedes saltar esta guía cuando quieras y volver a verla '
        'desde el menú.',
  ),
  (
    ilustracion: Ilustracion.rezo,
    titulo: 'Reza paso a paso',
    texto: 'Toca «Comenzar a Rezar». La app te muestra cada oración en orden: toca «Continuar» para avanzar y la '
        'flecha para regresar. La barra de arriba te dice cuánto llevas.',
  ),
  (
    ilustracion: Ilustracion.voz,
    titulo: 'Reza en voz alta',
    texto: 'Toca la bocina para que la app rece contigo. En Configuración eliges la voz y la velocidad; las voces con '
        'IA suenan más naturales.',
  ),
  (
    ilustracion: Ilustracion.rosarios,
    titulo: 'Tus rosarios',
    texto: 'En «Mis rosarios» puedes crear tu propia versión: agrega partes y oraciones y cambia su orden. También '
        'eliges qué rosario empieza al tocar «Comenzar a Rezar».',
  ),
  (
    ilustracion: Ilustracion.oraciones,
    titulo: 'Tus oraciones',
    texto: 'En «Mis oraciones» guardas tus oraciones: escríbelas, pégalas o léelas de una hoja impresa con la cámara. '
        'También puedes copiarlas y compartirlas.',
  ),
  (
    ilustracion: Ilustracion.recordatorios,
    titulo: 'Recordatorios',
    texto: 'En «Agendar Rosario» programas un aviso o una alarma para rezar a tu hora, los días que tú elijas.',
  ),
  (
    ilustracion: Ilustracion.letra,
    titulo: 'A tu medida',
    texto: 'Elige aquí el tamaño de la letra. En Configuración también puedes activar alto contraste, botones grandes '
        'y el tema oscuro.',
  ),
];

/// La guía de la app: 7 pasos que se cambian con los botones o deslizando. Terminarla, saltarla o cerrarla con el
/// botón Atrás del sistema la deja vista.
class GuiaScreen extends StatefulWidget {
  const GuiaScreen({super.key});

  @override
  State<GuiaScreen> createState() => _GuiaScreenState();
}

class _GuiaScreenState extends State<GuiaScreen> {
  final PageController _paginas = PageController();
  int _paso = 0;

  bool get _esUltimo => _paso == _pasos.length - 1;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  /// Sin animaciones (lo pide el teléfono), el paso cambia de golpe.
  void _irA(int paso) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _paginas.jumpToPage(paso);
    } else {
      _paginas.animateToPage(paso, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final colores = secciones.iniciales;
    final margen = AppTokens.espacioL + AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    return PopScope(
      // Empezar, Saltar y el botón Atrás del sistema cierran la guía: las tres la dejan vista.
      onPopInvokedWithResult: (cerrada, _) {
        if (cerrada) context.read<PreferencesService>().marcarGuiaVista();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarras(iconosParaTema(Theme.of(context).brightness)),
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: secciones.fondoInicio,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _Barra(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                        child: const EtiquetaBoton('Saltar'),
                      ),
                    ),
                  ),
                  // Cada paso se desplaza solo si no cabe; los botones quedan fijos y a la vista.
                  Expanded(
                    child: PageView.builder(
                      controller: _paginas,
                      itemCount: _pasos.length,
                      onPageChanged: (paso) => setState(() => _paso = paso),
                      itemBuilder: (_, i) => _Pagina(_pasos[i], margen: margen),
                    ),
                  ),
                  _Barra(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          container: true,
                          liveRegion: true,
                          label: 'Paso ${_paso + 1}\u00A0de\u00A0${_pasos.length}',
                          child: ExcludeSemantics(child: _Puntos(actual: _paso, total: _pasos.length)),
                        ),
                        const SizedBox(height: AppTokens.espacioS),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (_paso > 0)
                              Flexible(
                                child: TextButton(
                                  onPressed: () => _irA(_paso - 1),
                                  style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                                  child: const EtiquetaBoton('Atrás'),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            const SizedBox(width: AppTokens.espacioM),
                            Flexible(
                              child: FilledButton(
                                onPressed: _esUltimo ? () => Navigator.pop(context) : () => _irA(_paso + 1),
                                style: FilledButton.styleFrom(
                                  backgroundColor: colores.boton,
                                  foregroundColor: colores.sobreBoton,
                                ),
                                child: EtiquetaBoton(_esUltimo ? 'Empezar' : 'Siguiente'),
                              ),
                            ),
                          ],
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

/// Franja fija de arriba o de abajo, con el ancho máximo del contenido.
class _Barra extends StatelessWidget {
  const _Barra({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL, vertical: AppTokens.espacioS),
          child: child,
        ),
      ),
    );
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina(this.paso, {required this.margen});

  final _Paso paso;

  /// Margen a cada lado: con el ancho máximo del contenido en tabletas.
  final double margen;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margen, AppTokens.espacioM, margen, AppTokens.espacioM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IlustracionGuia(paso.ilustracion),
          const SizedBox(height: AppTokens.espacioL),
          // Con letra muy grande el título se reduce lo justo para no partir una palabra.
          Semantics(header: true, child: TituloTarjeta(paso.titulo)),
          const SizedBox(height: AppTokens.espacioS),
          Text(paso.texto, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// Un punto por paso; el actual, más largo y del color del botón.
class _Puntos extends StatelessWidget {
  const _Puntos({required this.actual, required this.total});

  final int actual;
  final int total;

  @override
  Widget build(BuildContext context) {
    final activo = context.secciones.iniciales.boton;
    final inactivo = Theme.of(context).colorScheme.outlineVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioXS),
            child: SizedBox(
              width: i == actual ? 24 : 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i == actual ? activo : inactivo,
                  borderRadius: BorderRadius.circular(AppTokens.radioS),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
```

- [ ] **Step 4: Ver que pasa.** `flutter test test/screens/guia_screen_test.dart` → PASS (9).

- [ ] **Step 5: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/screens/guia_screen.dart test/screens/guia_screen_test.dart
git commit -F - <<'EOF'
feat: guía de la app en 7 pasos, con botones, puntos, deslizamiento y lector de pantalla

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 7: El control de letra en el paso 7

**Files:**
- Create: `lib/widgets/control_tamano_texto.dart`
- Modify: `lib/screens/configuracion_screen.dart:7,21,35-68`
- Modify: `lib/screens/guia_screen.dart`
- Test: `test/screens/guia_screen_test.dart`

**Interfaces:**
- Consumes: Task 6 (`GuiaScreen`), `PreferencesService.updateTextScaleFactor`.
- Produces: `const ControlTamanoTexto()` en `lib/widgets/control_tamano_texto.dart`. Es una `Column` con el `ListTile` "Tamaño del texto", el `Slider` y la vista previa, para ir dentro de una `Card`. El árbol es el mismo de Configuración hoy: sus pruebas no cambian.

- [ ] **Step 1: Escribir las pruebas que fallan.** En `test/screens/guia_screen_test.dart`, agregar `import 'package:app_resar_rosario/screens/inicio_screen.dart';` después del import de `guia_screen.dart`, y al final de `main()`:

```dart
  group('el control de letra del último paso', () {
    Future<void> hastaElUltimo(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tocar(tester, find.text('Siguiente'));
      }
    }

    testWidgets('es el de Configuración y cambia la misma preferencia', (tester) async {
      final preferencias = await abrirGuia(tester);
      expect(find.byType(Slider), findsNothing);
      await hastaElUltimo(tester);
      expect(find.text('Tamaño del texto'), findsOneWidget);
      expect(find.text('100 %'), findsOneWidget);
      tester.widget<Slider>(find.byType(Slider)).onChanged!(1.5);
      await tester.pumpAndSettle();
      expect(preferencias.textScaleFactor, 1.5);
      expect(find.text('150 %'), findsOneWidget);
    });

    testWidgets('al moverlo, la guía cambia de tamaño en ese momento', (tester) async {
      await tester.pumpWidget(await appDePrueba());
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(InicioScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const GuiaScreen()),
      );
      await tester.pumpAndSettle();
      await hastaElUltimo(tester);
      double escala() => MediaQuery.textScalerOf(tester.element(find.text('A tu medida'))).scale(10) / 10;
      expect(escala(), closeTo(1.0, 0.001));
      tester.widget<Slider>(find.byType(Slider)).onChanged!(1.5);
      await tester.pump();
      expect(escala(), closeTo(1.5, 0.001));
    });
  });
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/screens/guia_screen_test.dart --name "control de letra"` → FAIL: no hay "Tamaño del texto" ni `Slider` en el paso 7.

- [ ] **Step 3: Implementar.**

Crear `lib/widgets/control_tamano_texto.dart` (es la tarjeta "Texto" de Configuración, sin cambios):

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// El tamaño del texto de la app: el porcentaje, el deslizador y una vista previa, para ir dentro de una tarjeta.
/// Lo usan Configuración y el último paso de la guía, con la misma preferencia: al moverlo, toda la app cambia.
class ControlTamanoTexto extends StatelessWidget {
  const ControlTamanoTexto({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final porcentaje = '${(prefs.textScaleFactor * 100).round()} %';
    return Column(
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
    );
  }
}
```

En `lib/screens/configuracion_screen.dart`:
- Quitar `import '../theme/app_theme.dart';` (ya no se usa) y agregar `import '../widgets/control_tamano_texto.dart';` después de `import '../theme/app_tokens.dart';`.
- Quitar la línea `final porcentaje = '${(prefs.textScaleFactor * 100).round()} %';`.
- Reemplazar toda la `Card(...)` que va después de `const TituloSeccion('Texto'),` (la del `ListTile` "Tamaño del texto", el `Slider` y la vista previa) por:

```dart
          const Card(margin: EdgeInsets.zero, child: ControlTamanoTexto()),
```

En `lib/screens/guia_screen.dart`:
- Agregar `import '../widgets/control_tamano_texto.dart';` después de `import '../theme/seccion_colores.dart';`.
- En `_Pagina.build`, reemplazar

```dart
          Text(paso.texto, style: Theme.of(context).textTheme.bodyLarge),
        ],
```

por

```dart
          Text(paso.texto, style: Theme.of(context).textTheme.bodyLarge),
          // El último paso trae el control de Configuración: al moverlo, la guía cambia de tamaño en ese momento.
          if (paso.ilustracion == Ilustracion.letra) ...[
            const SizedBox(height: AppTokens.espacioL),
            const Card(margin: EdgeInsets.zero, child: ControlTamanoTexto()),
          ],
        ],
```

- [ ] **Step 4: Ver que pasan.** `flutter test test/screens/guia_screen_test.dart test/screens/configuracion_screen_test.dart test/app_test.dart` → PASS.

- [ ] **Step 5: Verificar lo de alrededor.**
  - `flutter test test/responsivo_test.dart test/accesibilidad/auditoria_contraste_test.dart --name "configuración y acerca de"` → PASS (16).
  - `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/widgets/control_tamano_texto.dart lib/screens/configuracion_screen.dart lib/screens/guia_screen.dart test/screens/guia_screen_test.dart
git commit -F - <<'EOF'
feat: el último paso de la guía trae el control de letra de Configuración

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 8: Saber si un aviso abrió la app

**Files:**
- Modify: `lib/services/notifications_gateway.dart:23,109`
- Modify: `lib/services/notification_service.dart:40,46,53`
- Modify: `test/support/fake_notifications_gateway.dart`
- Test: `test/services/notification_service_test.dart`, `test/services/notifications_gateway_test.dart`

**Interfaces:**
- Consumes: `FlutterLocalNotificationsPlugin.getNotificationAppLaunchDetails()` (plugin 22.3.3, ya instalado).
- Produces:
  - `Future<bool> NotificationsGateway.didNotificationLaunchApp()`: nunca lanza.
  - `bool NotificationService.launchedByNotification`, que se llena en `initialize()` y es `false` si el plugin no está disponible.
  - `FakeNotificationsGateway.launchedApp` (`bool`, por omisión `false`). La Task 9 lo usa.

- [ ] **Step 1: Escribir las pruebas que fallan.**

Al final de `main()` en `test/services/notification_service_test.dart`:

```dart
  test('sabe si un aviso abrió la app; si el plugin no está disponible, no', () async {
    await iniciar();
    expect(servicio.launchedByNotification, isFalse);
    gateway.launchedApp = true;
    await iniciar();
    expect(servicio.launchedByNotification, isTrue);
    gateway.failInitialize = true;
    await iniciar();
    expect(servicio.launchedByNotification, isFalse);
  });
```

En `test/services/notifications_gateway_test.dart`, reemplazar el comienzo de `_PluginStub`

```dart
class _PluginStub implements FlutterLocalNotificationsPlugin {
  _PluginStub({this.android, this.ios});

  final AndroidFlutterLocalNotificationsPlugin? android;
  final IOSFlutterLocalNotificationsPlugin? ios;
  final List<String> llamadas = [];
```

por

```dart
class _PluginStub implements FlutterLocalNotificationsPlugin {
  _PluginStub({this.android, this.ios, this.lanzamiento});

  final AndroidFlutterLocalNotificationsPlugin? android;
  final IOSFlutterLocalNotificationsPlugin? ios;
  final List<String> llamadas = [];

  /// Lo que responde `getNotificationAppLaunchDetails`; `null` hace que falle.
  final NotificationAppLaunchDetails? lanzamiento;

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() async {
    final detalles = lanzamiento;
    if (detalles == null) throw PlatformException(code: 'error');
    return detalles;
  }
```

y agregar al final de su `main()`:

```dart
  test('sabe si un aviso abrió la app, y si el plugin falla dice que no', () async {
    Future<bool> abrio(NotificationAppLaunchDetails? detalles) =>
        FlutterNotificationsGateway(_PluginStub(lanzamiento: detalles)).didNotificationLaunchApp();
    expect(await abrio(const NotificationAppLaunchDetails(true)), isTrue);
    expect(await abrio(const NotificationAppLaunchDetails(false)), isFalse);
    expect(await abrio(null), isFalse);
  });
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/services/notification_service_test.dart test/services/notifications_gateway_test.dart` → FAIL al compilar: `launchedApp`, `launchedByNotification` y `didNotificationLaunchApp` no existen.

- [ ] **Step 3: Implementar.**

`lib/services/notifications_gateway.dart`. En la interfaz, después de `Future<void> initialize();`:

```dart

  /// Si la app se abrió al tocar un aviso (o lo abrió una alarma en pantalla completa). Nunca lanza.
  Future<bool> didNotificationLaunchApp();
```

En `FlutterNotificationsGateway`, antes de `checkPermissions`:

```dart
  @override
  Future<bool> didNotificationLaunchApp() async {
    try {
      return (await _plugin.getNotificationAppLaunchDetails())?.didNotificationLaunchApp ?? false;
    } catch (error) {
      debugPrint('No se pudo saber si un aviso abrió la app: $error');
      return false;
    }
  }

```

`lib/services/notification_service.dart`. Después de `bool _isAvailable = false;`:

```dart
  bool _launchedByNotification = false;
```

Después de `bool get isAvailable => _isAvailable;`:

```dart

  /// Si esta vez la app se abrió al tocar un aviso: entonces no se muestra la guía de la primera vez.
  bool get launchedByNotification => _launchedByNotification;
```

En `initialize()`, después de `_isAvailable = true;`:

```dart
      _launchedByNotification = await _gateway.didNotificationLaunchApp();
```

`test/support/fake_notifications_gateway.dart`. Después de `bool failInitialize = false;`:

```dart

  /// Si la app "se abrió" al tocar un aviso.
  bool launchedApp = false;
```

y antes de `checkPermissions`:

```dart
  @override
  Future<bool> didNotificationLaunchApp() async => launchedApp;

```

- [ ] **Step 4: Ver que pasan.** `flutter test test/services/notification_service_test.dart test/services/notifications_gateway_test.dart` → PASS.

- [ ] **Step 5: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/services/notifications_gateway.dart lib/services/notification_service.dart test/support/fake_notifications_gateway.dart test/services/notification_service_test.dart test/services/notifications_gateway_test.dart
git commit -F - <<'EOF'
feat: el servicio de recordatorios sabe si un aviso abrió la app

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 9: La guía sale la primera vez y se vuelve a ver desde el menú

**Files:**
- Modify: `lib/screens/principal_screen.dart:6-14,41-43`
- Modify: `lib/widgets/app_drawer.dart:6,99`
- Test: `test/screens/principal_screen_test.dart`, `test/widgets/app_drawer_test.dart`

**Interfaces:**
- Consumes: Task 1 (`guiaVista`), Task 6 (`GuiaScreen`), Task 8 (`launchedByNotification`, `FakeNotificationsGateway.launchedApp`).
- Produces: la opción del menú `Cómo usar la app` con subtítulo `Guía paso a paso`, antes de `Acerca de`. La Task 10 la abre con `_abrirDesdeMenu(tester, 'Cómo usar la app')`.

- [ ] **Step 1: Escribir las pruebas que fallan.**

En `test/screens/principal_screen_test.dart`, agregar los imports (en orden alfabético con los que ya hay):

```dart
import 'package:app_resar_rosario/app.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_notifications_gateway.dart';
import '../support/recorridos_app.dart';
```

y al final de `main()`:

```dart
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

    testWidgets('si la abrió un aviso, esa vez no sale y tampoco queda vista', (tester) async {
      await abrirPorPrimeraVez(tester, gateway: FakeNotificationsGateway()..launchedApp = true);
      expect(find.text('Comenzar a Rezar'), findsOneWidget);
      expect(find.text(bienvenida), findsNothing);
      expect(await guardada(), isFalse);
    });
  });
```

Al final de `main()` en `test/widgets/app_drawer_test.dart`:

```dart
  testWidgets('"Cómo usar la app" está antes de "Acerca de", con su subtítulo', (tester) async {
    await abrirMenu(tester);
    expect(find.text('Guía paso a paso'), findsOneWidget);
    final guia = tester.getRect(find.text('Cómo usar la app'));
    expect(guia.top, lessThan(tester.getRect(find.text('Acerca de')).top));
  });

  testWidgets('"Cómo usar la app" abre la guía y al saltarla regresa a Inicio', (tester) async {
    await tester.pumpWidget(await appDePrueba());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Cómo usar la app'));
    expect(find.text('Bienvenido a Santo Rosario'), findsOneWidget);
    await tocar(tester, find.text('Saltar'));
    expect(find.text('Bienvenido a Santo Rosario'), findsNothing);
    expect(find.text('Comenzar a Rezar'), findsOneWidget);
  });
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/screens/principal_screen_test.dart test/widgets/app_drawer_test.dart` → FAIL: la guía no sale ("Bienvenido a Santo Rosario" no está) y el menú no tiene "Cómo usar la app".

- [ ] **Step 3: Implementar.**

`lib/screens/principal_screen.dart`. Imports: después de `import '../models/oracion.dart';` agregar

```dart
import '../services/notification_service.dart';
import '../services/preferences_service.dart';
```

y antes de `import 'inicio_screen.dart';` agregar `import 'guia_screen.dart';`.

Reemplazar el comentario de la clase por:

```dart
/// Muestra el inicio o el rezo según la sesión, atiende el texto que comparten otras apps y, la primera vez, abre la
/// guía de la app.
```

En `_escuchar`, reemplazar

```dart
    final inicial = await recibido.inicial();
    if (inicial != null) await _abrir(inicial);
  }
```

por

```dart
    final inicial = await recibido.inicial();
    if (inicial != null) {
      // La oración compartida se abre sola: esta vez no sale la guía; saldrá la próxima vez que se abra la app.
      await _abrir(inicial);
      return;
    }
    _abrirGuiaSiFalta();
  }

  /// La guía sale sola hasta que se ve. Tampoco sale si la app la abrió un aviso: quien lo tocó viene a rezar.
  void _abrirGuiaSiFalta() {
    if (!mounted || context.read<PreferencesService>().guiaVista) return;
    // En las pruebas de una sola pantalla no hay servicio de recordatorios.
    if (context.read<NotificationService?>()?.launchedByNotification ?? false) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GuiaScreen()));
  }
```

`context.read<NotificationService?>()` devuelve `null` si no hay proveedor (con `envolver` sin `notificaciones`), sin lanzar.

`lib/widgets/app_drawer.dart`. Agregar `import '../screens/guia_screen.dart';` después del import de `configuracion_screen.dart`, y antes del `ListTile` de "Acerca de":

```dart
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('Cómo usar la app'),
              subtitle: const Text('Guía paso a paso'),
              onTap: () => abrirDesdeMenu(context, (_) => const GuiaScreen()),
            ),
```

- [ ] **Step 4: Ver que pasan.** `flutter test test/screens/principal_screen_test.dart test/widgets/app_drawer_test.dart` → PASS.

- [ ] **Step 5: Verificar lo de alrededor.**
  - `flutter test test/responsivo_test.dart test/accesibilidad/auditoria_contraste_test.dart --name "inicio, menú y misterios del día|configuración y acerca de"` → PASS (32): el menú tiene una opción más.
  - `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 6: Commit.**

```bash
git add lib/screens/principal_screen.dart lib/widgets/app_drawer.dart test/screens/principal_screen_test.dart test/widgets/app_drawer_test.dart
git commit -F - <<'EOF'
feat: la guía sale la primera vez que se abre la app y se vuelve a ver desde el menú

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 10: Recorridos de la guía y de "Cambiar" en las pruebas de toda la app

**Files:**
- Modify: `test/support/recorridos_app.dart` (dos `Recorrido` antes de `Recorrido('voces naturales sin descargar', ...)`)

**Interfaces:**
- Consumes: los textos de las Tasks 3, 4, 6 y 9. Los recorridos los usan `test/responsivo_test.dart` (4 tamaños × 3 escalas: desbordes, etiquetas en una línea, botones dentro del área útil y, a escala 1, áreas táctiles y etiquetas) y `test/accesibilidad/auditoria_contraste_test.dart` (4 variantes de tema).
- Produces: nada que use otra tarea.

- [ ] **Step 1: Escribir los recorridos.** En `test/support/recorridos_app.dart`, agregar antes de `Recorrido('voces naturales sin descargar', (tester, revisar) async {`:

```dart
  Recorrido('guía de la app', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Cómo usar la app');
    for (var paso = 1; paso <= 7; paso++) {
      await revisar('guía, paso $paso');
      await tocar(tester, find.text(paso == 7 ? 'Empezar' : 'Siguiente'));
    }
  }),
  Recorrido(
    'rosario de Comenzar a Rezar',
    (tester, revisar) async {
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      await revisar('elegir qué rosario empieza');
      await tocar(tester, find.text('Siete Dolores de María'));
      await revisar('inicio con otro rosario');
      await tocar(tester, find.text('Mis rosarios'));
      await revisar('mis rosarios con la marca en otro rosario');
      await tester.scrollUntilVisible(
        find.byTooltip('Opciones de Divina Misericordia'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tocar(tester, find.byTooltip('Opciones de Divina Misericordia'));
      await revisar('menú con usar en Comenzar a Rezar');
      // El botón de la tarjeta del tradicional también dice lo mismo: la opción del menú es la última.
      await tocar(tester, find.text('Usar en Comenzar a Rezar').last);
      await revisar('mis rosarios con la marca en el elegido desde el menú');
    },
    biblioteca: () => BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())),
  ),
```

- [ ] **Step 2: Correrlos.** `flutter test test/responsivo_test.dart test/accesibilidad/auditoria_contraste_test.dart --name "guía de la app|rosario de Comenzar a Rezar"` → PASS (32). En la copia de prueba pasaron así; este paso es la compuerta, no un TDD en rojo. Antes del arreglo D7 (que ya está en la Task 3), "horizontal 640×360 · texto 300 % · rosario de Comenzar a Rezar" fallaba: la opción "Siete Dolores de María" no se podía tocar.

- [ ] **Step 3: Si alguno falla, arreglar.** Leer la causa (`reason:` dice la pantalla). Un desborde o una etiqueta partida se arregla en el widget que lo causa, con una prueba en el archivo de prueba de ese widget. Por la fuente de pruebas (regla del proyecto), si solo falla con letra al 300 % y el diseño parece correcto, anotarlo para confirmarlo en el emulador (Task 11) antes de rediseñar. No se cambian los recorridos para esquivar una falla.

- [ ] **Step 4: Verificar todo.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

- [ ] **Step 5: Commit.**

```bash
git add test/support/recorridos_app.dart
git commit -F - <<'EOF'
test: la guía y la elección del rosario de inicio entran en las pruebas de tamaños y de contraste

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

Si hubo arreglos en el Step 3, sus archivos van en este commit con rutas explícitas.

---

### Task 11 (controlador): Verificación en el emulador

Solo con la variante de depuración `com.alejandrovaldez.santorosario.prueba`. Ahí se pueden borrar los datos; en `com.alejandrovaldez.santorosario` nunca. Las capturas van a `.superpowers/evidencias/guia/` (fuera de git).

- [ ] **Step 1: Abrir el emulador e instalar.**
  - `emulator -avd rosario_360x640 -gpu swiftshader_indirect -feature -Vulkan` en segundo plano (con la gráfica automática se cierra solo); `adb wait-for-device`.
  - `flutter build apk --debug` y `adb install -r build/app/outputs/flutter-apk/app-debug.apk`.
  - `adb shell pm clear com.alejandrovaldez.santorosario.prueba` (datos limpios).
  - Para abrir: `adb shell monkey -p com.alejandrovaldez.santorosario.prueba -c android.intent.category.LAUNCHER 1`. Para cerrar: `adb shell am force-stop com.alejandrovaldez.santorosario.prueba`. Captura: `adb exec-out screencap -p > .superpowers/evidencias/guia/<n>.png`, y mirarla.

- [ ] **Step 2: Recorrer la lista** (spec §7) y anotar ✅/❌ con su captura:
  1. **Primera apertura, letra al 100 %:** la guía sale sola sobre Inicio. Los 7 pasos con "Siguiente", uno deslizando y "Atrás" desde el paso 2. Los puntos marcan el paso. Cada dibujo se mueve y se queda quieto antes de 5 s. "Empezar" regresa a Inicio.
  2. **No vuelve:** cerrar y abrir la app → Inicio, sin guía.
  3. **Desde el menú y al 200 %:** menú → "Cómo usar la app" → paso 7 → llevar el control a 200 % → la guía cambia de tamaño en ese momento. Ir al paso 1 y recorrer los 7: nada se corta, los botones de abajo siempre a la vista, ninguna palabra partida en los títulos. "Saltar" regresa a Inicio. Regresar la letra a 100 % desde Configuración.
  4. **Saltar:** `pm clear`, abrir, "Saltar" → Inicio; cerrar y abrir → sin guía.
  5. **Atrás del sistema:** `pm clear`, abrir, `adb shell input keyevent KEYCODE_BACK` → Inicio (la app no se cierra); cerrar y abrir → sin guía.
  6. **Texto compartido en la primera apertura:** `pm clear`, luego `adb shell am start -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT "Senor escuchame" -n com.alejandrovaldez.santorosario.prueba/com.alejandrovaldez.santorosario.MainActivity` → "Nueva oración" sin guía; cerrarla, cerrar la app y abrirla → sale la guía.
  7. **Sin animaciones:** `adb shell settings put global animator_duration_scale 0` (y `transition_animation_scale 0`, `window_animation_scale 0`) → abrir la guía desde el menú: los pasos cambian de golpe y los dibujos no se mueven. Regresar las tres a `1`.
  8. **Rosario de inicio:** Inicio dice "Rosario tradicional · Cambiar" → "Cambiar" → la hoja lista el tradicional (marcado), "Divina Misericordia", "Siete Dolores de María" y "Por los difuntos" → elegir "Divina Misericordia" → la línea cambia → «Comenzar a Rezar» empieza la Divina Misericordia.
  9. **Un rosario propio:** en "Mis rosarios", la marca está en la Divina Misericordia y el tradicional muestra "Usar en Comenzar a Rezar". Crear uno en blanco ("Prueba guía", con misterios del día) y, en su menú ⋮, "Usar en Comenzar a Rezar" → Inicio dice "Prueba guía · Cambiar" → «Comenzar a Rezar» lo empieza (primer paso: "Misterios del día").
  10. **Borrar el elegido:** eliminar "Prueba guía" → la marca vuelve al tradicional; Inicio dice "Rosario tradicional · Cambiar" y «Comenzar a Rezar» empieza el tradicional.
  11. **Letra al 200 % en Inicio, con "Siete Dolores de María" elegido:** la línea se lee en un renglón y no tapa el contenido; la hoja deja tocar cada opción.
  12. **Lector de pantalla (si la imagen trae TalkBack):** la línea se oye "Rosario que empieza: …. Cambiar"; en la guía, "Paso N de 7" y cada título como encabezado. Si no lo trae, anotarlo: lo cubren las pruebas de semántica.

- [ ] **Step 3: Corregir.** Cada ❌: superpowers:systematic-debugging; el arreglo, con su prueba, lo hace un subagente; repetir la prueba en el emulador.

- [ ] **Step 4: Documentar.** Crear `docs/verificacion-guia.md` con la tabla (prueba, resultado, captura) y la versión (`git rev-parse --short HEAD`). Commit con ruta explícita y el trailer:

```bash
git add docs/verificacion-guia.md
git commit -F - <<'EOF'
docs: verificación en el emulador de la guía y del rosario de inicio

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
```

---

### Task 12 (controlador): Los instalables

- [ ] **Step 1: Verificar y subir.** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`. Después, `git -c http.sslBackend=schannel push origin constructor-rosarios` y `gh run list --branch constructor-rosarios --limit 6`: esperar (`gh run watch <id>`) a que "CI" e "iOS" terminen en verde para el commit de `git rev-parse HEAD`.

- [ ] **Step 2: Anotar la firma de hoy.** Con `AS="$LOCALAPPDATA/Android/Sdk/build-tools/36.0.0/apksigner.bat"`, correr `"$AS" verify --print-certs "C:/Users/Alejandro/Desktop/santo-rosario-instalables/santo-rosario-1.0.0-android-arm64.apk"` y guardar el `SHA-256 digest` del certificado.

- [ ] **Step 3: APK universal.** `flutter build apk --release` y copiar `build/app/outputs/flutter-apk/app-release.apk` a `C:/Users/Alejandro/Desktop/santo-rosario-instalables/santo-rosario-1.0.0-android-universal.apk`. La copia va antes del paso siguiente.

- [ ] **Step 4: APK arm64.** `flutter build apk --release --split-per-abi` y copiar `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` como `santo-rosario-1.0.0-android-arm64.apk` en la misma carpeta.

- [ ] **Step 5: Firma.** `"$AS" verify --print-certs` sobre los dos APK nuevos: el mismo `SHA-256 digest` del Step 2, y el certificado no es `CN=Android Debug`. Si no coincide, detenerse y avisar al dueño: con otra firma, la app instalada no se actualiza.

- [ ] **Step 6: IPA.** Buscar la corrida "iOS" del HEAD: `gh run list --workflow ios.yml --branch constructor-rosarios --limit 3 --json databaseId,headSha,conclusion`. Su `headSha` debe ser el de `git rev-parse HEAD` y su `conclusion`, `success`. Bajarlo: `gh run download <id> -n santo-rosario-iphone -D <carpeta temporal de la sesión>/ipa-<sha corto>`. Copiar `santo-rosario-1.0.0-iphone.ipa` a la carpeta del Escritorio.

- [ ] **Step 7: Huellas.** En PowerShell, desde la carpeta del Escritorio, rehacer `SHA256.txt` con el mismo formato de hoy (`<HASH>  <archivo>`, dos espacios, una línea por archivo, en este orden: arm64, universal, iphone):

```powershell
Get-FileHash -Algorithm SHA256 santo-rosario-1.0.0-android-arm64.apk, santo-rosario-1.0.0-android-universal.apk, santo-rosario-1.0.0-iphone.ipa | ForEach-Object { "$($_.Hash)  $(Split-Path $_.Path -Leaf)" } | Set-Content -Encoding ascii SHA256.txt
```

`instalar.md` se queda como está.

- [ ] **Step 8: La guía de Drive.** Con el conector de Google Drive, buscar `instalar-iphone.md`. Su borrador anterior es `C:/Users/Alejandro/AppData/Local/Temp/claude/s/888785792762/scratchpad/drive/instalar-iphone.md`, si sigue ahí. Su paso 2 muestra la huella del IPA (hoy `8EA218…26E0`):
  - poner la huella nueva, la de `SHA256.txt`;
  - si el IPA también está en esa carpeta de Drive, subir el nuevo al mismo tiempo: el IPA y la huella cambian juntos.

  Si el conector no deja editar alguno de los dos, no cambiar ninguno y avisar al dueño qué hacer: subir el IPA de la carpeta del Escritorio y escribir la línea de la huella.

---

### Task 13 (controlador): Revisión final de toda la rama

- [ ] **Step 1: Revisar.** superpowers:requesting-code-review con el modelo más capaz sobre `git diff 7c4b5ba..HEAD`, con el spec y este plan. Que preste atención a:
  - las 4 antimetas del spec (§2);
  - los 5 puntos del Review Focus;
  - que «Comenzar a Rezar» con el tradicional siga llamando `sesion.comenzar()` sin argumentos;
  - que "Restablecer configuración" no toque `pref_guia_vista` ni `pref_rosario_inicio`;
  - colores solo de `lib/theme/`;
  - `EtiquetaBoton` en todo botón nuevo.
- [ ] **Step 2: Corregir.** superpowers:receiving-code-review: verificar cada hallazgo. Un subagente corrige los críticos y los importantes, cada uno con su prueba.
- [ ] **Step 3: Cerrar.** `flutter analyze` y `flutter test` en verde; push; CI e iOS en verde. Si en esta tarea cambió código, repetir la Task 12: los instalables deben corresponder al HEAD. Al final, actualizar la memoria `constructor-rosarios-pendiente.md` con el estado.
