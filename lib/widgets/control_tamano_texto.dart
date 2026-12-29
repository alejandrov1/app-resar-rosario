import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/consejos.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'consejos_pantalla.dart';

/// El tamaño del texto de la app: el porcentaje, el deslizador y una vista previa, para ir dentro de una tarjeta.
/// Lo usan Configuración y la bienvenida, con la misma preferencia: al moverlo, toda la app cambia.
class ControlTamanoTexto extends StatelessWidget {
  const ControlTamanoTexto({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final porcentaje = '${(prefs.textScaleFactor * 100).round()} %';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.text_fields),
          title: const Text('Tamaño del texto'),
          trailing: Text(porcentaje),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
          child: AnclaConsejo(
            consejo: Consejo.configuracionLetra,
            // Con su vista previa, para no taparla si hay lugar.
            conjunto: context,
            builder: (_, usar) => Slider(
              value: prefs.textScaleFactor,
              min: PreferencesService.minTextScale,
              max: PreferencesService.maxTextScale,
              divisions: 12,
              label: porcentaje,
              semanticFormatterCallback: (v) => '${(v * 100).round()} por ciento',
              onChanged: (valor) {
                usar();
                prefs.updateTextScaleFactor(valor);
              },
            ),
          ),
        ),
        // La vista previa va directo sobre la tarjeta, sin otra tarjeta dentro.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.dentroDeTarjeta,
            0,
            AppTokens.dentroDeTarjeta,
            AppTokens.dentroDeTarjeta,
          ),
          child: Text('Padre nuestro, que estás en el cielo…', style: AppTheme.oracion(context)),
        ),
      ],
    );
  }
}
