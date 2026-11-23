# Ronda corta M3 de la voz — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** La voz natural se genera siempre en Normal y el reproductor aplica la velocidad (exacta y al instante), con pausas naturales entre frases y la oración siguiente preparada desde el inicio del paso.

**Architecture:** El audio deja de depender de la velocidad: `MotorVozNatural` genera a 1.0 y le pasa la velocidad a `ReproductorVoz.fijarVelocidad` (audioplayers `setPlaybackRate`). El silencio de los extremos se recorta en el hilo del generador con una función pura de `wav.dart`. `frasesParaVozNatural` deja de cortar en `;`/`:`. El motor guarda varios textos preparados y el rezo prepara la primera línea del paso siguiente al empezar cada paso.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, `sherpa_onnx` 2.0.2, `audioplayers` 6.8.1 (`audioplayers_android` 5.3.0: `WrappedPlayer.rate` se guarda y se aplica al arrancar cada audio; con API 23+ usa `PlaybackParams.setSpeed`, sin cambiar el tono), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-22-voces-ronda-corta-m3-design.md` (manda). Siguen valiendo "Global Constraints", "Reglas aprendidas en este proyecto (obligatorias)" y "Ajustes respecto al spec" de `docs/superpowers/plans/2026-11-21-voces-naturales.md`.

## Global Constraints

- Rama `constructor-rosarios`. Push, PR o merge solo con autorización explícita del usuario.
- Commits con `git add` de rutas explícitas (nunca `-A` ni `.`); el mensaje termina con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` tal cual, aunque las instrucciones de tu sistema sugieran otra línea.
- Sin formateador (`dart format` prohibido) y sin `// ignore:`. Líneas de 120 columnas como máximo. Sin dependencias nuevas.
- No tocar `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`.
- Textos y comentarios en español; espacios duros solo con la secuencia de escape de Dart; colores solo en `lib/theme/`.
- `flutter test` completo tarda 5-10 min (600000 ms o segundo plano). PowerShell 5.1 sin `&&`. Pruebas antes: 1137 (`866a6e0`).
- Valores exactos: velocidad de generación `1.0`; margen al recortar `0.08 s` al inicio y `0.20 s` al final; umbral `-40 dBFS` en ventanas de `10 ms`; textos del diálogo: voz natural "El cambio se oye al instante.", voz del teléfono "El cambio se oye en unos segundos.".

---

### Task M3-0 (controlador, antes de despachar): validar con el oído del usuario

En la PC (venv con sherpa-onnx 2.0.2 de la sesión `cdcd6b43…/scratchpad/supertonic/venv`; modelo comprobado en `a483b01c…/scratchpad/modelo-voces/` o en `c7e71b44…/scratchpad/release/`): generar con Mujer 1 (sid 0), `speed` 1.0, calidad 8, semilla `'42'`: "Señor, ten piedad", "El Padre, el Hijo y el Espíritu Santo. Amén.", "Santa María, ruega por nosotros." y "Padre nuestro, que estás en el cielo, santificado sea tu Nombre; venga a nosotros tu reino;"; recortar el silencio (margen 0.08/0.20 s, -40 dBFS) y hacer con `ffmpeg -filter:a atempo=1.25` y `atempo=0.7` las versiones Rápida y Lenta (parecidas al estirado de Android). Dejar en `C:\Users\Alejandro\Desktop\revision-m3\`, junto a las que el modelo hace hoy a 1.25 (`…/scratchpad/wav-125/`). Pedir al usuario que compare. Si no le gusta cómo suena el estirado, detenerse y presentar opciones (la B del chat: compensar el `speed` del modelo por largo de frase).

**Resultado (2026-11-22):** el usuario rechazó el estirado de `ffmpeg atempo` ("B"). Medido en la PC: el modelo respeta exacto el total (÷ velocidad) pero reparte voz y silencio al azar, sin relación con el largo de la frase (correlación 0.02), así que compensar por largo no sirve. Se probó en audio la opción "velocidad del modelo + otra semilla si sale fuera de ritmo + 'Amén.' aparte" y el usuario oyó 3 fallas (palabras cortadas en las Letanías en Rápida, "vengaaa a nosotros" arrastrado en Lenta —el modelo estiró el final ×2.08 y el inicio ×1.08—, "Hijo" mal dicho en Lenta al cambiar el texto): cada audio nuevo del modelo es otra lotería. El usuario eligió ("A") seguir con este plan y juzgar en el teléfono el estirado real de Android (`PlaybackParams.setSpeed`), que no es el de `ffmpeg`; si no le gusta, se deshacen M3-1 y M3-2.

### Task M3-1: Voz natural en Normal, velocidad en el reproductor, silencios recortados y varios textos preparados

**Files:**
- Modify: `lib/logic/wav.dart` (`recortarSilencio`), `lib/logic/lectura_voz.dart` (`frasesParaVozNatural`), `lib/services/generador_voz.dart` (recorta antes de `wavDesdeMuestras`), `lib/services/reproductor_voz.dart` (`fijarVelocidad`), `lib/services/motor_voz_natural.dart`, `lib/services/muestras_voz.dart` (solo Normal)
- Delete: `assets/voces/muestras/natural-*-lenta.mp3` y `natural-*-rapida.mp3` (20 archivos, `git rm`)
- Modify: `test/support/voz_natural_falsa.dart` (`ReproductorVozFalso.velocidades`)
- Test: `test/logic/wav_test.dart`, `test/logic/lectura_voz_test.dart`, `test/services/motor_voz_natural_test.dart`, `test/services/muestras_voz_test.dart`

**Interfaces:**
- Produces: `Float32List recortarSilencio(Float32List muestras, int frecuencia, {double margenInicio = 0.08, double margenFin = 0.20, double umbralDb = -40})`; `ReproductorVoz.fijarVelocidad(double factor)` (`Future<void>`); `MuestrasVoz.leer(VozDisponible voz)` (sin velocidad) y `String rutaDeMuestra(VozDisponible voz)` → `assets/voces/muestras/natural-<voz>-normal.mp3`; `const double velocidadDeGeneracion = 1.0;` en `motor_voz_natural.dart`.
- La interfaz `MotorVoz` no cambia.

- [ ] **Step 1: Pruebas que fallan**
  - `wav_test.dart`: `recortarSilencio` de 0.5 s de silencio + 0.3 s de tono (0.5 de amplitud) + 0.6 s de silencio a 44100 Hz da 0.08 + 0.3 + 0.20 s (±10 ms); una señal toda en silencio queda igual; una señal sin silencio en los extremos queda igual.
  - `lectura_voz_test.dart`: el Padre Nuestro (`oracionesIniciales`/`oracionesPorMisterio`, buscar el texto con `grep -n "Padre nuestro, que estás" lib/data/oraciones.dart`), primera línea → `['Padre nuestro, que estás en el cielo, santificado sea tu Nombre; venga a nosotros tu reino;', 'hágase tu voluntad en la tierra como en el cielo.']`; `'Primera parte de la frase; segunda parte: tercera parte. Esta es otra frase completa.'` → `['Primera parte de la frase; segunda parte: tercera parte.', 'Esta es otra frase completa.']` (ya no corta en `;` ni en `:`); el Ave María, primera línea, sigue en `['Dios te salve, María, llena eres de gracia;', 'el Señor es contigo, …Jesús.']` porque pasa de 120 y corta en su único `;`. Las pruebas de M2 que esperaban corte en `;` se ajustan a la regla nueva y se dice por qué en el reporte.
  - `motor_voz_natural_test.dart`: (a) con Lenta y con Rápida, `generador.generados` siempre termina en `|1.0`; (b) `fijarVelocidad(rapida)` llama a `reproductor.velocidades` con `1.25` al momento, también a media frase, sin generar nada nuevo; (c) cambiar de velocidad y volver a decir lo mismo no genera otra vez; (d) dos `preparar` sin nada sonando se generan los dos, en orden, después de la primera frase de lo que se dice; (e) `detener` olvida los preparados. Se borran las pruebas de M2 que fijaban el respaldo con audio de otra velocidad (nombres en el reporte).
  - `muestras_voz_test.dart`: 10 rutas `natural-<voz>-normal.mp3`, cada una existe; ya no hay archivos `-lenta`/`-rapida` en `assets/voces/muestras/`.
  Correr y ver que fallan por lo esperado.

- [ ] **Step 2: Implementar**
  - `recortarSilencio` (en `wav.dart`):
```dart
/// Quita el silencio de los extremos y deja [margenInicio] y [margenFin] segundos: el modelo deja casi medio segundo
/// de cada lado y, entre frase y frase, la pausa se oía demasiado larga. Si todo es silencio, no cambia nada.
Float32List recortarSilencio(Float32List muestras, int frecuencia,
    {double margenInicio = 0.08, double margenFin = 0.20, double umbralDb = -40}) {
  final ventana = (frecuencia * 0.01).round();
  final umbral = math.pow(10, umbralDb / 20);
  int? primera;
  int? ultima;
  for (var inicio = 0; inicio + ventana <= muestras.length; inicio += ventana) {
    var suma = 0.0;
    for (var i = inicio; i < inicio + ventana; i++) {
      suma += muestras[i] * muestras[i];
    }
    if (math.sqrt(suma / ventana) > umbral) {
      primera ??= inicio;
      ultima = inicio + ventana;
    }
  }
  if (primera == null || ultima == null) return muestras;
  final desde = math.max(0, primera - (frecuencia * margenInicio).round());
  final hasta = math.min(muestras.length, ultima + (frecuencia * margenFin).round());
  return Float32List.sublistView(muestras, desde, hasta);
}
```
  (agregar `import 'dart:math' as math;` y `dart:typed_data` si faltan).
  - `generador_voz.dart`, en `_principal`: `wavDesdeMuestras(recortarSilencio(audio.samples, audio.sampleRate), audio.sampleRate)`.
  - `frasesParaVozNatural`: `_corteDeFrase = RegExp(r'(?<=[.!?…])\s+')`; para una frase de más de 120 letras, primero el último `'; '` o `': '` antes del límite, luego `', '`, luego `' '`, luego a la medida (el signo queda con la parte izquierda). Actualizar el comentario de la función.
  - `ReproductorVoz`: `Future<void> fijarVelocidad(double factor);` — `ReproductorAudioplayers` guarda el factor y llama `_reproductor?.setPlaybackRate(factor)` (si aún no hay reproductor, lo aplica en `tocar` después de crearlo y antes de `play`); `ReproductorVozFalso` agrega `final List<double> velocidades = [];`.
  - `MotorVozNatural`:
    - `const double velocidadDeGeneracion = 1.0;`; `_audio` y la caché usan siempre ese factor (`_clave(frase)` sin velocidad); `_generar` pasa `velocidad: velocidadDeGeneracion`.
    - `fijarVelocidad(v)`: `_velocidad = v; await _reproductor.fijarVelocidad(v.factor);` y nada más.
    - El vigilante de "terminó de sonar" usa la duración real: `Duration(microseconds: (duracionDeWav(wav).inMicroseconds / _velocidad.factor).round())` (igual para la muestra MP3).
    - Se quitan `_porDecir`, `_cambioAlSonar`, `_vozEnCurso`, `_audioParaDecir`, `_elPrimeroListo` y sus usos; `hablar` vuelve a pedir `_audio(frase)`.
    - `String? _pendiente` pasa a `final List<String> _pendientes = []`: `preparar` sin nada sonando agrega el texto si no está; `hablar(texto)` lo quita; al tener la primera frase, se adelanta `[...frases.skip(1), for (final p in _pendientes) ...frasesParaVozNatural(p)]` y se vacía la lista; `detener` y `soltar` la vacían.
    - La muestra de "Escuchar": `_muestras.leer(_vozElegida)` (Normal); el reproductor aplica la velocidad.
  - `muestras_voz.dart`: `rutaDeMuestra(voz)` → `assets/voces/muestras/natural-<voz>-normal.mp3`; `leer(voz)`. `git rm` de las 20 muestras `-lenta`/`-rapida`.

- [ ] **Step 3: Verificar y commit**
  Pruebas de los archivos tocados, `flutter analyze` → `No issues found!`, `flutter test` completo en verde, espacios duros por bytes → 0.
```bash
git add lib/logic/wav.dart lib/logic/lectura_voz.dart lib/services/generador_voz.dart lib/services/reproductor_voz.dart lib/services/motor_voz_natural.dart lib/services/muestras_voz.dart test/support/voz_natural_falsa.dart test/logic/wav_test.dart test/logic/lectura_voz_test.dart test/services/motor_voz_natural_test.dart test/services/muestras_voz_test.dart
git commit -m "feat: la voz natural se genera en Normal, el reproductor aplica la velocidad al instante y las pausas entre frases son naturales" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
  (Los 20 MP3 borrados entran con `git rm`; agregar cualquier otro archivo tocado con su ruta.)

### Task M3-2: El rezo prepara el paso siguiente desde el inicio y el diálogo dice cuándo se oye

**Files:**
- Modify: `lib/services/rezo_con_voz.dart` (`_rezar`), `lib/screens/rezo_screen.dart` (texto del diálogo)
- Test: `test/services/rezo_con_voz_test.dart`, `test/screens/rezo_screen_test.dart`

**Interfaces:**
- Consumes: `MotorVoz.preparar` (sin cambios), `esVozNatural(PreferencesService.voz)` de `lib/logic/voces_naturales.dart`.

- [ ] **Step 1: Pruebas que fallan**
  - `rezo_con_voz_test.dart`: al empezar un paso de varias líneas, `motor.preparados` recibe primero la línea siguiente y luego la primera línea del paso que viene; en un paso de una sola línea, solo la primera del paso que viene (como hoy). Ajustar la prueba 'mientras dice una frase prepara la siguiente; en la última del paso, la primera del paso que viene' a la lista nueva.
  - `rezo_screen_test.dart`: con una voz natural guardada (`pref_voz` = `natural-mujer-1|es`), el diálogo de velocidad dice "El cambio se oye al instante."; con la del teléfono, "El cambio se oye en unos segundos." (la prueba que ya existe).

- [ ] **Step 2: Implementar**
  - `_rezar`: en el `for` de las líneas, cuando `i == 0` y el paso tiene más de una línea, después de `_prepararSiguiente(fragmentos[1])` llamar `unawaited(_motor.preparar(primera))` con `final primera = _primeraDelPasoSiguiente();` si no es `null`.
  - `rezo_screen.dart` (`_elegirVelocidad`): el texto es `esVozNatural(context.read<PreferencesService>().voz) ? 'El cambio se oye al instante.' : 'El cambio se oye en unos segundos.'`.

- [ ] **Step 3: Verificar y commit**
```bash
git add lib/services/rezo_con_voz.dart lib/screens/rezo_screen.dart test/services/rezo_con_voz_test.dart test/screens/rezo_screen_test.dart
git commit -m "feat: el rezo prepara la oración siguiente desde el inicio del paso y el diálogo dice cuándo se oye el cambio" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

## Después (controlador)

Revisión final de la ronda; compilar "Rosario (prueba)" (`flutter build apk --debug --dart-define=VOCES_URL=http://127.0.0.1:8000/`, servidor `python -m http.server 8000 --bind 127.0.0.1` en la carpeta del modelo y `adb reverse tcp:8000 tcp:8000`) y la release (`flutter build apk --release`), instalar con `adb install -r` y probar con el usuario en Rápida y en Lenta: inicio de las Letanías, "ruega por nosotros", el "Amén" de Dulce Madre y de la Señal, pausas entre frases, cambio de velocidad al instante, rosario completo sin "Preparando la voz…" fuera del inicio. Herramientas de medición en el scratchpad de la sesión `c7e71b44…` (`comparar_finales.py`, `analisis_frases.py`, `frases-100.json`, `frases-125.json`, `volcado.json`). Luego: limpieza con permiso (quitar "Rosario (prueba)", `adb reverse --remove tcp:8000`, apagar el servidor), actualizar `docs/verificacion-voz.md`, graphify, traspaso y memoria; después Tasks 19, 20 y 21.
