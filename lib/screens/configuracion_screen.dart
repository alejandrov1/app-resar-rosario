import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';
import '../services/motor_voz.dart';
import '../services/preferences_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/titulo_seccion.dart';

/// Lo que dice "Escuchar" con cada voz.
const String muestraDeVoz = 'Dios te salve, María, llena eres de gracia.';

/// Accesibilidad, apariencia y la voz para rezar.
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
          AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
          AppTokens.espacioM,
          AppTokens.margenLateral(MediaQuery.sizeOf(context).width),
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
          const _TarjetaVoz(),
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
      mensajero.showSnackBar(const SnackBar(content: Text('Configuración restablecida')));
    }
  }
}

/// Clave de "La del teléfono" en el grupo de opciones.
const String _delTelefono = '';

String _claveDe(({String nombre, String idioma}) voz) => '${voz.nombre}|${voz.idioma}';

/// La voz para rezar: "La del teléfono" o una de las voces en español del teléfono, cada una con "Escuchar".
class _TarjetaVoz extends StatefulWidget {
  const _TarjetaVoz();

  @override
  State<_TarjetaVoz> createState() => _TarjetaVozState();
}

class _TarjetaVozState extends State<_TarjetaVoz> {
  late final MotorVoz _motor;

  /// `null` mientras se leen las voces del teléfono.
  List<VozDisponible>? _voces;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  @override
  void dispose() {
    // Si "Escuchar" seguía hablando, calla al salir de Configuración.
    unawaited(_motor.detener());
    super.dispose();
  }

  Future<void> _escuchar(VozDisponible? voz) async {
    final velocidad = context.read<PreferencesService>().velocidadVoz;
    await _motor.detener();
    await _motor.usarVoz(voz);
    await _motor.fijarVelocidad(velocidad);
    if (!mounted) return;
    unawaited(_motor.hablar(muestraDeVoz));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final voces = _voces;
    if (voces != null && voces.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
          child: Text(avisoSinVozEnEspanol, style: AppTheme.resumen(context)),
        ),
      );
    }
    final lista = voces ?? const <VozDisponible>[];
    final nombres = nombresDeVoces(lista);
    final guardada = prefs.voz;
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está en el teléfono marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !lista.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    return Card(
      margin: EdgeInsets.zero,
      child: RadioGroup<String>(
        groupValue: marcada,
        onChanged: (clave) => prefs.elegirVoz(lista.where((v) => _claveDe(v.clave) == clave).firstOrNull),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OpcionVoz(clave: _delTelefono, titulo: 'La del teléfono', onEscuchar: () => _escuchar(null)),
            for (var i = 0; i < lista.length; i++)
              _OpcionVoz(
                clave: _claveDe(lista[i].clave),
                titulo: nombres[i],
                subtitulo: regionDeVoz(lista[i].idioma),
                onEscuchar: () => _escuchar(lista[i]),
              ),
          ],
        ),
      ),
    );
  }
}

/// Una voz con su botón "Escuchar". Con letra grande, el botón baja debajo del nombre para no apretarlo.
class _OpcionVoz extends StatelessWidget {
  const _OpcionVoz({required this.clave, required this.titulo, required this.onEscuchar, this.subtitulo});

  /// Con más letra que esto, "Escuchar" va debajo del nombre.
  static const double escalaApilada = 1.5;

  final String clave;
  final String titulo;
  final String? subtitulo;
  final VoidCallback onEscuchar;

  @override
  Widget build(BuildContext context) {
    final opcion = RadioListTile<String>(
      value: clave,
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
    );
    // Todos los botones dicen "Escuchar": el lector de pantalla oye también de qué voz es.
    final escuchar = Semantics(
      label: 'Escuchar $titulo',
      button: true,
      excludeSemantics: true,
      onTap: onEscuchar,
      child: TextButton.icon(
        onPressed: onEscuchar,
        icon: const Icon(Icons.play_arrow),
        label: const EtiquetaBoton('Escuchar'),
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > escalaApilada) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          opcion,
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppTokens.espacioS, bottom: AppTokens.espacioS),
            child: escuchar,
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: opcion),
        Padding(padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS), child: escuchar),
      ],
    );
  }
}
