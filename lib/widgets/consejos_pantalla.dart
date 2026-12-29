import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../logic/consejos.dart';
import '../logic/lugar_consejo.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import 'etiqueta_boton.dart';

/// Avisa cuando una pantalla se abre encima de otra o se cierra. Los diálogos, las hojas y los menús no cuentan: no son
/// otra visita. Va en el `navigatorObservers` de la app.
final RouteObserver<PageRoute<dynamic>> observadorPantallas = RouteObserver<PageRoute<dynamic>>();

/// Dónde va el consejo: el control que señala, el hueco libre, de qué lado y si cabe con punta.
typedef _Lugar = ({Rect objetivo, Rect hueco, bool abajo, bool conPunta, double ancho});

/// Una pantalla con consejos: muestra, uno por visita, el primero de [consejos] que no se ha visto y cuyo control está
/// a la vista. No bloquea nada: lo que está fuera del globo se toca como siempre.
///
/// El control se marca con [AnclaConsejo], y lo que nunca se puede tapar, con [EvitarConsejo]. El consejo queda visto
/// en cuanto aparece, así que cualquier forma de cerrarlo (también que el teléfono cierre la app) cuenta igual.
class ConsejosPantalla extends StatefulWidget {
  const ConsejosPantalla({
    super.key,
    required this.consejos,
    required this.child,
    this.visita,
    this.activo = true,
    this.escondido = false,
  });

  /// Los de esta pantalla, en el orden en que deben salir.
  final List<Consejo> consejos;
  final Widget child;

  /// Cuando cambia empieza otra visita (en el rezo, el paso).
  final Object? visita;

  /// Falso mientras la pantalla se va: el consejo se cierra.
  final bool activo;

  /// Verdadero con el menú abierto: el consejo se esconde y vuelve al cerrarlo.
  final bool escondido;

  @override
  State<ConsejosPantalla> createState() => _ConsejosPantallaState();
}

class _ConsejosPantallaState extends State<ConsejosPantalla> with TickerProviderStateMixin implements RouteAware {
  /// Antes de aparecer espera un momento: si la persona sigue de largo, el consejo no se gasta.
  /// Dura lo mismo aunque el teléfono quite las animaciones: no es una, es tiempo para pasar de largo.
  late final AnimationController _espera = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_alEsperar);
  late final AnimationController _aparecer =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 200));

  final Map<Consejo, _AnclaConsejoState> _anclas = {};
  final Set<_EvitarConsejoState> _evitar = {};

  PreferencesService? _prefs;
  bool _habiaVistos = false;
  ModalRoute<Object?>? _ruta;

  /// En esta visita ya salió uno.
  bool _usada = false;
  Consejo? _enEspera;
  Consejo? _actual;

  /// `null` si el actual no se puede mostrar ahora (hay un diálogo encima o su control no se ve).
  _Lugar? _lugar;
  bool _vigilando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prefs = _prefs = Provider.of<PreferencesService>(context);
    final hayVistos = prefs.consejosVistos.isNotEmpty;
    // "Volver a ver los consejos": empiezan otra vez desde aquí.
    if (_habiaVistos && !hayVistos) _nuevaVisita();
    _habiaVistos = hayVistos;

    final ruta = ModalRoute.of(context);
    if (ruta != _ruta) {
      observadorPantallas.unsubscribe(this);
      _ruta = ruta;
      if (ruta is PageRoute<dynamic>) observadorPantallas.subscribe(this, ruta);
    }
    _vigilar();
  }

  @override
  void didUpdateWidget(ConsejosPantalla anterior) {
    super.didUpdateWidget(anterior);
    if (widget.visita != anterior.visita) {
      _nuevaVisita();
    } else if (!widget.activo || !widget.consejos.contains(_actual)) {
      _actual = null;
    }
    _vigilar();
  }

  @override
  void dispose() {
    observadorPantallas.unsubscribe(this);
    _espera.dispose();
    _aparecer.dispose();
    super.dispose();
  }

  void _nuevaVisita() {
    _usada = false;
    _enEspera = null;
    _actual = null;
    _espera.reset();
  }

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() => setState(() => _actual = null);

  @override
  void didPopNext() {
    setState(_nuevaVisita);
    _vigilar();
  }

  /// Cierra [consejo] si es el que está abierto. Si estaba por salir ya no hace falta: la persona lo acaba de usar.
  void _usar(Consejo consejo) {
    if (_actual == consejo) {
      setState(() => _actual = null);
    } else if (_enEspera == consejo) {
      _espera.reset();
      _enEspera = null;
      _usada = true;
      _prefs!.marcarConsejoVisto(consejo);
    }
  }

  bool get _sePuede => widget.activo && !widget.escondido && (_ruta?.isCurrent ?? true);

  Consejo? get _toca => _usada || !_sePuede
      ? null
      : consejoQueToca(
          candidatos: widget.consejos,
          vistos: _prefs!.consejosVistos,
          guiaVista: _prefs!.guiaVista,
          aLaVista: (consejo) => _medir(consejo) != null,
        );

  /// Mientras haya un consejo abierto o alguno por salir, revisa después de cada cuadro: así sigue a su control al
  /// deslizar, girar o cambiar la letra. No pide cuadros: con la pantalla quieta no trabaja.
  void _vigilar() {
    if (_vigilando) return;
    _vigilando = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vigilando = false;
      if (!mounted) return;
      _revisar();
      final porSalir = !_usada && widget.consejos.any((c) => !_prefs!.consejosVistos.contains(c));
      if (_actual != null || porSalir) _vigilar();
    });
  }

  void _revisar() {
    final actual = _actual;
    if (actual != null) {
      final lugar = _sePuede ? _medir(actual) : null;
      if (lugar != _lugar) setState(() => _lugar = lugar);
      return;
    }
    final toca = _toca;
    if (toca == _enEspera) return;
    _enEspera = toca;
    if (toca == null) {
      _espera.reset();
    } else {
      _espera.forward(from: 0);
    }
  }

  void _alEsperar(AnimationStatus estado) {
    if (estado != AnimationStatus.completed) return;
    final consejo = _enEspera;
    _enEspera = null;
    if (consejo == null || consejo != _toca) return;
    setState(() {
      _usada = true;
      _actual = consejo;
      _lugar = _medir(consejo);
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _aparecer.value = 1;
    } else {
      _aparecer.forward(from: 0);
    }
    _prefs!.marcarConsejoVisto(consejo);
    _vigilar();
  }

  /// Dónde iría [consejo]; `null` si su control no se ve o si no hay lugar para leerlo sin tapar nada.
  _Lugar? _medir(Consejo consejo) {
    final caja = context.findRenderObject();
    if (caja is! RenderBox || !caja.hasSize) return null;
    final ancla = _anclas[consejo];
    final control = ancla == null ? null : _parteVisible(ancla.context, caja);
    if (control == null) return null;
    final conjunto = ancla?.widget.conjunto;
    if (conjunto != null) {
      final entero = _parteVisible(conjunto, caja);
      final lugar = entero == null ? null : _medirJunto(consejo, entero, caja);
      if (lugar != null && lugar.conPunta) return lugar;
    }
    return _medirJunto(consejo, control, caja);
  }

  _Lugar? _medirJunto(Consejo consejo, Rect objetivo, RenderBox caja) {
    final medios = MediaQuery.of(context);
    final area = Rect.fromLTRB(
      medios.padding.left + AppTokens.espacioM,
      medios.padding.top + AppTokens.espacioS,
      caja.size.width - medios.padding.right - AppTokens.espacioM,
      caja.size.height - max(medios.padding.bottom, medios.viewInsets.bottom) - AppTokens.espacioS,
    );
    final minimo = TextoConsejo.altoMinimo(context);
    final (:hueco, :abajo, :junto) = huecoParaConsejo(
      area: area,
      objetivo: objetivo,
      evitar: [for (final e in _evitar) ?_parteVisible(e.context, caja)],
      minimo: minimo,
    );
    if (hueco.height < minimo) return null;
    bool cabe(double ancho) => TextoConsejo.alto(context, consejo, ancho) + FormaConsejo.altoPunta <= hueco.height;
    var ancho = min(anchoMaximoConsejo, area.width);
    if (!cabe(ancho)) {
      // Con el teléfono acostado falta alto y sobra ancho: más ancho, con "Entendido" al lado.
      final acostado = min(anchoMaximoAcostado, area.width);
      if (cabe(acostado)) ancho = acostado;
    }
    return (objetivo: objetivo, hueco: hueco, abajo: abajo, conPunta: junto && cabe(ancho), ancho: ancho);
  }

  /// La parte de [contexto] que se ve en esta pantalla, en sus coordenadas; `null` si se ve muy poco para señalarla.
  static Rect? _parteVisible(BuildContext contexto, RenderBox pantalla) {
    final control = contexto.findRenderObject();
    if (control is! RenderBox || !control.attached || !control.hasSize) return null;
    final entero = MatrixUtils.transformRect(control.getTransformTo(pantalla), Offset.zero & control.size);
    var visible = entero.intersect(Offset.zero & pantalla.size);
    for (var padre = control.parent; padre != null && padre != pantalla; padre = padre.parent) {
      // Lo que una lista deja fuera de su ventana no se ve.
      if (padre is RenderAbstractViewport && padre is RenderBox) {
        final ventana = (padre as RenderBox);
        visible = visible.intersect(
          MatrixUtils.transformRect(ventana.getTransformTo(pantalla), Offset.zero & ventana.size),
        );
      }
    }
    if (visible.width < entero.width / 2 || visible.width <= 0) return null;
    return visible.height >= min(entero.height, AppTokens.botonNormal) - .5 && visible.height > 0 ? visible : null;
  }

  @override
  Widget build(BuildContext context) {
    final actual = _actual;
    final lugar = _lugar;
    return _Alcance(
      estado: this,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (actual != null && lugar != null)
            CustomSingleChildLayout(
              delegate: _LugarDelGlobo(lugar),
              child: FadeTransition(
                opacity: _aparecer,
                child: GloboConsejo(
                  key: ValueKey(actual),
                  consejo: actual,
                  abajo: lugar.abajo,
                  punta: lugar.conPunta ? lugar.objetivo.center.dx - _izquierda(lugar, lugar.ancho) : null,
                  onEntendido: () => _usar(actual),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// El globo se centra en su control sin salirse de los márgenes.
double _izquierda(_Lugar lugar, double ancho) =>
    (lugar.objetivo.center.dx - ancho / 2).clamp(lugar.hueco.left, max(lugar.hueco.left, lugar.hueco.right - ancho));

class _LugarDelGlobo extends SingleChildLayoutDelegate {
  const _LugarDelGlobo(this.lugar);

  final _Lugar lugar;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: lugar.ancho).copyWith(maxHeight: lugar.hueco.height);

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
        _izquierda(lugar, childSize.width),
        lugar.abajo ? lugar.hueco.top : lugar.hueco.bottom - childSize.height,
      );

  @override
  bool shouldRelayout(_LugarDelGlobo anterior) => anterior.lugar != lugar;
}

/// Lleva el estado a las anclas de la pantalla.
class _Alcance extends InheritedWidget {
  const _Alcance({required this.estado, required super.child});

  final _ConsejosPantallaState estado;

  static _ConsejosPantallaState? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Alcance>()?.estado;

  @override
  bool updateShouldNotify(_Alcance anterior) => anterior.estado != estado;
}

/// El control que explica [consejo]. Al usarlo hay que llamar a `usar`, que cierra su consejo si está abierto. Sin
/// [ConsejosPantalla] arriba no hace nada: el mismo control sirve en pantallas sin consejos.
class AnclaConsejo extends StatefulWidget {
  const AnclaConsejo({super.key, required this.consejo, required this.builder, this.conjunto});

  final Consejo consejo;

  /// El control junto con lo que conviene no tapar, como su vista previa. Si así no cabe el globo, cuenta
  /// solo el control.
  final BuildContext? conjunto;
  final Widget Function(BuildContext context, VoidCallback usar) builder;

  @override
  State<AnclaConsejo> createState() => _AnclaConsejoState();
}

class _AnclaConsejoState extends State<AnclaConsejo> {
  _ConsejosPantallaState? _pantalla;

  void _soltar(Consejo consejo) {
    if (_pantalla?._anclas[consejo] == this) _pantalla?._anclas.remove(consejo);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _soltar(widget.consejo);
    _pantalla = _Alcance.de(context);
    _pantalla?._anclas[widget.consejo] = this;
  }

  @override
  void didUpdateWidget(AnclaConsejo anterior) {
    super.didUpdateWidget(anterior);
    _soltar(anterior.consejo);
    _pantalla?._anclas[widget.consejo] = this;
  }

  @override
  void dispose() {
    _soltar(widget.consejo);
    super.dispose();
  }

  void _usar() {
    if (mounted) _pantalla?._usar(widget.consejo);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _usar);
}

/// Lo que un consejo nunca puede tapar: el botón principal de la pantalla.
class EvitarConsejo extends StatefulWidget {
  const EvitarConsejo({super.key, required this.child});

  final Widget child;

  @override
  State<EvitarConsejo> createState() => _EvitarConsejoState();
}

class _EvitarConsejoState extends State<EvitarConsejo> {
  _ConsejosPantallaState? _pantalla;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pantalla?._evitar.remove(this);
    _pantalla = _Alcance.de(context);
    _pantalla?._evitar.add(this);
  }

  @override
  void dispose() {
    _pantalla?._evitar.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Ancho máximo del globo.
const double anchoMaximoConsejo = 360;

/// Ancho máximo del globo cuando no cabe a lo alto.
const double anchoMaximoAcostado = 560;

/// El globo: el texto, "Entendido" y una punta hacia el control. Sin [punta] es una tarjeta que nombra el control.
class GloboConsejo extends StatelessWidget {
  const GloboConsejo({
    super.key,
    required this.consejo,
    required this.abajo,
    required this.punta,
    required this.onEntendido,
  });

  final Consejo consejo;

  /// Si está debajo del control: la punta va arriba.
  final bool abajo;

  /// Dónde va la punta, desde la orilla izquierda.
  final double? punta;
  final VoidCallback onEntendido;

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    return Material(
      color: secciones.consejo,
      elevation: 6,
      shape: FormaConsejo(punta: punta, arriba: abajo, borde: secciones.bordeConsejo),
      child: Padding(
        padding: punta == null
            ? EdgeInsets.zero
            : EdgeInsets.only(top: abajo ? FormaConsejo.altoPunta : 0, bottom: abajo ? 0 : FormaConsejo.altoPunta),
        child: TextoConsejo(consejo: consejo, conNombre: punta == null, deslizable: true, onEntendido: onEntendido),
      ),
    );
  }
}

/// El texto de un consejo y su botón "Entendido". Lo comparten el globo y el renglón de la voz.
class TextoConsejo extends StatefulWidget {
  const TextoConsejo({
    super.key,
    required this.consejo,
    required this.onEntendido,
    this.conNombre = false,
    this.deslizable = false,
    this.anunciar = true,
  });

  final Consejo consejo;
  final VoidCallback onEntendido;

  /// Escribe arriba el nombre del control, cuando no se puede señalar.
  final bool conNombre;

  /// Si no cabe, el texto se desliza y "Entendido" queda a la vista. Necesita un alto máximo.
  final bool deslizable;

  /// Si el lector de pantalla lo dice en cuanto aparece.
  final bool anunciar;

  static const double _relleno = AppTokens.espacioM;

  /// Lugar a la derecha del texto para la barra de desplazamiento.
  static const double _barra = AppTokens.espacioS;

  static double _altoBoton(BuildContext context) => max(
        AppTheme.altoBoton(context),
        MediaQuery.textScalerOf(context).scale(AppTokens.textoBoton) * 1.2 + AppTokens.espacioM,
      );

  static Size _medirTexto(BuildContext context, String texto, TextStyle? estilo, double ancho) {
    final pintor = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: max(0, ancho));
    final medida = pintor.size;
    pintor.dispose();
    return medida;
  }

  /// Lo que queda para el texto si "Entendido" va a su derecha; `null` si no alcanza y va debajo. Ahorra alto con el
  /// teléfono acostado. Hasta [anchoMaximoConsejo] siempre va debajo.
  static double? _anchoEnFila(BuildContext context, double ancho) {
    final boton = _medirTexto(context, 'Entendido', Theme.of(context).textTheme.labelLarge, double.infinity).width;
    // La letra del botón es algo mayor que labelLarge, y lleva 24 dp de relleno a cada lado.
    final libre = ancho - _relleno * 2 - _barra - (boton * 1.3 + AppTokens.espacioL * 2);
    return ancho > anchoMaximoConsejo && libre >= 280 ? libre : null;
  }

  /// El alto que pide con [ancho], sin contar la punta.
  static double alto(BuildContext context, Consejo consejo, double ancho) {
    final estilo = Theme.of(context).textTheme.bodyLarge;
    final enFila = _anchoEnFila(context, ancho);
    if (enFila != null) {
      return max(_medirTexto(context, consejo.texto, estilo, enFila).height, _altoBoton(context)) + _relleno * 2;
    }
    final texto = _medirTexto(context, consejo.texto, estilo, ancho - _relleno * 2 - _barra);
    return texto.height + AppTokens.espacioS + _altoBoton(context) + _relleno * 2;
  }

  /// Lo mínimo para leerlo deslizando: dos renglones y el botón.
  static double altoMinimo(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppTokens.textoNormal) * AppTokens.interlineado * 2 +
      AppTokens.espacioS +
      _altoBoton(context) +
      _relleno * 2;

  @override
  State<TextoConsejo> createState() => _TextoConsejoState();
}

class _TextoConsejoState extends State<TextoConsejo> {
  final ScrollController _desplazamiento = ScrollController();

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final estilo = Theme.of(context).textTheme.bodyLarge?.copyWith(color: secciones.sobreConsejo);
    final texto = Padding(
      padding: const EdgeInsets.only(right: TextoConsejo._barra),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.conNombre) Text(widget.consejo.control, style: estilo?.copyWith(fontWeight: FontWeight.bold)),
          Semantics(
            container: true,
            liveRegion: widget.anunciar,
            child: Text(widget.consejo.texto, style: estilo, semanticsLabel: widget.consejo.paraLector),
          ),
        ],
      ),
    );
    final entendido = FilledButton(
      onPressed: widget.onEntendido,
      style: FilledButton.styleFrom(
        backgroundColor: secciones.sobreConsejo,
        foregroundColor: secciones.consejo,
      ),
      child: const EtiquetaBoton('Entendido'),
    );
    final contenido = widget.deslizable
        // La barra se ve sin tocarla: avisa que hay más texto.
        ? RawScrollbar(
            controller: _desplazamiento,
            thumbVisibility: true,
            thumbColor: secciones.sobreConsejo,
            thickness: 4,
            radius: const Radius.circular(2),
            child: SingleChildScrollView(controller: _desplazamiento, child: texto),
          )
        : texto;
    return LayoutBuilder(
      builder: (context, limites) => Padding(
        padding: const EdgeInsets.all(TextoConsejo._relleno),
        child: TextoConsejo._anchoEnFila(context, limites.maxWidth) == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.deslizable) Flexible(child: contenido) else contenido,
                  const SizedBox(height: AppTokens.espacioS),
                  Align(alignment: AlignmentDirectional.centerEnd, child: entendido),
                ],
              )
            : Row(children: [Expanded(child: contenido), entendido]),
      ),
    );
  }
}

/// Rectángulo redondeado con una punta de [altoPunta] de alto hacia el control.
class FormaConsejo extends ShapeBorder {
  const FormaConsejo({required this.punta, required this.arriba, this.borde});

  static const double altoPunta = 10;

  final double? punta;

  /// La punta sale por arriba; si no, por abajo.
  final bool arriba;
  final Color? borde;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final x = punta;
    const radio = Radius.circular(AppTokens.radioM);
    if (x == null) return Path()..addRRect(RRect.fromRectAndRadius(rect, radio));
    final cuerpo = Rect.fromLTRB(
      rect.left,
      rect.top + (arriba ? altoPunta : 0),
      rect.right,
      rect.bottom - (arriba ? 0 : altoPunta),
    );
    // La base de la punta no llega a las esquinas redondas.
    const margen = AppTokens.radioM + altoPunta;
    final centro = rect.left + x.clamp(margen, max(margen, rect.width - margen));
    final base = arriba ? cuerpo.top : cuerpo.bottom;
    final flecha = Path()
      ..moveTo(centro - altoPunta, base)
      ..lineTo(centro, arriba ? rect.top : rect.bottom)
      ..lineTo(centro + altoPunta, base)
      ..close();
    return Path.combine(PathOperation.union, Path()..addRRect(RRect.fromRectAndRadius(cuerpo, radio)), flecha);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final color = borde;
    if (color == null) return;
    canvas.drawPath(
      getOuterPath(rect),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is FormaConsejo && other.punta == punta && other.arriba == arriba && other.borde == borde;

  @override
  int get hashCode => Object.hash(punta, arriba, borde);
}
