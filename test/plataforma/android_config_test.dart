import 'dart:io';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('paquete propio', () {
    expect(gradle, contains('namespace = "com.alejandrovaldez.santorosario"'));
    expect(gradle, contains('applicationId = "com.alejandrovaldez.santorosario"'));
    expect(File('android/app/src/main/kotlin/com/alejandrovaldez/santorosario/MainActivity.kt').existsSync(), isTrue);
  });

  test('solo los permisos necesarios', () {
    final permisos = RegExp(r'uses-permission android:name="android\.permission\.([A-Z_]+)"')
        .allMatches(manifest)
        .map((m) => m.group(1))
        .toSet();
    expect(permisos, {
      'POST_NOTIFICATIONS',
      'RECEIVE_BOOT_COMPLETED',
      'SCHEDULE_EXACT_ALARM',
      'USE_FULL_SCREEN_INTENT',
      'VIBRATE',
      'WAKE_LOCK',
    });
  });

  test('sin configuraciones que las tiendas rechazan', () {
    for (final prohibido in [
      'usesCleartextTraffic',
      'requestLegacyExternalStorage',
      'com.google.android.gms.ads',
      'FLUTTER_NOTIFICATION_CLICK',
    ]) {
      expect(manifest, isNot(contains(prohibido)), reason: prohibido);
    }
  });

  test('los receivers del plugin no se exponen a otras apps', () {
    final receivers = RegExp(r'<receiver[^>]*>').allMatches(manifest).map((m) => m.group(0)!).toList();
    expect(receivers, hasLength(2));
    expect(receivers.every((r) => r.contains('android:exported="false"')), isTrue);
  });

  test('recibe texto compartido desde otras apps', () {
    expect(
      manifest,
      matches(RegExp(
        r'action\.SEND" />\s*<category android:name="android\.intent\.category\.DEFAULT" />\s*<data android:mimeType="text/plain" />',
      )),
    );
    expect(manifest, contains('android:launchMode="singleTask"'));
  });

  test('puede usar el motor de texto a voz del teléfono (Android 11 o superior)', () {
    expect(
      manifest,
      matches(RegExp(r'<queries>[\s\S]*<action android:name="android\.intent\.action\.TTS_SERVICE" />[\s\S]*</queries>')),
    );
  });

  test('la versión de prueba se instala aparte y solo ella acepta HTTP sin cifrar', () {
    final depuracion = File('android/app/src/debug/AndroidManifest.xml').readAsStringSync();
    expect(gradle, matches(RegExp(r'debug \{[\s\S]*applicationIdSuffix = "\.prueba"')));
    expect(depuracion, contains('android:usesCleartextTraffic="true"'));
    expect(depuracion, contains('android:label="Rosario (prueba)"'));
    expect(manifest, isNot(contains('usesCleartextTraffic')));
  });

  test('la app no se queda sobre la pantalla de bloqueo por sí sola', () {
    final actividad = RegExp(r'<activity[^>]*android:name="\.MainActivity"[^>]*>').firstMatch(manifest)!.group(0)!;
    expect(actividad, isNot(contains('showWhenLocked')));
    expect(actividad, isNot(contains('turnScreenOn')));
    expect(manifest, contains('android.permission.USE_FULL_SCREEN_INTENT'));
  });

  test('MainActivity consulta la pantalla completa y solo se muestra sobre el bloqueo con una alarma', () {
    final actividad = File('android/app/src/main/kotlin/com/alejandrovaldez/santorosario/MainActivity.kt')
        .readAsStringSync();
    expect(actividad, contains('"santo_rosario/pantalla_completa"'));
    expect(actividad, contains('canUseFullScreenIntent()'));
    expect(actividad, contains('SELECT_NOTIFICATION'));
    expect(actividad, contains('isKeyguardLocked'));
    expect(actividad, contains('override fun onCreate'));
    expect(actividad, contains('override fun onNewIntent'));
    expect(actividad, matches(RegExp(r'override fun onStop\(\)[\s\S]*sobreElBloqueo\(false\)')));
    expect(actividad, contains('setShowWhenLocked(activo)'));
    expect(actividad, contains('setTurnScreenOn(activo)'));
    expect(actividad, contains('FLAG_SHOW_WHEN_LOCKED'));
  });

  test('la firma de release se lee de key.properties, que no está en git', () {
    expect(gradle, contains('rootProject.file("key.properties")'));
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(File('.gitignore').readAsStringSync(), contains('/android/key.properties'));
  });

  test('key.properties se lee y se cierra, y una clave faltante se explica', () {
    expect(gradle, contains('keystorePropertiesFile.inputStream().use { load(it) }'));
    expect(gradle, contains(r'Falta \"$nombre\" en android/key.properties'));
    expect(gradle, isNot(contains('FileInputStream(')));
  });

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
}
