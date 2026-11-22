# Voces naturales — Parte 1: ajustes a la voz (A1, A2, A3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Antes de empezar, leer el índice `docs/superpowers/plans/2026-11-21-voces-naturales.md` (Global Constraints, Reglas aprendidas y Ajustes respecto al spec) y el spec `docs/superpowers/specs/2026-11-21-voces-naturales-design.md`, sección 3.

Ninguna tarea de esta parte agrega dependencias.

---

## Task A1: Velocidades: Lenta 0.7, cambiar sin reiniciar y el mismo tamaño de letra

**Files:**
- Modify: `lib/models/voz.dart` (`VelocidadVoz`)
- Modify: `lib/services/rezo_con_voz.dart:124-134` (`cambiarVelocidad`)
- Modify: `lib/screens/rezo_screen.dart:75-105` (`_elegirVelocidad`)
- Modify: `lib/widgets/paso_oracion_layout.dart:143-179` (`_TiraVoz`)
- Test: `test/logic/voces_telefono_test.dart:71`, `test/services/rezo_con_voz_test.dart:276-285`, `test/screens/rezo_screen_test.dart`, `test/support/recorridos_app.dart:110`

**Interfaces:**
- Consumes: nada nuevo.
- Produces: `VelocidadVoz.lenta.factor == 0.7`; `RezoConVoz.cambiarVelocidad(VelocidadVoz)` ya no corta ni repite el paso; el botón de velocidad del rezo es un `TextButton` con `key: ValueKey('velocidad-voz')`, etiqueta `voz.velocidad` ("Lenta", "Normal" o "Rápida") y semántica `'Velocidad: <nombre>'`.

- [ ] **Step 1: Escribir las pruebas que fallan**

En `test/logic/voces_telefono_test.dart`, línea 71, cambiar:

```dart
    expect(VelocidadVoz.values.map((v) => v.factor), [0.8, 1.0, 1.2]);
```

por:

```dart
    expect(VelocidadVoz.values.map((v) => v.factor), [0.7, 1.0, 1.2]);
```

En `test/services/rezo_con_voz_test.dart`, reemplazar la prueba `'cambiar la velocidad la guarda y repite el paso con la nueva velocidad'` completa por:

```dart
  test('cambiar la velocidad la guarda sin cortar la frase: se oye desde la siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    final detenciones = motor.detenciones;
    await voz.cambiarVelocidad(VelocidadVoz.lenta);
    await pumpEventQueue();
    expect(preferencias.velocidadVoz, VelocidadVoz.lenta);
    expect(voz.velocidad, VelocidadVoz.lenta);
    expect(motor.velocidades.last, VelocidadVoz.lenta);
    expect(motor.detenciones, detenciones, reason: 'la frase que suena no se corta');
    expect(motor.dichos, [senal], reason: 'el paso no vuelve a empezar');
    expect(motor.hablando, isTrue);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio, reason: 'la voz sigue con el paso siguiente');
  });
```

En `test/screens/rezo_screen_test.dart`, dentro de `group('rezar con voz', …)`:

1. En `'la bocina empieza a rezar desde el paso actual y cambia los botones'`, cambiar `expect(find.text('Velocidad: Normal'), findsOneWidget);` por:

```dart
      expect(find.descendant(of: find.byKey(const ValueKey('velocidad-voz')), matching: find.text('Normal')), findsOneWidget);
```

2. Reemplazar la prueba `'Velocidad: elegir Rápida la guarda y la muestra'` completa por:

```dart
    testWidgets('Velocidad: elegir Rápida la guarda y la muestra; el diálogo explica cuándo se oye', (tester) async {
      final d = await conVoz(tester);
      await tocarBocina(tester);
      await tester.tap(find.byKey(const ValueKey('velocidad-voz')));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsOneWidget);
      expect(find.text('El cambio se oye desde la siguiente frase.'), findsOneWidget);
      await tester.tap(find.text('Rápida'));
      await tester.pumpAndSettle();
      expect(find.text('Velocidad de la voz'), findsNothing);
      expect(find.descendant(of: find.byKey(const ValueKey('velocidad-voz')), matching: find.text('Rápida')), findsOneWidget);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.rapida);
      expect(d.motor.velocidades.last, VelocidadVoz.rapida);
      expect(d.motor.dichos, [senal], reason: 'cambiar la velocidad no repite la oración');
    });

    testWidgets('el lector de pantalla oye "Velocidad: Normal" y puede abrir el diálogo', (tester) async {
      await conVoz(tester);
      await tocarBocina(tester);
      final semantica = tester.ensureSemantics();
      try {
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
```

En `test/support/recorridos_app.dart`, línea 110, cambiar `await tocar(tester, find.text('Velocidad: Normal'));` por:

```dart
    await tocar(tester, find.byKey(const ValueKey('velocidad-voz')));
```

(si el archivo no importa `package:flutter/material.dart` o `package:flutter/widgets.dart`, agregar `import 'package:flutter/widgets.dart';`).

- [ ] **Step 2: Correr las pruebas y ver que fallan**

Run: `flutter test test/logic/voces_telefono_test.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart`
Expected: FAIL en el factor (0.8), en `'cambiar la velocidad la guarda sin cortar la frase…'` (la voz repite el paso) y en las pruebas de pantalla que buscan `ValueKey('velocidad-voz')`.

- [ ] **Step 3: Lenta 0.7**

En `lib/models/voz.dart`, reemplazar el `enum VelocidadVoz` por:

```dart
/// La velocidad de la voz: una fracción de la velocidad normal del motor de voz. Lenta se nota claramente.
enum VelocidadVoz {
  lenta('Lenta', 0.7),
  normal('Normal', 1.0),
  rapida('Rápida', 1.2);

  const VelocidadVoz(this.nombre, this.factor);

  final String nombre;
  final double factor;
}
```

- [ ] **Step 4: Cambiar la velocidad sin reiniciar**

En `lib/services/rezo_con_voz.dart`, reemplazar `cambiarVelocidad` (con su comentario) por:

```dart
  /// Guarda la velocidad y la fija en el motor. La frase que suena termina como iba: la nueva velocidad se oye desde
  /// la siguiente frase.
  Future<void> cambiarVelocidad(VelocidadVoz nueva) async {
    if (nueva == velocidad) return;
    _preferencias.cambiarVelocidadVoz(nueva);
    notifyListeners();
    await _motor.fijarVelocidad(nueva);
  }
```

- [ ] **Step 5: La línea del diálogo**

En `lib/screens/rezo_screen.dart`, dentro de `_elegirVelocidad`, reemplazar el `content:` del `AlertDialog` por:

```dart
          content: RadioGroup<VelocidadVoz>(
            groupValue: voz.velocidad,
            onChanged: (valor) => Navigator.pop(dialogo, valor),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final velocidad in VelocidadVoz.values)
                  RadioListTile<VelocidadVoz>(value: velocidad, title: Text(velocidad.nombre)),
                const SizedBox(height: AppTokens.espacioS),
                Text('El cambio se oye desde la siguiente frase.', style: AppTheme.resumen(dialogo)),
              ],
            ),
          ),
```

- [ ] **Step 6: El botón de velocidad con la etiqueta corta**

En `lib/widgets/paso_oracion_layout.dart`, reemplazar el comentario de `_TiraVoz` y el primer `Flexible` de su `Row` por:

```dart
/// "Velocidad" y "Detener voz" en una fila, con el mismo tamaño de letra: el botón de velocidad muestra solo "Lenta",
/// "Normal" o "Rápida", y el lector de pantalla oye "Velocidad: Normal".
```

```dart
        Flexible(
          child: Semantics(
            label: 'Velocidad: ${voz.velocidad}',
            button: true,
            excludeSemantics: true,
            onTap: voz.onVelocidad,
            child: TextButton.icon(
              key: const ValueKey('velocidad-voz'),
              onPressed: voz.onVelocidad,
              style: estilo,
              icon: const Icon(Icons.speed),
              label: EtiquetaBoton(voz.velocidad),
            ),
          ),
        ),
```

- [ ] **Step 7: Correr las pruebas**

Run: `flutter test test/logic/voces_telefono_test.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart test/responsivo_test.dart test/accesibilidad/`
Expected: PASS.

- [ ] **Step 8: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run (Git Bash): `for f in lib/models/voz.dart lib/services/rezo_con_voz.dart lib/screens/rezo_screen.dart lib/widgets/paso_oracion_layout.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 9: Commit**

```bash
git add lib/models/voz.dart lib/services/rezo_con_voz.dart lib/screens/rezo_screen.dart lib/widgets/paso_oracion_layout.dart test/logic/voces_telefono_test.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart test/support/recorridos_app.dart
git commit -m "feat: Lenta más lenta y la velocidad cambia sin reiniciar la oración" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task A2: `EscucharEnVoz`, "Detener" y la velocidad en Configuración

**Files:**
- Modify: `lib/services/motor_voz.dart` (`hablar` con `alEmpezar`)
- Modify: `lib/models/voz.dart` (recibe `muestraDeVoz`)
- Create: `lib/services/escuchar_en_voz.dart`
- Create: `lib/widgets/tarjeta_voz.dart` (la tarjeta sale de Configuración)
- Modify: `lib/screens/configuracion_screen.dart` (usa `TarjetaVoz`)
- Modify: `test/support/servicios_falsos.dart` (`MotorVozFalso`)
- Test: `test/services/motor_voz_test.dart`, `test/services/escuchar_en_voz_test.dart` (nuevo), `test/screens/configuracion_screen_test.dart`

**Interfaces:**
- Consumes: `RezoConVoz`'s `InicioVoz { empezo, sinVozEnEspanol }` (`lib/services/rezo_con_voz.dart`), `fragmentosParaVoz(String)` (`lib/logic/lectura_voz.dart`).
- Produces:
  - `MotorVoz.hablar(String texto, {void Function()? alEmpezar})`: llama a `alEmpezar` cuando la frase empieza a sonar.
  - `const String muestraDeVoz` en `lib/models/voz.dart`.
  - `enum EstadoEscucha { callada, preparando, hablando }` y `class EscucharEnVoz extends ChangeNotifier` con `EscucharEnVoz({required MotorVoz motor, required PreferencesService preferencias})`, `EstadoEscucha get estado`, `bool suena(Object clave)`, `Future<void> escucharCon(VozDisponible? voz, String texto, {required Object clave})`, `Future<InicioVoz> escucharConLaGuardada(String texto, {required Object clave})`, `Future<void> detener()`, `void alCambiarCicloDeVida(AppLifecycleState estado)` (`@visibleForTesting`).
  - `class TarjetaVoz extends StatefulWidget` en `lib/widgets/tarjeta_voz.dart`.
  - `MotorVozFalso`: `bool empiezaAlHablar` (verdadero por omisión) y `void empezar()`.

- [ ] **Step 1: El doble del motor avisa cuando empieza a sonar**

En `test/support/servicios_falsos.dart`, dentro de `MotorVozFalso`, agregar después de `bool hablaSola = false;`:

```dart
  /// Si es falso, la frase no "empieza a sonar" hasta que la prueba llama a [empezar] (como la voz natural mientras
  /// se genera).
  bool empiezaAlHablar = true;
  void Function()? _alEmpezar;
```

y reemplazar `hablar` y `_cerrar` por:

```dart
  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) {
    _cerrar(ResultadoVoz.detenida);
    dichos.add(texto);
    if (hablaSola) {
      alEmpezar?.call();
      return Future.value(ResultadoVoz.termino);
    }
    final frase = _actual = Completer<ResultadoVoz>();
    if (empiezaAlHablar) {
      alEmpezar?.call();
    } else {
      _alEmpezar = alEmpezar;
    }
    return frase.future;
  }

  /// La frase actual empieza a sonar (con [empiezaAlHablar] en falso).
  void empezar() {
    final aviso = _alEmpezar;
    _alEmpezar = null;
    aviso?.call();
  }
```

```dart
  void _cerrar(ResultadoVoz resultado) {
    final frase = _actual;
    _actual = null;
    _alEmpezar = null;
    if (frase != null && !frase.isCompleted) frase.complete(resultado);
  }
```

- [ ] **Step 2: Escribir las pruebas que fallan**

En `test/services/motor_voz_test.dart`, después de `'hablar termina cuando el teléfono avisa que acabó la frase'`, agregar:

```dart
  test('avisa cuando la frase empieza a sonar', () async {
    final motor = MotorVozDelTelefono();
    var empezo = false;
    final frase = motor.hablar('Amén.', alEmpezar: () => empezo = true);
    await pumpEventQueue();
    expect(empezo, isFalse);
    await avisar('speak.onStart');
    expect(empezo, isTrue);
    await avisar('speak.onComplete');
    expect(await frase, ResultadoVoz.termino);
  });
```

Crear `test/services/escuchar_en_voz_test.dart`:

```dart
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/escuchar_en_voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/rezo_con_voz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MotorVozFalso motor;
  late PreferencesService preferencias;
  late EscucharEnVoz escucha;

  setUp(() async {
    motor = MotorVozFalso();
    preferencias = await preferenciasDePrueba({'pref_voz_velocidad': 'rapida'});
    escucha = EscucharEnVoz(motor: motor, preferencias: preferencias);
  });

  tearDown(() => escucha.dispose());

  test('dice el texto frase por frase con esa voz y la velocidad guardada; al terminar calla', () async {
    final voz = motor.voces[1];
    await escucha.escucharCon(voz, 'Primera línea.\nSegunda línea.', clave: 'a');
    await pumpEventQueue();
    expect(motor.usadas.last, voz);
    expect(motor.velocidades.last, VelocidadVoz.rapida);
    expect(motor.dichos, ['Primera línea.']);
    expect(escucha.estado, EstadoEscucha.hablando);
    expect(escucha.suena('a'), isTrue);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos, ['Primera línea.', 'Segunda línea.']);
    motor.terminar();
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(escucha.suena('a'), isFalse);
  });

  test('mientras la frase no empieza a sonar, está preparando', () async {
    motor.empiezaAlHablar = false;
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.preparando);
    expect(escucha.suena('a'), isTrue);
    motor.empezar();
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.hablando);
  });

  test('detener calla al momento', () async {
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    await escucha.detener();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(motor.hablando, isFalse);
  });

  test('escuchar otra cosa calla la anterior, y la lectura vieja no toca el estado', () async {
    await escucha.escucharCon(motor.voces[0], 'Primera.', clave: 'a');
    await pumpEventQueue();
    await escucha.escucharCon(motor.voces[1], 'Segunda.', clave: 'b');
    await pumpEventQueue();
    expect(motor.dichos, ['Primera.', 'Segunda.']);
    expect(escucha.suena('a'), isFalse);
    expect(escucha.suena('b'), isTrue);
    expect(escucha.estado, EstadoEscucha.hablando);
  });

  test('con la voz guardada; si ya no está en el teléfono, con la del teléfono', () async {
    preferencias.elegirVoz(motor.voces[1]);
    expect(await escucha.escucharConLaGuardada('Amén.', clave: 'o'), InicioVoz.empezo);
    expect(motor.usadas.last, motor.voces[1]);
    motor.voces = [motor.voces[0]];
    await escucha.escucharConLaGuardada('Amén.', clave: 'o');
    expect(motor.usadas.last, isNull);
  });

  test('sin voz en español no dice nada', () async {
    motor.voces = const [];
    expect(await escucha.escucharConLaGuardada('Amén.', clave: 'o'), InicioVoz.sinVozEnEspanol);
    await pumpEventQueue();
    expect(motor.dichos, isEmpty);
    expect(escucha.estado, EstadoEscucha.callada);
  });

  test('si la app deja de verse, calla', () async {
    await escucha.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    escucha.alCambiarCicloDeVida(AppLifecycleState.hidden);
    await pumpEventQueue();
    expect(escucha.estado, EstadoEscucha.callada);
    expect(motor.hablando, isFalse);
  });

  test('al desecharse calla la voz', () async {
    final otra = EscucharEnVoz(motor: motor, preferencias: preferencias);
    await otra.escucharCon(null, 'Amén.', clave: 'a');
    await pumpEventQueue();
    otra.dispose();
    await pumpEventQueue();
    expect(motor.hablando, isFalse);
  });
}
```

En `test/screens/configuracion_screen_test.dart`, dentro de `group('Voz para rezar', …)` y al final del grupo, agregar:

```dart
    testWidgets('Escuchar cambia a Detener mientras suena y Detener la calla', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').at(1)); // la de "Voz 1"
      await tester.pumpAndSettle();
      expect(find.text('Detener'), findsOneWidget);
      expect(find.text('Escuchar'), findsNWidgets(2));
      expect(d.motor.hablando, isTrue);
      await tester.tap(find.text('Detener'));
      await tester.pumpAndSettle();
      expect(d.motor.hablando, isFalse);
      expect(find.text('Detener'), findsNothing);
      expect(find.text('Escuchar'), findsNWidgets(3));
    });

    testWidgets('al terminar la muestra vuelve a decir Escuchar', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      d.motor.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Detener'), findsNothing);
      expect(find.text('Escuchar'), findsNWidgets(3));
    });

    testWidgets('Escuchar en otra voz calla la anterior y suena la nueva', (tester) async {
      final d = await abrir(tester);
      await tester.tap(find.text('Escuchar').at(1)); // "Voz 1"
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuchar').at(1)); // ahora es la de "Femenina"
      await tester.pumpAndSettle();
      expect(d.motor.usadas.last, d.motor.voces[1]);
      expect(find.text('Detener'), findsOneWidget);
    });

    testWidgets('mientras se prepara la voz gira un indicador en lugar del ícono', (tester) async {
      final d = await abrir(tester);
      d.motor.empiezaAlHablar = false;
      await tester.tap(find.text('Escuchar').first);
      await tester.pump();
      await tester.pump();
      expect(find.text('Detener'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      d.motor.empezar();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.stop), findsOneWidget);
    });

    testWidgets('el lector de pantalla oye Detener y de qué voz es', (tester) async {
      final semantica = tester.ensureSemantics();
      try {
        await abrir(tester);
        tester.semantics.tap(find.semantics.byLabel('Escuchar Voz 1'));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Detener Voz 1'), findsOneWidget);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('la velocidad se elige en la tarjeta y Escuchar la usa', (tester) async {
      final d = await abrir(tester);
      await tester.scrollUntilVisible(find.text('Lenta'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lenta'));
      await tester.pumpAndSettle();
      expect(d.preferencias.velocidadVoz, VelocidadVoz.lenta);
      await tester.scrollUntilVisible(find.text('La del teléfono'), -200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuchar').first);
      await tester.pumpAndSettle();
      expect(d.motor.velocidades.last, VelocidadVoz.lenta);
    });
```

- [ ] **Step 3: Correr las pruebas y ver que fallan**

Run: `flutter test test/services/motor_voz_test.dart test/services/escuchar_en_voz_test.dart test/screens/configuracion_screen_test.dart`
Expected: FAIL: `alEmpezar` no existe en `MotorVozDelTelefono.hablar`; `escuchar_en_voz.dart` no existe; en Configuración no hay "Detener" ni "Lenta".

- [ ] **Step 4: `hablar` con `alEmpezar` en la interfaz y en el motor del teléfono**

En `lib/services/motor_voz.dart`:

1. En la interfaz, reemplazar `hablar` por:

```dart
  /// Dice [texto]. Termina cuando acaba de decirlo, cuando se llama a [detener] o cuando el motor falla. Llama a
  /// [alEmpezar] cuando la frase empieza a sonar.
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar});
```

2. En `MotorVozDelTelefono`, agregar el campo después de `bool _empezo = false;`:

```dart
  /// A quién avisar cuando la frase actual empiece a sonar.
  void Function()? _alEmpezar;
```

3. Reemplazar `setStartHandler(() => _empezo = true)` en `_crear()` por:

```dart
    ..setStartHandler(() {
      _empezo = true;
      final aviso = _alEmpezar;
      _alEmpezar = null;
      aviso?.call();
    })
```

4. Reemplazar la firma y las dos primeras líneas de `hablar` por:

```dart
  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final frase = _pendiente = Completer<ResultadoVoz>();
    _empezo = false;
    _alEmpezar = alEmpezar;
```

(el resto de `hablar` no cambia).

- [ ] **Step 5: `muestraDeVoz` pasa al modelo**

En `lib/models/voz.dart`, al final, agregar:

```dart
/// Lo que dice "Escuchar" con cada voz en Configuración.
const String muestraDeVoz = 'Dios te salve, María, llena eres de gracia.';
```

- [ ] **Step 6: Crear `EscucharEnVoz`**

Crear `lib/services/escuchar_en_voz.dart`:

```dart
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../logic/lectura_voz.dart';
import '../models/voz.dart';
import 'motor_voz.dart';
import 'preferences_service.dart';
import 'rezo_con_voz.dart';

/// Lo que hace "Escuchar".
enum EstadoEscucha { callada, preparando, hablando }

/// "Escuchar" en Configuración y en Mis oraciones: dice un texto completo, frase por frase, con la velocidad guardada,
/// y se puede detener. La clave de cada lectura (una voz o una oración) dice qué botón muestra "Detener".
///
/// Calla si la app deja de verse y al desecharse.
class EscucharEnVoz extends ChangeNotifier {
  EscucharEnVoz({required MotorVoz motor, required PreferencesService preferencias})
      : _motor = motor,
        _preferencias = preferencias {
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }

  final MotorVoz _motor;
  final PreferencesService _preferencias;
  late final AppLifecycleListener _ciclo;

  EstadoEscucha _estado = EstadoEscucha.callada;
  Object? _clave;

  /// Sube con cada lectura nueva y al detener: una lectura vieja ve que su turno pasó y no toca el estado.
  int _turno = 0;
  bool _desechado = false;

  EstadoEscucha get estado => _estado;

  /// Si [clave] es lo que suena o se prepara.
  bool suena(Object clave) => _estado != EstadoEscucha.callada && _clave == clave;

  /// Dice [texto] con [voz] (`null`: "La del teléfono"). Calla lo que sonaba antes.
  Future<void> escucharCon(VozDisponible? voz, String texto, {required Object clave}) async {
    final turno = await _empezar(clave);
    if (!_vigente(turno)) return;
    await _motor.usarVoz(voz);
    unawaited(_decir(turno, texto));
  }

  /// Dice [texto] con la voz guardada; si ya no está, con la del teléfono. Sin ninguna voz en español no dice nada.
  Future<InicioVoz> escucharConLaGuardada(String texto, {required Object clave}) async {
    final turno = await _empezar(clave);
    final voces = await _motor.vocesEnEspanol();
    if (voces.isEmpty) {
      if (_vigente(turno)) _callar();
      return InicioVoz.sinVozEnEspanol;
    }
    if (!_vigente(turno)) return InicioVoz.empezo;
    final guardada = _preferencias.voz;
    await _motor.usarVoz(voces.where((v) => v.clave == guardada).firstOrNull);
    unawaited(_decir(turno, texto));
    return InicioVoz.empezo;
  }

  Future<void> detener() async {
    if (_estado == EstadoEscucha.callada) return;
    _turno++;
    _callar();
    await _motor.detener();
  }

  /// La app dejó de verse: la voz calla. `inactive` no cuenta (bajar la cortina de notificaciones).
  @visibleForTesting
  void alCambiarCicloDeVida(AppLifecycleState estado) {
    if (estado == AppLifecycleState.hidden || estado == AppLifecycleState.paused || estado == AppLifecycleState.detached) {
      unawaited(detener());
    }
  }

  Future<int> _empezar(Object clave) async {
    final turno = ++_turno;
    _clave = clave;
    _cambiar(EstadoEscucha.preparando);
    await _motor.detener();
    return turno;
  }

  bool _vigente(int turno) => !_desechado && turno == _turno;

  Future<void> _decir(int turno, String texto) async {
    await _motor.fijarVelocidad(_preferencias.velocidadVoz);
    final fragmentos = fragmentosParaVoz(texto);
    for (var i = 0; i < fragmentos.length; i++) {
      if (!_vigente(turno)) return;
      final resultado = await _motor.hablar(fragmentos[i], alEmpezar: () {
        if (_vigente(turno)) _cambiar(EstadoEscucha.hablando);
      });
      if (!_vigente(turno)) return;
      if (resultado != ResultadoVoz.termino) break;
    }
    if (_vigente(turno)) _callar();
  }

  void _callar() {
    _clave = null;
    _cambiar(EstadoEscucha.callada);
  }

  void _cambiar(EstadoEscucha nuevo) {
    if (_desechado || _estado == nuevo) return;
    _estado = nuevo;
    notifyListeners();
  }

  @override
  void dispose() {
    _desechado = true;
    _turno++;
    _ciclo.dispose();
    unawaited(_motor.detener());
    super.dispose();
  }
}
```

- [ ] **Step 7: La tarjeta en su propio archivo, con "Detener" y la velocidad**

Crear `lib/widgets/tarjeta_voz.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';
import '../services/escuchar_en_voz.dart';
import '../services/motor_voz.dart';
import '../services/preferences_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'etiqueta_boton.dart';

/// Clave de "La del teléfono" en el grupo de opciones.
const String _delTelefono = '';

String _claveDe(({String nombre, String idioma}) voz) => '${voz.nombre}|${voz.idioma}';

/// La voz para rezar: "La del teléfono" o una de las voces en español, cada una con "Escuchar" (que se puede
/// detener), y la velocidad, la misma del rezo.
class TarjetaVoz extends StatefulWidget {
  const TarjetaVoz({super.key});

  @override
  State<TarjetaVoz> createState() => _TarjetaVozState();
}

class _TarjetaVozState extends State<TarjetaVoz> {
  late final MotorVoz _motor;
  late final EscucharEnVoz _escucha;

  /// `null` mientras se leen las voces.
  List<VozDisponible>? _voces;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    _escucha = EscucharEnVoz(motor: _motor, preferencias: context.read<PreferencesService>())
      ..addListener(_alCambiarEscucha);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Si "Escuchar" seguía hablando, calla al salir de Configuración.
    _escucha
      ..removeListener(_alCambiarEscucha)
      ..dispose();
    super.dispose();
  }

  void _escuchar(VozDisponible? voz) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    if (_escucha.suena(clave)) {
      unawaited(_escucha.detener());
    } else {
      unawaited(_escucha.escucharCon(voz, muestraDeVoz, clave: clave));
    }
  }

  Widget _opcion(VozDisponible? voz, String titulo, {String? subtitulo}) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    final suena = _escucha.suena(clave);
    return _OpcionVoz(
      clave: clave,
      titulo: titulo,
      subtitulo: subtitulo,
      sonando: suena,
      preparando: suena && _escucha.estado == EstadoEscucha.preparando,
      onEscuchar: () => _escuchar(voz),
    );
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
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !lista.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<String>(
            groupValue: marcada,
            onChanged: (clave) => prefs.elegirVoz(lista.where((v) => _claveDe(v.clave) == clave).firstOrNull),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _opcion(null, 'La del teléfono'),
                for (var i = 0; i < lista.length; i++)
                  _opcion(lista[i], nombres[i], subtitulo: regionDeVoz(lista[i].idioma)),
              ],
            ),
          ),
          _Velocidad(prefs: prefs),
        ],
      ),
    );
  }
}

/// "Velocidad": Lenta, Normal o Rápida. Es la misma preferencia del rezo.
class _Velocidad extends StatelessWidget {
  const _Velocidad({required this.prefs});

  final PreferencesService prefs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.dentroDeTarjeta,
        AppTokens.espacioS,
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Velocidad', style: AppTheme.tituloTarjeta(context)),
          const SizedBox(height: AppTokens.espacioS),
          SegmentedButton<VelocidadVoz>(
            segments: [
              for (final velocidad in VelocidadVoz.values)
                ButtonSegment(value: velocidad, label: EtiquetaBoton(velocidad.nombre)),
            ],
            selected: {prefs.velocidadVoz},
            onSelectionChanged: (seleccion) => prefs.cambiarVelocidadVoz(seleccion.first),
          ),
        ],
      ),
    );
  }
}

/// Una voz con su botón "Escuchar", que dice "Detener" mientras suena. Con letra grande, el botón baja debajo del
/// nombre para no apretarlo.
class _OpcionVoz extends StatelessWidget {
  const _OpcionVoz({
    required this.clave,
    required this.titulo,
    required this.onEscuchar,
    this.subtitulo,
    this.sonando = false,
    this.preparando = false,
  });

  /// Con más letra que esto, "Escuchar" va debajo del nombre.
  static const double escalaApilada = 1.5;

  final String clave;
  final String titulo;
  final String? subtitulo;
  final VoidCallback onEscuchar;

  /// Suena o se prepara la muestra de esta voz: el botón dice "Detener".
  final bool sonando;

  /// La voz se está generando: gira un indicador en lugar del ícono.
  final bool preparando;

  @override
  Widget build(BuildContext context) {
    final opcion = RadioListTile<String>(
      value: clave,
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
    );
    final accion = sonando ? 'Detener' : 'Escuchar';
    // El lector de pantalla oye también de qué voz es.
    final escuchar = Semantics(
      label: '$accion $titulo',
      button: true,
      excludeSemantics: true,
      onTap: onEscuchar,
      child: TextButton.icon(
        onPressed: onEscuchar,
        icon: preparando
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(sonando ? Icons.stop : Icons.play_arrow),
        label: EtiquetaBoton(accion),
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

- [ ] **Step 8: Configuración usa `TarjetaVoz`**

En `lib/screens/configuracion_screen.dart`:

1. Borrar desde `/// Lo que dice "Escuchar" con cada voz.` hasta `const String muestraDeVoz = …;` (líneas 16-17).
2. Borrar desde `/// Clave de "La del teléfono" en el grupo de opciones.` (línea 159) hasta el final del archivo (`_delTelefono`, `_claveDe`, `_TarjetaVoz`, `_TarjetaVozState` y `_OpcionVoz`).
3. Cambiar `const _TarjetaVoz(),` por `const TarjetaVoz(),`.
4. Dejar los imports así:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/tarjeta_voz.dart';
import '../widgets/titulo_seccion.dart';
```

5. Cambiar el comentario de `ConfiguracionScreen` a `/// Accesibilidad, apariencia y la voz para rezar ([TarjetaVoz]).`

- [ ] **Step 9: Correr las pruebas**

Run: `flutter test test/services/motor_voz_test.dart test/services/escuchar_en_voz_test.dart test/screens/configuracion_screen_test.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart`
Expected: PASS. Si la prueba `'la velocidad se elige en la tarjeta y Escuchar la usa'` no encuentra "Lenta" porque la lista no se desplaza lo suficiente, aumentar el paso de `scrollUntilVisible` (no cambiar lo que comprueba).

- [ ] **Step 10: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run (Git Bash): `for f in lib/services/motor_voz.dart lib/models/voz.dart lib/services/escuchar_en_voz.dart lib/widgets/tarjeta_voz.dart lib/screens/configuracion_screen.dart test/services/escuchar_en_voz_test.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 11: Commit**

```bash
git add lib/services/motor_voz.dart lib/models/voz.dart lib/services/escuchar_en_voz.dart lib/widgets/tarjeta_voz.dart lib/screens/configuracion_screen.dart test/support/servicios_falsos.dart test/services/motor_voz_test.dart test/services/escuchar_en_voz_test.dart test/screens/configuracion_screen_test.dart
git commit -m "feat: Escuchar se puede detener y la velocidad se elige en Configuración" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task A3: "Escuchar" en Mis oraciones

**Files:**
- Modify: `lib/screens/mis_oraciones_screen.dart:262-385` (`OracionDetalleScreen`)
- Test: `test/screens/mis_oraciones_screen_test.dart`

**Interfaces:**
- Consumes: `EscucharEnVoz` (Task A2): `escucharConLaGuardada(String texto, {required Object clave})`, `suena(Object)`, `estado`, `detener()`; `InicioVoz` (`lib/services/rezo_con_voz.dart`); `avisoSinVozEnEspanol` (`lib/models/voz.dart`).
- Produces: en la pantalla de una oración, un `OutlinedButton.icon` arriba del texto con "Escuchar" o "Detener".

- [ ] **Step 1: Escribir las pruebas que fallan**

En `test/screens/mis_oraciones_screen_test.dart`, agregar `import 'package:app_resar_rosario/models/voz.dart';` y, al final de `main()`, el grupo:

```dart
  group('Escuchar una oración', () {
    late MotorVozFalso motor;

    setUp(() => motor = MotorVozFalso());

    Future<void> abrirAveMaria(WidgetTester tester) async {
      await tester.pumpWidget(envolver(
        const MisOracionesScreen(),
        preferencias: await preferenciasDePrueba({'pref_voz_velocidad': 'lenta'}),
        biblioteca: biblioteca,
        servicios: serviciosDePrueba(compartir: compartir, voz: motor),
      ));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ave maria');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ave María'));
      await tester.pumpAndSettle();
    }

    testWidgets('Escuchar va arriba del texto y lee la oración completa, frase por frase', (tester) async {
      await abrirAveMaria(tester);
      final texto = oracionesDeLaApp[idDeApp('avemaria')]!.texto;
      expect(tester.getRect(find.text('Escuchar')).bottom, lessThanOrEqualTo(tester.getRect(find.text(texto)).top));
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(motor.velocidades.last, VelocidadVoz.lenta);
      expect(motor.dichos, [texto.split('\n').first]);
      expect(find.text('Detener'), findsOneWidget);
      motor.terminar();
      await tester.pumpAndSettle();
      expect(motor.dichos, texto.split('\n'));
      motor.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Escuchar'), findsOneWidget);
      expect(find.text('Detener'), findsNothing);
    });

    testWidgets('Detener calla la oración, y salir de la pantalla también', (tester) async {
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Detener'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
      expect(find.text('Escuchar'), findsOneWidget);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
    });

    testWidgets('sin voz en español lo explica y no dice nada', (tester) async {
      motor.voces = const [];
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(find.text(avisoSinVozEnEspanol), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(motor.dichos, isEmpty);
      expect(find.text('Escuchar'), findsOneWidget);
    });

    testWidgets('al crear mi versión la voz calla', (tester) async {
      await abrirAveMaria(tester);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear mi versión'));
      await tester.pumpAndSettle();
      expect(motor.hablando, isFalse);
    });
  });
```

- [ ] **Step 2: Correr las pruebas y ver que fallan**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart`
Expected: FAIL: no hay botón "Escuchar".

- [ ] **Step 3: El botón en la pantalla de una oración**

En `lib/screens/mis_oraciones_screen.dart`:

1. Agregar a los imports (si faltan): `import 'dart:async';`, `import '../models/voz.dart';`, `import '../services/escuchar_en_voz.dart';`, `import '../services/preferences_service.dart';`, `import '../services/rezo_con_voz.dart';`.

2. En `_OracionDetalleScreenState`, después de `bool _ocupado = false;`, agregar:

```dart
  late final EscucharEnVoz _escucha;

  /// El aviso "sin voz en español" está abierto: un segundo toque no abre otro.
  bool _avisando = false;

  @override
  void initState() {
    super.initState();
    _escucha = EscucharEnVoz(
      motor: context.read<ServiciosDispositivo>().voz,
      preferencias: context.read<PreferencesService>(),
    )..addListener(_alCambiarEscucha);
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // La voz calla al salir de la pantalla.
    _escucha
      ..removeListener(_alCambiarEscucha)
      ..dispose();
    super.dispose();
  }

  Future<void> _escucharOracion(Oracion o) async {
    if (_escucha.suena(o.id)) {
      await _escucha.detener();
      return;
    }
    if (_avisando) return;
    final inicio = await _escucha.escucharConLaGuardada(o.texto, clave: o.id);
    if (!mounted || inicio != InicioVoz.sinVozEnEspanol) return;
    _avisando = true;
    try {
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
      _avisando = false;
    }
  }
```

3. En `_unaVez`, antes de `_ocupado = true;`, agregar la línea (antes de crear una versión, editar o eliminar, la voz calla):

```dart
    unawaited(_escucha.detener());
```

4. En `build`, como primeros hijos del `ListView` (antes de `if (oracion.formato == FormatoOracion.letanias)`), agregar:

```dart
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _BotonEscuchar(
              sonando: _escucha.suena(oracion.id),
              preparando: _escucha.suena(oracion.id) && _escucha.estado == EstadoEscucha.preparando,
              onPressed: () => _escucharOracion(oracion),
            ),
          ),
          const SizedBox(height: AppTokens.espacioM),
```

5. Al final del archivo, agregar:

```dart
/// "Escuchar" la oración con la voz guardada; mientras suena, "Detener".
class _BotonEscuchar extends StatelessWidget {
  const _BotonEscuchar({required this.sonando, required this.preparando, required this.onPressed});

  final bool sonando;

  /// La voz se está generando: gira un indicador en lugar del ícono.
  final bool preparando;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: preparando
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(sonando ? Icons.stop : Icons.volume_up_outlined),
      label: EtiquetaBoton(sonando ? 'Detener' : 'Escuchar'),
    );
  }
}
```

- [ ] **Step 4: Correr las pruebas**

Run: `flutter test test/screens/mis_oraciones_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan (la auditoría y la matriz recorren "mis oraciones" con el botón nuevo; si una de ellas falla por el botón, arreglar la pantalla, no la prueba).

Run (Git Bash): `for f in lib/screens/mis_oraciones_screen.dart test/screens/mis_oraciones_screen_test.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 6: Commit**

```bash
git add lib/screens/mis_oraciones_screen.dart test/screens/mis_oraciones_screen_test.dart
git commit -m "feat: Escuchar una oración desde Mis oraciones" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
