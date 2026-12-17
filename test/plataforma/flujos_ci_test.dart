import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
