import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'etiqueta_boton.dart';

/// Selector de una opción entre pocas. Van en fila si todas caben a tamaño completo; si no, en columna, para que
/// ninguna se encoja y todas tengan la misma letra. La elegida lleva una palomita, no solo otro color.
class SelectorOpciones<T> extends StatelessWidget {
  const SelectorOpciones({
    super.key,
    required this.opciones,
    required this.seleccion,
    required this.onCambio,
    this.iconos,
  });

  /// Cada valor con su texto, en el orden en que se muestran.
  final Map<T, String> opciones;
  final T seleccion;
  final ValueChanged<T> onCambio;

  /// Ícono de cada opción, si lo lleva. En la elegida lo reemplaza la palomita.
  final Map<T, IconData>? iconos;

  static const double _lados = AppTokens.espacioS;
  static const double _icono = 18;
  static const double _bordes = 2;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final enFila = cabeEnFila(context, opciones.values, limites.maxWidth);
        final selector = SegmentedButton<T>(
          direction: enFila ? Axis.horizontal : Axis.vertical,
          // La marca se dibuja en la etiqueta: con el ícono propio de Flutter el margen es fijo (28) y no cabrían.
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            // El alto se da con el relleno: Flutter no usa el alto mínimo del tema en las opciones.
            padding: EdgeInsets.symmetric(
              horizontal: _lados,
              vertical: (altoOpcion(context) - _altoRenglon(context)) / 2,
            ),
            // En columna, el borde ovalado de fábrica recortaría las esquinas de la primera y la última.
            shape: enFila ? null : RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radioL)),
          ),
          segments: [
            for (final MapEntry(key: valor, value: texto) in opciones.entries)
              ButtonSegment(
                value: valor,
                label: _etiqueta(texto, valor == seleccion ? Icons.check : iconos?[valor]),
              ),
          ],
          selected: {seleccion},
          onSelectionChanged: (elegidas) => onCambio(elegidas.first),
        );
        // Llena el ancho disponible, igual en todas las pantallas.
        return SizedBox(width: limites.hasBoundedWidth ? limites.maxWidth : null, child: selector);
      },
    );
  }

  Widget _etiqueta(String texto, IconData? icono) {
    if (icono == null) return EtiquetaBoton(texto);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppTokens.espacioS,
      children: [Icon(icono, size: _icono), Flexible(child: EtiquetaBoton(texto))],
    );
  }

  static double _altoRenglon(BuildContext context) {
    final estilo = Theme.of(context).textTheme.labelLarge!;
    return MediaQuery.textScalerOf(context).scale(estilo.fontSize!) * estilo.height!;
  }

  /// Alto de cada opción: el de los demás botones, o más si la letra grande lo necesita.
  static double altoOpcion(BuildContext context) =>
      max(AppTheme.altoBoton(context), _altoRenglon(context) + AppTokens.espacioS * 2);

  /// Si todas las opciones caben en una fila de ese ancho sin que ninguna se encoja.
  static bool cabeEnFila(BuildContext context, Iterable<String> textos, double ancho) {
    final estilo = Theme.of(context).textTheme.labelLarge!;
    final pintor = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var mayor = 0.0;
    for (final texto in textos) {
      pintor
        ..text = TextSpan(
          text: texto,
          style: MediaQuery.boldTextOf(context) ? estilo.copyWith(fontWeight: FontWeight.bold) : estilo,
        )
        ..layout();
      if (pintor.width > mayor) mayor = pintor.width;
    }
    pintor.dispose();
    final opcion = mayor.ceilToDouble() + _icono + AppTokens.espacioS + _lados * 2 + _bordes;
    return opcion * textos.length <= ancho;
  }
}
