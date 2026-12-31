import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Título de tarjeta que escribe el usuario: con letra muy grande reduce su escala lo justo para que la palabra
/// más larga no se parta a la mitad.
class TituloTarjeta extends StatelessWidget {
  const TituloTarjeta(this.texto, {this.semanticsLabel, super.key});

  final String texto;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final estilo = AppTheme.tituloTarjeta(context);
    final escalador = MediaQuery.textScalerOf(context);
    final direccion = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, restricciones) {
        var escalaFinal = escalador;
        final ancho = restricciones.maxWidth;
        final tamano = estilo.fontSize!;
        final escala = escalador.scale(tamano) / tamano;
        if (ancho.isFinite && escala > 1) {
          var masAncha = 0.0;
          for (final palabra in texto.split(RegExp(r'\s+'))) {
            if (palabra.isEmpty) continue;
            final medida = TextPainter(
              text: TextSpan(text: palabra, style: estilo),
              textDirection: direccion,
              textScaler: escalador,
            )..layout();
            if (medida.width > masAncha) masAncha = medida.width;
            medida.dispose();
          }
          if (masAncha > ancho) {
            // Un poco menos de lo justo, para absorber el redondeo al medir.
            final reducida = escala * ancho / masAncha - 0.01;
            escalaFinal = TextScaler.linear(reducida < 1 ? 1 : reducida);
          }
        }
        return Text(texto, style: estilo, textScaler: escalaFinal, semanticsLabel: semanticsLabel);
      },
    );
  }
}
