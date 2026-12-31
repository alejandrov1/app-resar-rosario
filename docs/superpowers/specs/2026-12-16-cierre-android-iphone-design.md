# Cierre de Santo Rosario: instalables para Android y iPhone

Fecha: 2026-12-16. Rama `constructor-rosarios` (subida el 2026-12-16 en `02e2192`; 119 commits sobre `main`). Sigue mandando todo lo decidido en los specs anteriores (`docs/superpowers/specs/`) en lo que este no cambia.

## 1. Intención

El usuario pidió "un análisis integral de lo que hace falta para que la aplicación termine todo lo que planeamos", validar "si hay puntos de mejora dentro de lo que tenemos actualmente" y un plan que Claude ejecute "de principio a fin" para que la app "quede lista para android y iphone". Después acotó: "solo genera los compilados para instalar en cada dispositivo".

"Lista" significa: archivos que se instalan directo en cada teléfono, sin tiendas, probados en un Android real y en un iPhone real:
- Android: APK firmado con la clave del usuario.
- iPhone: IPA sin firmar, que el usuario instala desde su PC con Windows usando Sideloadly y un Apple ID gratuito.

La app es para todos, con especial cuidado en los adultos mayores. Nada de este cierre debe empeorar lo que ya se aprobó en el teléfono (rezo, voz, constructor, recordatorios).

## 2. Decisiones del usuario (2026-12-16)

| Decisión | Palabras del usuario |
|---|---|
| Sin Mac: GitHub Actions compila iOS | "sin Mac, compilar y subir a TestFlight desde GitHub Actions" (la parte de TestFlight la reemplaza la fila siguiente) |
| Recibir texto compartido en iPhone (Task 21) queda para la versión 1.1 | parte de esa misma opción A |
| Claude sube la rama `constructor-rosarios` y activa el CI en ella sin preguntar; PR y merge a `main` con autorización | "A" |
| Orden: primero lo más riesgoso (compilar iOS en el CI) | "primero lo más riesgoso, compila iOS en el CI" |
| Alcance: solo instalables, sin tiendas | "solo genera los compilador para instalar en cada dispositvo" |
| iPhone: IPA sin firmar del CI + Sideloadly en Windows con Apple ID gratuito (la app deja de abrir a los 7 días y se reinstala; máximo 3 apps así por iPhone) | "a" |

## 3. Lo que falta de lo planeado

| Pendiente | Origen |
|---|---|
| Prueba de la ronda M3 de la voz en el teléfono (Rápida y Lenta con el estirado de Android), decisión sobre Lenta, y limpieza ("Rosario (prueba)", servidor de la PC, `adb reverse`) | `docs/superpowers/plans/2026-11-22-voces-ronda-corta-m3.md` |
| Task 19: política de privacidad (la guía de publicación en tiendas queda en pausa) | `docs/superpowers/plans/2026-11-18-constructor-rosarios-etapa-7-8.md` |
| Task 20: revisión de toda la rama, verificación en el teléfono y cierre | ídem |
| Task 21: recibir texto en iPhone | ídem; pasa a la versión 1.1 (fuera de alcance) |
| Lista de verificación manual de la ronda "mejora integral", sin llenar | `docs/verificacion-manual.md` |

## 4. Puntos de mejora encontrados (análisis del 2026-12-16)

| # | Prioridad | Hallazgo | Evidencia |
|---|---|---|---|
| H1 | Bloquea iPhone. Compila desde el 2026-12-16; falta abrirla | iOS no se compilaba desde `f2e07ef`; después entraron `flutter_tts`, `wakelock_plus`, `sherpa_onnx`, `audioplayers` y `crypto`. `ci.yml` e `ios.yml` solo corren con push a `main` y `mejora-integral`, e `ios.yml` no guarda el resultado | `.github/workflows/` |
| H2 | Bloquea iPhone y Android | El modelo de voces (145 MB, en `voces/supertonic-3-int8`) vive en `getApplicationSupportDirectory()`. En iPhone esa carpeta se respalda en iCloud, y Apple pide excluir lo que se puede volver a descargar. En Android cae en el respaldo automático de Google, con tope de 25 MB por app, así que las oraciones y rosarios del usuario pueden quedarse sin respaldo | `lib/services/descarga_voces.dart:99`; `AndroidManifest.xml` sin reglas de respaldo |
| H3 | Bloquea iPhone | iOS guarda como máximo 64 notificaciones pendientes y cada recordatorio programa 7: desde el décimo recordatorio diario se pierden avisos | `docs/superpowers/revision-visual-2026-11.md` (pendientes menores) |
| H4 | Bloquea repartir la app | La licencia OpenRAIL-M de las voces obliga a trasladar sus usos restringidos a quien usa el modelo. La app registra la licencia (`LicenseRegistry`), pero no hay forma de verla | `lib/main.dart:24-29`; sin `LicensePage` ni `AboutListTile` en `lib/` |
| H5 | Importante | `docs/privacidad.md` dice "la app no se conecta a internet", y ya no es cierto: ML Kit y la descarga de voces desde GitHub sí se conectan. `docs/publicacion.md` dice "Datos no recopilados" sin revisar ML Kit | `docs/privacidad.md`, `docs/publicacion.md` |
| H6 | Importante | Con el modelo cargado, la app usa 265-354 MB de memoria nativa; en iPhones de 2 GB (iOS 15.5 los admite) el sistema podría cerrarla | `docs/verificacion-voz.md` |
| H7 | Importante | La app no configura la sesión de audio: en iPhone, con el interruptor de silencio, la voz podría no sonar | sin `AudioContext` ni `setIosAudioCategory` en `lib/` |
| H8 | Importante | Dos cambios rápidos seguidos en la lista de recordatorios pueden mezclar lo guardado (`_apply`) | `docs/superpowers/revision-visual-2026-11.md` |
| H9 | Sin efecto sin tienda | La app declara iPad (`TARGETED_DEVICE_FAMILY = "1,2"`); solo importaba por las capturas de App Store | `ios/Runner.xcodeproj/project.pbxproj` |
| H10 | Menor | `build.gradle.kts` no cierra el `FileInputStream` de `key.properties`, y si falta una clave el error es poco claro | revisión visual |
| H11 | Menor | La ✕ del editor de misterios una vez no respondió al primer toque (3c); el rosario de release una vez tardó en avanzar al inicio | traspaso #6 |
| H12 | Menor | Detalles anotados y triados en las bitácoras de voz (ninguno bloquea); hay `sherpa_onnx` 2.0.4 sobre la 2.0.2 | `.superpowers/sdd/*/progress.md`, `flutter pub outdated` |

## 5. Objetivos, no objetivos y anti-objetivos

**Objetivos**
1. El CI deja un IPA descargable en cada push de la rama y prueba que la app abre en un simulador de iPhone.
2. H1-H8 resueltos; H10-H11 revisados.
3. La ronda M3 de la voz, cerrada con el visto bueno del usuario en su teléfono.
4. Tasks 19 y 20 hechas, con la verificación en el teléfono Android del usuario y en un iPhone instalado con Sideloadly.
5. Una carpeta en el escritorio con los instalables (APK arm64, APK universal, IPA), sus huellas SHA-256 y una guía de instalación (`docs/instalar.md`).

**No objetivos**
- Tiendas: fichas, capturas, declaraciones de Play y App Store, `.aab` para Play, TestFlight, firma de Apple, GitHub Pages.
- Task 21 (recibir texto en iPhone): pasa a la versión 1.1.
- Funciones nuevas, rediseños o cambios en los textos de las oraciones.
- Actualizar dependencias a versiones mayores (`flutter_local_notifications` 23). Las de parche, solo si una compilación lo exige.
- Diseño para iPad (H9 se deja como está).

**Anti-objetivos (sería un fracaso aunque "funcione")**
- Que cambien los 93 pasos del tradicional o se pierdan datos del usuario (`AlmacenArchivo`).
- Que la voz o el rezo empeoren en Android respecto a lo aprobado.
- Un APK que no pueda actualizar el "Santo Rosario" instalado sin desinstalarlo (se perderían los datos).
- Secretos en el repo o impresos en registros (`android/key.properties`, `*.jks`, `*.keystore`).
- PR o merge sin autorización del usuario.

## 6. Enfoques considerados

| Enfoque | Qué cambia | Resultado |
|---|---|---|
| **A. Primero lo más riesgoso** (elegido) | Primero se compila iOS en el CI. Luego se cierra la voz en el teléfono y los arreglos del código común se hacen una sola vez. Al final, instalables y verificación en los dos teléfonos | Elegido por el usuario: los problemas de iOS salen el primer día y los arreglos comunes se prueban una vez en las dos plataformas |
| B. Android primero | Cerrar Android y después iPhone | Descartado: si iOS obliga a cambiar código común (audio, almacenamiento, avisos), hay que volver a probar Android |

## 7. Diseño por etapas

### Etapa 0 — iOS en el CI: IPA y arranque en el simulador (compuerta)
- **Ya hecho el 2026-12-16** (corridas manuales sobre `02e2192`):
  - [iOS](https://github.com/alejandrov1/app-resar-rosario/actions/runs/49981452564) compiló sin firma en la imagen `macos-26-arm64`: `Runner.app` de 120.7 MB (antes de la voz, 73.9 MB).
  - [CI](https://github.com/alejandrov1/app-resar-rosario/actions/runs/49981457277) pasó el análisis, las pruebas y el `.aab`.
  - Aviso: `flutter_tts` no usa Swift Package Manager ("será un error en una versión futura de Flutter"). Hoy compila; se vigila.
- **`ios.yml`:**
  - Agrega `constructor-rosarios` a `on.push.branches` e imprime `xcodebuild -version`, solo informativo.
  - Empaqueta `build/ios/iphoneos/Runner.app` en `Payload/` y lo comprime como `santo-rosario-<versión>-iphone.ipa`, el formato que acepta Sideloadly.
  - Lo sube como artefacto, guardado 30 días.
- **`ios.yml`, trabajo nuevo de humo:**
  - Compila para el simulador (`flutter build ios --simulator --debug`) y la instala y abre en un iPhone simulado con `xcrun simctl`.
  - Espera unos 30 s, comprueba que el proceso sigue vivo y guarda una captura como artefacto; Claude la revisa.
  - No usa dependencias nuevas (ver D6).
- **`ci.yml`:** agrega la rama. El paso del `.aab` se cambia por `flutter build apk --release --split-per-abi`, solo como verificación y sin artefacto (ver D11).
- **Si falla:**
  - Si iOS no compila o la app no abre en el simulador, se busca la causa raíz con superpowers:systematic-debugging.
  - **Compuerta:** si el arreglo exige una dependencia nueva o una versión mayor, o si la voz natural no tiene arreglo en iOS, se presentan opciones al usuario. Entre ellas, que el iPhone 1.0 tenga solo las voces del teléfono y las naturales lleguen en la 1.1.

### Etapa 1 — Cerrar la voz (M3) en el teléfono
- **Prueba, con permiso del usuario para usar el teléfono:**
  - Instalar "Rosario (prueba)" con `adb install -r`, desde `build/app/outputs/flutter-apk/app-debug.apk` de `02e2192` o posterior.
  - Probar Rápida y Lenta en:
    - el inicio de las Letanías y "ruega por nosotros";
    - el "Amén" de Dulce Madre y el de la Señal;
    - las pausas entre frases y entre líneas;
    - un cambio de velocidad a media frase;
    - un rosario completo, sin "Preparando la voz…" fuera del inicio.
  - Comparar Lenta con "Santo Rosario" (`866a6e0`).
- **Si el usuario rechaza el estirado de Android:** revertir `f39a2e8`, `692589f`, `07c31d1`, `7db3689` y `02e2192` (se conserva `c9807b7`) y volver a presentar opciones. Si prefiere la Lenta de antes, Lenta vuelve a la velocidad del modelo.
- Limpieza con permiso; actualizar `docs/verificacion-voz.md`.
- **Compuerta antes de la etapa 2:** el visto bueno de la voz. Si hay que revertir, se revierte antes de construir encima. La etapa 0 corre en paralelo en el CI.

### Etapa 2 — Arreglos que bloquean (código común, con pruebas)
- **H2, carpeta del modelo sin respaldo.**
  - Android: reglas de respaldo que excluyen `voces/` del dominio `file`: `android:fullBackupContent` para API ≤ 30 y `android:dataExtractionRules` para 31 en adelante. Los datos del usuario se siguen respaldando.
  - iPhone: un canal de plataforma propio, sin dependencias, marca la carpeta `voces/` con `isExcludedFromBackup`. Lo hace al terminar la descarga y en cada arranque, porque la marca se puede perder al copiar archivos.
- **H3, avisos en iPhone.**
  - Un recordatorio de todos los días programa un solo aviso diario (componentes de hora) en vez de 7; uno de días sueltos programa uno por día elegido.
  - En iPhone, si el total pasara de 64, el formulario no deja guardar y explica por qué. Así nunca se pierde un aviso sin saberlo. Cada recordatorio diario cuenta 1; uno de días sueltos cuenta 1 por día.
  - Los avisos ya programados se reprograman al arrancar, sin que el usuario haga nada.
- **H4, licencias, en Configuración, sección "Acerca de Santo Rosario":**
  - La versión (ver D12) y un resumen de privacidad de 3 o 4 líneas, coherente con `docs/privacidad.md` (ver D13).
  - "Licencias" (`LicensePage` en español), con Supertonic 3 (OpenRAIL-M, con sus usos restringidos), Lora (OFL) y los paquetes.
  - El diálogo "Descargar voces naturales" suma una línea corta: al descargarlas se acepta la licencia de las voces, con un botón para leerla.
- **H7, sesión de audio en iPhone.** La voz, natural y del teléfono, usa la categoría de reproducción y suena aunque el interruptor de silencio esté puesto, como un audiolibro: la persona la pidió al tocar la bocina. Sin cambios en Android.
- **H5, política (Task 19 acotada).**
  - `docs/privacidad.md` explica la descarga de voces desde GitHub (GitHub ve la dirección IP, como en cualquier descarga), ML Kit, la cámara y la galería, y las licencias.
  - `docs/publicacion.md` gana una nota al inicio: la publicación en tiendas está en pausa, y sus respuestas de privacidad se revisan contra `docs/privacidad.md` antes de publicar.
  - `test/plataforma/documentos_test.dart` lo comprueba (la versión de la Task 19, más la descarga de voces).

### Etapa 3 — Mejoras importantes
- **H8.** Los cambios de la lista de recordatorios se aplican en orden, sin mezclar lo guardado; prueba con dos cambios seguidos.
- **H6.** No se puede medir la memoria del iPhone sin Mac. Se observa en la prueba del iPhone: un rosario completo con la voz natural sin que la app se cierre. Si se cierra, se decide con el usuario (por ejemplo, ofrecer las voces naturales solo en equipos con más memoria). En Android se vuelve a medir con `adb shell dumpsys meminfo`.
- **H10.** `build.gradle.kts` cierra el archivo y da un mensaje claro si falta una clave. Se edita sin leer ni imprimir `key.properties`.
- **H11.** Se intenta reproducir en el teléfono durante la etapa 5; si se reproduce, se depura.

### Etapa 4 — Instalables y guía
- **Android, compilado en la PC** con la clave del usuario. `android/key.properties` existe y Claude nunca lo lee.
  - `flutter build apk --release`: universal, de unos 175 MB, para cualquier teléfono, incluidos los viejos de 32 bits.
  - `flutter build apk --release --split-per-abi`: se toma solo el de `arm64-v8a`, de unos 60 MB, para casi todos los teléfonos actuales.
- **iPhone:** el IPA del CI del último commit, bajado con `gh run download`.
- **Carpeta** `C:\Users\Alejandro\Desktop\santo-rosario-instalables\`, con:
  - `santo-rosario-1.0.0-android-arm64.apk`
  - `santo-rosario-1.0.0-android-universal.apk`
  - `santo-rosario-1.0.0-iphone.ipa`
  - `SHA256.txt`
- **`docs/instalar.md`**, una guía corta en lenguaje sencillo:
  - **Android:**
    - Permitir instalar desde el origen.
    - Qué APK elegir. Una vez elegido uno, quedarse con ese tipo: el arm64 lleva un número de versión mayor (Flutter suma 2000), y el universal ya no se instala encima sin desinstalar.
    - Las actualizaciones conservan los datos.
  - **iPhone:**
    - Instalar iTunes e iCloud desde el sitio de Apple (no las de Microsoft Store) y luego Sideloadly.
    - Recomendar un Apple ID aparte para firmar: Sideloadly es de un tercero y pide la contraseña, aunque dice que solo la envía a Apple.
    - Conectar el iPhone, cargar el IPA y confiar en el desarrollador en Ajustes.
    - Activar el Modo de desarrollador (iOS 16 o posterior).
    - Advertir que la app deja de abrir a los 7 días y se reinstala igual, conservando los datos si se usa el mismo Apple ID, y que hay máximo 3 apps así.
    - La renovación automática de Sideloadly se verifica en la documentación vigente antes de mencionarla.

### Etapa 5 — Verificación final (Task 20 actualizada)
- Revisión de toda la rama (`main...constructor-rosarios`) con el modelo más capaz: la atención de la Task 20, más voz, respaldo, avisos de iOS e instalables.
- **Android:**
  - El APK arm64 de la carpeta se instala en "Santo Rosario" con `adb install -r`, con permiso.
  - Se corre la lista de 14 pruebas de la Task 20, más la voz y el respaldo (las reglas no incluyen `voces/`).
  - Se llenan `docs/verificacion-constructor.md` y lo pendiente de `docs/verificacion-manual.md`.
- **iPhone, lo prueba el usuario siguiendo `docs/instalar.md` y una lista guiada:**
  - Instalar con Sideloadly, abrir y rezar el tradicional.
  - Recordatorio con la app cerrada y abierta.
  - Leer con la cámara y compartir.
  - Descargar las voces y usar la voz natural y la del teléfono, con el interruptor de silencio puesto.
  - Pantalla encendida, letra grande y modo oscuro.
  - Rosario completo con la voz natural (H6).
- `flutter analyze`, `flutter test`, CI e iOS en verde; `graphify update .`.

### Etapa 6 — Cierre
- Traspaso #7 y memoria actualizados; la bitácora de M3 se borra después del traspaso (ruling).
- PR de `constructor-rosarios` a `main` y merge, solo con autorización (superpowers:finishing-a-development-branch).

## 8. Decisiones de Claude (el usuario puede corregirlas)

| # | Decisión | Por qué |
|---|---|---|
| D1 | La carpeta del modelo se excluye del respaldo en lugar de moverla a la caché | En la caché, iPhone y Android la pueden borrar sin aviso y la persona tendría que volver a descargar 145 MB |
| D2 | Canal de plataforma propio en iPhone, en lugar de un paquete | Son pocas líneas de Swift y no se agrega dependencia |
| D3 | La voz suena con el interruptor de silencio en iPhone | La persona la pidió al tocar la bocina; es el contenido principal del rezo |
| D4 | Una línea de licencia en el diálogo de descarga, más la página de licencias | OpenRAIL-M pide trasladar los usos restringidos a quien usa el modelo, también al repartir la app fuera de las tiendas |
| D5 | iPad se deja como está | Sin tienda no hacen falta capturas de iPad; cambiarlo no aporta a esta entrega |
| D6 | La prueba de humo en el simulador abre la app y toma una captura con `xcrun simctl`, sin `integration_test` | Evita una dependencia nueva; detecta lo más grave (que no abra) antes de que el usuario pase por Sideloadly |
| D7 | No actualizar `sherpa_onnx` ni otros paquetes salvo que una compilación lo exija | Cambiar la librería de voz obliga a volver a probar la voz |
| D8 | Versión 1.0.0+1 en todos los instalables | Primera entrega; la versión no cambia la instalación encima de lo que ya hay |
| D9 | En iPhone, un recordatorio que haría pasar de 64 avisos no se guarda y se explica por qué | Un aviso perdido sin saberlo es peor que no poder guardar |
| D10 | El visto bueno de la voz M3 es compuerta antes de la etapa 2 | Revertir después obligaría a rehacer pruebas sobre el rezo |
| D11 | Los APK se compilan en la PC con la clave del usuario, no en el CI | El CI firmaría con la clave de depuración y Android no dejaría actualizar el "Santo Rosario" instalado sin desinstalarlo, lo que borra los datos |
| D12 | La versión de "Acerca de" sale de una constante en Dart, con una prueba que la compara con `pubspec.yaml` | Evita agregar `package_info_plus` |
| D13 | Un resumen de privacidad dentro de "Acerca de" | Sin ficha de tienda ni URL publicada, es el único lugar donde quien instale la app puede leerlo |

## 9. Restricciones

- **Reglas del proyecto vigentes:**
  - Rama `constructor-rosarios`.
  - Commits con rutas explícitas y la línea `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  - Sin formateador ni `// ignore:`; 120 columnas; reglas aprendidas 1-17.
  - Los 4 archivos de prueba protegidos; 93 pasos del tradicional.
  - Colores solo en `lib/theme/`; español.
- **Dependencias:** ninguna nueva prevista. Si una hiciera falta, requiere la aprobación del usuario.
- **Teléfono:** permiso en cada ronda; `adb install -r`; nunca desinstalar "Santo Rosario" ni borrar sus datos.
- **Secretos:** nunca leer, imprimir ni subir `android/key.properties`, `*.jks` ni `*.keystore`.
- **Autorizaciones:** el push de la rama, sin preguntar. PR, merge y ajustes del repo, con autorización.

## 10. Lo que queda para quien escriba el plan

- Cómo se programan hoy los avisos (`notifications_gateway.dart`) y cómo migrar los ya programados (H3).
- Dónde se registra el canal de plataforma en el `AppDelegate` con `FlutterImplicitEngineDelegate`.
- Cómo abrir directamente la licencia de Supertonic desde el diálogo de descarga: `LicensePage` lista todos los paquetes.
- Qué simulador de iPhone trae la imagen `macos-26-arm64` y cómo comprobar que el proceso sigue vivo.
- Si `--split-per-abi` deja intacto el APK universal compilado antes, o hay que copiarlo primero.

## 11. Criterios de aceptación

1. En cada push de la rama, el flujo iOS deja un IPA y una captura de la app abierta en el simulador; el flujo CI pasa.
2. El usuario instala el IPA en un iPhone con Sideloadly y la app abre.
3. El modelo de voces no entra al respaldo de iCloud ni al de Google; los datos del usuario sí.
4. En iPhone suenan los avisos de 10 recordatorios diarios.
5. Las licencias y el resumen de privacidad se ven desde Configuración, y el diálogo de descarga menciona la licencia de las voces.
6. `docs/privacidad.md` dice la verdad sobre internet, ML Kit y la descarga de voces.
7. El usuario aprueba la voz M3 en su teléfono, o se revierte y se decide otra cosa.
8. `flutter analyze` sin problemas, `flutter test` completo en verde, 93 pasos intactos.
9. La carpeta de instalables tiene los dos APK, el IPA y las huellas; el APK arm64 actualiza "Santo Rosario" en el teléfono sin perder datos.

Fuentes consultadas: [Sideloadly, preguntas frecuentes](https://sideloadly.io/faq); [guía de Sideloadly en Windows (iTunes e iCloud del sitio de Apple, Modo de desarrollador, 7 días, 3 apps)](https://drfone.wondershare.com/manage/sideloadly-review.html); [IPA sin firmar para Sideloadly](https://dev.to/oivoodoo/build-unsigned-ios-ipa-to-install-via-sideloadly-236f).
