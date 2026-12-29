import 'dart:io';

import 'package:flutter/services.dart';

/// Carga Roboto. La letra de las pruebas es casi el doble de ancha que la real: con ella no se puede saber qué cabe en
/// un teléfono.
Future<void> cargarRoboto() async {
  final carpeta = Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  final cargador = FontLoader('Roboto');
  for (final archivo in carpeta.listSync().whereType<File>()) {
    if (RegExp(r'roboto-(regular|medium)\.ttf$', caseSensitive: false).hasMatch(archivo.path)) {
      cargador.addFont(archivo.readAsBytes().then((bytes) => ByteData.sublistView(bytes)));
    }
  }
  await cargador.load();
}
