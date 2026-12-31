import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../logic/lugar_consejo.dart';
import '../logic/recorrido.dart';
import '../services/recorrido_guiado.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import 'etiqueta_boton.dart';

/// Marca el control que ilumina [paso]. Sin recorrido arriba solo muestra a [child].
class AnclaRecorrido extends StatefulWidget {
  const AnclaRecorrido({super.key, required this.paso, required this.child});

  final PasoRecorrido paso;
  final Widget child;

  @override
  State<AnclaRecorrido> createState() => _AnclaRecorridoState();
}

class _AnclaRecorridoState extends State<AnclaRecorrido> {
  RecorridoGuiado? _recorrido;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recorrido?.soltar(widget.paso, context);
    _recorrido = Provider.of<RecorridoGuiado?>(context, listen: false)?..registrar(widget.paso, context);
  }

  @override
  void didUpdateWidget(AnclaRecorrido anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.paso == widget.paso) return;
    _recorrido
      ?..soltar(anterior.paso, context)
      ..registrar(widget.paso, context);
  }

  @override
  void dispose() {
    _recorrido?.soltar(widget.paso, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// El recorrido guiado, encima de toda la app: oscurece la pantalla menos el control del que se habla y lo explica en
/// una tarjeta. Va en el `builder` de `MaterialApp`, así sigue ahí cuando la app cambia de pantalla.
///
/// Mientras está activo recibe todos los toques: la app de abajo no se entera, y no puede abrir ni guardar nada.
class CapaRecorrido extends StatefulWidget {
  const CapaRecorrido({super.key, required this.child});

  final Widget child;

  @override
  State<CapaRecorrido> createState() => _CapaRecorridoState();
}

class _CapaRecorridoState extends State<CapaRecorrido> with TickerProviderStateMixin {
  /// Si el control no aparece en este tiempo, la tarjeta sale sin señalar nada: el recorrido nunca se detiene.
  static const Duration _paciencia = Duration(seconds: 2);

  static const double _aire = AppTokens.espacioS;

  /// Veces que late el anillo antes de quedarse quieto.
  static const int _latidos = 4;

  late final AnimationController _viaje =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 350), value: 1);
  late final AnimationController _pulso =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  PasoRecorrido? _paso;
  Rect? _desde;
  Rect? _hacia;
  bool _seDeslizo = false;
  bool _sinControl = false;
  bool _vigilando = false;
  Timer? _espera;

  /// Tamaño de la pantalla cuando se buscó el control: si cambia, puede haber que deslizar otra vez.
  Size? _pantalla;

  /// Corre justo después de cerrar: mientras, los toques no pasan, para que un doble toque no abra nada de la app.
  Timer? _cierre;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final paso = Provider.of<RecorridoGuiado>(context).paso;
    if (paso != _paso) _cambiarA(paso);
  }

  @override
  void dispose() {
    _espera?.cancel();
    _cierre?.cancel();
    _viaje.dispose();
    _pulso.dispose();
    super.dispose();
  }

  void _cambiarA(PasoRecorrido? paso) {
    _desde = _paso == null ? null : _hueco;
    _cierre?.cancel();
    _cierre = paso != null || _paso == null
        ? null
        : Timer(RecorridoGuiado.pausa, () => setState(() => _cierre = null));
    _paso = paso;
    _hacia = null;
    _seDeslizo = false;
    _espera?.cancel();
    _espera = null;
    _pulso.reset();
    _sinControl = paso?.numero == null;
    if (paso == null || _sinControl) return;
    _espera = Timer(_paciencia, () => setState(() => _sinControl = true));
    _vigilar();
  }

  Rect? get _hueco {
    final hacia = _hacia;
    if (hacia == null) return null;
    return Rect.lerp(_desde ?? hacia, hacia, Curves.easeInOutCubic.transform(_viaje.value));
  }

  /// Busca el control después de cada cuadro: así lo sigue mientras la pantalla entra, gira o cambia la letra. No pide
  /// cuadros: con la pantalla quieta no trabaja.
  void _vigilar() {
    if (_vigilando) return;
    _vigilando = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vigilando = false;
      if (!mounted || _paso?.numero == null) return;
      _buscar();
      _vigilar();
    });
  }

  void _buscar() {
    final paso = _paso!;
    final ancla = context.read<RecorridoGuiado>().anclaDe(paso);
    final caja = context.findRenderObject();
    if (ancla == null || !ancla.mounted || caja is! RenderBox || !caja.hasSize) return;
    if (!(ModalRoute.of(ancla)?.isCurrent ?? true)) return;
    final visible = _parteVisible(ancla, caja);
    if (visible == null) return;
    if (_pantalla != caja.size) {
      _pantalla = caja.size;
      _seDeslizo = false;
    }
    if (!visible.entero && !_seDeslizo && Scrollable.maybeOf(ancla) != null) {
      _seDeslizo = true;
      unawaited(Scrollable.ensureVisible(ancla));
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    if (visible.parte.isEmpty) {
      // Ya no se ve ni deslizando: mejor la tarjeta al centro que una luz donde no hay nada.
      if (_hacia != null) {
        setState(() {
          _hacia = null;
          _sinControl = true;
        });
      }
      return;
    }
    final hueco = visible.parte.inflate(_aire).intersect(Offset.zero & caja.size);
    if (hueco == _hacia) return;
    final primera = _hacia == null;
    setState(() {
      _hacia = hueco;
      _sinControl = false;
    });
    if (!primera) return;
    _espera?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _viaje.value = 1;
      _pulso.value = 0;
      return;
    }
    _viaje.forward(from: 0);
    if (paso.seToca) _pulso.repeat(count: _latidos);
  }

  static ({Rect parte, bool entero})? _parteVisible(BuildContext ancla, RenderBox pantalla) {
    final control = ancla.findRenderObject();
    if (control is! RenderBox || !control.attached || !control.hasSize) return null;
    Rect enPantalla(RenderBox caja) =>
        MatrixUtils.transformRect(caja.getTransformTo(pantalla), Offset.zero & caja.size);
    final todo = enPantalla(control);
    var visible = todo.intersect(Offset.zero & pantalla.size);
    for (var padre = control.parent; padre != null && padre != pantalla; padre = padre.parent) {
      // Lo que una lista deja fuera de su ventana no se ve.
      if (padre is RenderAbstractViewport && padre is RenderBox) {
        visible = visible.intersect(enPantalla(padre as RenderBox));
      }
    }
    if (visible.width <= 0 || visible.height <= 0) visible = Rect.zero;
    return (parte: visible, entero: visible.height >= todo.height - 1);
  }

  void _tocar(TapUpDetails toque) {
    if ((_paso?.seToca ?? false) && (_hueco?.contains(toque.localPosition) ?? false)) {
      context.read<RecorridoGuiado>().siguiente();
    }
  }

  @override
  Widget build(BuildContext context) {
    final paso = _paso;
    // Siempre el mismo árbol alrededor de la app: al empezar o terminar, las pantallas no pierden su estado.
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: paso != null,
          child: ExcludeFocus(
            excluding: paso != null,
            child: AbsorbPointer(absorbing: _cierre != null, child: widget.child),
          ),
        ),
        if (paso != null) ...[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: _tocar,
            child: AnimatedBuilder(
              animation: Listenable.merge([_viaje, _pulso]),
              builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: PintorVelo(
                  hueco: _hueco,
                  pulso: _pulso.value,
                  velo: context.secciones.veloRecorrido,
                  anillo: context.secciones.anilloRecorrido,
                ),
              ),
            ),
          ),
          if (_hacia != null || _sinControl)
            CustomSingleChildLayout(
              delegate: _LugarDeLaTarjeta(
                hueco: _hacia,
                area: _areaLibre(context),
                minimo: TarjetaRecorrido.altoMinimo(context),
                ancho: _hayPocoAlto(context) ? TarjetaRecorrido.anchoAcostado : TarjetaRecorrido.anchoMaximo,
              ),
              child: TarjetaRecorrido(
                key: ValueKey(paso),
                paso: paso,
                recorrido: context.read<RecorridoGuiado>(),
              ),
            ),
        ],
      ],
    );
  }

  static bool _hayPocoAlto(BuildContext context) => MediaQuery.sizeOf(context).height < 480;

  static EdgeInsets _areaLibre(BuildContext context) {
    final sistema = MediaQuery.paddingOf(context);
    return EdgeInsets.fromLTRB(
      sistema.left + AppTokens.espacioM,
      sistema.top + AppTokens.espacioS,
      sistema.right + AppTokens.espacioM,
      sistema.bottom + AppTokens.espacioS,
    );
  }
}

/// La tarjeta va arriba o abajo del hueco, donde haya más lugar. Si ahí no cabe ni lo mínimo, se queda en esa orilla de
/// la pantalla aunque tape parte del control: poder leer y seguir es lo primero.
class _LugarDeLaTarjeta extends SingleChildLayoutDelegate {
  const _LugarDeLaTarjeta({required this.hueco, required this.area, required this.minimo, required this.ancho});

  final Rect? hueco;
  final EdgeInsets area;
  final double minimo;
  final double ancho;

  ({Rect libre, bool abajo}) _libre(Size pantalla) {
    final todo = area.deflateRect(Offset.zero & pantalla);
    final hueco = this.hueco;
    if (hueco == null) return (libre: todo, abajo: true);
    final (hueco: lugar, :abajo) = huecoParaConsejo(area: todo, objetivo: hueco);
    if (lugar.height >= minimo) return (libre: lugar, abajo: abajo);
    final alto = min(minimo, todo.height);
    return (
      libre: abajo
          ? Rect.fromLTRB(todo.left, todo.bottom - alto, todo.right, todo.bottom)
          : Rect.fromLTRB(todo.left, todo.top, todo.right, todo.top + alto),
      abajo: abajo,
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final libre = _libre(constraints.biggest).libre;
    return BoxConstraints(
      minWidth: min(ancho, libre.width),
      maxWidth: min(ancho, libre.width),
      maxHeight: max(0, libre.height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final (:libre, :abajo) = _libre(size);
    final hueco = this.hueco;
    if (hueco == null) {
      return Offset(libre.center.dx - childSize.width / 2, libre.center.dy - childSize.height / 2);
    }
    return Offset(
      (hueco.center.dx - childSize.width / 2).clamp(libre.left, max(libre.left, libre.right - childSize.width)),
      abajo ? libre.top : libre.bottom - childSize.height,
    );
  }

  @override
  bool shouldRelayout(_LugarDeLaTarjeta anterior) =>
      anterior.hueco != hueco || anterior.area != area || anterior.minimo != minimo || anterior.ancho != ancho;
}

/// Lo que se dice en cada paso, cuánto falta y los botones para moverse.
class TarjetaRecorrido extends StatefulWidget {
  const TarjetaRecorrido({super.key, required this.paso, required this.recorrido});

  final PasoRecorrido paso;
  final RecorridoGuiado recorrido;

  static const double anchoMaximo = 360;
  static const double anchoAcostado = 560;

  static double _altoBoton(BuildContext context) => max(
        AppTheme.altoBoton(context),
        MediaQuery.textScalerOf(context).scale(AppTokens.textoBoton) * 1.2 + AppTokens.espacioM,
      );

  /// Los dos renglones de botones, el título y dos renglones de texto.
  static double altoMinimo(BuildContext context) =>
      _altoBoton(context) * 2 +
      MediaQuery.textScalerOf(context).scale(Theme.of(context).textTheme.titleLarge!.fontSize!) * 1.3 +
      AppTokens.espacioXS +
      MediaQuery.textScalerOf(context).scale(AppTokens.textoNormal) * AppTokens.interlineado * 2 +
      AppTokens.espacioM * 2 +
      AppTokens.espacioS;

  @override
  State<TarjetaRecorrido> createState() => _TarjetaRecorridoState();
}

class _TarjetaRecorridoState extends State<TarjetaRecorrido> with SingleTickerProviderStateMixin {
  late final AnimationController _aparecer =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
  final ScrollController _desplazamiento = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _aparecer.value = 1;
    } else if (_aparecer.isDismissed) {
      _aparecer.forward();
    }
  }

  @override
  void dispose() {
    _aparecer.dispose();
    _desplazamiento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final textos = Theme.of(context).textTheme;
    final color = secciones.sobreConsejo;
    final paso = widget.paso;
    final recorrido = widget.recorrido;
    final numero = paso.numero;
    final deTexto = TextButton.styleFrom(foregroundColor: color);
    final principal = FilledButton.styleFrom(backgroundColor: color, foregroundColor: secciones.consejo);

    Widget lado(Widget boton) => Expanded(child: boton);
    final botones = switch (paso) {
      PasoRecorrido.saludo => [
          lado(TextButton(onPressed: recorrido.saltar, style: deTexto, child: const EtiquetaBoton('Ahora no'))),
          lado(FilledButton(onPressed: recorrido.siguiente, style: principal, child: const EtiquetaBoton('Empezar'))),
        ],
      PasoRecorrido.fin => [
          lado(FilledButton(onPressed: recorrido.saltar, style: principal, child: const EtiquetaBoton('Entendido'))),
        ],
      _ => [
          lado(TextButton(onPressed: recorrido.anterior, style: deTexto, child: const EtiquetaBoton('Atrás'))),
          lado(FilledButton(onPressed: recorrido.siguiente, style: principal, child: const EtiquetaBoton('Siguiente'))),
        ],
    };

    return FadeTransition(
      opacity: _aparecer,
      child: Material(
        color: secciones.consejo,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radioM),
          side: secciones.bordeConsejo == null
              ? BorderSide.none
              : BorderSide(color: secciones.bordeConsejo!, width: 2),
        ),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.espacioM),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (numero != null)
                  LayoutBuilder(
                    builder: (context, medidas) => Row(
                      children: [
                        Expanded(
                          child: ExcludeSemantics(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$numero de $totalPasosRecorrido',
                                    maxLines: 1,
                                    style: textos.titleSmall?.copyWith(color: color),
                                  ),
                                ),
                                const SizedBox(height: AppTokens.espacioXS),
                                LinearProgressIndicator(
                                  value: numero / totalPasosRecorrido,
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(AppTokens.radioS),
                                  color: color,
                                  backgroundColor: color.withValues(alpha: .25),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.espacioM),
                        // Con la letra enorme no se come el avance: su texto se encoge.
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: medidas.maxWidth * .65),
                          child: TextButton(
                            onPressed: recorrido.saltar,
                            style: deTexto,
                            child: const EtiquetaBoton('Saltar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                Flexible(
                  // La barra se ve sin tocarla: avisa que hay más texto.
                  child: RawScrollbar(
                    controller: _desplazamiento,
                    thumbVisibility: true,
                    thumbColor: color,
                    thickness: 4,
                    radius: const Radius.circular(2),
                    child: SingleChildScrollView(
                      controller: _desplazamiento,
                      padding: const EdgeInsets.only(right: AppTokens.espacioS),
                      child: Semantics(
                        container: true,
                        liveRegion: true,
                        label: [
                          if (numero != null) 'Paso $numero de $totalPasosRecorrido.',
                          '${paso.titulo}${RegExp(r'[?!]$').hasMatch(paso.titulo) ? '' : '.'}',
                          paso.texto,
                        ].join(' '),
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              paso.titulo,
                              style: textos.titleLarge?.copyWith(color: color, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: AppTokens.espacioXS),
                            Text(paso.texto, style: textos.bodyLarge?.copyWith(color: color)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.espacioS),
                Row(spacing: AppTokens.espacioS, children: botones),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Oscurece todo menos [hueco] y le dibuja un anillo; con [pulso] (0 a 1) otro anillo crece y se desvanece.
class PintorVelo extends CustomPainter {
  const PintorVelo({required this.hueco, required this.pulso, required this.velo, required this.anillo});

  final Rect? hueco;
  final double pulso;
  final Color velo;
  final Color anillo;

  @override
  void paint(Canvas canvas, Size size) {
    final todo = Offset.zero & size;
    final hueco = this.hueco;
    if (hueco == null) {
      canvas.drawRect(todo, Paint()..color = velo);
      return;
    }
    final forma = RRect.fromRectAndRadius(hueco, const Radius.circular(AppTokens.radioM));
    canvas
      ..drawDRRect(RRect.fromRectAndRadius(todo, Radius.zero), forma, Paint()..color = velo)
      ..drawRRect(
        forma,
        Paint()
          ..color = anillo
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    if (pulso <= 0) return;
    canvas.drawRRect(
      forma.inflate(12 * pulso),
      Paint()
        ..color = anillo.withValues(alpha: 1 - pulso)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(PintorVelo anterior) =>
      anterior.hueco != hueco || anterior.pulso != pulso || anterior.velo != velo || anterior.anillo != anillo;
}
