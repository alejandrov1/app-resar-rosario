import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_naturales.dart';
import '../services/descarga_voces.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/tarjeta_acerca_de.dart';
import '../widgets/tarjeta_voz.dart';
import '../widgets/titulo_seccion.dart';

/// Accesibilidad, apariencia y la voz para rezar ([TarjetaVoz]).
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final porcentaje = '${(prefs.textScaleFactor * 100).round()} %';

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        // El margen centra el contenido en tabletas y el inferior respeta la barra de navegación.
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
          AppTokens.espacioM,
          AppTokens.espacioM + AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
          AppTokens.espacioM + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const TituloSeccion('Texto'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.text_fields),
                  title: const Text('Tamaño del texto'),
                  trailing: Text(porcentaje),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
                  child: Slider(
                    value: prefs.textScaleFactor,
                    min: PreferencesService.minTextScale,
                    max: PreferencesService.maxTextScale,
                    divisions: 12,
                    label: porcentaje,
                    semanticFormatterCallback: (v) => '${(v * 100).round()} por ciento',
                    onChanged: prefs.updateTextScaleFactor,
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
            ),
          ),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Apariencia'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.contrast),
                  title: const Text('Alto contraste'),
                  subtitle: const Text('Colores más marcados para leer mejor'),
                  value: prefs.useHighContrast,
                  onChanged: (_) => prefs.toggleHighContrast(),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.touch_app_outlined),
                  title: const Text('Botones grandes'),
                  subtitle: const Text('Facilita tocar los botones'),
                  value: prefs.useLargeButtons,
                  onChanged: (_) => prefs.toggleLargeButtons(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.dentroDeTarjeta,
                    AppTokens.espacioS,
                    AppTokens.dentroDeTarjeta,
                    AppTokens.dentroDeTarjeta,
                  ),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: EtiquetaBoton('Sistema'),
                        icon: Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment(value: ThemeMode.light, label: EtiquetaBoton('Claro'), icon: Icon(Icons.light_mode)),
                      ButtonSegment(value: ThemeMode.dark, label: EtiquetaBoton('Oscuro'), icon: Icon(Icons.dark_mode)),
                    ],
                    selected: {prefs.themeMode},
                    onSelectionChanged: (seleccion) => prefs.updateThemeMode(seleccion.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Voz para rezar'),
          const TarjetaVoz(),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Acerca de'),
          const TarjetaAcercaDe(),
          const SizedBox(height: AppTokens.entreTarjetas),
          // Acción secundaria, fuera de las tarjetas.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _confirmarRestablecer(context, prefs),
              icon: const Icon(Icons.restore),
              label: const EtiquetaBoton('Restablecer configuración'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarRestablecer(BuildContext context, PreferencesService prefs) async {
    final mensajero = ScaffoldMessenger.of(context);
    final descarga = context.read<DescargaVoces>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('¿Restablecer configuración?'),
        content: const Text('El tamaño del texto, el contraste, los botones, el tema y la voz vuelven a sus valores iniciales.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Restablecer')),
        ],
      ),
    );
    if (confirmado ?? false) {
      prefs.resetToDefaults();
      // Con las voces naturales en el teléfono, la voz inicial es Mujer 1.
      if (descarga.listas) prefs.elegirVoz(vozNaturalPorOmision);
      mensajero.showSnackBar(const SnackBar(persist: false, content: Text('Configuración restablecida')));
    }
  }
}
