// Exporta el ícono de la app a PNG. Necesita el motor gráfico de Flutter, por eso se ejecuta como prueba:
//
//   flutter test tool/exportar_icono.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_resar_rosario/widgets/dibujo_icono.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _exportar(CapaIcono capa, int lado, String ruta) async {
  final grabadora = ui.PictureRecorder();
  PintorIcono(capa).paint(Canvas(grabadora), Size.square(lado.toDouble()));
  final imagen = await grabadora.endRecording().toImage(lado, lado);
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  File(ruta).writeAsBytesSync(datos!.buffer.asUint8List());
}

void main() {
  test('exporta el ícono', () async {
    await _exportar(CapaIcono.completo, 1024, 'tool/icono/completo.png');
    await _exportar(CapaIcono.frente, 1024, 'tool/icono/frente.png');
    await _exportar(CapaIcono.monocromo, 1024, 'tool/icono/monocromo.png');
    await _exportar(CapaIcono.completo, 512, 'android/app/src/main/ic_launcher-playstore.png');
    await _exportar(CapaIcono.completo, 192, 'assets/icons/icono-rosario.png');
  });
}
