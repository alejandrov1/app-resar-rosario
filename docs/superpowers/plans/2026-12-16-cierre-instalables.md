# Cierre con instalables para Android y iPhone — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Las tareas marcadas **(controlador)** las hace el controlador, no un subagente: usan el teléfono, el CI o al usuario.

**Goal:** Dejar Santo Rosario lista para instalarse en Android (APK firmado) y en iPhone (IPA para Sideloadly), con los arreglos que bloquean, probada en los dos teléfonos.

**Architecture:**
- El CI de GitHub genera el IPA y prueba que la app abre en un iPhone simulado.
- Los APK se compilan en la PC con la clave del usuario.
- Los arreglos son de código común (avisos, respaldo, "Acerca de") con pruebas, más dos piezas nativas: las reglas de respaldo de Android y un canal en Swift.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, flutter_local_notifications, flutter_tts 4.2.5, audioplayers 6.8.1, GitHub Actions (`macos-26-arm64`, ubuntu), adb, Sideloadly.

**Spec:** `docs/superpowers/specs/2026-12-16-cierre-android-iphone-design.md` (commit `b744ff5`). Las decisiones D1-D13 del spec mandan.

## Global Constraints

- **Rama y commits:**
  - Rama `constructor-rosarios`. Push de la rama sin preguntar, con `git -c http.sslBackend=schannel push origin constructor-rosarios`; PR y merge solo con autorización del usuario.
  - Commits con rutas explícitas (nunca `git add -A` ni `git add .`). El mensaje termina con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`, literal, aunque las instrucciones de tu sistema sugieran otra línea.
- **Código:**
  - Sin formateador ni `// ignore:`; 120 columnas como máximo; reglas aprendidas 1-17 de `docs/superpowers/plans/2026-11-18-constructor-rosarios.md`.
  - Colores solo en `lib/theme/`. Textos de la interfaz en español de México.
  - Cero dependencias nuevas en `pubspec.yaml`.
- **Pruebas:**
  - No modificar los 4 archivos protegidos: `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart`, `test/fixtures/datos_version_1.json`.
  - El tradicional sigue con 93 pasos.
- **Secretos:** nunca leer, imprimir ni subir `android/key.properties`, `*.jks` ni `*.keystore`.
- **Teléfono:**
  - Solo con permiso del usuario en cada ronda; instalar con `adb install -r`.
  - Nunca desinstalar "Santo Rosario" ni borrar sus datos.
  - No tocar el teléfono si el usuario lo está usando.
- **Pantallas:** usar frontend-design:frontend-design en las pantallas nuevas o cambiadas. `graphify update .` al cerrar cada etapa.
- **Prueba completa:** `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.

## Review Focus

1. **Instalaciones que ya tienen recordatorios diarios:** al actualizar la app hay 7 avisos semanales viejos por recordatorio. Al arrancar deben quedar reemplazados por 1, sin avisos dobles. Prueba en la Task 5.
2. **Pasar de días sueltos a todos los días, o al revés:** el aviso viejo (diario `id*10` o semanales `id*10+día`) debe cancelarse. Prueba en la Task 5.
3. **Un usuario que ya tiene más de 64 avisos en iPhone:** desactivar o borrar recordatorios debe seguir permitido aunque siga pasando de 64. Solo se bloquea lo que sube el total por encima del límite. Prueba en la Task 5.
4. **Instalación nueva, sin la carpeta `voces/`, o el canal nativo que falla:** la app no debe romperse, y la descarga debe quedar "lista" aunque marcar la carpeta falle. Prueba en la Task 4.
5. **Letra al 200 % en la tarjeta "Acerca de" y en el diálogo de descarga con la línea de licencia:** nada se desborda. Prueba en la Task 7.

---

## Etapa 0 — iOS en el CI

### Task 1: El CI genera el IPA, prueba el arranque en el simulador y corre en la rama

**Files:**
- Modify: `.github/workflows/ios.yml`, `.github/workflows/ci.yml`
- Test: `test/plataforma/flujos_ci_test.dart` (nuevo)

**Interfaces:**
- Produces: artefactos `santo-rosario-iphone` (`santo-rosario-<versión>-iphone.ipa`) y `santo-rosario-simulador` (`arranque.png`), que usan las Tasks 13 y 15.

- [ ] **Step 1: Escribir la prueba**

```dart
void main() {
  final ios = File('.github/workflows/ios.yml').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('los dos flujos corren en la rama del cierre', () {
    expect(ios, contains('constructor-rosarios'));
    expect(ci, contains('constructor-rosarios'));
  });

  test('iOS empaqueta un IPA para Sideloadly y lo guarda', () {
    expect(ios, contains('xcodebuild -version'));
    expect(ios, contains('cp -R build/ios/iphoneos/Runner.app Payload/'));
    expect(ios, contains('-iphone.ipa'));
    expect(ios, contains('name: santo-rosario-iphone'));
  });

  test('iOS abre la app en un iPhone simulado y guarda una captura', () {
    expect(ios, contains('flutter build ios --simulator --debug'));
    expect(ios, contains('xcrun simctl launch'));
    expect(ios, contains('xcrun simctl io'));
    expect(ios, contains('name: santo-rosario-simulador'));
  });

  test('Android verifica los APK, sin subir uno firmado con la clave de depuración', () {
    expect(ci, contains('flutter build apk --release --split-per-abi'));
    expect(ci, isNot(contains('upload-artifact')));
  });
}
```

- [ ] **Step 2: Ver que falla.** `flutter test test/plataforma/flujos_ci_test.dart` → FAIL.

- [ ] **Step 3: Cambiar los flujos**

`ci.yml`:
- `on.push.branches: [main, mejora-integral, constructor-rosarios]`.
- Reemplazar el paso del `.aab` y su `upload-artifact` por `flutter build apk --release --split-per-abi`. El comentario de arriba se queda: sin `key.properties`, firma de depuración.

`ios.yml`:
- La misma lista de ramas.
- Trabajo `ios`:
  - `xcodebuild -version` antes de compilar.
  - Después de `flutter build ios --release --no-codesign`, un paso "Empaquetar el IPA":
    ```bash
    mkdir -p Payload
    cp -R build/ios/iphoneos/Runner.app Payload/
    VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: //; s/+.*//')
    zip -qry "santo-rosario-${VERSION}-iphone.ipa" Payload
    ```
  - `actions/upload-artifact@v7` con `name: santo-rosario-iphone`, `path: santo-rosario-*-iphone.ipa` y `retention-days: 30`.
- Trabajo nuevo `simulador` (`runs-on: macos-latest`, mismos pasos de checkout y Flutter):
  - `flutter build ios --simulator --debug`.
  - Un paso que:
    - elige el primer iPhone disponible de `xcrun simctl list devices available -j`, leído con `python3`;
    - hace `boot` y `bootstatus -b`, e instala `build/ios/iphonesimulator/Runner.app`;
    - hace `xcrun simctl launch <udid> com.alejandrovaldez.santorosario` y espera 30 s;
    - falla si `xcrun simctl spawn <udid> launchctl list` no contiene `UIKitApplication:com.alejandrovaldez.santorosario`;
    - toma `xcrun simctl io <udid> screenshot arranque.png`.
  - Subir `arranque.png` con `if: always()` y `name: santo-rosario-simulador`.

- [ ] **Step 4: Ver que pasa.** `flutter test test/plataforma/flujos_ci_test.dart` → `All tests passed!`.

- [ ] **Step 5: Commit**

```bash
git add .github/workflows/ios.yml .github/workflows/ci.yml test/plataforma/flujos_ci_test.dart
git commit -m "ci: IPA para Sideloadly, arranque en el simulador y la rama del cierre"
```

- [ ] **Step 6 (controlador): Subir y vigilar.**
  - `git -c http.sslBackend=schannel push origin constructor-rosarios` (sin ese `-c` falla el certificado SSL); con `gh run list --branch constructor-rosarios`, esperar las dos corridas.
  - Bajar `arranque.png` con `gh run download <id> -n santo-rosario-simulador` a la carpeta temporal de la sesión y mirarla: debe verse la pantalla de inicio de Santo Rosario.
  - **Compuerta:**
    - Si `ios` o `ci` fallan, buscar la causa raíz con superpowers:systematic-debugging.
    - Si el trabajo `simulador` falla porque una biblioteca (ML Kit) no trae la arquitectura del simulador arm64, se intenta una vez compilar el simulador para x86_64. Si tampoco, se marca el trabajo con `continue-on-error: true` y se anota en la bitácora: el IPA no depende de él y manda la prueba en el iPhone.
    - Cualquier arreglo que pida una dependencia nueva o una versión mayor se presenta al usuario.

---

## Etapa 1 — Voz M3 (compuerta)

### Task 2 (controlador): Prueba de la voz M3 en el teléfono

- [ ] **Step 1:** pedir permiso para usar el teléfono.
- [ ] **Step 2:** instalar "Rosario (prueba)" (`build/app/outputs/flutter-apk/app-debug.apk` de `02e2192` o posterior) con `adb install -r`.
- [ ] **Step 3:** el usuario prueba Rápida y Lenta, con la lista de la etapa 1 del spec:
  - el inicio de las Letanías y "ruega por nosotros";
  - el "Amén" de Dulce Madre y el de la Señal;
  - las pausas entre frases y entre líneas;
  - un cambio de velocidad a media frase;
  - un rosario completo sin "Preparando la voz…" fuera del inicio;
  - y comparar Lenta con "Santo Rosario" (`866a6e0`).
- [ ] **Step 4:** con el mismo permiso, comprobar dónde vive el modelo, que la Task 3 da por hecho: `adb shell run-as com.alejandrovaldez.santorosario.prueba ls files/voces` debe listar `supertonic-3-int8`. Si no, detener la Task 3 y corregir la ruta del XML.
- [ ] **Step 5:** con el veredicto:
  - **Si aprueba:** se sigue.
  - **Si rechaza el estirado:** `git revert` de `02e2192 7db3689 07c31d1 692589f f39a2e8`, en ese orden, y presentar opciones.
  - **Si prefiere la Lenta de antes:** se planea ese cambio aparte.
- [ ] **Step 6:**
  - Limpieza con permiso: quitar "Rosario (prueba)", `adb reverse --remove tcp:8000` y apagar el servidor de la PC.
  - Anotar el resultado en `docs/verificacion-voz.md` y hacer commit.

---

## Etapa 2 — Arreglos que bloquean

### Task 3: El modelo de voces no entra al respaldo de Android

**Files:**
- Create: `android/app/src/main/res/xml/reglas_respaldo.xml`, `android/app/src/main/res/xml/respaldo_completo.xml`
- Modify: `android/app/src/main/AndroidManifest.xml:11-16`
- Test: `test/plataforma/android_config_test.dart`

- [ ] **Step 1: Escribir la prueba** (en `android_config_test.dart`)

```dart
test('las voces naturales no entran al respaldo; lo demás sí', () {
  expect(carpetaDelModelo, startsWith('voces/'));
  expect(manifest, contains('android:dataExtractionRules="@xml/reglas_respaldo"'));
  expect(manifest, contains('android:fullBackupContent="@xml/respaldo_completo"'));
  final reglas = File('android/app/src/main/res/xml/reglas_respaldo.xml').readAsStringSync();
  final completo = File('android/app/src/main/res/xml/respaldo_completo.xml').readAsStringSync();
  const exclusion = '<exclude domain="file" path="voces/" />';
  expect(RegExp('<cloud-backup>[\\s\\S]*$exclusion[\\s\\S]*</cloud-backup>').hasMatch(reglas), isTrue);
  expect(RegExp('<device-transfer>[\\s\\S]*$exclusion[\\s\\S]*</device-transfer>').hasMatch(reglas), isTrue);
  expect(completo, contains(exclusion));
  // Con un <include>, Android dejaría de respaldar todo lo demás.
  expect(reglas + completo, isNot(contains('<include')));
});
```

Importar `package:app_resar_rosario/logic/voces_naturales.dart`.

- [ ] **Step 2: Ver que falla.** `flutter test test/plataforma/android_config_test.dart` → FAIL.

- [ ] **Step 3: Crear las reglas**
  - `reglas_respaldo.xml`: raíz `<data-extraction-rules>`, con `<cloud-backup>` y `<device-transfer>`, cada uno con la línea de exclusión. El comentario dice: "Android 12 o superior. Las voces naturales (145 MB) se pueden volver a descargar".
  - `respaldo_completo.xml`: raíz `<full-backup-content>` con la misma exclusión (Android 11 o anterior).
  - En `<application>`, los dos atributos.

- [ ] **Step 4: Ver que pasa.** La misma prueba → PASS. Luego `flutter build apk --debug` → compila.

- [ ] **Step 5: Commit**

```bash
git add android/app/src/main/res/xml/reglas_respaldo.xml android/app/src/main/res/xml/respaldo_completo.xml android/app/src/main/AndroidManifest.xml test/plataforma/android_config_test.dart
git commit -m "fix: las voces naturales no entran al respaldo de Android"
```

### Task 4: El modelo de voces no entra al respaldo de iCloud

**Files:**
- Create: `lib/services/respaldo.dart`
- Modify: `ios/Runner/AppDelegate.swift`, `lib/services/descarga_voces.dart:62-70,102-107,132-133`, `lib/services/servicios_dispositivo.dart:32-35`
- Test: `test/services/respaldo_test.dart` (nuevo), `test/services/descarga_voces_test.dart`, `test/plataforma/ios_config_test.dart`

**Interfaces:**
- Produces:
  - `abstract interface class Respaldo { Future<void> excluir(Directory carpeta); }`
  - `class RespaldoDelSistema implements Respaldo`, que usa `MethodChannel('santo_rosario/respaldo')`, método `excluirDelRespaldo` con argumentos `{'ruta': carpeta.path}`. Solo actúa si `defaultTargetPlatform == TargetPlatform.iOS`; en Android no hace nada, porque eso lo hacen las reglas de la Task 3.
  - `DescargaVoces(..., Future<void> Function(Directory carpeta)? excluirDelRespaldo)`.

- [ ] **Step 1: Escribir las pruebas**

`respaldo_test.dart`: con un manejador simulado de `santo_rosario/respaldo` que guarda las llamadas, cuatro casos:
- `en iPhone pide excluir la carpeta del respaldo`: con `debugDefaultTargetPlatformOverride = TargetPlatform.iOS`, una llamada `excluirDelRespaldo` con `{'ruta': carpeta.path}`.
- `en Android no llama al canal`: cero llamadas.
- `si el canal falla, no lanza`: el manejador lanza `PlatformException`, y `excluir` termina sin error.
- `sin el canal registrado, no lanza`: `MissingPluginException`, y `excluir` termina sin error.

Restablecer `debugDefaultTargetPlatformOverride = null` en `tearDown`.

`descarga_voces_test.dart`: agregar `marcadas = <String>[]` y `excluirDelRespaldo: (dir) async => marcadas.add(dir.path)` al `setUp`, y tres casos:

```dart
test('al descargar marca la carpeta del modelo para que no entre al respaldo', () async {
  await descarga.descargar();
  expect(marcadas, contains('${datos.path}/$carpetaDelModelo'));
});

test('al revisar unas voces ya descargadas vuelve a marcar la carpeta', () async {
  await descarga.descargar();
  marcadas.clear();
  await descarga.revisar();
  expect(marcadas, ['${datos.path}/$carpetaDelModelo']);
});

test('si marcar la carpeta falla, la descarga igual queda lista', () async {
  descarga = DescargaVoces(
    carpetaDeDatos: () async => datos, cliente: () => cliente, archivos: archivos,
    urlBase: 'https://ejemplo.test/voces/', excluirDelRespaldo: (_) async => throw Exception('sin canal'),
  );
  await descarga.descargar();
  expect(descarga.estado, EstadoDescarga.listas);
});
```

Y un caso de instalación nueva: `revisar` sin la carpeta no marca nada y queda `noDescargadas`.

`ios_config_test.dart`:

```dart
test('el canal de respaldo marca la carpeta de las voces', () {
  final delegado = File('ios/Runner/AppDelegate.swift').readAsStringSync();
  expect(delegado, contains('"santo_rosario/respaldo"'));
  expect(delegado, contains('isExcludedFromBackup = true'));
});
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/services/respaldo_test.dart test/services/descarga_voces_test.dart test/plataforma/ios_config_test.dart` → FAIL.

- [ ] **Step 3: Implementar**
  - `respaldo.dart`: según la interfaz. Los errores se atrapan con `debugPrint`.
  - `DescargaVoces`: un método privado `_marcar(Directory dir)` envuelve la función en `try`/`catch` + `debugPrint`. Se llama:
    - en `descargar()`, justo después de `dir.create(recursive: true)`;
    - en `revisar()`, si la carpeta existe.
  - `ServiciosDispositivo.reales`: `excluirDelRespaldo: RespaldoDelSistema().excluir`.
  - `AppDelegate.swift`: se agrega una propiedad `private var canalRespaldo: FlutterMethodChannel?`. En `didInitializeImplicitFlutterEngine`, después de registrar los plugins, va este código literal, porque no se puede compilar en la PC:

```swift
    // Las voces naturales se pueden volver a descargar: Apple pide que no entren al respaldo de iCloud.
    if let registrador = engineBridge.pluginRegistry.registrar(forPlugin: "RespaldoSantoRosario") {
      let canal = FlutterMethodChannel(name: "santo_rosario/respaldo", binaryMessenger: registrador.messenger())
      canal.setMethodCallHandler { llamada, resultado in
        guard llamada.method == "excluirDelRespaldo",
              let ruta = (llamada.arguments as? [String: Any])?["ruta"] as? String else {
          resultado(FlutterMethodNotImplemented)
          return
        }
        var url = URL(fileURLWithPath: ruta, isDirectory: true)
        var valores = URLResourceValues()
        valores.isExcludedFromBackup = true
        do {
          try url.setResourceValues(valores)
          resultado(nil)
        } catch {
          resultado(FlutterError(code: "respaldo", message: error.localizedDescription, details: nil))
        }
      }
      canalRespaldo = canal
    }
```

- [ ] **Step 4: Ver que pasan.** El mismo comando → PASS; `flutter analyze` → `No issues found!`.

- [ ] **Step 5: Commit** con los 7 archivos por ruta: `fix: las voces naturales no entran al respaldo de iCloud`.

- [ ] **Step 6 (controlador):** push. El flujo iOS debe compilar el Swift nuevo; si falla, corregir según el error del compilador, sin cambiar el diseño.

### Task 5: Un aviso por recordatorio diario y el límite de 64 avisos en iPhone

**Files:**
- Modify:
  - `lib/services/schedule_calculator.dart`
  - `lib/models/reminder_model.dart:81-86`
  - `lib/services/notifications_gateway.dart`
  - `lib/services/notification_service.dart:25-26,90-119,173-193`
  - `lib/main.dart:35`
  - `test/support/fake_notifications_gateway.dart`
- Test: `test/services/schedule_calculator_test.dart`, `test/services/notification_service_test.dart`, `test/models/reminder_model_test.dart`

**Interfaces:**
- Produces:
  - `bool get isEveryDay` en `RosarioReminder`: `daysOfWeek.toSet().length == 7`. `daysText` lo usa.
  - `tz.TZDateTime nextDailyDate({required tz.TZDateTime now, required int hour, required int minute})`: la siguiente fecha estrictamente posterior a `now` a esa hora. Avanza por día de calendario, igual que `nextWeeklyDate`.
  - `int dailyNotificationIdFor(int reminderId)`: `reminderId * 10`, con la misma validación de rango que `notificationIdFor`.
  - `int pendingNotificationsFor(Iterable<RosarioReminder> reminders)`: suma, de los activos, 1 si `isEveryDay` y si no `daysOfWeek.toSet().length`.
  - `NotificationsGateway.scheduleDaily({required int id, required String title, required String body, required tz.TZDateTime date, required bool isAlarm, required bool exact, String? payload})`: igual que `scheduleWeekly`, pero con `DateTimeComponents.time`.
  - `NotificationService({required NotificationsGateway gateway, tz.TZDateTime Function()? now, int? maxPending})`. `null` es sin límite. `main.dart` pasa `Platform.isIOS ? 64 : null`.
  - `AvisoProgramado` en el doble gana `final bool daily` (`false` por omisión), y el doble implementa `scheduleDaily`.

- [ ] **Step 1: Escribir las pruebas**

`schedule_calculator_test.dart`:
- `nextDailyDate`: hoy si la hora no ha pasado y mañana si ya pasó; conserva la hora local en el cambio de horario.
- `dailyNotificationIdFor(3) == 30`.
- `pendingNotificationsFor`: uno diario más uno de `[1, 3]` dan 3; los inactivos no cuentan; `[1,2,3,4,5,6,7,7]` cuenta 1.

`reminder_model_test.dart`: `isEveryDay` es verdadero con `[7,6,5,4,3,2,1]` y falso con `[1,2,3,4,5,6]`.

`notification_service_test.dart` (`borrador(dias: ...)` ya existe):

```dart
test('un recordatorio de todos los días programa un solo aviso diario', () async {
  await iniciar();
  await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]));
  expect(gateway.scheduled.keys, [10]);
  expect(gateway.scheduled[10]!.daily, isTrue);
  expect(gateway.scheduled[10]!.date, tz.TZDateTime(mx, 2026, 11, 9, 7));
});

test('pasar de todos los días a días sueltos cancela el aviso diario', () async {
  await iniciar();
  await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]));
  await servicio.updateReminder(servicio.reminders.single.copyWith(daysOfWeek: const [2]));
  expect(gateway.scheduled.keys, [12]);
});

test('al arrancar, los 7 avisos viejos de un recordatorio diario quedan en uno', () async {
  final diario = borrador(dias: const [1, 2, 3, 4, 5, 6, 7]).copyWith(id: 1);
  for (var dia = 1; dia <= 7; dia++) {
    gateway.scheduled[10 + dia] = AvisoProgramado(title: 'viejo', date: lunes6am(), isAlarm: false, exact: true);
  }
  await iniciar(guardado: {NotificationService.storageKey: [jsonEncode(diario.toMap())]});
  expect(gateway.scheduled.keys, [10]);
});

test('en iPhone no deja pasar de 64 avisos y explica por qué', () async {
  SharedPreferences.setMockInitialValues({});
  servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 3);
  await servicio.initialize();
  await servicio.addReminder(borrador(dias: const [1, 3]));
  final resultado = await servicio.addReminder(borrador(dias: const [2, 4]));
  expect(resultado.ok, isFalse);
  expect(resultado.message, contains('caben hasta 3 avisos'));
  expect(servicio.reminders, hasLength(1));
});

test('activar un recordatorio que pasaría del límite no lo activa', () async {
  SharedPreferences.setMockInitialValues({});
  servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 2);
  await servicio.initialize();
  await servicio.addReminder(borrador(dias: const [1, 3]));
  await servicio.addReminder(borrador(dias: const [5]).copyWith(isActive: false));
  final resultado = await servicio.toggleReminder(servicio.reminders.last.id);
  expect(resultado.ok, isFalse);
  expect(servicio.reminders.last.isActive, isFalse);
});

test('con el límite ya rebasado, desactivar y borrar siguen permitidos', () async {
  final guardados = [for (var id = 1; id <= 3; id++) jsonEncode(borrador(dias: const [1]).copyWith(id: id).toMap())];
  SharedPreferences.setMockInitialValues({NotificationService.storageKey: guardados});
  servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 2);
  await servicio.initialize();
  expect((await servicio.toggleReminder(1)).ok, isTrue);
  expect((await servicio.removeReminder(2)).ok, isTrue);
});

test('en iPhone caben 10 recordatorios diarios, con un aviso cada uno', () async {
  SharedPreferences.setMockInitialValues({});
  servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 64);
  await servicio.initialize();
  for (var i = 0; i < 10; i++) {
    expect((await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]))).ok, isTrue);
  }
  expect(gateway.scheduled, hasLength(10));
});
```

Ajustar las 4 expectativas existentes que suponían 7 avisos o `scheduleWeekly` para un diario: `agendar_rosario_screen_test.dart:47` y `notification_service_test.dart:55,91,142`. Solo cambian las que usan los 7 días.

- [ ] **Step 2: Ver que fallan.** `flutter test test/services test/models` → FAIL.

- [ ] **Step 3: Implementar**
  - **Funciones y modelo:** las de la interfaz.
  - **`_schedule`:** con `isEveryDay`, un `scheduleDaily` con `dailyNotificationIdFor` y `nextDailyDate`; si no, el ciclo semanal de hoy.
  - **`_cancel`:** cancela `reminderId * 10 + 0..7`.
  - **Límite:** en `addReminder` y `updateReminder` (por lo tanto, también en `toggleReminder`), antes de `_apply`: si `maxPending != null`, el total siguiente pasa del límite **y** es mayor que el total actual, se devuelve `ReminderResult.failure('En este iPhone caben hasta $maxPending avisos programados. Desactiva o borra otro recordatorio, o elige menos días.')` sin guardar.

- [ ] **Step 4: Ver que pasan.** `flutter test` → `All tests passed!`; `flutter analyze` → `No issues found!`.

- [ ] **Step 5: Commit** con todos los archivos por ruta: `fix: un aviso por recordatorio diario y límite de 64 avisos en iPhone`.

### Task 6: Los cambios de recordatorios se aplican en orden

**Files:**
- Modify: `lib/services/notification_service.dart`, `test/support/fake_notifications_gateway.dart`
- Test: `test/services/notification_service_test.dart`

**Interfaces:**
- Consumes: Task 5.
- Produces:
  - `Future<T> _inOrder<T>(Future<T> Function() operation)`: encadena sobre `Future<void> _queue`. Un error de una operación no rompe la cola.
  - `Duration? delay` en el doble: `cancel`, `scheduleWeekly` y `scheduleDaily` esperan `Future<void>.delayed(delay!)` si no es `null`.

- [ ] **Step 1: Escribir la prueba**

```dart
test('dos cambios seguidos sin esperar no mezclan los avisos', () async {
  await iniciar();
  await servicio.addReminder(borrador(dias: const [1, 3, 5]).copyWith(isActive: false));
  gateway.delay = Duration.zero;
  final id = servicio.reminders.single.id;
  final primero = servicio.toggleReminder(id); // inactivo → activo
  final segundo = servicio.toggleReminder(id); // activo → inactivo
  await Future.wait([primero, segundo]);
  expect(servicio.reminders.single.isActive, isFalse);
  expect(gateway.scheduled, isEmpty);
});
```

- [ ] **Step 2: Ver que falla.** Con el código actual quedan programados `11, 13, 15`.

- [ ] **Step 3: Implementar.** Pasan por `_inOrder`:
  - `addReminder`, `updateReminder`, `removeReminder` y `toggleReminder`. `toggleReminder` usa un `_update` interno, sin cola, para no esperarse a sí mismo.
  - La reprogramación de `requestPermissions` y `refreshPermissions`.

  El índice y la lista siguiente se calculan dentro de la operación encolada.

- [ ] **Step 4: Ver que pasa.** `flutter test` → `All tests passed!`.

- [ ] **Step 5: Commit:** `fix: los cambios de recordatorios se aplican en orden`.

### Task 7: "Acerca de", licencias y la línea de licencia al descargar voces

**Files:**
- Create: `lib/data/version_app.dart`, `lib/widgets/tarjeta_acerca_de.dart`, `lib/screens/licencia_voces_screen.dart`
- Modify: `lib/screens/configuracion_screen.dart:114-117`, `lib/widgets/tarjeta_voz.dart:117-130`, `lib/logic/voces_naturales.dart`, `lib/main.dart:29`
- Test: `test/screens/configuracion_screen_test.dart`, `test/plataforma/version_test.dart` (nuevo), `test/licencias_test.dart`

**Interfaces:**
- Produces:
  - `const String versionDeLaApp = '1.0.0';`
  - `const String licenciaDeLasVoces = 'assets/licencias/openrail-m-supertonic.txt';` en `voces_naturales.dart`; `main.dart` la usa.
  - `class TarjetaAcercaDe extends StatelessWidget`.
  - `class LicenciaVocesScreen extends StatelessWidget` con `static Future<void> abrir(BuildContext context)`. AppBar "Licencia de las voces"; el texto del asset se lee con `rootBundle.loadString` en un `FutureBuilder`, en una lista que se desplaza.

Textos exactos:
- La tarjeta:
  - `ListTile`: ícono `Icons.info_outline`, título "Santo Rosario" y subtítulo "Versión $versionDeLaApp".
  - Resumen de privacidad: "Tus oraciones, rosarios, recordatorios y preferencias se guardan solo en este teléfono. La app no pide cuentas ni muestra anuncios. Usa internet solo para descargar las voces naturales, cuando tú lo pides. La lectura con la cámara envía a Google datos técnicos de diagnóstico, nunca tus fotos ni tus textos."
  - `ListTile` "Licencias": abre `showLicensePage(context: context, applicationName: 'Santo Rosario', applicationVersion: versionDeLaApp)`.
- El diálogo de descarga suma, debajo del texto actual: "Al descargarlas aceptas su licencia de uso, que prohíbe usarlas para engañar, suplantar a otras personas o causar daño." Debajo va un `TextButton` "Leer la licencia" que abre `LicenciaVocesScreen`.

- [ ] **Step 1: Escribir las pruebas**

`version_test.dart`:

```dart
test('la versión de "Acerca de" es la de pubspec.yaml', () {
  final linea = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
  expect(linea.substring('version:'.length).trim().split('+').first, versionDeLaApp);
});
```

`configuracion_screen_test.dart`:
- `"Acerca de" muestra la versión y el resumen de privacidad`: con `scrollUntilVisible`, aparecen "Acerca de", "Versión 1.0.0" y el resumen exacto.
- `"Licencias" abre la página de licencias`: `find.byType(LicensePage)` → `findsOneWidget`.
- `el diálogo de descarga menciona la licencia y deja leerla`: la línea exacta; luego "Leer la licencia" → `find.byType(LicenciaVocesScreen)` y `find.textContaining('Use Restrictions')`.
- `con letra al 200 % "Acerca de" y el diálogo no se desbordan`: `preferenciasDePrueba({'pref_text_scale': 2.0})`. Recorrer hasta "Licencias" y abrir el diálogo; `tester.takeException()` es `null`.

`licencias_test.dart`: `voces_naturales.dart` contiene la ruta literal y `main.dart` contiene `licenciaDeLasVoces`.

- [ ] **Step 2: Ver que fallan.** `flutter test test/screens/configuracion_screen_test.dart test/plataforma/version_test.dart test/licencias_test.dart` → FAIL.

- [ ] **Step 3: Implementar.**
  - Aplicar frontend-design:frontend-design.
  - `TituloSeccion('Acerca de')` y la tarjeta van después de la voz y antes de "Restablecer configuración".
  - Mismos tokens (`AppTokens.entreTarjetas`, `dentroDeTarjeta`) y el patrón de tarjeta de la pantalla. Los botones usan `EtiquetaBoton`.

- [ ] **Step 4: Ver que pasan.** `flutter test` → `All tests passed!`.

- [ ] **Step 5: Commit:** `feat: Acerca de con versión, privacidad y licencias; la descarga menciona la licencia de las voces`.

### Task 8: En iPhone la voz del teléfono suena con el interruptor de silencio

La voz natural ya lo hace: `audioplayers_darwin` aplica la categoría `playback` al iniciar (`AudioplayersDarwinPlugin.swift:41`, `AudioContext.swift:9`). Solo falta `flutter_tts`.

**Files:**
- Modify: `lib/services/motor_voz.dart:65-78`
- Test: `test/services/motor_voz_test.dart`

- [ ] **Step 1: Escribir las pruebas**

```dart
test('en iPhone la voz usa la categoría de reproducción antes de hablar', () async {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
  final frase = MotorVozDelTelefono().hablar('Amén.');
  await pumpEventQueue();
  final categoria = llamadas.indexWhere((l) => l.method == 'setIosAudioCategory');
  expect(categoria, isNonNegative);
  expect((llamadas[categoria].arguments as Map)[iosAudioCategoryKey], iosAudioCategoryPlayback);
  expect(categoria, lessThan(llamadas.indexWhere((l) => l.method == 'speak')));
  await avisar('speak.onStart');
  await avisar('speak.onComplete');
  await frase;
});

test('en Android no toca la categoría de audio', () async {
  final frase = MotorVozDelTelefono().hablar('Amén.');
  await pumpEventQueue();
  expect(metodos(), isNot(contains('setIosAudioCategory')));
  await avisar('speak.onStart');
  await avisar('speak.onComplete');
  await frase;
});
```

- [ ] **Step 2: Ver que fallan.** `flutter test test/services/motor_voz_test.dart` → FAIL.

- [ ] **Step 3: Implementar.** En `_crear`, si `defaultTargetPlatform == TargetPlatform.iOS`, lanzar sin esperar (`unawaited`) `setIosAudioCategory(IosTextToSpeechAudioCategory.playback, const [], IosTextToSpeechAudioMode.defaultMode)`. Va con `catchError` + `debugPrint`. Las llamadas del canal llegan en orden, así que queda antes de `speak`.

- [ ] **Step 4: Ver que pasan.** `flutter test` → `All tests passed!`.

- [ ] **Step 5: Commit:** `fix: en iPhone la voz del teléfono suena con el interruptor de silencio`.

### Task 9: La política de privacidad dice la verdad (Task 19 acotada)

**Files:**
- Modify: `docs/privacidad.md`, `docs/publicacion.md`, `README.md`
- Test: `test/plataforma/documentos_test.dart` (nuevo)

- [ ] **Step 1: Escribir la prueba**

```dart
void main() {
  final privacidad = File('docs/privacidad.md').readAsStringSync();
  final publicacion = File('docs/publicacion.md').readAsStringSync();

  test('la política ya no promete que la app no usa internet', () {
    expect(privacidad, isNot(contains('la app no se conecta a internet')));
  });

  test('la política explica cámara, ML Kit, la descarga de voces y su licencia', () {
    for (final tema in ['cámara', 'galería', 'ML Kit', 'no se guarda', 'GitHub', 'dirección IP', 'OpenRAIL-M']) {
      expect(privacidad, contains(tema), reason: tema);
    }
  });

  test('la guía de publicación avisa que está en pausa', () {
    expect(publicacion, contains('en pausa'));
    expect(publicacion, contains('docs/privacidad.md'));
  });
}
```

- [ ] **Step 2: Ver que falla.**

- [ ] **Step 3: Escribir**
  - `docs/privacidad.md`:
    - Base: el texto completo de la Task 19 (`docs/superpowers/plans/2026-11-18-constructor-rosarios-etapa-7-8.md:68-84`), con "Vigente desde el <fecha real>".
    - Un punto nuevo, "**Voces naturales:**": la descarga es opcional y la pide la persona; los archivos vienen de GitHub, que ve la dirección IP como en cualquier descarga; después funcionan sin internet; se aceptan sus términos de uso (licencia OpenRAIL-M de Supertone), que se pueden leer en la app.
    - El resumen de "Acerca de" (Task 7) debe decir lo mismo.
  - `docs/publicacion.md`, al inicio: "La publicación en tiendas está en pausa: por ahora la app se reparte con instalables (`docs/instalar.md`). Antes de publicar, revisar las respuestas de privacidad de cada tienda contra `docs/privacidad.md` (ML Kit y la descarga de voces)."
  - `README.md`: a la lista de funciones agregar rosarios personalizados, biblioteca de oraciones, lectura de oraciones impresas con la cámara, compartir oraciones y voces naturales.

- [ ] **Step 4: Ver que pasa.**

- [ ] **Step 5: Commit:** `docs: privacidad con ML Kit y la descarga de voces; tiendas en pausa`.

---

## Etapa 3 — Mejoras

### Task 10: La firma de Android cierra el archivo y explica qué falta

**Files:**
- Modify: `android/app/build.gradle.kts:1-8,38-47`
- Test: `test/plataforma/android_config_test.dart`

- [ ] **Step 1: Escribir la prueba**

```dart
test('key.properties se lee y se cierra, y una clave faltante se explica', () {
  expect(gradle, contains('keystorePropertiesFile.inputStream().use { load(it) }'));
  expect(gradle, contains(r'Falta \"$nombre\" en android/key.properties'));
  expect(gradle, isNot(contains('FileInputStream(')));
});
```

- [ ] **Step 2: Ver que falla.**

- [ ] **Step 3: Implementar.**
  - `if (keystorePropertiesFile.exists()) keystorePropertiesFile.inputStream().use { load(it) }`.
  - `fun claveDeFirma(nombre: String): String = keystoreProperties.getProperty(nombre) ?: throw GradleException("Falta \"$nombre\" en android/key.properties")`, usada en las 4 claves.
  - `storeFile` se sigue resolviendo igual (`file(...)` desde `android/app`), porque así funciona la clave del usuario hoy.
  - No leer `key.properties`.

- [ ] **Step 4: Ver que pasa.** La prueba → PASS; luego `flutter build apk --release` → compila y firma, con la clave del usuario porque `key.properties` existe.

- [ ] **Step 5: Commit:** `fix: la firma de Android cierra key.properties y explica la clave que falta`.

- [ ] **Step 6 (controlador):** push, CI e iOS en verde, `graphify update .` (cierre de las etapas 2 y 3).

---

## Etapa 4 — Guía, revisión e instalables

### Task 11: Guía de instalación

**Files:**
- Create: `docs/instalar.md`
- Test: `test/plataforma/documentos_test.dart`

- [ ] **Step 1: Escribir la prueba.** `docs/instalar.md` contiene "arm64", "universal", "Sideloadly", "iTunes", "Modo de desarrollador", "7 días" y "Apple ID".

- [ ] **Step 2: Ver que falla.**

- [ ] **Step 3: Escribir la guía.**
  - Lenguaje sencillo, con pasos numerados; la leerá quien instale la app a otra persona.
  - Contenido: el de la etapa 4 del spec.
  - Antes de mencionar la renovación automática de Sideloadly, comprobarla en https://sideloadly.io/faq; si no se puede confirmar, no se menciona.
  - Citar las fuentes al final.

- [ ] **Step 4: Ver que pasa.**

- [ ] **Step 5: Commit:** `docs: guía para instalar en Android y en iPhone`.

### Task 12 (controlador): Revisión de toda la rama

- [ ] **Step 1: Revisar.** superpowers:requesting-code-review sobre `git diff main...constructor-rosarios`, con el modelo más capaz, el spec y este plan. Atención a:
  - la protección del tradicional y de los datos del usuario;
  - que la foto siempre se borre;
  - `singleTask` y los recordatorios existentes (migración a un aviso diario);
  - el respaldo;
  - la voz M3;
  - el Swift nuevo.
- [ ] **Step 2: Corregir.** superpowers:receiving-code-review: verificar cada hallazgo; corregir los críticos e importantes, cada uno con su prueba, mediante subagente.
- [ ] **Step 3: Verificar y subir.** `flutter analyze`, `flutter test`, push; CI e iOS en verde.

### Task 13 (controlador): Los instalables

- [ ] **Step 1: APK universal.** `flutter build apk --release` → copiar `build/app/outputs/flutter-apk/app-release.apk` a `C:\Users\Alejandro\Desktop\santo-rosario-instalables\santo-rosario-1.0.0-android-universal.apk`. La copia va antes del paso siguiente.
- [ ] **Step 2: APK arm64.** `flutter build apk --release --split-per-abi` → copiar `app-arm64-v8a-release.apk` como `santo-rosario-1.0.0-android-arm64.apk`.
- [ ] **Step 3: Firma.** `apksigner verify --print-certs` sobre los dos debe dar el mismo certificado (la huella es pública) y no debe ser el de depuración.
- [ ] **Step 4: IPA.** `gh run download <última corrida iOS en verde del HEAD> -n santo-rosario-iphone` → `santo-rosario-1.0.0-iphone.ipa`. Comprobar que el HEAD de la corrida es el commit actual.
- [ ] **Step 5: Huellas.** `SHA256.txt` con `Get-FileHash -Algorithm SHA256` de los tres.

## Etapa 5 — Verificación

### Task 14 (controlador): Verificación en el Android del usuario

- [ ] **Step 1: Instalar.** Con permiso del usuario.
  - Antes de instalar, comparar el certificado del APK arm64 con el del "Santo Rosario" instalado: `adb shell pm path com.alejandrovaldez.santorosario`, `adb pull` y luego `apksigner verify --print-certs`.
  - Si son iguales: `adb install -r` del arm64. Si no, detener y preguntar al usuario. Nunca desinstalar.
- [ ] **Step 2: Lista de pruebas.** Crear `docs/verificacion-constructor.md` con las 14 pruebas de la Task 20 (`docs/superpowers/plans/2026-11-18-constructor-rosarios-etapa-7-8.md:154-169`), más:
  - (15) voz natural y del teléfono en un rosario completo;
  - (16) un recordatorio de todos los días suena una sola vez;
  - (17) "Acerca de" y licencias;
  - (18) memoria con `adb shell dumpsys meminfo com.alejandrovaldez.santorosario` durante la voz natural (H6);
  - (19) intentar reproducir la ✕ del editor que no respondió (H11).

  Llenar con el usuario lo pendiente de `docs/verificacion-manual.md`.
- [ ] **Step 3: Corregir.** Cada ❌: superpowers:systematic-debugging, arreglo con prueba (subagente) y volver a la Task 13.
- [ ] **Step 4: Commit** de los documentos.

### Task 15 (controlador): Verificación en iPhone, guiada

- [ ] **Step 1:** el usuario instala el IPA siguiendo `docs/instalar.md`. Si algo de la guía no coincide con lo que ve, se corrige la guía.
- [ ] **Step 2:** crear `docs/verificacion-iphone.md` y recorrerla con el usuario:
  1. Abrir y rezar el tradicional.
  2. Recordatorio con la app cerrada y con la app abierta.
  3. Leer con la cámara.
  4. Compartir.
  5. Descargar las voces.
  6. Voz natural y voz del teléfono con el interruptor de silencio puesto.
  7. Pantalla encendida durante el rezo.
  8. Letra grande y modo oscuro.
  9. "Acerca de" y licencias.
  10. Rosario completo con la voz natural sin que la app se cierre (H6).
- [ ] **Step 3:** cada ❌ igual que en la Task 14.
  - Si la app se cierra con la voz natural, se decide con el usuario (por ejemplo, ofrecerla solo en equipos con más memoria).
  - Una nueva compilación iOS sale del CI y se reinstala igual.
- [ ] **Step 4:** commit de la verificación.

## Etapa 6 — Cierre

### Task 16 (controlador): Cierre

- [ ] **Step 1: Verificar.** `flutter analyze`, `flutter test`, CI e iOS en verde en el HEAD; la carpeta de instalables corresponde al HEAD (si hubo arreglos después, se repite la Task 13).
- [ ] **Step 2: Documentar.** `graphify update .`. Actualizar:
  - el traspaso `.superpowers/sdd/handoff-santo-rosario.md` (#7);
  - la memoria `constructor-rosarios-pendiente.md`;
  - `docs/verificacion-voz.md`.

  Borrar la bitácora de M3 después del traspaso.
- [ ] **Step 3: Integrar.** Con autorización: superpowers:finishing-a-development-branch (PR y merge de `constructor-rosarios` a `main`).
