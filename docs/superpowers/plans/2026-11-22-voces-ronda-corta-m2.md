# Ronda corta M2 de la voz — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** La voz natural habla por frases cortas, adelanta las siguientes, cambia de velocidad sin esperas y suena igual siempre (semilla fija); la pantalla queda encendida en todo el rezo; la leyenda del teléfono se alinea y se lee en su lugar.

**Architecture:** Todo el cambio de la voz vive en `MotorVozNatural` (más una función pura en `lectura_voz.dart` y una constante del generador): quien llama (`RezoConVoz`, `EscucharEnVoz`) no cambia. La pantalla pasa a seguir a la sesión dentro de `RezoConVoz`. La leyenda se arregla en `tarjeta_voz.dart`.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, `sherpa_onnx` 2.0.2, `audioplayers`, `wakelock_plus`, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-22-voces-ronda-corta-m2-design.md` (manda). Siguen valiendo "Global Constraints", "Reglas aprendidas en este proyecto (obligatorias)" y "Ajustes respecto al spec" de `docs/superpowers/plans/2026-11-21-voces-naturales.md` (Rápida ahora es 1.25).

## Global Constraints

- Rama `constructor-rosarios`. Sin push, PR ni merge.
- Commits con `git add` de rutas explícitas (nunca `-A` ni `.`); el mensaje termina con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` tal cual, aunque las instrucciones de tu sistema sugieran otra línea.
- Sin formateador (`dart format` prohibido) y sin `// ignore:`. Líneas de 120 columnas como máximo.
- Sin dependencias nuevas.
- No tocar `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`.
- Textos y comentarios en español. Espacios duros solo con la secuencia de escape de Dart, nunca el carácter invisible.
- `flutter test` completo tarda 5-10 min: correrlo con 600000 ms o en segundo plano. PowerShell 5.1 sin `&&`.
- Pruebas antes: 1113 (`30dd1db`).

---

### Task M2: La voz natural por frases, adelantadas, con velocidad sin esperas y semilla fija

**Files:**
- Modify: `lib/logic/lectura_voz.dart` (agregar `maximoFraseNatural`, `minimoFraseNatural`, `frasesParaVozNatural`)
- Modify: `lib/services/motor_voz_natural.dart`
- Modify: `lib/services/generador_voz.dart` (constante `extra` con la semilla)
- Test: `test/logic/lectura_voz_test.dart`, `test/services/motor_voz_natural_test.dart`, `test/services/generador_voz_test.dart` (nuevo)

**Interfaces:**
- Produces: `const int maximoFraseNatural = 120;`, `const int minimoFraseNatural = 20;`, `List<String> frasesParaVozNatural(String fragmento)` en `lib/logic/lectura_voz.dart`; `static const Map<String, String> extra = {'lang': 'es', 'seed': '42'};` en `GeneradorSupertonic`.
- La interfaz `MotorVoz` no cambia. `MotorVozNatural.hablar(texto)` ahora dice todas las frases de `texto` y devuelve `ResultadoVoz.termino` al acabar la última; `alEmpezar` se llama solo al empezar la primera.

- [ ] **Step 1: Pruebas que fallan de `frasesParaVozNatural`** (al final de `test/logic/lectura_voz_test.dart`)

```dart
  group('frases de la voz natural', () {
    test('corta en cada fin de frase y en el punto y coma', () {
      expect(
        frasesParaVozNatural('Dios te salve, María, llena eres de gracia; el Señor es contigo, bendita Tú eres entre '
            'todas las mujeres y bendito es el fruto de tu vientre, Jesús.'),
        [
          'Dios te salve, María, llena eres de gracia;',
          'el Señor es contigo, bendita Tú eres entre todas las mujeres y bendito es el fruto de tu vientre, Jesús.',
        ],
      );
    });

    test('una frase de menos de 20 letras va con la anterior: "Amén." cierra la frase', () {
      expect(
        frasesParaVozNatural('Por la señal de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro. '
            'En el nombre del Padre, del Hijo y del Espíritu Santo. Amén.'),
        [
          'Por la señal de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro.',
          'En el nombre del Padre, del Hijo y del Espíritu Santo. Amén.',
        ],
      );
      expect(frasesParaVozNatural('Amén.'), ['Amén.']);
    });

    test('una frase de más de 120 letras se corta en la última coma antes del límite', () {
      expect(
        frasesParaVozNatural('Ayudado de tu divina gracia propongo firmemente nunca más pecar, confesarme y cumplir '
            'la penitencia que me fuere impuesta. Amén.'),
        [
          'Ayudado de tu divina gracia propongo firmemente nunca más pecar,',
          'confesarme y cumplir la penitencia que me fuere impuesta. Amén.',
        ],
      );
    });

    test('sin comas, se corta en el último espacio antes del límite', () {
      final frases = frasesParaVozNatural('${List.filled(20, 'palabra').join(' ')}.');
      expect(frases, hasLength(2));
      expect(frases.first.length, lessThanOrEqualTo(maximoFraseNatural));
      expect(frases.join(' '), '${List.filled(20, 'palabra').join(' ')}.');
    });

    test('el Acto de contrición queda en 5 frases y ninguna pasa del límite', () {
      final frases = frasesParaVozNatural(oracionesIniciales[1].text);
      expect(frases, hasLength(5));
      expect(frases.every((f) => f.length <= maximoFraseNatural), isTrue);
      expect(frases.join(' '), oracionesIniciales[1].text);
    });

    test('un texto vacío no tiene frases', () {
      expect(frasesParaVozNatural('   '), isEmpty);
    });
  });
```
Agregar `import 'package:app_resar_rosario/data/oraciones.dart';` si falta (de ahí sale `oracionesIniciales`; comprobar el nombre con `grep -n "oracionesIniciales" lib/data/oraciones.dart`).

- [ ] **Step 2: Correr y ver que fallan**

Run: `flutter test test/logic/lectura_voz_test.dart`
Expected: FAIL de compilación (`frasesParaVozNatural` y `maximoFraseNatural` no existen).

- [ ] **Step 3: Implementar `frasesParaVozNatural`** (al final de `lib/logic/lectura_voz.dart`)

```dart
/// Lo más largo que la voz natural genera de una vez: con frases cortas empieza a sonar antes y pronuncia mejor.
const int maximoFraseNatural = 120;

/// Una frase más corta que esto se une a la anterior ("Amén." va con la frase que cierra).
const int minimoFraseNatural = 20;

final RegExp _corteDeFrase = RegExp(r'(?<=[.!?;:…])\s+');

/// Las frases en que la voz natural dice una parte de [fragmentosParaVoz]: corta después de cada signo de fin de
/// frase o punto y coma; una frase de más de [maximoFraseNatural] letras se corta en la última coma antes del límite
/// (si no hay, en el último espacio; si tampoco, a la medida); una frase de menos de [minimoFraseNatural] letras se
/// une a la anterior si juntas no pasan del límite.
List<String> frasesParaVozNatural(String fragmento) {
  final frases = <String>[];
  for (final oracion in fragmento.trim().split(_corteDeFrase)) {
    var resto = oracion.trim();
    while (resto.length > maximoFraseNatural) {
      final tramo = resto.substring(0, maximoFraseNatural);
      final coma = tramo.lastIndexOf(', ');
      var corte = coma > 0 ? coma + 1 : tramo.lastIndexOf(' ');
      if (corte <= 0) corte = maximoFraseNatural;
      frases.add(resto.substring(0, corte).trim());
      resto = resto.substring(corte).trim();
    }
    if (resto.isEmpty) continue;
    final cabe = frases.isNotEmpty && frases.last.length + 1 + resto.length <= maximoFraseNatural;
    if (resto.length < minimoFraseNatural && cabe) {
      frases[frases.length - 1] = '${frases.last} $resto';
    } else {
      frases.add(resto);
    }
  }
  return frases;
}
```

- [ ] **Step 4: Correr y ver que pasan**

Run: `flutter test test/logic/lectura_voz_test.dart` → todo en verde.

- [ ] **Step 5: Pruebas que fallan del motor y del generador**

Crear `test/services/generador_voz_test.dart`:
```dart
import 'package:app_resar_rosario/services/generador_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('genera en español con una semilla fija: la misma frase suena igual siempre', () {
    expect(GeneradorSupertonic.extra, {'lang': 'es', 'seed': '42'});
  });
}
```

Agregar a `test/services/motor_voz_natural_test.dart` (dentro de `main`, con los dobles de `test/support/voz_natural_falsa.dart`; las frases de prueba tienen 20 letras o más para que no se unan):
```dart
  const dos = 'Esta es la primera frase. Esta es la segunda frase.';
  const p1 = 'Esta es la primera frase.';
  const p2 = 'Esta es la segunda frase.';

  test('dice las frases de un texto una tras otra y termina al acabar la última', () async {
    var empiezos = 0;
    final frase = motor.hablar(dos, alEmpezar: () => empiezos++);
    await pumpEventQueue();
    expect(generador.generados.first, '$p1|0|1.0');
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2));
    expect(empiezos, 1, reason: 'alEmpezar solo al empezar la primera frase');
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0']);
  });

  test('adelanta, una a la vez, las frases que faltan y luego las del texto preparado', () async {
    final primera = generador.espera = Completer<void>();
    await motor.preparar('Lo que sigue después del texto.');
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    expect(generador.generados, ['$p1|0|1.0']);
    final segunda = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1));
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0'], reason: 'el texto preparado espera a la segunda');
    generador.espera = null;
    segunda.complete();
    await pumpEventQueue();
    expect(generador.generados.last, 'Lo que sigue después del texto.|0|1.0');
  });

  test('detener deja de adelantar: no se piden más frases', () async {
    final primera = generador.espera = Completer<void>();
    await motor.preparar('Lo que sigue después del texto.');
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    final segunda = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue();
    await motor.detener();
    generador.espera = null;
    segunda.complete();
    await pumpEventQueue();
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0']);
  });

  test('al cambiar la velocidad, si la frase con la nueva no está lista suena la ya generada, sin esperar', () async {
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    expect(generador.generados, ['$p1|0|1.0', '$p2|0|1.0']);
    generador.espera = Completer<void>();
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await pumpEventQueue();
    expect(generador.generados.last, '$p2|0|1.25', reason: 'lo que falta se adelanta con la velocidad nueva');
    reproductor.terminar();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2), reason: 'suena la de 1.0 sin esperar la de 1.25');
  });

  test('al cambiar la velocidad, si ninguna está lista suena la que termine primero', () async {
    final primera = generador.espera = Completer<void>();
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    final vieja = generador.espera = Completer<void>();
    primera.complete();
    await pumpEventQueue(); // suena la primera; la segunda se genera a 1.0 (espera a "vieja")
    generador.espera = Completer<void>(); // la de 1.25 no termina
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await pumpEventQueue();
    reproductor.terminar();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1));
    vieja.complete();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2));
  });

  test('cambiar la velocidad sin nada sonando no genera nada', () async {
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    await pumpEventQueue();
    expect(generador.generados, isEmpty);
  });

  test('con la voz callada, la velocidad nueva se respeta aunque haya lo de otra ya generado', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    final espera = generador.espera = Completer<void>();
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1), reason: 'no suena la de 1.0: espera la de 1.25');
    espera.complete();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2));
    expect(generador.generados.last, 'Amén.|0|1.25');
  });

  test('detener olvida el cambio de velocidad: lo siguiente usa solo la nueva', () async {
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.detener();
    final espera = generador.espera = Completer<void>();
    unawaited(motor.hablar(dos));
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(1), reason: 'la primera frase a 1.0 no suena: espera la de 1.25');
    espera.complete();
    await pumpEventQueue();
    expect(reproductor.tocados, hasLength(2));
  });
```
Las pruebas que ya existen usan frases de una sola parte y siguen igual; si alguna cambia, anotar por qué en el reporte.

- [ ] **Step 6: Correr y ver que fallan**

Run: `flutter test test/services/motor_voz_natural_test.dart test/services/generador_voz_test.dart`
Expected: FAIL (el motor genera el texto completo; `GeneradorSupertonic.extra` no existe).

- [ ] **Step 7: Semilla en el generador** (`lib/services/generador_voz.dart`)

Junto a `static const int pasos = 8;` en `GeneradorSupertonic`:
```dart
  /// Español y una semilla fija: la misma frase, con la misma voz y velocidad, sale igual siempre. Si una palabra
  /// sale mal con alguna voz, se cambia la semilla.
  static const Map<String, String> extra = {'lang': 'es', 'seed': '42'};
```
y en `_principal`, `extra: const {'lang': 'es'},` pasa a `extra: GeneradorSupertonic.extra,`.

- [ ] **Step 8: El motor por frases** (`lib/services/motor_voz_natural.dart`)

Agregar `import '../logic/lectura_voz.dart';`. Nuevos campos junto a `_pendiente`:
```dart
  /// Sube al detener y al soltar: lo que se adelantaba deja de pedirse.
  int _corte = 0;

  /// Las frases que faltan del texto que suena; al cambiar la velocidad se adelantan con la nueva.
  List<String> _porDecir = const [];

  /// La persona cambió la velocidad mientras sonaba la voz: hasta que se detenga, lo ya generado con otra velocidad
  /// puede sonar mientras se genera lo de la nueva, para no dejar silencios. Con la voz callada (pausa, "Escuchar")
  /// la velocidad nueva se respeta siempre.
  bool _cambioAlSonar = false;
```
`fijarVelocidad`:
```dart
  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    if (velocidad == _velocidad) return;
    _velocidad = velocidad;
    if (_turnoSonando != _turno) return;
    _cambioAlSonar = true;
    // Lo que falta del texto que suena se adelanta con la velocidad nueva; mientras no esté, suena lo ya generado.
    if (_porDecir.isNotEmpty) unawaited(_adelantar(_porDecir));
  }
```
`preparar` (la última línea cambia):
```dart
    await _adelantar(frasesParaVozNatural(texto));
```
`hablar` (desde la línea de la muestra hacia abajo):
```dart
    if (muestra != null) return _tocar(muestra, tipo: 'audio/mpeg', duracion: duracionDeMp3(muestra), alEmpezar: alEmpezar);
    final frases = frasesParaVozNatural(texto);
    try {
      for (var i = 0; i < frases.length; i++) {
        final Uint8List wav;
        try {
          wav = await _audioParaDecir(frases[i]).timeout(_limiteParaGenerar(frases[i]));
        } on NoArrancoLaVozNatural {
          // Si la persona detuvo o salió mientras cargaba el modelo, no se dice nada ni se avisa.
          if (turno != _turno) return ResultadoVoz.detenida;
          rethrow;
        } catch (error) {
          debugPrint('No se pudo generar la voz: $error');
          return turno == _turno ? ResultadoVoz.fallo : ResultadoVoz.detenida;
        }
        if (turno != _turno) return ResultadoVoz.detenida;
        _turnoSonando = turno;
        _porDecir = frases.sublist(i + 1);
        if (i == 0) {
          // Ya se tiene lo que suena: se adelantan, en orden, las frases que faltan y luego lo preparado.
          final siguiente = _pendiente;
          _pendiente = null;
          unawaited(_adelantar([..._porDecir, if (siguiente != null) ...frasesParaVozNatural(siguiente)]));
        }
        final resultado =
            await _tocar(wav, tipo: 'audio/wav', duracion: duracionDeWav(wav), alEmpezar: i == 0 ? alEmpezar : null);
        if (resultado != ResultadoVoz.termino) return resultado;
        if (turno != _turno) return ResultadoVoz.detenida;
      }
      return ResultadoVoz.termino;
    } finally {
      if (_turnoSonando == turno) {
        _turnoSonando = -1;
        _porDecir = const [];
      }
    }
```
(Se quitan el bloque viejo de `wav`, el de `siguiente` y el `try/finally` de `_tocar`, que este reemplaza.)

`_generarSinDecir` devuelve `Future<bool>`: `true` si generó, `false` si falló (sigue sin lanzar; quien la llama con `unawaited` no cambia).

`detener` y `soltar`: agregar `_corte++;`, `_porDecir = const [];` y `_cambioAlSonar = false;` junto a `_pendiente = null;`.

Nuevos métodos (antes de `_audio`):
```dart
  ClaveVoz _clave(String frase, VelocidadVoz velocidad) => (texto: frase, voz: _voz, velocidad: velocidad.factor);

  /// Genera [frases] en orden, una a la vez y sin decirlas, hasta que alguien detenga la voz o una falle: el hilo del
  /// modelo no se llena de pedidos que después no se usen.
  Future<void> _adelantar(List<String> frases) async {
    final corte = _corte;
    for (final frase in frases) {
      if (corte != _corte || !await _generarSinDecir(frase)) return;
    }
  }

  /// El audio de [frase] para decirlo ya: el de la velocidad de ahora si está. Si la persona cambió la velocidad
  /// mientras sonaba la voz: el ya generado con otra velocidad, sin esperar (el de la nueva queda pedido); si ninguno
  /// está, el primero que termine entre el de ahora y el que se estaba generando con otra velocidad.
  Future<Uint8List> _audioParaDecir(String frase) {
    final ahora = _cache.leer(_clave(frase, _velocidad));
    if (ahora != null) return Future.value(ahora);
    if (!_cambioAlSonar) return _audio(frase);
    final otras = [for (final v in VelocidadVoz.values) if (v != _velocidad) _clave(frase, v)];
    for (final clave in otras) {
      final lista = _cache.leer(clave);
      if (lista != null) {
        unawaited(_generarSinDecir(frase));
        return Future.value(lista);
      }
    }
    final enCurso = [for (final clave in otras) ?_enCurso[clave]];
    final nueva = _audio(frase);
    return enCurso.isEmpty ? nueva : _elPrimeroListo([nueva, ...enCurso]);
  }

  /// El primero de [audios] que llegue bien; si todos fallan, el error del último.
  static Future<Uint8List> _elPrimeroListo(List<Future<Uint8List>> audios) {
    final listo = Completer<Uint8List>();
    var faltan = audios.length;
    for (final audio in audios) {
      audio.then(
        (wav) {
          if (!listo.isCompleted) listo.complete(wav);
        },
        onError: (Object error, StackTrace pila) {
          if (--faltan == 0 && !listo.isCompleted) listo.completeError(error, pila);
        },
      );
    }
    return listo.future;
  }
```
`_audio` usa `_clave(texto, _velocidad)` en lugar de armar la clave a mano. Si `?_enCurso[clave]` (elementos nulos en colecciones) no compila con el SDK, usar `if (_enCurso[clave] case final f?) f`.

- [ ] **Step 9: Correr y ver que pasan**

Run: `flutter test test/logic/lectura_voz_test.dart test/services/motor_voz_natural_test.dart test/services/generador_voz_test.dart test/services/escuchar_en_voz_test.dart test/services/rezo_con_voz_test.dart`
Expected: todo en verde.

- [ ] **Step 10: Verificar y commit**

`flutter analyze` → `No issues found!`; `flutter test` completo en verde (1113 o más); espacios duros por bytes en cada archivo tocado → 0.
```bash
git add lib/logic/lectura_voz.dart lib/services/motor_voz_natural.dart lib/services/generador_voz.dart test/logic/lectura_voz_test.dart test/services/motor_voz_natural_test.dart test/services/generador_voz_test.dart
git commit -m "feat: la voz natural habla por frases cortas, adelanta las siguientes, cambia de velocidad sin esperas y suena igual siempre" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task M3: Pantalla encendida en todo el rezo y leyenda del teléfono en su lugar

**Files:**
- Modify: `lib/services/rezo_con_voz.dart`, `lib/services/pantalla_encendida.dart` (comentario), `lib/services/servicios_dispositivo.dart:63` (comentario)
- Modify: `lib/widgets/tarjeta_voz.dart`
- Test: `test/services/rezo_con_voz_test.dart`, `test/screens/rezo_screen_test.dart`, `test/screens/configuracion_screen_test.dart`

**Interfaces:**
- Consumes: `RosarioSession.enInicio`, `PantallaEncendida.mantener()/soltar()`, `PantallaFalsa.encendida` (sin cambios).
- `RezoConVoz` conserva su constructor (sigue recibiendo `pantalla`).

- [ ] **Step 1: Pruebas que fallan**

En `test/services/rezo_con_voz_test.dart` (el `setUp` ya comienza la sesión antes de `crear()`):
```dart
  test('con un rosario en curso la pantalla sigue encendida aunque la voz esté apagada', () {
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isTrue);
  });

  test('al salir del rosario se suelta la pantalla y al comenzar otro se vuelve a mantener', () async {
    sesion.reiniciar();
    await pumpEventQueue();
    expect(pantalla.encendida, isFalse);
    sesion.comenzar(rosario: _corto);
    await pumpEventQueue();
    expect(pantalla.encendida, isTrue);
  });

  test('sin rosario en curso no mantiene la pantalla; al desechar con uno en curso la suelta', () async {
    voz.dispose();
    expect(pantalla.encendida, isFalse);
    sesion = RosarioSession(reloj: () => lunes);
    voz = crear();
    expect(pantalla.encendida, isFalse);
  });
```
(Si `sesion.reiniciar()` no es el nombre del método que vuelve al inicio, usar el que llama `onSalir` en `lib/screens/rezo_screen.dart`.)

Y cambiar las aserciones que esperaban la pantalla apagada con un rosario en curso, porque ahora sigue encendida: líneas 115 (rosario completo: `isTrue`, la persona aún no sale), 159 (sin voz en español: `isTrue`), 179 (la app deja de verse mientras prepara: `isTrue`), 198 (pausar: `isTrue`), 212 (detener: `isTrue`), 278 (la app deja de verse: `isTrue`), 300 (el motor falla: `isTrue`). Se quedan igual: 124, 169 (desechar: `isFalse`), 203, 266 (salir: `isFalse`), 344. Renombrar "pausar calla y suelta la pantalla; reanudar…" a "pausar calla; reanudar repite el paso desde el principio".

En `test/screens/rezo_screen_test.dart`: líneas 218 (Pausar) y 233 (Detener voz) pasan a `isTrue`; agregar al grupo 'rezar con voz':
```dart
    testWidgets('sin tocar la bocina, la pantalla se mantiene encendida mientras se reza', (tester) async {
      final d = await conVoz(tester);
      expect(d.pantalla.encendida, isTrue);
    });
```

En `test/screens/configuracion_screen_test.dart`, dentro de la prueba 'con voces naturales, la leyenda sale al abrir las voces del teléfono…', al final:
```dart
      expect(
        tester.getTopLeft(find.text('Vienen instaladas en tu teléfono.')).dx,
        tester.getTopLeft(find.text('Generadas por computadora.')).dx,
        reason: 'alineada a la izquierda, como la nota de las naturales',
      );
```
y una prueba nueva:
```dart
    testWidgets('el lector de pantalla lee cada leyenda en su lugar', (tester) async {
      final semantica = tester.ensureSemantics();
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      await verTexto(tester, 'Ver voces del teléfono (3)');
      await tester.tap(find.text('Ver voces del teléfono (3)'));
      await tester.pumpAndSettle();
      await verTexto(tester, 'Vienen instaladas en tu teléfono.');
      expect(tester.getSemantics(find.text('Vienen instaladas en tu teléfono.')).label, 'Vienen instaladas en tu teléfono.');
      await verTexto(tester, 'Generadas por computadora.');
      expect(tester.getSemantics(find.text('Generadas por computadora.')).label, 'Generadas por computadora.');
      semantica.dispose();
    });
```

- [ ] **Step 2: Correr y ver que fallan**

Run: `flutter test test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart test/screens/configuracion_screen_test.dart`
Expected: FAIL en las pruebas nuevas y en las aserciones cambiadas.

- [ ] **Step 3: Implementar**

`lib/services/rezo_con_voz.dart`:
- Campo nuevo:
```dart
  /// Si la pantalla se mantiene encendida: mientras haya un rosario en curso, con voz o sin ella.
  bool _pantallaEncendida = false;
```
- En el constructor, después de `_sesion.addListener(_alCambiarSesion);`: `_seguirConLaPantalla();`
- Método nuevo:
```dart
  /// Con un rosario en curso la pantalla no se apaga; al salir o terminar vuelve a apagarse como siempre.
  void _seguirConLaPantalla() {
    final enCurso = !_sesion.enInicio;
    if (enCurso == _pantallaEncendida) return;
    _pantallaEncendida = enCurso;
    unawaited(enCurso ? _pantalla.mantener() : _pantalla.soltar());
  }
```
- Primera línea de `_alCambiarSesion`: `_seguirConLaPantalla();` (antes del `if (_estado == EstadoVoz.apagada) return;`).
- `_arrancar`: quitar `unawaited(_pantalla.mantener());`.
- `_callar`: queda `Future<void> _callar() => _motor.detener();` (sin la pantalla ni su comentario).
- `_terminar`: quitar `await _pantalla.soltar();`.
- `dispose`: antes de `super.dispose()`, `if (_pantallaEncendida) unawaited(_pantalla.soltar());`.
- Actualizar el comentario de la clase: la pantalla sigue a la sesión.

`lib/services/pantalla_encendida.dart` y `lib/services/servicios_dispositivo.dart:63`: el comentario dice "mientras hay un rosario en curso" en lugar de "mientras la voz reza".

`lib/widgets/tarjeta_voz.dart`:
- En `_vocesDelTelefono`, la leyenda: padding abajo `AppTokens.espacioS` (en lugar de `0`) y el `Text` dentro de `Semantics(container: true, child: …)`.
- En `build`, "Generadas por computadora.": el `Text` dentro de `Semantics(container: true, child: …)`.
- El `ExpansionTile` gana `expandedCrossAxisAlignment: CrossAxisAlignment.stretch,` (sus hijos ya ocupan todo el ancho; la leyenda deja de centrarse).

- [ ] **Step 4: Correr y ver que pasan**

Run: `flutter test test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart test/screens/configuracion_screen_test.dart`
Expected: todo en verde.

- [ ] **Step 5: Verificar y commit**

`flutter analyze` → `No issues found!`; `flutter test` completo en verde; espacios duros por bytes → 0.
```bash
git add lib/services/rezo_con_voz.dart lib/services/pantalla_encendida.dart lib/services/servicios_dispositivo.dart lib/widgets/tarjeta_voz.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart test/screens/configuracion_screen_test.dart
git commit -m "feat: pantalla encendida en todo el rezo y leyenda del teléfono alineada y leída en su lugar" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Después (controlador)

Recompilar "Rosario (prueba)" (`flutter build apk --debug --dart-define=VOCES_URL=http://127.0.0.1:8000/`), instalar con `adb install -r` y seguir la N6 con el usuario: espera de la primera frase del rosario y del Acto en Mis oraciones, huecos entre frases y oraciones, cambiar la velocidad a media oración, "bendito es el fruto" con Mujer 1 en Normal (y otras palabras), pantalla encendida sin voz, y la leyenda.
