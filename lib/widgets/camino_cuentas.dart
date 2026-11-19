import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';

/// Une dos tarjetas del constructor con un tramo de hilo y una cuenta pequeña, a la altura del asa de arrastre.
/// Es decorativo: el lector de pantalla no lo anuncia.
class EnlaceCuentas extends StatelessWidget {
  const EnlaceCuentas({super.key});

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    return ExcludeSemantics(
      child: SizedBox(
        height: AppTokens.entreTarjetas,
        width: double.infinity,
        child: CustomPaint(
          painter: _PintorEnlace(
            hilo: Theme.of(context).colorScheme.outlineVariant,
            relleno: secciones.cuenta,
            borde: secciones.bordeCuenta,
          ),
        ),
      ),
    );
  }
}

class _PintorEnlace extends CustomPainter {
  const _PintorEnlace({required this.hilo, required this.relleno, required this.borde});

  /// El centro del asa de arrastre de cada tarjeta.
  static const double _x = AppTokens.dentroDeTarjeta + AppTokens.botonNormal / 2;
  static const double _radio = 4;

  final Color hilo;
  final Color relleno;
  final Color borde;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = hilo
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(_x, 0), Offset(_x, size.height), linea);
    final centro = Offset(_x, size.height / 2);
    canvas.drawCircle(centro, _radio, Paint()..color = relleno);
    canvas.drawCircle(
      centro,
      _radio,
      Paint()
        ..color = borde
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PintorEnlace old) => old.hilo != hilo || old.relleno != relleno || old.borde != borde;
}
