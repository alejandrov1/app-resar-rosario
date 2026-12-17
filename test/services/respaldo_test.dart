import 'dart:io';

import 'package:app_resar_rosario/services/respaldo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel('santo_rosario/respaldo');
  final mensajero = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final carpeta = Directory('voces/supertonic-3-int8');
  late List<MethodCall> llamadas;

  setUp(() {
    llamadas = [];
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    mensajero.setMockMethodCallHandler(canal, null);
  });

  test('en iPhone pide excluir la carpeta del respaldo', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      llamadas.add(llamada);
      return null;
    });
    await RespaldoDelSistema().excluir(carpeta);
    expect(llamadas, hasLength(1));
    expect(llamadas.single.method, 'excluirDelRespaldo');
    expect(llamadas.single.arguments, {'ruta': carpeta.path});
  });

  test('en Android no llama al canal', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      llamadas.add(llamada);
      return null;
    });
    await RespaldoDelSistema().excluir(carpeta);
    expect(llamadas, isEmpty);
  });

  test('si el canal falla, no lanza', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      throw PlatformException(code: 'respaldo', message: 'falló');
    });
    await RespaldoDelSistema().excluir(carpeta);
  });

  test('sin el canal registrado, no lanza', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    mensajero.setMockMethodCallHandler(canal, null);
    await RespaldoDelSistema().excluir(carpeta);
  });
}
