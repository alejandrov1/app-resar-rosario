import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/consejos.dart';
import '../logic/rosario_session.dart';
import '../logic/voces_naturales.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import '../models/voz.dart';
import '../services/descarga_voces.dart';
import '../services/preferences_service.dart';
import '../services/rezo_con_voz.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import '../widgets/barra_rezo.dart';
import '../widgets/consejos_pantalla.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/letanias_widget.dart';
import '../widgets/paso_oracion_layout.dart';
import '../widgets/rosary_beads_widget.dart';
import 'configuracion_screen.dart';

/// Pantalla única para todo el recorrido del rosario.
class RezoScreen extends StatefulWidget {
  const RezoScreen({super.key});

  @override
  State<RezoScreen> createState() => _RezoScreenState();
}

class _RezoScreenState extends State<RezoScreen> {
  StreamSubscription<void>? _fallos;
  StreamSubscription<String>? _avisos;

  /// Evita abrir dos veces el aviso o el diálogo de la velocidad.
  bool _ocupado = false;

  late final RezoConVoz _voz = context.read<RezoConVoz>();
  bool _vozActiva = false;

  /// Encima de los controles de la voz va el consejo que los explica.
  bool _consejoVoz = false;

  /// El paso en el que salió: solo ahí lo anuncia el lector de pantalla.
  int? _pasoInicialVoz;

  /// El paso en el que se cerró: ahí ya no sale otro al detener la voz.
  int? _pasoDelConsejoVoz;

  @override
  void initState() {
    super.initState();
    _vozActiva = _voz.activa;
    _voz.addListener(_alCambiarVoz);
    _fallos = _voz.fallos.listen((_) => _avisarFallo());
    _avisos = context.read<ServiciosDispositivo>().voz.avisos.listen(_mostrarAviso);
  }

  @override
  void dispose() {
    _voz.removeListener(_alCambiarVoz);
    _fallos?.cancel();
    _avisos?.cancel();
    super.dispose();
  }

  /// Al empezar la voz sale el consejo de sus controles, si no se ha visto; al terminar, se va.
  void _alCambiarVoz() {
    if (_voz.activa == _vozActiva) return;
    _vozActiva = _voz.activa;
    // Si el motor falló, quizá nadie alcanzó a leerlo: volverá a salir.
    if (!_vozActiva) return _cerrarConsejoVoz(visto: !_voz.fallo);
    final prefs = context.read<PreferencesService>();
    if (!prefs.guiaVista || prefs.consejosVistos.contains(Consejo.vozControles)) return;
    setState(() {
      _consejoVoz = true;
      _pasoInicialVoz = context.read<RosarioSession>().indice;
    });
  }

  void _cerrarConsejoVoz({bool visto = true}) {
    if (!_consejoVoz) return;
    setState(() {
      _consejoVoz = false;
      _pasoDelConsejoVoz = context.read<RosarioSession>().indice;
    });
    if (visto) context.read<PreferencesService>().marcarConsejoVisto(Consejo.vozControles);
  }

  void _avisarFallo() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(persist: false, content: Text('La voz se detuvo. Toca la bocina para seguir.')),
    );
  }

  void _mostrarAviso(String texto) {
    // Con Configuración encima, el aviso lo muestra esa pantalla: aquí saldría repetido.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
  }

  /// La primera vez que se toca la bocina, si las voces naturales no están ni se están descargando, las ofrece.
  /// Devuelve verdadero solo si la persona eligió "Rezar ahora".
  Future<bool> _ofrecerVocesNaturales() async {
    final prefs = context.read<PreferencesService>();
    final descarga = context.read<DescargaVoces>();
    if (prefs.avisoVocesNaturalesVisto || descarga.listas || descarga.estado == EstadoDescarga.descargando) return true;
    final rezarAhora = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('Voces con IA'),
        content: Text(
          'Hay voces creadas con inteligencia artificial que suenan más naturales. '
          'Puedes descargarlas en Configuración (${megabytes(bytesDelModelo)} MB, mejor con Wi-Fi).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Ir a Configuración')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Rezar ahora')),
        ],
      ),
    );
    prefs.marcarAvisoVocesNaturales();
    if (!mounted) return false;
    if (rezarAhora == false) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfiguracionScreen()));
      return false;
    }
    return rezarAhora ?? false;
  }

  Future<void> _rezarConVoz(RezoConVoz voz) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      if (!await _ofrecerVocesNaturales() || !mounted) return;
      final inicio = await voz.empezar();
      if (!mounted || inicio != InicioVoz.sinVozEnEspanol) return;
      await showDialog<void>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          content: const Text(avisoSinVozEnEspanol),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Entendido')),
          ],
        ),
      );
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _elegirVelocidad(RezoConVoz voz) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final elegida = await showDialog<VelocidadVoz>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('Velocidad de la voz'),
          content: RadioGroup<VelocidadVoz>(
            groupValue: voz.velocidad,
            onChanged: (valor) => Navigator.pop(dialogo, valor),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final velocidad in VelocidadVoz.values)
                  RadioListTile<VelocidadVoz>(value: velocidad, title: Text(velocidad.nombre)),
                const SizedBox(height: AppTokens.espacioS),
                Text(
                  esVozNatural(context.read<PreferencesService>().voz)
                      ? 'El cambio se oye al instante.'
                      : 'El cambio se oye en unos segundos.',
                  style: AppTheme.resumen(dialogo),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Cancelar')),
          ],
        ),
      );
      if (!mounted || elegida == null) return;
      await voz.cambiarVelocidad(elegida);
    } finally {
      _ocupado = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<RosarioSession>();
    final voz = context.watch<RezoConVoz>();
    // Durante la transición de salida la sesión ya volvió al inicio.
    if (sesion.enInicio) return const Scaffold();

    final paso = sesion.pasoActual;
    final colores = context.coloresDe(paso.seccion);
    final enPausa = voz.estado == EstadoVoz.enPausa;

    // Solo los cambios de paso de la persona cierran el consejo de la voz: cuando la voz avanza sola, sigue ahí.
    void anterior() {
      _cerrarConsejoVoz();
      sesion.anterior();
    }

    final sinConsejo = voz.activa || sesion.indice == _pasoDelConsejoVoz;
    final paraEstePaso = sinConsejo ? null : consejoDelPaso(sesion.indice, esUltimo: sesion.esUltimo);
    final layout = PasoOracionLayout(
      colores: colores,
      barra: BarraRezo(
        paso: paso,
        tipo: sesion.tipoMisterio,
        progreso: sesion.progreso,
        colores: colores,
        onSalir: sesion.reiniciar,
        onRezarConVoz: voz.activa ? null : () => _rezarConVoz(voz),
      ),
      cuerpo: _Cuerpo(paso: paso, sesion: sesion, colores: colores),
      claveCuerpo: ValueKey(sesion.indice),
      onAnterior: sesion.indice > 0 ? anterior : null,
      onSiguiente: () {
        _cerrarConsejoVoz();
        HapticFeedback.selectionClick();
        sesion.siguiente();
      },
      textoSiguiente: sesion.esUltimo ? 'Terminar Rosario' : 'Continuar',
      voz: voz.activa
          ? ControlesVoz(
              enPausa: enPausa,
              velocidad: voz.velocidad.nombre,
              onPausarOReanudar: enPausa ? voz.reanudar : voz.pausar,
              onVelocidad: () {
                _cerrarConsejoVoz();
                _elegirVelocidad(voz);
              },
              onDetener: voz.detener,
              preparando: voz.preparandoVoz,
              onConsejoEntendido: _consejoVoz ? _cerrarConsejoVoz : null,
              anunciarConsejo: sesion.indice == _pasoInicialVoz,
            )
          : null,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) anterior();
      },
      child: ConsejosPantalla(consejos: [?paraEstePaso], visita: sesion.indice, child: layout),
    );
  }
}

/// Título del anuncio: "2.º Misterio Luminoso" o "Meditación 2".
String tituloAnuncio(PasoRosario paso, TipoMisterio tipo) {
  final numero = paso.misterio! + 1;
  return switch (paso.fuente) {
    MisteriosDelDia() => '$numero.º Misterio ${tipo.singular}',
    GrupoMisterios(tipo: final grupo) => '$numero.º Misterio ${grupo.singular}',
    _ => 'Meditación $numero',
  };
}

/// Título de la oración del paso; durante la decena lleva el número: "Ave María · 3 de 10" (espacios duros).
String tituloOracion(PasoRosario paso) => paso.repeticion == null
    ? paso.oracion.title
    : '${paso.oracion.title} · ${paso.repeticion! + 1}\u00A0de\u00A0${paso.oracion.count}';

class _Cuerpo extends StatelessWidget {
  const _Cuerpo({required this.paso, required this.sesion, required this.colores});

  final PasoRosario paso;
  final RosarioSession sesion;
  final SeccionColores colores;

  @override
  Widget build(BuildContext context) {
    final titulo = AppTheme.tituloTarjeta(context);

    if (paso.esAnuncioDeMisterio) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTokens.espacioS),
          Icon(Icons.auto_awesome, size: 32, color: colores.acento),
          const SizedBox(height: AppTokens.espacioM),
          Text(
            tituloAnuncio(paso, sesion.tipoMisterio),
            textAlign: TextAlign.center,
            style: titulo.copyWith(color: colores.acento),
          ),
          const SizedBox(height: AppTokens.espacioL),
          Text(
            sesion.tituloMisterioActual,
            textAlign: TextAlign.center,
            style: AppTheme.oracion(context).copyWith(fontSize: 22),
          ),
          const SizedBox(height: AppTokens.espacioL),
          Text(
            paso.fuente is MeditacionesPropias ? 'Dedica un momento a meditar.' : 'Medita en este misterio.',
            textAlign: TextAlign.center,
            style: AppTheme.resumen(context).copyWith(fontStyle: FontStyle.italic),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (paso.meditacion != null) ...[
          _RecordatorioMisterio(nombre: sesion.tituloMisterioActual, colores: colores),
          const SizedBox(height: AppTokens.espacioM),
        ],
        Text(tituloOracion(paso), style: titulo),
        if (paso.repeticion != null && paso.oracion.count! <= 20) ...[
          const SizedBox(height: AppTokens.espacioM),
          RosaryBeadsWidget(current: paso.repeticion!, total: paso.oracion.count!),
        ],
        const SizedBox(height: AppTokens.espacioM),
        if (paso.oracion.type == 'letanias')
          LetaniasWidget(texto: paso.oracion.text, colores: colores)
        else
          Text(paso.oracion.text, style: AppTheme.oracion(context)),
      ],
    );
  }
}

/// Línea pequeña con el misterio que se está meditando.
class _RecordatorioMisterio extends StatelessWidget {
  const _RecordatorioMisterio({required this.nombre, required this.colores});

  final String nombre;
  final SeccionColores colores;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.auto_awesome, size: 18, color: colores.acento),
        const SizedBox(width: AppTokens.espacioS),
        Expanded(
          child: Text(nombre, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colores.acento)),
        ),
      ],
    );
  }
}
