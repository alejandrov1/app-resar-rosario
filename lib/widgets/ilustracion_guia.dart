import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';

/// Qué dibuja cada paso de la guía.
enum Ilustracion { bienvenida, rezo, voz, rosarios, oraciones, recordatorios, letra }

/// Dibujo animado de un paso de la guía, hecho con formas e íconos en los colores del tema. Es decorativo: el lector
/// de pantalla no lo lee. Se mueve [vueltas] veces (menos de 5 segundos) y queda quieto en su postura de descanso;
/// si el teléfono pide quitar animaciones, no se mueve.
class IlustracionGuia extends StatefulWidget {
  const IlustracionGuia(this.tipo, {super.key});

  final Ilustracion tipo;

  /// Alto que ocupa en la guía. Si no cabe a lo ancho, se reduce entera.
  static const double alto = 160;

  /// 2 vueltas de 2.4 s: 4.8 s, por debajo de los 5 s después de los cuales WCAG pide poder detenerla.
  static const Duration vuelta = Duration(milliseconds: 2400);
  static const int vueltas = 2;

  @override
  State<IlustracionGuia> createState() => _IlustracionGuiaState();
}

class _IlustracionGuiaState extends State<IlustracionGuia> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion =
      AnimationController(vsync: this, duration: IlustracionGuia.vuelta * IlustracionGuia.vueltas);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animacion.value = 1; // al final, la fase es 0: la postura de descanso
    } else if (_animacion.isDismissed) {
      _animacion.forward();
    }
  }

  @override
  void dispose() {
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: IlustracionGuia.alto,
        child: FittedBox(
          child: SizedBox(
            width: 200,
            height: 160,
            child: AnimatedBuilder(
              animation: _animacion,
              // La fase va de 0 a 1 en cada vuelta; en 0 el dibujo está en reposo.
              builder: (context, _) => _dibujo(context, (_animacion.value * IlustracionGuia.vueltas) % 1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dibujo(BuildContext context, double fase) {
    final secciones = context.secciones;
    final esquema = Theme.of(context).colorScheme;
    // 0 en reposo, 1 a mitad de la vuelta.
    final ola = math.sin(math.pi * fase);
    return switch (widget.tipo) {
      // Un botón que late, como «Comenzar a Rezar».
      Ilustracion.bienvenida => Center(
          child: Transform.scale(
            scale: 1 + 0.08 * ola,
            child: _caja(150, 56, secciones.iniciales.boton,
                child: Icon(Icons.favorite_rounded, size: 32, color: secciones.iniciales.sobreBoton)),
          ),
        ),
      // La barra de avance se llena sobre una oración, con el botón para seguir.
      Ilustracion.rezo => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              children: [
                _caja(180, 10, esquema.surfaceContainerHighest),
                _caja(180 * (0.3 + 0.5 * ola), 10, secciones.iniciales.boton),
              ],
            ),
            const SizedBox(height: AppTokens.espacioM),
            for (final ancho in const [160.0, 130.0, 150.0]) ...[
              _caja(ancho, 8, esquema.outlineVariant),
              const SizedBox(height: AppTokens.espacioS),
            ],
            const SizedBox(height: AppTokens.espacioS),
            _caja(72, 32, secciones.iniciales.boton,
                child: Icon(Icons.arrow_forward_rounded, size: 20, color: secciones.iniciales.sobreBoton)),
          ],
        ),
      // Una bocina con ondas de sonido.
      Ilustracion.voz => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.volume_up_rounded, size: 64, color: secciones.iniciales.boton),
            const SizedBox(width: AppTokens.espacioM),
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: AppTokens.espacioS),
              _caja(12, 24 + 56 * math.sin(math.pi * ((fase + i / 4) % 1)), secciones.misterio.boton),
            ],
          ],
        ),
      // Dos tarjetas que cambian de lugar.
      Ilustracion.rosarios => Stack(
          children: [
            for (final (arriba, color) in [
              (16 + 72 * Curves.easeInOut.transform(ola), secciones.iniciales.boton),
              (88 - 72 * Curves.easeInOut.transform(ola), secciones.finales.boton),
            ])
              Positioned(
                left: 20,
                top: arriba,
                child: _caja(
                  160,
                  56,
                  esquema.surface,
                  radio: AppTokens.radioM,
                  borde: esquema.outline,
                  child: Row(
                    children: [
                      const SizedBox(width: AppTokens.espacioM),
                      _caja(28, 28, color),
                      const SizedBox(width: AppTokens.espacioM),
                      _caja(80, 10, esquema.outlineVariant),
                    ],
                  ),
                ),
              ),
          ],
        ),
      // Un libro de oraciones y una cámara con su destello.
      Ilustracion.oraciones => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_rounded, size: 80, color: secciones.iniciales.boton),
            const SizedBox(width: AppTokens.espacioM),
            Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: ola, child: _caja(64, 64, secciones.cuenta)),
                Icon(Icons.photo_camera_rounded, size: 44, color: secciones.misterio.boton),
              ],
            ),
          ],
        ),
      // Una campana que se mece sobre los días de la semana.
      Ilustracion.recordatorios => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.rotate(
              angle: 0.3 * math.sin(2 * math.pi * fase),
              alignment: Alignment.topCenter,
              child: Icon(Icons.notifications_active_rounded, size: 88, color: secciones.misterio.boton),
            ),
            const SizedBox(height: AppTokens.espacioS),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var dia = 0; dia < 7; dia++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _caja(16, 16, dia.isEven ? secciones.finales.boton : esquema.outlineVariant),
                  ),
              ],
            ),
          ],
        ),
      // Letras que crecen.
      Ilustracion.letra => Center(
          child: _caja(
            120,
            120,
            esquema.primaryContainer,
            child: Transform.scale(
              scale: 1 + 0.35 * ola,
              child: Icon(Icons.format_size_rounded, size: 56, color: esquema.onPrimaryContainer),
            ),
          ),
        ),
    };
  }

  /// Un rectángulo de [ancho] × [alto] con las esquinas redondas (por omisión, una píldora) y [child] al centro.
  Widget _caja(double ancho, double alto, Color color, {double radio = 999, Color? borde, Widget? child}) => SizedBox(
        width: ancho,
        height: alto,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radio),
            border: borde == null ? null : Border.all(color: borde),
          ),
          child: child == null ? null : Center(child: child),
        ),
      );
}
