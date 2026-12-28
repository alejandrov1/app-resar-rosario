import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/voces_naturales.dart';
import '../logic/voces_telefono.dart';
import '../models/voz.dart';
import '../screens/licencia_voces_screen.dart';
import '../services/descarga_voces.dart';
import '../services/escuchar_en_voz.dart';
import '../services/motor_voz.dart';
import '../services/preferences_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'boton_destructivo.dart';
import 'etiqueta_boton.dart';

/// Clave de "La del teléfono" en el grupo de opciones.
const String _delTelefono = '';

/// La letra chica y discreta de las notas de la tarjeta.
TextStyle? _estiloDeNota(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

String _claveDe(({String nombre, String idioma}) voz) => '${voz.nombre}|${voz.idioma}';

/// La voz para rezar: las voces naturales (o su descarga), las del teléfono (plegadas si ya están las naturales),
/// cada una con "Escuchar" que se puede detener, y la velocidad, la misma del rezo.
class TarjetaVoz extends StatefulWidget {
  const TarjetaVoz({super.key});

  @override
  State<TarjetaVoz> createState() => _TarjetaVozState();
}

class _TarjetaVozState extends State<TarjetaVoz> {
  late final MotorVoz _motor;
  late final DescargaVoces _descarga;
  late final EscucharEnVoz _escucha;
  StreamSubscription<void>? _terminadas;
  StreamSubscription<String>? _avisos;
  late bool _listasAntes;

  /// `null` mientras se leen las voces.
  List<VozDisponible>? _voces;

  /// Hay un diálogo abierto (descargar o borrar): un segundo toque no abre otro.
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    _descarga = context.read<DescargaVoces>();
    _listasAntes = _descarga.listas;
    _descarga.addListener(_alCambiarDescarga);
    _terminadas = _descarga.terminadas.listen(
      (_) => _mostrar('Listo. Ahora reza con la voz ${nombreDeVozNatural(vozNaturalPorOmision)}. '
          'Toca otra voz para cambiarla.'),
    );
    _avisos = _motor.avisos.listen(_mostrar);
    _escucha = EscucharEnVoz(motor: _motor, preferencias: context.read<PreferencesService>())
      ..addListener(_alCambiarEscucha);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  /// Al quedar listas o al borrarse, la lista de voces cambia.
  void _alCambiarDescarga() {
    final listas = _descarga.listas;
    if (listas == _listasAntes) return;
    _listasAntes = listas;
    unawaited(_cargar());
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  void _mostrar(String texto) {
    // Con otra pantalla encima, la que se ve muestra el aviso: aquí saldría repetido.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
  }

  @override
  void dispose() {
    _descarga.removeListener(_alCambiarDescarga);
    _terminadas?.cancel();
    _avisos?.cancel();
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

  Future<void> _descargar() async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final total = megabytes(_descarga.bytesTotales);
      var leyendoLicencia = false;
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('Descargar voces con IA'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Se descargarán $total MB. Mejor con Wi-Fi, para no gastar tus datos. Después funcionan sin internet.',
              ),
              const SizedBox(height: AppTokens.espacioS),
              const Text(
                'Al descargarlas aceptas su licencia de uso, que prohíbe usarlas para engañar, suplantar a otras '
                'personas o causar daño.',
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () async {
                    if (leyendoLicencia) return;
                    leyendoLicencia = true;
                    try {
                      await LicenciaVocesScreen.abrir(dialogo);
                    } finally {
                      leyendoLicencia = false;
                    }
                  },
                  child: const EtiquetaBoton('Leer la licencia'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Descargar')),
          ],
        ),
      );
      if (!mounted || !(confirmado ?? false)) return;
      unawaited(_descarga.descargar());
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _borrar() async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final prefs = context.read<PreferencesService>();
      final total = megabytes(_descarga.bytesTotales);
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('¿Borrar las voces con IA?'),
          content: Text('Se liberarán $total MB. Podrás descargarlas otra vez.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
            BotonDestructivo(texto: 'Borrar', onPressed: () => Navigator.pop(dialogo, true)),
          ],
        ),
      );
      if (!mounted || !(confirmado ?? false)) return;
      await _escucha.detener();
      await _motor.soltar();
      if (esVozNatural(prefs.voz)) prefs.elegirVoz(null);
      await _descarga.borrar();
    } finally {
      _ocupado = false;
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

  /// "La del teléfono" y las voces en español del teléfono; si no hay ninguna, el aviso.
  List<Widget> _vocesDelTelefono(BuildContext context, List<VozDisponible> delTelefono) {
    if (_voces != null && delTelefono.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioS),
          child: Text(avisoSinVozEnEspanol, style: AppTheme.resumen(context)),
        ),
      ];
    }
    final nombres = nombresDeVoces(delTelefono);
    return [
      _opcion(null, 'La del teléfono'),
      for (var i = 0; i < delTelefono.length; i++)
        _opcion(delTelefono[i], nombres[i], subtitulo: regionDeVoz(delTelefono[i].idioma)),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.dentroDeTarjeta,
          AppTokens.espacioS,
          AppTokens.dentroDeTarjeta,
          AppTokens.espacioS,
        ),
        child: Semantics(
          container: true,
          child: Text('Vienen instaladas en tu teléfono.', style: _estiloDeNota(context)),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final descarga = context.watch<DescargaVoces>();
    final voces = _voces;
    final lista = voces ?? const <VozDisponible>[];
    // Con las voces descargadas, las naturales se muestran de inmediato: leer las del teléfono puede tardar y no debe
    // hacer parpadear el bloque de descarga.
    final conNaturales = descarga.listas;
    final naturales = conNaturales ? vocesNaturales : [for (final voz in lista) if (voz.natural) voz];
    final delTelefono = [for (final voz in lista) if (!voz.natural) voz];
    final todas = [...naturales, ...delTelefono];
    final guardada = prefs.voz;
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !todas.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    final nota = _estiloDeNota(context);
    return Card(
      margin: EdgeInsets.zero,
      child: RadioGroup<String>(
        groupValue: marcada,
        onChanged: (clave) => prefs.elegirVoz(todas.where((v) => _claveDe(v.clave) == clave).firstOrNull),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (conNaturales) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppTokens.dentroDeTarjeta,
                  AppTokens.dentroDeTarjeta,
                  AppTokens.dentroDeTarjeta,
                  AppTokens.espacioS,
                ),
                child: _TituloVocesConIA(),
              ),
              for (final voz in naturales) _opcion(voz, nombreDeVozNatural(voz)),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.dentroDeTarjeta,
                  AppTokens.espacioS,
                  AppTokens.dentroDeTarjeta,
                  0,
                ),
                child: Semantics(container: true, child: Text('Creadas con inteligencia artificial.', style: nota)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _borrar,
                    icon: const Icon(Icons.delete_outline),
                    label: const EtiquetaBoton('Borrar voces con IA'),
                  ),
                ),
              ),
              if (delTelefono.isNotEmpty)
                ExpansionTile(
                  title: Text('Ver voces del teléfono (${delTelefono.length + 1})'),
                  initiallyExpanded: !esVozNatural(guardada),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _vocesDelTelefono(context, delTelefono),
                ),
            ] else ...[
              _BloqueDescarga(descarga: descarga, onDescargar: _descargar),
              const _Encabezado('Voces del teléfono'),
              ..._vocesDelTelefono(context, delTelefono),
            ],
            _Velocidad(prefs: prefs),
          ],
        ),
      ),
    );
  }
}

/// El título de una sección de la tarjeta.
class _Encabezado extends StatelessWidget {
  const _Encabezado(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
        AppTokens.espacioS,
      ),
      child: Semantics(header: true, child: Text(texto, style: AppTheme.tituloTarjeta(context))),
    );
  }
}

/// "Voces con IA" con un ícono de destellos que crece con la letra. El lector de pantalla dice "Voces con inteligencia
/// artificial" y no lee el ícono.
class _TituloVocesConIA extends StatelessWidget {
  const _TituloVocesConIA();

  @override
  Widget build(BuildContext context) {
    final estilo = AppTheme.tituloTarjeta(context);
    final renglon = MediaQuery.textScalerOf(context).scale(estilo.fontSize!) * estilo.height!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Del alto de un renglón: si el título ocupa dos, el ícono queda junto al primero.
        SizedBox(
          height: renglon,
          child: Icon(
            Icons.auto_awesome,
            size: estilo.fontSize,
            applyTextScaling: true,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: AppTokens.espacioS),
        Expanded(
          child: Semantics(
            header: true,
            child: Text('Voces con IA', semanticsLabel: 'Voces con inteligencia artificial', style: estilo),
          ),
        ),
      ],
    );
  }
}

/// Antes de tener las voces naturales: qué son, cuánto pesan y el botón para bajarlas; mientras bajan, el progreso;
/// si falla, por qué y "Reintentar".
class _BloqueDescarga extends StatelessWidget {
  const _BloqueDescarga({required this.descarga, required this.onDescargar});

  final DescargaVoces descarga;
  final VoidCallback onDescargar;

  @override
  Widget build(BuildContext context) {
    final total = megabytes(descarga.bytesTotales);
    final error = descarga.error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTokens.dentroDeTarjeta, AppTokens.dentroDeTarjeta, AppTokens.dentroDeTarjeta, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TituloVocesConIA(),
          const SizedBox(height: AppTokens.espacioS),
          Text(
            'Creadas con inteligencia artificial, suenan más naturales. '
            'Se descargan una vez ($total MB) y funcionan sin internet.',
            style: AppTheme.resumen(context),
          ),
          const SizedBox(height: AppTokens.espacioM),
          if (descarga.estado == EstadoDescarga.descargando) ...[
            LinearProgressIndicator(
              value: descarga.bytesTotales == 0 ? null : descarga.bytesListos / descarga.bytesTotales,
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('Descargando: ${megabytes(descarga.bytesListos)} de $total MB'),
            TextButton.icon(
              onPressed: descarga.cancelar,
              icon: const Icon(Icons.close),
              label: const EtiquetaBoton('Cancelar descarga'),
            ),
          ] else if (descarga.estado == EstadoDescarga.error && error != null) ...[
            Text(
              mensajeDeErrorDeDescarga(error),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: AppTokens.espacioS),
            FilledButton.tonalIcon(
              onPressed: () => unawaited(descarga.descargar()),
              icon: const Icon(Icons.refresh),
              label: const EtiquetaBoton('Reintentar'),
            ),
          ] else
            FilledButton.tonalIcon(
              onPressed: onDescargar,
              icon: const Icon(Icons.download_outlined),
              label: const EtiquetaBoton('Descargar voces con IA'),
            ),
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
          Semantics(header: true, child: Text('Velocidad', style: AppTheme.tituloTarjeta(context))),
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
