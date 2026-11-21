# Etapa 6b: rezar con voz — Plan de implementación (índice)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Las tareas están en los archivos de cada parte (tabla de abajo) y se ejecutan **en orden: V0, V1, V2a, V2b, V3, V4, V5, V6**. V0 y V6 las hace el controlador, no un subagente.

**Goal:** Que la persona toque la bocina en el rezo y la app rece en voz alta cada paso con una voz del teléfono, avance sola con silencios cortos, se pueda pausar, cambiar de velocidad, saltar y detener, y que en Configuración se elija la voz.

**Architecture:** La lógica pura (`lib/logic/lectura_voz.dart`, `lib/logic/voces_telefono.dart`) decide qué se dice en cada paso y cómo se llaman las voces. `MotorVoz` (con `flutter_tts`) y `PantallaEncendida` (con `wakelock_plus`) entran por `ServiciosDispositivo`, con dobles en las pruebas. Un `ChangeNotifier`, `RezoConVoz`, escucha a `RosarioSession` y al ciclo de vida de la app: reza el paso actual, espera el silencio y llama a `siguiente()`. La pantalla del rezo y Configuración solo leen su estado y llaman a sus acciones. El motor del rosario no cambia.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, provider, shared_preferences. Dependencias nuevas aprobadas por el usuario: `flutter_tts` y `wakelock_plus`.

**Spec:** `docs/superpowers/specs/2026-11-21-rezo-con-voz-design.md` (manda). Desarrolla la sección 7 de `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` (3b).

## Cómo empezar en una sesión nueva

1. Rama de trabajo: `constructor-rosarios`. HEAD de partida: el commit de este plan (después de `359bb35`, el spec).
2. Leer el spec de 6b completo y este índice.
3. Ejecutar con **superpowers:subagent-driven-development**: primero la V0 (controlador) y luego desde la V1.
4. Bitácora de la ejecución: `.superpowers/sdd/2026-11-21-rezo-con-voz/progress.md` (no se sube a git).

## Global Constraints

Cada tarea las cumple aunque no las repita.

- **Rama:** `constructor-rosarios`. `git push`, PR o merge **solo con autorización explícita del usuario** (el repo `alejandrov1/app-resar-rosario` es público).
- **Commits:** el mensaje termina con la línea `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` (en este plan, como segundo `-m`). Agregar archivos con rutas explícitas; **nunca `git add -A` ni `git add .`**.
- **SDK:** Flutter 3.47.9, Dart 3.13.7.
- **Dependencias:** solo `flutter_tts` y `wakelock_plus`, en las versiones que fije la V0. Ninguna otra.
- **Privacidad:** la voz se genera en el teléfono. No se usan voces que necesitan internet ni voces sin instalar; la app no envía nada.
- **Rosario tradicional:** `construirPasos()` sigue produciendo exactamente los 93 pasos de `test/fixtures/pasos_tradicional.json`. **Nunca se modifican** `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`. La voz no cambia el motor (`lib/logic/rosario_session.dart` no se toca).
- **Textos de las oraciones:** no cambian (`lib/data/oraciones.dart` y `lib/data/rosarios_incluidos.dart` no se tocan). Lo que dice la voz sale de ellos con `fragmentosParaVoz`.
- **Ritmo de la voz:** 1 s de silencio entre una oración y la siguiente; 3 s después del anuncio de un misterio. Velocidades: Lenta 80 %, Normal 100 % (por omisión), Rápida 120 % de la velocidad normal del motor. Los silencios no cambian con la velocidad.
- **Preferencias:** `pref_voz` (nombre e idioma de la voz separados por `|`, o ausente para "La del teléfono") y `pref_voz_velocidad` (`lenta`, `normal` o `rapida`). "Restablecer configuración" las borra.
- **Colores:** solo en `lib/theme/` (se permite `Colors.transparent`). **Ningún color nuevo:** el rezo usa `SeccionColores` (`acento`, `boton`, `sobreBoton`) y Configuración, el tema. Contraste mínimo 4.5:1 en texto y 3:1 en texto grande.
- **Letra y espacios:** los de 3b (`AppTheme.tituloTarjeta`, `AppTheme.resumen`, `TituloSeccion`, `AppTokens.entreTarjetas`, `AppTokens.dentroDeTarjeta`, `AppTokens.anchoMaximo`). Sin mayúsculas sostenidas. Prohibido multiplicar `fontSize` por un factor.
- **Jerarquía:** una sola acción principal destacada por pantalla. Con la voz activa, la principal es "Pausar"/"Reanudar" y "Continuar" pasa a botón cuadrado.
- **Toques:** 48 dp como mínimo y con etiqueta o tooltip.
- **Idioma:** interfaz en español (es-MX); nombres de código en español.
- **Espacios duros:** si una cadena los necesita, se escriben con la secuencia de escape de Dart (barra invertida, `u00A0`), nunca con el carácter invisible. Comprobar por bytes con `grep -c -F "$(printf '\xc2\xa0')" <archivo>` en cada archivo nuevo o tocado (Git Bash): debe dar `0`, salvo en los dos archivos viejos que ya los traen (`lib/widgets/barra_rezo.dart` y `test/logic/motor_rosario_test.dart`), donde el número no debe subir.
- **Teléfono:** los implementadores nunca usan el teléfono ni el emulador. La V6 la hacen el controlador y el usuario.
- **Cierre de cada tarea:** `flutter analyze` termina con `No issues found!` y `flutter test` pasa completo. No se relaja ninguna prueba, no se usa `// ignore:` y no se corre ningún formateador.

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
13. **Fuente de pruebas:** `flutter_test` dibuja cada letra como un cuadrado, casi el doble de ancho que el texto real; lo que no quepa en pruebas se resuelve como ya lo hace la matriz responsiva y lo demás se confirma en el teléfono (V6).
14. **Handles de semántica en pruebas:** liberar con `try/finally`, no con `addTearDown`.
15. **API de Flutter 3.47:** `RadioGroup` en lugar de `groupValue` en cada `Radio`; `initialValue` en `DropdownButtonFormField`.
16. **Windows:** PowerShell 5.1 no tiene `&&`.
17. **Secretos:** nunca leer, imprimir ni subir `android/key.properties`, `*.jks` ni `*.keystore`.

## Tareas y archivos

| Parte | Archivo | Tareas | Resultado |
|---|---|---|---|
| Índice | este archivo | V0, V6 | Compuerta de dependencias; revisión en el teléfono |
| Lógica y servicios | `2026-11-21-rezo-con-voz-logica.md` | V1, V2a, V2b | Qué dice la voz, motor de voz, pantalla encendida, preferencias y el controlador `RezoConVoz` |
| Pantallas y cierre | `2026-11-21-rezo-con-voz-pantallas.md` | V3, V4, V5 | La bocina y los controles en el rezo, la tarjeta "Voz para rezar", auditorías y revisión de la etapa |

| Tarea | Título |
|---|---|
| V0 | Compuerta: `flutter_tts` y `wakelock_plus` compilan (controlador) |
| V1 | Lo que dice la voz en cada paso |
| V2a | Voces del teléfono, motor de voz, pantalla encendida y preferencias |
| V2b | El controlador `RezoConVoz` |
| V3 | La bocina y los controles de la voz en el rezo |
| V4 | La tarjeta "Voz para rezar" en Configuración |
| V5 | Recorridos, auditorías, matriz y revisión de la etapa |
| V6 | Teléfono: rezar con voz con el usuario (controlador) |

## Criterios de aceptación del spec (sección 7) y dónde se cumplen

| # | Criterio | Tarea |
|---|---|---|
| 1 | La bocina empieza desde el paso actual; lee cada oración, el anuncio en palabras y las Ave Marías; 1 s y 3 s de silencio | V1 (texto), V2b (ciclo y silencios), V3 (bocina) |
| 2 | "Pausar", "Reanudar" (repite el paso), "Velocidad" (recordada) y "Detener voz"; "Paso anterior" y "Continuar" mueven la voz | V2b, V3 |
| 3 | Pausa al salir de la app, se detiene al salir del rosario; pantalla encendida solo mientras reza | V2b, V3; se confirma en V6 |
| 4 | Sin voz en español, aviso y no empieza | V2b, V3 |
| 5 | Configuración: elegir voz con "Escuchar"; restablecer; voz guardada que desaparece | V2a (preferencias), V4 |
| 6 | 93 pasos del tradicional, `flutter analyze` limpio, todas las pruebas, auditoría y matriz | Cierre de cada tarea; V5 |
| 7 | El usuario reza un rosario completo con voz en su teléfono | V6 |

## Ajustes respecto al spec (decididos al escribir el plan)

El spec no fija estos puntos; el plan los resuelve así:

1. **Línea por línea:** la voz dice cada línea con texto de la oración por separado; el corte entre líneas es la pausa natural (así se leen las letanías). Las líneas vacías se saltan. Una línea de más de 1 000 letras se parte al final de una frase o entre palabras (Android no acepta textos de más de 4 000).
2. **"solo/a":** la voz dice "solo o sola" (y "hijos/as", "hijos o hijas"). El texto escrito no cambia. *Pendiente de confirmar con el usuario al entregar el plan.*
3. **Saltos:** `RezoConVoz` escucha a `RosarioSession`; cualquier cambio de paso que no haga la voz (botones, "Atrás" del sistema) corta lo que se dice y sigue desde el nuevo paso. Por eso no hay métodos `irAnterior` ni `irSiguiente`: la pantalla sigue llamando a la sesión.
4. **Velocidad:** se elige en un diálogo "Velocidad de la voz" con Lenta, Normal y Rápida. Si la voz está rezando, el paso actual vuelve a empezar con la nueva velocidad para que se note el cambio.
5. **Con la voz activa:** la bocina se oculta; "Velocidad: Normal" y "Detener voz" van en una fila sobre los botones; abajo quedan "Paso anterior" (cuadrado), "Pausar"/"Reanudar" (principal) y "Continuar" (cuadrado, con su tooltip; en el último paso, "Terminar Rosario"). Con poco alto (la misma regla que ya mueve la barra), la fila de la voz se desplaza con el texto.
6. **Lugar de la bocina:** al final de la fila de la barra, en espejo con la casita (la casita a la izquierda, el texto entre las dos).
7. **Aviso de fallo:** "La voz se detuvo. Toca la bocina para seguir." va en un `SnackBar(persist: false)`.
8. **Configuración:** cada voz muestra su región debajo del nombre ("Español de México"); "La del teléfono" también tiene "Escuchar"; con la letra por encima de 150 %, "Escuchar" baja debajo del nombre; si el teléfono no tiene voces en español, la tarjeta muestra el mismo aviso del rezo; el lector de pantalla oye "Escuchar Voz 1".
9. **"La del teléfono":** la voz predeterminada del teléfono si es en español e instalada; si no, el español de México, de Estados Unidos, de Latinoamérica o el primero que haya.
10. **Ciclo de vida:** la voz se pausa en `hidden`, `paused` y `detached`, no en `inactive` (bajar la cortina de notificaciones no la pausa). Las pruebas llaman a `alCambiarCicloDeVida` directamente porque la API de Flutter que simula el ciclo es protegida.
11. **Motor:** el adaptador de `flutter_tts` no usa el aviso de "cancelado" (es el eco de su propio `detener`) y solo acepta un "terminó" después de que empezó la frase actual. Si el teléfono calla la voz sin que la app lo pida, la voz queda en pausa.
12. **Archivos:** los tipos de voz van en `lib/models/voz.dart` y la lista de voces en `lib/logic/voces_telefono.dart`, para que las preferencias no dependan del motor.
13. **Restablecer:** el diálogo dice "El tamaño del texto, el contraste, los botones, el tema y la voz vuelven a sus valores iniciales."
14. **Recorridos:** `Recorrido` gana `servicios` (como ya tiene `gateway` y `biblioteca`) para auditar el caso sin voces en español.
15. **iPhone:** la categoría de audio de iOS (para que la voz suene con el interruptor de silencio) queda para la Task 21.
16. **V2 en dos tareas:** V2a (servicios y preferencias) y V2b (controlador), para que cada revisión sea manejable.
17. **La casita:** la voz se detiene cuando la persona confirma "Salir". Mientras está abierto "¿Salir del rosario?", sigue rezando, y con "Seguir rezando" nada se interrumpe.

---

## Task V0: Compuerta: `flutter_tts` y `wakelock_plus` compilan (controlador)

Patrón de las Tasks 1 y 2: **si algo falla, detenerse y presentar opciones al usuario.** No se sigue con la V1 hasta que la V0 pase completa.

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock` (con `flutter pub add`)
- Modify: `android/app/src/main/AndroidManifest.xml`
- Test: `test/plataforma/android_config_test.dart`

- [ ] **Step 1: Agregar las dependencias**

Run: `flutter pub add flutter_tts wakelock_plus`
Expected: termina sin error y `pubspec.yaml` gana dos líneas bajo `dependencies:`. Anotar en la bitácora las versiones que quedaron (`grep -E "flutter_tts|wakelock_plus" pubspec.yaml`).

Si `pub` no resuelve (por ejemplo, `wakelock_plus` pide otra versión de `package_info_plus`), detenerse y presentar opciones al usuario. No cambiar versiones de otras dependencias sin su aprobación.

- [ ] **Step 2: Confirmar la API que usa este plan**

En la copia del paquete (`~/AppData/Local/Pub/Cache/hosted/pub.dev/flutter_tts-<versión>/`), comprobar y anotar en la bitácora:

1. `lib/flutter_tts.dart`: el canal se llama `flutter_tts`; existen `speak(String text, ...)`, `stop()`, `setLanguage(String)`, `setVoice(Map<String, String>)`, `setSpeechRate(double)`, el getter `getVoices`, el getter `getDefaultVoice`, `setStartHandler`, `setCompletionHandler` y `setErrorHandler`; los avisos del teléfono son `speak.onStart`, `speak.onComplete` y `speak.onError`. Anotar con qué argumentos llama `setLanguage`, `setVoice` y `setSpeechRate` al canal (la prueba de la V2a los compara).
2. `android/src/main/kotlin/.../FlutterTtsPlugin.kt`: `setSpeechRate` multiplica por 2 (entonces 0.5 es la velocidad normal); `getVoices` entrega `name`, `locale`, `network_required` y `features`.
3. `ios/Classes/SwiftFlutterTtsPlugin.swift` (o el archivo equivalente): `getVoices` entrega `gender` con `male` o `female`.
4. `README.md`: lo que pide en `AndroidManifest.xml` para Android 11 o superior.
5. En `wakelock_plus-<versión>/lib/wakelock_plus.dart`: existen `WakelockPlus.enable()` y `WakelockPlus.disable()`.

Si algo difiere (otro nombre, otra escala de velocidad, otra clave), el controlador corrige **antes de despachar la V2a** el código del adaptador y su prueba en `2026-11-21-rezo-con-voz-logica.md` (Task V2a, Steps 5 y 6) y lo anota en la bitácora como `Ruling:`. Si falta algo sin lo cual el plan no funciona (por ejemplo, no hay aviso de inicio de frase), detenerse y presentar opciones al usuario.

- [ ] **Step 3: Escribir la prueba del manifiesto**

En `test/plataforma/android_config_test.dart`, dentro de `main()` y después de la prueba `'recibe texto compartido desde otras apps'`, agregar:

```dart
  test('puede usar el motor de texto a voz del teléfono (Android 11 o superior)', () {
    expect(
      manifest,
      matches(RegExp(r'<queries>[\s\S]*<action android:name="android\.intent\.action\.TTS_SERVICE" />[\s\S]*</queries>')),
    );
  });
```

Run: `flutter test test/plataforma/android_config_test.dart`
Expected: FAIL en la prueba nueva.

- [ ] **Step 4: Agregar la consulta al manifiesto**

En `android/app/src/main/AndroidManifest.xml`, reemplazar el bloque `<queries>` del final por:

```xml
    <!-- Requerido por el motor de Flutter para el menú "procesar texto" y por la voz para rezar (Android 11+). -->
    <queries>
        <intent>
            <action android:name="android.intent.action.PROCESS_TEXT" />
            <data android:mimeType="text/plain" />
        </intent>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>
```

Si el README del Step 2 pide algo más, agregarlo también y anotarlo.

- [ ] **Step 5: Compilar la versión de publicación**

Run: `flutter build apk --release`
Expected: `✓ Built build/app/outputs/flutter-apk/app-release.apk`. Anotar el tamaño. Si falla (por ejemplo, un paquete exige otro `minSdk` o `compileSdk`), ajustar `android/app/build.gradle.kts` **solo** si el mensaje lo pide de forma explícita y la prueba `test/plataforma/android_config_test.dart` sigue pasando; si no queda claro, detenerse y presentar opciones. No leer ni imprimir `android/key.properties`.

- [ ] **Step 6: Pruebas de plataforma, análisis y pruebas completas**

Run: `flutter test test/plataforma/`
Expected: PASS (la lista de permisos no cambia: los paquetes nuevos no agregan permisos al manifiesto del proyecto).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan (790 o más).

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml test/plataforma/android_config_test.dart
git commit -m "build: flutter_tts y wakelock_plus para rezar con voz" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Si el Step 5 cambió `android/app/build.gradle.kts`, agregarlo con su ruta en el mismo commit.

---

## Task V6: Teléfono: rezar con voz con el usuario (controlador)

**Files:**
- Create: `docs/verificacion-voz.md`
- Evidencias (fuera de git): `.superpowers/evidencias/voz-6b/`

- [ ] **Step 1: Compilar**

Run: `flutter build apk --release`
Expected: se genera `build/app/outputs/flutter-apk/app-release.apk`.

- [ ] **Step 2: Pedir permiso y ver qué app está en primer plano**

Pedir al usuario permiso para usar el teléfono, como en la C12 de 3c. Con su permiso, en Git Bash:

```bash
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 shell dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity"
```

Si hay otra app en primer plano que el usuario esté usando, esperar.

- [ ] **Step 3: Instalar sin borrar datos**

```bash
MSYS_NO_PATHCONV=1 "C:/Users/Alejandro/AppData/Local/Android/Sdk/platform-tools/adb.exe" -s 12432254AU103075 install -r build/app/outputs/flutter-apk/app-release.apk
```

Expected: `Success`. Si falla, detenerse y avisar al usuario. Nunca desinstalar ni borrar datos.

- [ ] **Step 4: Revisión con el usuario**

Pedir al usuario que pruebe en su teléfono y anotar cada resultado:

| # | Qué se revisa |
|---|---|
| 1 | Configuración: la tarjeta "Voz para rezar" lista las voces en español del teléfono; "Escuchar" suena con cada una; ninguna necesita internet |
| 2 | Rezar el Rosario tradicional completo con voz, desde la bocina, hasta "Terminar Rosario" |
| 3 | El anuncio: "Primer misterio …" y el silencio de 3 s |
| 4 | Las Ave Marías una por una, con las cuentas avanzando |
| 5 | Las letanías: la pausa en cada línea suena natural |
| 6 | "Dulce Madre": cómo suena "solo o sola" |
| 7 | "Pausar", "Reanudar" (repite el paso) y "Detener voz" |
| 8 | "Velocidad": Lenta, Normal y Rápida se distinguen; al reabrir la app, se recuerda |
| 9 | "Paso anterior" y "Continuar" mientras reza y en pausa |
| 10 | Salir a otra app y bloquear la pantalla: al volver se ve "Reanudar" |
| 11 | La pantalla no se apaga mientras reza; en pausa se apaga como siempre |
| 12 | Un rosario propio ("Rosario Rápido" o "TEST ROSARIO") y "Siete Dolores de María" con voz |

Con permiso del usuario, tomar capturas con `exec-out screencap -p` en `.superpowers/evidencias/voz-6b/` y revisar el registro (`logcat -d | grep -i -E "flutter|tts"`) por errores.

Si el usuario pide cambios, se anotan en la bitácora y se resuelven como una ronda corta (diseño breve, cambios, pruebas, instalar de nuevo).

- [ ] **Step 5: Escribir la verificación**

Crear `docs/verificacion-voz.md` con la fecha, el commit instalado, el tamaño del APK, las versiones de `flutter_tts` y `wakelock_plus`, las voces que tenía el teléfono y la tabla del Step 4 con el resultado de cada punto.

- [ ] **Step 6: Graphify y commit**

Run: `graphify update .`
Expected: termina sin error. Los archivos de `graphify-out/` no se agregan si no están en git (`git ls-files graphify-out`).

```bash
git add docs/verificacion-voz.md
git commit -m "docs: verificación de la voz en el teléfono" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 7: Cierre**

Actualizar `.superpowers/sdd/handoff-santo-rosario.md` y la memoria del proyecto con el estado: 6b cerrada; siguen la Task 19 (privacidad y tiendas, que debe decir que la voz se genera en el teléfono), la Task 20 (cierre de la rama, con autorización para push y merge) y la Task 21 (iPhone, con la categoría de audio de iOS pendiente).
