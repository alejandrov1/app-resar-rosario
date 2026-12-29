import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/consejos.dart';
import '../logic/voces_naturales.dart';
import '../services/descarga_voces.dart';
import '../services/preferences_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/boton_destructivo.dart';
import '../widgets/consejos_pantalla.dart';
import '../widgets/control_tamano_texto.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_opciones.dart';
import '../widgets/tarjeta_acerca_de.dart';
import '../widgets/tarjeta_voz.dart';
import '../widgets/titulo_seccion.dart';

/// Accesibilidad, apariencia y la voz para rezar ([TarjetaVoz]).
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();

    final pantalla = Scaffold(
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
          const Card(margin: EdgeInsets.zero, child: ControlTamanoTexto()),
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
                  child: SelectorOpciones<ThemeMode>(
                    opciones: const {ThemeMode.system: 'Sistema', ThemeMode.light: 'Claro', ThemeMode.dark: 'Oscuro'},
                    iconos: const {
                      ThemeMode.system: Icons.brightness_auto,
                      ThemeMode.light: Icons.light_mode,
                      ThemeMode.dark: Icons.dark_mode,
                    },
                    seleccion: prefs.themeMode,
                    onCambio: prefs.updateThemeMode,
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
    return ConsejosPantalla(consejos: const [Consejo.configuracionLetra], child: pantalla);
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
          BotonDestructivo(texto: 'Restablecer', onPressed: () => Navigator.pop(dialogo, true)),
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
