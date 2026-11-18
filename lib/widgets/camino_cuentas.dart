import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';

/// Un tramo del camino: una cuenta unida por un hilo a la anterior y a la siguiente.
/// El dibujo es decorativo; el contenido [child] es lo que anuncia el lector de pantalla.
class TramoCamino extends StatelessWidget {
  const TramoCamino({
    super.key,
    required this.child,
    this.primero = false,
    this.ultimo = false,
    this.repite = false,
    this.hueco = false,
  });

  final Widget child;
  final bool primero;
  final bool ultimo;

  /// Las partes que se repiten llevan una cuenta en forma de rombo.
  final bool repite;

  /// Cuenta vacía, para la acción de agregar.
  final bool hueco;

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final esquema = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _PintorCamino(
        hilo: esquema.outline,
        relleno: hueco ? Colors.transparent : secciones.cuenta,
        borde: hueco ? esquema.outline : secciones.bordeCuenta,
        primero: primero,
        ultimo: ultimo,
        repite: repite,
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: AppTokens.espacioXL + AppTokens.espacioXS, bottom: AppTokens.espacioS),
        child: child,
      ),
    );
  }
}

class _PintorCamino extends CustomPainter {
  const _PintorCamino({
    required this.hilo,
    required this.relleno,
    required this.borde,
    required this.primero,
    required this.ultimo,
    required this.repite,
  });

  static const double _x = 14;
  static const double _y = 34;
  static const double _radio = 9;

  final Color hilo;
  final Color relleno;
  final Color borde;
  final bool primero;
  final bool ultimo;
  final bool repite;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = hilo
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(_x, primero ? _y : 0), Offset(_x, ultimo ? _y : size.height), linea);

    final fondo = Paint()..color = relleno;
    final contorno = Paint()
      ..color = borde
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.save();
    canvas.translate(_x, _y);
    if (repite) {
      canvas.rotate(math.pi / 4);
      final rombo = Rect.fromCircle(center: Offset.zero, radius: _radio - 1);
      canvas.drawRect(rombo, fondo);
      canvas.drawRect(rombo, contorno);
    } else {
      canvas.drawCircle(Offset.zero, _radio, fondo);
      canvas.drawCircle(Offset.zero, _radio, contorno);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorCamino old) =>
      old.hilo != hilo ||
      old.relleno != relleno ||
      old.borde != borde ||
      old.primero != primero ||
      old.ultimo != ultimo ||
      old.repite != repite;
}
