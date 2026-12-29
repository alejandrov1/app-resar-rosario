import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/consejos.dart';
import '../models/oracion.dart';
import '../models/voz.dart';
import '../services/biblioteca_service.dart';
import '../services/escuchar_en_voz.dart';
import '../services/preferences_service.dart';
import '../services/rezo_con_voz.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import '../widgets/boton_destructivo.dart';
import '../widgets/consejos_pantalla.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/letanias_widget.dart';
import '../widgets/selector_opciones.dart';
import '../widgets/titulo_seccion.dart';
import '../widgets/titulo_tarjeta.dart';
import 'leer_oracion_screen.dart';
import 'oracion_form_screen.dart';

enum _Filtro { todas, app, mias }

const _filtros = {_Filtro.todas: 'Todas', _Filtro.app: 'De la app', _Filtro.mias: 'Mías'};

/// Las dos formas de crear una oración desde la hoja.
enum _Origen { escribir, foto }

/// Para buscar sin importar acentos ni mayúsculas.
String _normalizar(String texto) {
  const conAcento = 'áéíóúüñ';
  const sinAcento = 'aeiouun';
  final minusculas = texto.toLowerCase();
  return String.fromCharCodes(minusculas.runes.map((c) {
    final i = conAcento.runes.toList().indexOf(c);
    return i < 0 ? c : sinAcento.runes.elementAt(i);
  }));
}

/// La biblioteca de oraciones. Con [elegir], tocar una oración la devuelve.
class MisOracionesScreen extends StatefulWidget {
  const MisOracionesScreen({super.key, this.elegir = false, this.jaculatoria = false});

  final bool elegir;

  /// Al elegir una jaculatoria, arriba se ofrecen las del Rosario tradicional.
  final bool jaculatoria;

  static Future<Oracion?> elegirOracion(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true)));

  /// Para un bloque de misterios: arriba las tres jaculatorias del Rosario tradicional y debajo toda la biblioteca.
  static Future<Oracion?> elegirJaculatoria(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true, jaculatoria: true)));

  @override
  State<MisOracionesScreen> createState() => _MisOracionesScreenState();
}

class _MisOracionesScreenState extends State<MisOracionesScreen> {
  String _busqueda = '';
  _Filtro _filtro = _Filtro.todas;

  /// Hay una oración nueva en camino: un segundo toque no abre otra hoja ni otro formulario.
  bool _creando = false;

  final _buscador = TextEditingController();
  final _focoBuscador = FocusNode();

  @override
  void dispose() {
    _focoBuscador.dispose();
    _buscador.dispose();
    super.dispose();
  }

  Future<void> _nuevaOracion() async {
    if (_creando) return;
    _creando = true;
    try {
      await _flujoNueva();
    } finally {
      _creando = false;
    }
  }

  Future<void> _flujoNueva() async {
    final navegador = Navigator.of(context);
    final origen = await showModalBottomSheet<_Origen>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Escribir'),
                onTap: () => Navigator.pop(hoja, _Origen.escribir),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Desde una foto'),
                subtitle: const Text('Toma una foto o elige una imagen'),
                onTap: () => Navigator.pop(hoja, _Origen.foto),
              ),
            ],
          ),
        ),
      ),
    );
    if (origen == null || !mounted) return;
    final Oracion? guardada;
    if (origen == _Origen.foto) {
      guardada = await LeerOracionScreen.abrir(context);
    } else {
      guardada = await OracionFormScreen.abrir(context);
    }
    if (guardada == null || !mounted || !widget.elegir) return;
    navegador.pop(guardada);
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final consulta = _normalizar(_busqueda.trim());
    final oraciones = [
      if (_filtro != _Filtro.app) ...biblioteca.oracionesPropias,
      if (_filtro != _Filtro.mias) ...biblioteca.oracionesApp,
    ].where((o) => consulta.isEmpty || _normalizar('${o.titulo} ${o.texto}').contains(consulta)).toList();
    final destacadas = [
      if (widget.jaculatoria)
        for (final id in jaculatoriasTradicionales)
          ?biblioteca.mapaOraciones[id],
    ];

    void alTocar(Oracion o) {
      if (widget.elegir) {
        Navigator.pop(context, o);
      } else {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OracionDetalleScreen(oracionId: o.id)));
      }
    }

    List<Widget> tarjetas(List<Oracion> lista) => [
          for (var i = 0; i < lista.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaOracion(oracion: lista[i], onTap: () => alTocar(lista[i])),
          ],
        ];

    final cabecera = <Widget>[
      TextField(
        controller: _buscador,
        focusNode: _focoBuscador,
        onChanged: (valor) => setState(() => _busqueda = valor),
        decoration: const InputDecoration(
          labelText: 'Buscar oración',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: AppTokens.espacioM),
      SelectorOpciones<_Filtro>(
        opciones: _filtros,
        seleccion: _filtro,
        onCambio: (filtro) => setState(() => _filtro = filtro),
      ),
    ];
    final lista = <Widget>[
      if (destacadas.isNotEmpty) ...[
        const TituloSeccion('Del Rosario tradicional'),
        ...tarjetas(destacadas),
        const SizedBox(height: AppTokens.entreTarjetas),
        const TituloSeccion('Todas las oraciones'),
      ],
      if (oraciones.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioXL),
          child: Text(
            _filtro == _Filtro.mias && consulta.isEmpty
                ? 'Todavía no tienes oraciones propias.'
                : 'No se encontraron oraciones. Prueba con otra palabra o crea una oración nueva.',
            textAlign: TextAlign.center,
            style: AppTheme.resumen(context),
          ),
        ),
      ...tarjetas(oraciones),
    ];

    final pantalla = Scaffold(
      appBar: AppBar(title: Text(widget.jaculatoria ? 'Elegir jaculatoria' : widget.elegir ? 'Elegir oración' : 'Mis oraciones')),
      floatingActionButton: AnclaConsejo(
        consejo: Consejo.oracionesCrear,
        builder: (_, usar) => FloatingActionButton.extended(
          onPressed: () {
            usar();
            _nuevaOracion();
          },
          icon: const Icon(Icons.add),
          label: const EtiquetaBoton('Crear oración'),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, restricciones) {
          final lateral = AppTokens.espacioM + margen;
          final inferior =
              MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom;
          // Fija solo si no tapa más de la mitad del alto: con letra muy grande se desplaza con la lista.
          // El alto se cuenta sin el teclado, para que abrirlo no cambie la decisión y el campo no pierda el foco.
          final altoSinTeclado = restricciones.maxHeight + MediaQuery.viewInsetsOf(context).bottom;
          final enFila = SelectorOpciones.cabeEnFila(context, _filtros.values, restricciones.maxWidth - lateral * 2);
          // La cuenta de abajo ya incluye un filtro en fila de 48.
          final extraFiltro =
              SelectorOpciones.altoOpcion(context) * (enFila ? 1 : _filtros.length) - AppTokens.botonNormal;
          final fija = MediaQuery.textScalerOf(context).scale(104) + 40 + extraFiltro <= altoSinTeclado / 2;
          if (!fija) {
            return ListView(
              padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioM, lateral, inferior),
              children: [...cabecera, const SizedBox(height: AppTokens.entreTarjetas), ...lista],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioM, lateral, AppTokens.espacioM),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cabecera),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(lateral, AppTokens.espacioS, lateral, inferior),
                  children: lista,
                ),
              ),
            ],
          );
        },
      ),
    );
    // Eligiendo una oración para una parte no se explica cómo crear otra.
    return ConsejosPantalla(consejos: [if (!widget.elegir) Consejo.oracionesCrear], child: pantalla);
  }
}

/// Una oración de la lista, con el mismo estilo de tarjeta que el constructor.
class _TarjetaOracion extends StatelessWidget {
  const _TarjetaOracion({required this.oracion, required this.onTap});

  final Oracion oracion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioXS),
        leading: Icon(
          oracion.esDeLaApp ? Icons.lock_outline : Icons.person_outline,
          color: esquema.primary,
          semanticLabel: oracion.esDeLaApp ? 'Oración de la app' : 'Oración propia',
        ),
        title: TituloTarjeta(oracion.titulo),
        subtitle: Text(oracion.texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.resumen(context)),
        onTap: onTap,
      ),
    );
  }
}

/// Una oración con sus acciones.
class OracionDetalleScreen extends StatefulWidget {
  const OracionDetalleScreen({super.key, required this.oracionId});

  final String oracionId;

  @override
  State<OracionDetalleScreen> createState() => _OracionDetalleScreenState();
}

class _OracionDetalleScreenState extends State<OracionDetalleScreen> {
  late String _id = widget.oracionId;

  /// Hay una copia o un borrado en curso: un segundo toque no lo repite.
  bool _ocupado = false;

  late final EscucharEnVoz _escucha;
  StreamSubscription<String>? _avisos;

  /// El aviso "sin voz en español" está abierto: un segundo toque no abre otro.
  bool _avisando = false;

  @override
  void initState() {
    super.initState();
    _escucha = EscucharEnVoz(
      motor: context.read<ServiciosDispositivo>().voz,
      preferencias: context.read<PreferencesService>(),
    )..addListener(_alCambiarEscucha);
    _avisos = context.read<ServiciosDispositivo>().voz.avisos.listen((texto) {
      // Con otra pantalla encima (Configuración), el aviso lo muestra ella: aquí saldría repetido.
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
    });
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _avisos?.cancel();
    // La voz calla al salir de la pantalla.
    _escucha
      ..removeListener(_alCambiarEscucha)
      ..dispose();
    super.dispose();
  }

  Future<void> _escucharOracion(Oracion o) async {
    if (_escucha.suena(o.id)) {
      await _escucha.detener();
      return;
    }
    if (_avisando) return;
    final inicio = await _escucha.escucharConLaGuardada(o.texto, clave: o.id);
    if (!mounted || inicio != InicioVoz.sinVozEnEspanol) return;
    _avisando = true;
    try {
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
      _avisando = false;
    }
  }

  Future<void> _unaVez(Future<void> Function() accion) async {
    if (_ocupado) return;
    unawaited(_escucha.detener());
    _ocupado = true;
    try {
      await accion();
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _copiar(Oracion o) async {
    final mensajero = ScaffoldMessenger.of(context);
    await context.read<ServiciosDispositivo>().compartir.copiar(titulo: o.titulo, texto: o.texto);
    if (!mounted) return;
    mensajero.showSnackBar(const SnackBar(content: Text('Oración copiada')));
  }

  Future<void> _crearMiVersion(Oracion o) => _unaVez(() async {
        final copia = await context.read<BibliotecaService>().crearMiVersion(o);
        if (mounted) setState(() => _id = copia.id);
      });

  Future<void> _eliminar(Oracion o) => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final navegador = Navigator.of(context);
        final enUso = biblioteca.rosariosQueUsan(o.id).map((r) => r.nombre).toList();
        final confirmado = await showDialog<bool>(
          context: context,
          builder: (dialogo) => AlertDialog(
            scrollable: true,
            title: const Text('Eliminar oración'),
            content: Text(enUso.isEmpty
                ? '¿Quieres eliminar "${o.titulo}"?'
                : 'También se quitará de estos rosarios: ${enUso.join(', ')}.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
              BotonDestructivo(texto: 'Eliminar', onPressed: () => Navigator.pop(dialogo, true)),
            ],
          ),
        );
        if (!mounted || !(confirmado ?? false)) return;
        await biblioteca.eliminarOracion(o.id);
        if (!mounted) return;
        navegador.pop();
      });

  @override
  Widget build(BuildContext context) {
    final oracion = context.watch<BibliotecaService>().mapaOraciones[_id];
    if (oracion == null) return const Scaffold();
    final compartir = context.read<ServiciosDispositivo>().compartir;
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);

    return Scaffold(
      appBar: AppBar(title: Text(oracion.titulo)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioL + margen,
          AppTokens.espacioM,
          AppTokens.espacioL + margen,
          AppTokens.espacioL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _BotonEscuchar(
              sonando: _escucha.suena(oracion.id),
              preparando: _escucha.suena(oracion.id) && _escucha.estado == EstadoEscucha.preparando,
              onPressed: () => _escucharOracion(oracion),
            ),
          ),
          const SizedBox(height: AppTokens.espacioM),
          if (oracion.formato == FormatoOracion.letanias)
            LetaniasWidget(texto: oracion.texto, colores: context.secciones.iniciales)
          else
            Text(oracion.texto, style: AppTheme.oracion(context)),
          const SizedBox(height: AppTokens.entreTarjetas),
          Wrap(
            spacing: AppTokens.espacioS,
            runSpacing: AppTokens.espacioS,
            children: [
              FilledButton.icon(
                onPressed: () => compartir.compartir(titulo: oracion.titulo, texto: oracion.texto),
                icon: const Icon(Icons.share_outlined),
                label: const EtiquetaBoton('Compartir'),
              ),
              OutlinedButton.icon(
                onPressed: () => _copiar(oracion),
                icon: const Icon(Icons.copy_outlined),
                label: const EtiquetaBoton('Copiar'),
              ),
              if (oracion.esDeLaApp)
                OutlinedButton.icon(
                  onPressed: () => _crearMiVersion(oracion),
                  icon: const Icon(Icons.edit_note),
                  label: const EtiquetaBoton('Crear mi versión'),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: () => _unaVez(() => OracionFormScreen.abrir(context, oracion: oracion)),
                  icon: const Icon(Icons.edit_outlined),
                  label: const EtiquetaBoton('Editar'),
                ),
                TextButton.icon(
                  onPressed: () => _eliminar(oracion),
                  icon: const Icon(Icons.delete_outline),
                  label: const EtiquetaBoton('Eliminar'),
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// "Escuchar" la oración con la voz guardada; mientras suena, "Detener".
class _BotonEscuchar extends StatelessWidget {
  const _BotonEscuchar({required this.sonando, required this.preparando, required this.onPressed});

  final bool sonando;

  /// La voz se está generando: gira un indicador en lugar del ícono.
  final bool preparando;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: preparando
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(sonando ? Icons.stop : Icons.volume_up_outlined),
      label: EtiquetaBoton(sonando ? 'Detener' : 'Escuchar'),
    );
  }
}
