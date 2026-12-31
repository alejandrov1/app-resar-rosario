import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('identificador propio en todos los destinos', () {
    final proyecto = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);').allMatches(proyecto).map((m) => m.group(1)).toSet();
    expect(ids, {'com.alejandrovaldez.santorosario', 'com.alejandrovaldez.santorosario.RunnerTests'});
  });

  test('nombre visible "Santo Rosario"', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, matches(RegExp(r'<key>CFBundleDisplayName</key>\s*<string>Santo Rosario</string>')));
  });

  test('nombre del paquete e idioma español declarado', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, matches(RegExp(r'<key>CFBundleName</key>\s*<string>Santo Rosario</string>')));
    expect(plist, matches(RegExp(r'<key>CFBundleLocalizations</key>\s*<array>\s*<string>es</string>\s*</array>')));
  });

  test('muestra notificaciones con la app abierta', () {
    final delegado = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(delegado, contains('UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate'));
  });

  test('el canal de respaldo marca la carpeta de las voces', () {
    final delegado = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(delegado, contains('"santo_rosario/respaldo"'));
    expect(delegado, contains('isExcludedFromBackup = true'));
  });

  test('iOS mínimo 15.5, que exige el lector de texto', () {
    final proyecto = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final versiones = RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = ([0-9.]+);').allMatches(proyecto).map((m) => m.group(1)).toSet();
    expect(versiones, {'15.5'});
  });

  test('explica en español para qué usa la cámara y las fotos', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, matches(RegExp(r'<key>NSCameraUsageDescription</key>\s*<string>[^<]*oraci[^<]*</string>')));
    expect(plist, matches(RegExp(r'<key>NSPhotoLibraryUsageDescription</key>\s*<string>[^<]*oraci[^<]*</string>')));
  });
}
