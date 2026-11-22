import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';
import '../services/escuchar_en_voz.dart';
import '../services/motor_voz.dart';
import '../services/preferences_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'etiqueta_boton.dart';

/// Clave de "La del teléfono" en el grupo de opciones.
const String _delTelefono = '';

String _claveDe(({String nombre, String idioma}) voz) => '${voz.nombre}|${voz.idioma}';

/// La voz para rezar: "La del teléfono" o una de las voces en español, cada una con "Escuchar" (que se puede
/// detener), y la velocidad, la misma del rezo.
class TarjetaVoz extends StatefulWidget {
  const TarjetaVoz({super.key});

  @override
  State<TarjetaVoz> createState() => _TarjetaVozState();
}

class _TarjetaVozState extends State<TarjetaVoz> {
  late final MotorVoz _motor;
  late final EscucharEnVoz _escucha;

  /// `null` mientras se leen las voces.
  List<VozDisponible>? _voces;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    _escucha = EscucharEnVoz(motor: _motor, preferencias: context.read<PreferencesService>())
      ..addListener(_alCambiarEscucha);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Si "Escuchar" seguía hablando, calla al salir de Configuración.
    _escucha
      ..removeListener(_alCambiarEscucha)
      ..dispose();
    super.dispose();
  }

  void _escuchar(VozDisponible? voz) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    if (_escucha.suena(clave)) {
      unawaited(_escucha.detener());
    } else {
      unawaited(_escucha.escucharCon(voz, muestraDeVoz, clave: clave));
    }
  }

  Widget _opcion(VozDisponible? voz, String titulo, {String? subtitulo}) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    final suena = _escucha.suena(clave);
    return _OpcionVoz(
      clave: clave,
      titulo: titulo,
      subtitulo: subtitulo,
      sonando: suena,
      preparando: suena && _escucha.estado == EstadoEscucha.preparando,
      onEscuchar: () => _escuchar(voz),
    );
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
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !lista.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<String>(
            groupValue: marcada,
            onChanged: (clave) => prefs.elegirVoz(lista.where((v) => _claveDe(v.clave) == clave).firstOrNull),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _opcion(null, 'La del teléfono'),
                for (var i = 0; i < lista.length; i++)
                  _opcion(lista[i], nombres[i], subtitulo: regionDeVoz(lista[i].idioma)),
              ],
            ),
          ),
          _Velocidad(prefs: prefs),
        ],
      ),
    );
  }
}

/// "Velocidad": Lenta, Normal o Rápida. Es la misma preferencia del rezo.
class _Velocidad extends StatelessWidget {
  const _Velocidad({required this.prefs});

  final PreferencesService prefs;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.dentroDeTarjeta,
        AppTokens.espacioS,
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Velocidad', style: AppTheme.tituloTarjeta(context)),
          const SizedBox(height: AppTokens.espacioS),
          SegmentedButton<VelocidadVoz>(
            segments: [
              for (final velocidad in VelocidadVoz.values)
                ButtonSegment(value: velocidad, label: EtiquetaBoton(velocidad.nombre)),
            ],
            selected: {prefs.velocidadVoz},
            onSelectionChanged: (seleccion) => prefs.cambiarVelocidadVoz(seleccion.first),
          ),
        ],
      ),
    );
  }
}

/// Una voz con su botón "Escuchar", que dice "Detener" mientras suena. Con letra grande, el botón baja debajo del
/// nombre para no apretarlo.
class _OpcionVoz extends StatelessWidget {
  const _OpcionVoz({
    required this.clave,
    required this.titulo,
    required this.onEscuchar,
    this.subtitulo,
    this.sonando = false,
    this.preparando = false,
  });

  /// Con más letra que esto, "Escuchar" va debajo del nombre.
  static const double escalaApilada = 1.5;

  final String clave;
  final String titulo;
  final String? subtitulo;
  final VoidCallback onEscuchar;

  /// Suena o se prepara la muestra de esta voz: el botón dice "Detener".
  final bool sonando;

  /// La voz se está generando: gira un indicador en lugar del ícono.
  final bool preparando;

  @override
  Widget build(BuildContext context) {
    final opcion = RadioListTile<String>(
      value: clave,
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
    );
    final accion = sonando ? 'Detener' : 'Escuchar';
    // El lector de pantalla oye también de qué voz es.
    final escuchar = Semantics(
      label: '$accion $titulo',
      button: true,
      excludeSemantics: true,
      onTap: onEscuchar,
      child: TextButton.icon(
        onPressed: onEscuchar,
        icon: preparando
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(sonando ? Icons.stop : Icons.play_arrow),
        label: EtiquetaBoton(accion),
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
