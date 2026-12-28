import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/seccion_colores.dart';
import 'dibujo_rosario.dart';

/// Qué parte del ícono se pinta.
enum CapaIcono {
  /// Fondo y dibujo: iPhone, tiendas y "Acerca de".
  completo,

  /// Solo el dibujo, para el ícono adaptable de Android, que recorta la forma y pone el fondo.
  frente,

  /// Solo la silueta, para los íconos con tema de Android 13.
  monocromo,
}

/// El ícono de la app: la cruz dentro de un círculo de doce cuentas. Lo exporta `tool/exportar_icono.dart`.
class PintorIcono extends CustomPainter {
  const PintorIcono(this.capa);

  final CapaIcono capa;

  static const int cuentas = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final lado = size.shortestSide;
    final centro = size.center(Offset.zero);
    if (capa == CapaIcono.completo) canvas.drawRect(Offset.zero & size, Paint()..color = ColoresIcono.fondo);

    // Radio de todo el dibujo. Android garantiza visible solo el círculo central de 66 de cada 108.
    final radio = lado * (capa == CapaIcono.completo ? .39 : .30);
    final chica = radio * .125;
    final grande = radio * .165;
    final vuelta = radio - grande;
    final claro = Paint()..color = ColoresIcono.claro;
    final dorado = Paint()..color = capa == CapaIcono.monocromo ? ColoresIcono.claro : ColoresIcono.dorado;

    canvas.drawCircle(
      centro,
      vuelta,
      Paint()
        ..color = ColoresIcono.claro
        ..style = PaintingStyle.stroke
        ..strokeWidth = radio * .045,
    );
    for (var i = 0; i < cuentas; i++) {
      final angulo = 2 * pi * i / cuentas - pi / 2;
      final esGrande = i % 3 == 0;
      canvas.drawCircle(
        centro + Offset(cos(angulo), sin(angulo)) * vuelta,
        esGrande ? grande : chica,
        esGrande ? dorado : claro,
      );
    }
    canvas.drawPath(
      cruzLatina(Rect.fromCenter(center: centro, width: radio * .74, height: radio * 1.08)),
      claro,
    );
  }

  @override
  bool shouldRepaint(PintorIcono anterior) => anterior.capa != capa;
}
