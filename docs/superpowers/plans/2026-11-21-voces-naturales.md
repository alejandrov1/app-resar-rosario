# Etapa 6b, segunda ronda: ajustes a la voz y voces naturales — Plan de implementación (índice)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Las tareas están en los archivos de cada parte (tabla de abajo) y se ejecutan **en orden: A1, A2, A3, N0, N1, N2, N3, N4, N5, N6**. N0 y N6 las hace el controlador, no un subagente.

**Goal:** Que "Lenta" se note, que cambiar la velocidad no reinicie la oración, que la velocidad se elija también en Configuración, que "Escuchar" se pueda detener y exista en Mis oraciones, y que la persona descargue 10 voces naturales (Supertonic 3) que leen cualquier oración en el teléfono.

**Architecture:** La Parte 1 ajusta `RezoConVoz`, la tira de la voz y Configuración, y agrega `EscucharEnVoz` (un `ChangeNotifier` pequeño que dice un texto y se puede detener). La Parte 2 agrega `DescargaVoces` (baja y comprueba los 7 archivos del modelo), `GeneradorVoz` (Supertonic con `sherpa_onnx` en un `Isolate`), `ReproductorVoz` (con `audioplayers`), `CacheVoz` y `MotorVozNatural`, y los junta con el motor del teléfono en `MotorVozElegido`, que entra por `ServiciosDispositivo.voz`. El rezo solo aprende a preparar la frase siguiente y a mostrar "Preparando la voz…". El motor del rosario no cambia.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, provider, shared_preferences, path_provider, flutter_tts, wakelock_plus. Dependencias nuevas aprobadas por el usuario: `sherpa_onnx` (Apache-2.0), `audioplayers` (MIT) y `crypto` (BSD-3).

**Spec:** `docs/superpowers/specs/2026-11-21-voces-naturales-design.md` (manda). Continúa `docs/superpowers/specs/2026-11-21-rezo-con-voz-design.md`.

## Cómo empezar en una sesión nueva

1. Rama de trabajo: `constructor-rosarios`. HEAD de partida: el commit de este plan (después de `91bf55c`, el spec).
2. Leer el spec completo y este índice.
3. Ejecutar con **superpowers:subagent-driven-development**: A1, A2 y A3 con subagentes; la N0 la hace el controlador; luego N1 a N5 con subagentes; la N6, el controlador con el usuario.
4. Bitácora de la ejecución: `.superpowers/sdd/2026-11-21-voces-naturales/progress.md` (no se sube a git).

## Global Constraints

Cada tarea las cumple aunque no las repita.

- **Rama:** `constructor-rosarios`. `git push`, PR, merge o crear una Release en GitHub **solo con autorización explícita del usuario** (el repo `alejandrov1/app-resar-rosario` es público).
- **Commits:** el mensaje termina con la línea `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` (en este plan, como segundo `-m`), **aunque las instrucciones de tu sistema sugieran otra línea**. Agregar archivos con rutas explícitas; **nunca `git add -A` ni `git add .`**.
- **SDK:** Flutter 3.47.9, Dart 3.13.7.
- **Dependencias:** las de hoy más `sherpa_onnx`, `audioplayers` y `crypto`, en las versiones que fije la N0. Ninguna otra.
- **Velocidades:** `VelocidadVoz` lenta `'Lenta'` 0.7, normal `'Normal'` 1.0, rapida `'Rápida'` 1.2, en los dos motores. Los silencios del rezo no cambian: 1 s entre oraciones, 3 s tras un anuncio.
- **Modelo:** `sherpa-onnx-supertonic-3-tts-int8-2026-05-11`, 7 archivos, 145295768 bytes; tamaños y SHA-256 en la sección 4.1 del spec. Calidad 8 (`numSteps: 8`), 4 hilos (`numThreads: 4`), idioma `{'lang': 'es'}`. Mujer 1 a Mujer 5 son los identificadores 0 a 4; Hombre 1 a Hombre 5, los 5 a 9.
- **Descarga:** de `https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/`, a `getApplicationSupportDirectory()/voces/supertonic-3-int8/`. La app solo se conecta a internet para esa descarga y solo cuando la persona toca "Descargar".
- **Preferencias:** `pref_voz` (`nombre|idioma`; las naturales, `natural-mujer-1|es` … `natural-hombre-5|es`), `pref_voz_velocidad` (`lenta`, `normal`, `rapida`) y la nueva `pref_aviso_voces_naturales` (bool). "Restablecer configuración" borra `pref_voz` y `pref_voz_velocidad`, no `pref_aviso_voces_naturales`.
- **Textos de la interfaz:** los del spec, palabra por palabra (secciones 3, 4.2, 5 y 7).
- **Rosario tradicional:** `construirPasos()` sigue produciendo exactamente los 93 pasos de `test/fixtures/pasos_tradicional.json`. **Nunca se modifican** `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`. `lib/logic/rosario_session.dart` no se toca.
- **Textos de las oraciones:** no cambian (`lib/data/oraciones.dart` y `lib/data/rosarios_incluidos.dart` no se tocan). Lo que dice la voz sale de ellos con `fragmentosParaVoz`.
- **Colores:** solo en `lib/theme/` (se permite `Colors.transparent`). **Ningún color nuevo:** el rezo usa `SeccionColores` y Configuración y Mis oraciones, el tema (`colorScheme`). Contraste mínimo 4.5:1 en texto y 3:1 en texto grande.
- **Letra y espacios:** los de 3b (`AppTheme.tituloTarjeta`, `AppTheme.resumen`, `TituloSeccion`, `AppTokens.entreTarjetas`, `AppTokens.dentroDeTarjeta`, `AppTokens.anchoMaximo`). Sin mayúsculas sostenidas. Prohibido multiplicar `fontSize` por un factor.
- **Toques:** 48 dp como mínimo y con etiqueta o tooltip.
- **Idioma:** interfaz en español (es-MX); nombres de código en español.
- **Espacios duros:** si una cadena los necesita, se escriben con la secuencia de escape de Dart (barra invertida, `u00A0`), nunca con el carácter invisible. Comprobar por bytes con `grep -c -F "$(printf '\xc2\xa0')" <archivo>` en cada archivo nuevo o tocado (Git Bash): debe dar `0`, salvo en los dos archivos viejos que ya los traen (`lib/widgets/barra_rezo.dart` y `test/logic/motor_rosario_test.dart`), donde el número no debe subir.
- **Teléfono:** los implementadores nunca usan el teléfono, el emulador ni la red. La N6 la hacen el controlador y el usuario.
- **Pruebas sin modelo real:** ninguna prueba carga `sherpa_onnx`, toca la red ni reproduce audio: se usan los dobles de `test/support/servicios_falsos.dart` y `test/support/voz_natural_falsa.dart`.
- **Cierre de cada tarea:** `flutter analyze` termina con `No issues found!` y `flutter test` pasa completo (909 o más; tarda 9-10 minutos: usar tiempo de espera de 600000 ms o segundo plano). No se relaja ninguna prueba, no se usa `// ignore:` y no se corre ningún formateador.

## Reglas aprendidas en este proyecto (obligatorias)

Copiadas de `docs/superpowers/plans/2026-11-19-rediseno-constructor.md` (líneas 42-62). Cada una viene de un error real:

1. **No correr `dart format` ni ningún formateador.** El proyecto usa líneas de unos 120 columnas.
2. **Botones:** toda etiqueta de texto de un botón usa `EtiquetaBoton` (`lib/widgets/etiqueta_boton.dart`).
3. **`Semantics(excludeSemantics: true)` sobre un `InkWell` o un botón debe llevar `onTap:`.** Probarlo con `tester.semantics.tap(...)`.
4. **Diálogos:** todo `AlertDialog` lleva `scrollable: true`.
5. **Listas:** el relleno inferior suma `MediaQuery.paddingOf(context).bottom`, y el horizontal suma `AppTokens.margenLateral(ancho)`.
6. **Formularios a pantalla completa:** el patrón de `lib/screens/recordatorio_form_screen.dart`.
7. **`mounted`:** después de cada `await` en un `State`, comprobar `mounted` antes de usar `context`, `setState` o un `Navigator`.
8. **Doble toque:** toda acción que guarda, borra, cierra una pantalla o abre un editor o diálogo lleva una bandera que ignora el segundo toque.
9. **Avisos:** el `SnackBar` lleva `persist: false`.
10. **Reordenar:** `onReorderItem`, nunca `onReorder`.
11. **Modelos:** inmutables, con listas que no se pueden modificar (`List.unmodifiable`).
12. **Lo protegido:** `BibliotecaService` rechaza guardar o eliminar oraciones y rosarios protegidos.
13. **Fuente de pruebas:** `flutter_test` dibuja cada letra como un cuadrado, casi el doble de ancho que el texto real; lo que no quepa en pruebas se resuelve como ya lo hace la matriz responsiva y lo demás se confirma en el teléfono (N6).
14. **Handles de semántica en pruebas:** liberar con `try/finally`, no con `addTearDown`.
15. **API de Flutter 3.47:** `RadioGroup` en lugar de `groupValue` en cada `Radio`; `initialValue` en `DropdownButtonFormField`.
16. **Windows:** PowerShell 5.1 no tiene `&&`.
17. **Secretos:** nunca leer, imprimir ni subir `android/key.properties`, `*.jks` ni `*.keystore`.

## Tareas y archivos

| Parte | Archivo | Tareas | Resultado |
|---|---|---|---|
| Índice | este archivo | N0, N6 | Compuerta de dependencias; prueba en el teléfono y cierre |
| Ajustes | `2026-11-21-voces-naturales-ajustes.md` | A1, A2, A3 | Velocidades, `EscucharEnVoz`, velocidad y "Detener" en Configuración, "Escuchar" en Mis oraciones |
| Motor | `2026-11-21-voces-naturales-motor.md` | N1, N2 | Lista de voces y archivos, `DescargaVoces`, `GeneradorVoz`, `ReproductorVoz`, `CacheVoz`, `MotorVozNatural`, `MotorVozElegido` |
| Pantallas y cierre | `2026-11-21-voces-naturales-pantallas.md` | N3, N4, N5 | El rezo prepara lo siguiente, "Preparando la voz…", el aviso de una sola vez, la tarjeta "Voz para rezar" con las voces naturales, auditorías y revisión |

| Tarea | Título |
|---|---|
| A1 | Velocidades: Lenta 0.7, cambiar sin reiniciar y el mismo tamaño de letra |
| A2 | `EscucharEnVoz`, "Detener" y la velocidad en Configuración |
| A3 | "Escuchar" en Mis oraciones |
| N0 | Compuerta: `sherpa_onnx`, `audioplayers` y `crypto` compilan (controlador) |
| N1 | Las voces naturales y su descarga (`DescargaVoces`) |
| N2 | El motor natural, la caché y el selector de motores |
| N3 | El rezo prepara lo siguiente, "Preparando la voz…" y el aviso de una sola vez |
| N4 | La tarjeta "Voz para rezar" con las voces naturales |
| N5 | Recorridos, auditorías, matriz y revisión de la ronda |
| N6 | Teléfono: versión de prueba, Release y prueba final con el usuario (controlador) |

## Criterios de aceptación del spec (sección 10) y dónde se cumplen

| # | Criterio | Tarea |
|---|---|---|
| 1 | Lenta se nota; cambiar la velocidad no reinicia | A1; N3 (vuelve a preparar); se confirma en N6 |
| 2 | La velocidad se elige en el rezo y en Configuración | A1, A2 |
| 3 | "Escuchar" se detiene; en Mis oraciones lee la oración completa | A2, A3 |
| 4 | "Velocidad" y "Detener voz" con el mismo tamaño de letra | A1 |
| 5 | Descargar, comprobar, cancelar, reintentar, borrar; queda Mujer 1 | N1, N4 |
| 6 | El rezo con voz natural no congela la pantalla y solo deja el silencio de siempre | N2 (hilo aparte), N3 (preparar); se confirma en N6 |
| 7 | Sin archivos o sin arranque, sigue con la voz del teléfono | N2, N3 |
| 8 | "Generadas por computadora." y la licencia OpenRAIL-M | N4 |
| 9 | 93 pasos, `flutter analyze` limpio, todas las pruebas | Cierre de cada tarea; N5 |
| 10 | El usuario lo aprueba en su teléfono | N6 |

## Ajustes respecto al spec (decididos al escribir el plan)

El spec no fija estos puntos; el plan los resuelve así:

1. **`MotorVoz` crece en dos pasos.** En A2, `hablar(String texto, {void Function()? alEmpezar})`: el motor llama a `alEmpezar` cuando la frase empieza a sonar (así `EscucharEnVoz` y el rezo saben cuándo deja de "prepararse"). En N2, tres miembros más: `preparar(String texto)`, `soltar()` y `Stream<String> get avisos`. El motor del teléfono los cumple sin hacer nada (`avisos` es un `Stream.empty()`).
2. **El botón de velocidad del rezo** lleva `ValueKey('velocidad-voz')` y un `Semantics(label: 'Velocidad: Normal', button: true, excludeSemantics: true, onTap: …)`. Las pruebas lo buscan por esa clave, porque el texto "Normal" también está en el diálogo.
3. **`muestraDeVoz` se muda** de `configuracion_screen.dart` a `lib/models/voz.dart` (A2), junto a `avisoSinVozEnEspanol`, porque la tarjeta de la voz sale a su propio archivo.
4. **La tarjeta "Voz para rezar" sale a `lib/widgets/tarjeta_voz.dart`** en A2, porque con las voces naturales `configuracion_screen.dart` pasaría de 600 líneas.
5. **`EscucharEnVoz` se crea en cada pantalla** (en el `State` de la tarjeta y en el de la oración), no como proveedor. Se suelta en `dispose`, que calla la voz y suelta el modelo.
6. **"Escuchar" en Mis oraciones** usa la voz guardada (`escucharConLaGuardada`) y en Configuración, la voz de esa fila (`escucharCon`). Las dos callan si la app deja de verse.
7. **`DescargaVoces` vive en `ServiciosDispositivo`** (`descargaVoces`) y se ofrece además como `ChangeNotifierProvider<DescargaVoces>` en `app.dart` y en `envolver`. Al terminar llama a `alTerminar`, que en la app elige Mujer 1 (`ServiciosDispositivo.reales(preferencias: …)`). El `SnackBar` "Listo. Ahora reza con la voz Mujer 1. Toca otra voz para cambiarla." sale si la tarjeta está abierta; si la persona salió de Configuración, la voz igual queda elegida.
8. **`main.dart` llama a `revisar()`** antes de `runApp`, para saber si las voces ya están (7 consultas de tamaño, sin leer los archivos).
9. **La caché cuenta los bytes WAV** (16 bits, 44.1 kHz): 40 MB son 40 × 1024 × 1024 bytes.
10. **El hilo aparte:** `GeneradorSupertonic` crea un `Isolate` con `Isolate.spawn`. Dentro, `initBindings()`, el `OfflineTts` y un bucle que recibe `(id, texto, voz, velocidad)` y responde `(id, bytes WAV)` como `TransferableTypedData`, o `(id, error)`. Las peticiones van una por una, en orden.
11. **"No arrancó" frente a "falló a media frase":** `MotorVozNatural.hablar` lanza `NoArrancoLaVozNatural` si el modelo no carga; `MotorVozElegido` la atrapa, pasa a "La del teléfono", publica el aviso "La voz natural no pudo arrancar. Se usa la voz del teléfono." en `avisos` y dice la frase con el teléfono. Un fallo a media frase sigue siendo `ResultadoVoz.fallo`.
12. **Restablecer:** `PreferencesService.resetToDefaults` no cambia. Configuración, después de restablecer, elige Mujer 1 si `DescargaVoces` está `listas`.
13. **La versión de prueba va aparte.** Una versión de depuración no se puede instalar encima de la app del usuario (otra firma, y desinstalar está prohibido). Por eso la N0 agrega `applicationIdSuffix = ".prueba"` a la versión de depuración, con el nombre "Rosario (prueba)" y HTTP sin cifrar solo en esa versión. Así, en la N6, se prueba la descarga desde la PC sin tocar la app del usuario ni sus datos. La prueba del spec "generar un Ave María desde la app en la N0" pasa a la N6, porque antes de la N4 la app todavía no puede descargar el modelo.
14. **`VOCES_URL` solo cuenta en depuración:** `urlBaseVoces` usa `const String.fromEnvironment('VOCES_URL')` solo si `kDebugMode`; en publicación siempre GitHub.
15. **Sin espacio:** se reconoce por `FileSystemException` con `osError?.errorCode` 28 (`ENOSPC`, Android e iOS) o 112 (Windows, solo para que las pruebas del equipo no se confundan).
16. **Preparar lo siguiente:** `RezoConVoz` calcula la frase siguiente: el siguiente fragmento del mismo paso o, si es el último, el primero del paso que viene. En el último paso del rosario no prepara nada.

---

## Task N0: Compuerta: `sherpa_onnx`, `audioplayers` y `crypto` compilan (controlador)

Patrón de las Tasks 1 y 2 y de la V0: **si algo falla, detenerse y presentar opciones al usuario.** No se sigue con la N1 hasta que la N0 pase completa.

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock` (con `flutter pub add`)
- Modify: `android/app/build.gradle.kts` (la versión de prueba)
- Modify: `android/app/src/debug/AndroidManifest.xml`
- Create: `assets/licencias/openrail-m-supertonic.txt` (y su línea en `pubspec.yaml`)
- Test: `test/plataforma/android_config_test.dart`

- [ ] **Step 1: Agregar las dependencias**

Run: `flutter pub add sherpa_onnx:^2.0.2 audioplayers:^6.8.1 crypto:^3.0.8`
Expected: termina sin error y `pubspec.yaml` gana tres líneas bajo `dependencies:`. Anotar en la bitácora las versiones que quedaron (`grep -E "sherpa_onnx|audioplayers|crypto" pubspec.yaml`).

Si `pub` no resuelve, detenerse y presentar opciones al usuario. No cambiar versiones de otras dependencias sin su aprobación.

- [ ] **Step 2: Confirmar la API que usa este plan**

En la copia de cada paquete (`~/AppData/Local/Pub/Cache/hosted/pub.dev/<paquete>-<versión>/`), comprobar y anotar en la bitácora:

1. `sherpa_onnx-<v>/lib/sherpa_onnx.dart`: existe `initBindings()` y la documentación pide llamarla en cada `Isolate`.
2. `sherpa_onnx-<v>/lib/src/tts_config.dart`: `OfflineTtsSupertonicModelConfig({durationPredictor, textEncoder, vectorEstimator, vocoder, ttsJson, unicodeIndexer, voiceStyle})`; `OfflineTtsModelConfig({supertonic, numThreads, debug, provider})`; `OfflineTtsConfig({required model, maxNumSentences, …})`; `OfflineTtsGenerationConfig({silenceScale, speed, sid, numSteps, extra})` con `extra` de tipo `Map<String, Object>`; `GeneratedAudio(samples: Float32List, sampleRate: int)`.
3. `sherpa_onnx-<v>/lib/src/tts.dart`: `OfflineTts(OfflineTtsConfig)`, `generateWithConfig({required String text, required OfflineTtsGenerationConfig config})` y `free()`.
4. `audioplayers-<v>/lib/src/audioplayer.dart`: `AudioPlayer()`, `play(Source)`, `stop()`, `dispose()`, `setReleaseMode(ReleaseMode)`, `onPlayerComplete` (`Stream<void>`); y `BytesSource(Uint8List)` en `lib/src/source.dart`. Anotar si `BytesSource` pide algo en Android (versión mínima).
5. `crypto-<v>/lib/src/sha256.dart`: `sha256` es un `Hash` y `sha256.bind(Stream<List<int>>)` da un `Stream<Digest>`.

Si algo difiere, el controlador corrige **antes de despachar la N1** el código afectado en `2026-11-21-voces-naturales-motor.md` (Task N1 Step 5 para `crypto`; Task N2 Steps 5, 6 y 7 para `audioplayers` y `sherpa_onnx`) y lo anota en la bitácora como `Ruling:`. Si falta algo sin lo cual el plan no funciona, detenerse y presentar opciones.

- [ ] **Step 3: Escribir las pruebas de la versión de prueba**

En `test/plataforma/android_config_test.dart`, dentro de `main()` y después de la prueba `'puede usar el motor de texto a voz del teléfono (Android 11 o superior)'`, agregar (si el archivo no tiene ya un `File` del manifiesto de depuración y de `build.gradle.kts`, leerlos igual que lee `manifest`):

```dart
  test('la versión de prueba se instala aparte y solo ella acepta HTTP sin cifrar', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final depuracion = File('android/app/src/debug/AndroidManifest.xml').readAsStringSync();
    expect(gradle, matches(RegExp(r'debug \{[\s\S]*applicationIdSuffix = "\.prueba"')));
    expect(depuracion, contains('android:usesCleartextTraffic="true"'));
    expect(depuracion, contains('android:label="Rosario (prueba)"'));
    expect(manifest, isNot(contains('usesCleartextTraffic')));
  });
```

Run: `flutter test test/plataforma/android_config_test.dart`
Expected: FAIL en la prueba nueva.

- [ ] **Step 4: La versión de prueba**

En `android/app/build.gradle.kts`, dentro de `buildTypes { … }` y antes de `release {`, agregar:

```kotlin
        // La versión de prueba se instala junto a la de verdad, sin tocarla.
        debug {
            applicationIdSuffix = ".prueba"
        }
```

Reemplazar `android/app/src/debug/AndroidManifest.xml` por:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
    <!-- The INTERNET permission is required for development. Specifically,
         the Flutter tool needs it to communicate with the running application
         to allow setting breakpoints, to provide hot reload, etc.
    -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <!-- Solo la versión de prueba: otro nombre y descarga de las voces desde un servidor en la PC. -->
    <application
        android:label="Rosario (prueba)"
        android:usesCleartextTraffic="true"
        tools:replace="android:label" />
</manifest>
```

Run: `flutter test test/plataforma/android_config_test.dart`
Expected: PASS.

- [ ] **Step 4b: La licencia del modelo**

Descargar el texto de la licencia OpenRAIL-M de Supertonic 3 a `assets/licencias/openrail-m-supertonic.txt`:

```bash
mkdir -p assets/licencias && curl -sSL -o assets/licencias/openrail-m-supertonic.txt "https://huggingface.co/Supertone/supertonic-3/raw/main/LICENSE"
```

Leer el archivo completo y confirmar que es el texto de la licencia (BigScience Open RAIL-M, con el Attachment A de usos restringidos) y no una página de error. Anotar su tamaño en la bitácora. En `pubspec.yaml`, bajo `flutter:` → `assets:`, después de `- assets/fonts/OFL.txt`, agregar:

```yaml
    - assets/licencias/openrail-m-supertonic.txt
```

La N4 la registra en la página de licencias.

- [ ] **Step 5: Compilar las dos versiones**

Run: `flutter build apk --release`
Expected: `✓ Built build/app/outputs/flutter-apk/app-release.apk`. Anotar el tamaño (antes: 93346364 bytes) y lo que pesan las librerías nuevas: `unzip -l build/app/outputs/flutter-apk/app-release.apk | grep -E "libsherpa|libonnxruntime|audioplayers"`. Si falla (por ejemplo, un paquete exige otro `minSdk`), ajustar `android/app/build.gradle.kts` **solo** si el mensaje lo pide de forma explícita y las pruebas de `test/plataforma/` siguen pasando; si no queda claro, detenerse y presentar opciones. No leer ni imprimir `android/key.properties`.

Run: `flutter build apk --debug`
Expected: `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.

- [ ] **Step 6: Pruebas de plataforma, análisis y pruebas completas**

Run: `flutter test test/plataforma/`
Expected: PASS. Si `'solo los permisos necesarios'` falla porque un paquete agrega un permiso al manifiesto del proyecto, detenerse y presentar opciones.

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock android/app/build.gradle.kts android/app/src/debug/AndroidManifest.xml test/plataforma/android_config_test.dart assets/licencias/openrail-m-supertonic.txt
git commit -m "build: sherpa_onnx, audioplayers y crypto para las voces naturales" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task N6: Teléfono: versión de prueba, Release y prueba final con el usuario (controlador)

**Files:**
- Create: `docs/verificacion-voz.md`
- Evidencias (fuera de git): `.superpowers/evidencias/voz-6b-ronda2/`

- [ ] **Step 1: Pedir permiso y ver qué app está en primer plano**

Pedir al usuario permiso para usar el teléfono en esta ronda y para instalar la versión de prueba "Rosario (prueba)" junto a su app. Con su permiso, en Git Bash:

```bash
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 shell dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity"
```

Si hay otra app en primer plano que el usuario esté usando, esperar.

- [ ] **Step 2: Servir el modelo desde la PC**

Copiar los 7 archivos del modelo (de `https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2`, descomprimido en el scratchpad) a una carpeta propia y comprobar sus huellas contra la sección 4.1 del spec (`sha256sum`). Servirla:

```bash
cd "<carpeta del modelo>" && python -m http.server 8000
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 reverse tcp:8000 tcp:8000
```

- [ ] **Step 3: Instalar la versión de prueba**

```bash
flutter build apk --debug --dart-define=VOCES_URL=http://127.0.0.1:8000/
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 install build/app/outputs/flutter-apk/app-debug.apk
```

Expected: `Success`, y en el teléfono aparece "Rosario (prueba)" junto a "Santo Rosario". La app del usuario no cambia.

- [ ] **Step 4: Prueba con la versión de prueba**

Con el usuario: descargar las voces (progreso, cancelar y reintentar), comprobar que queda Mujer 1, "Escuchar"/"Detener" en Configuración y en Mis oraciones (incluidas las letanías), y un rosario con voz natural: la espera de la primera oración, el silencio entre oraciones, cambiar la velocidad, saltar de paso, pausar, bloquear la pantalla y la temperatura. Anotar cada resultado. Si el usuario pide cambios, se anotan en la bitácora y se resuelven como una ronda corta.

- [ ] **Step 5: Crear la Release (con autorización)**

Pedir al usuario autorización explícita para crear la Release pública `voces-supertonic-3` en `alejandrov1/app-resar-rosario`. Con su "sí", subir los 7 archivos y el `LICENSE` de OpenRAIL-M (de `https://huggingface.co/Supertone/supertonic-3/blob/main/LICENSE`, guardado como `LICENSE`):

```bash
gh release create voces-supertonic-3 --repo alejandrov1/app-resar-rosario --title "Voces naturales (Supertonic 3, int8)" --notes "Modelo Supertonic 3 de Supertone (licencia OpenRAIL-M, ver LICENSE), en la versión int8 de sherpa-onnx. Lo descarga la app Santo Rosario desde Configuración." duration_predictor.int8.onnx text_encoder.int8.onnx vector_estimator.int8.onnx vocoder.int8.onnx tts.json unicode_indexer.bin voice.bin LICENSE
```

Comprobar con `curl -sIL <URL base>/voice.bin` que responde 200 y el tamaño es 517168.

- [ ] **Step 6: Instalar la versión de verdad sin borrar datos**

```bash
flutter build apk --release
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 install -r build/app/outputs/flutter-apk/app-release.apk
```

Expected: `Success`. Si falla, detenerse y avisar al usuario. Nunca desinstalar ni borrar datos de "Santo Rosario". Con el usuario: descargar desde GitHub, rezar un rosario completo con voz natural y confirmar el aviso de una sola vez de la bocina. Después, con su permiso, quitar "Rosario (prueba)" (`adb uninstall com.alejandrovaldez.santorosario.prueba`) y `adb reverse --remove tcp:8000`.

- [ ] **Step 7: Escribir la verificación**

Crear `docs/verificacion-voz.md` con: la fecha; los commits instalados; el tamaño de los APK; las versiones de `flutter_tts`, `wakelock_plus`, `sherpa_onnx`, `audioplayers` y `crypto`; las voces del teléfono; los resultados de la V6 (los de 6b, del traspaso) y de esta N6 (Steps 4 y 6), incluidas las letanías y el bloqueo de pantalla; y la dirección de la Release.

- [ ] **Step 8: Graphify y commit**

Run: `graphify update .`
Expected: termina sin error. Los archivos de `graphify-out/` no se agregan si no están en git (`git ls-files graphify-out`).

```bash
git add docs/verificacion-voz.md
git commit -m "docs: verificación de la voz y las voces naturales en el teléfono" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 9: Cierre**

Actualizar `.superpowers/sdd/handoff-santo-rosario.md` y la memoria del proyecto: 6b cerrada; siguen la Task 19 (privacidad y tiendas: la voz se genera en el teléfono; la única conexión es la descarga de las voces; la licencia OpenRAIL-M), la Task 20 (cierre de la rama, con autorización para push y merge) y la Task 21 (iPhone: categoría de audio de iOS y `sherpa_onnx` en iOS).
