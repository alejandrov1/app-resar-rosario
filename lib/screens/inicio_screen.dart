import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/recorrido.dart';
import '../logic/rosario_de_inicio.dart';
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../services/biblioteca_service.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import '../widgets/app_drawer.dart';
import '../widgets/capa_recorrido.dart';
import '../widgets/elegir_rosario_de_inicio.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/ilustracion_rosario.dart';
import '../widgets/misterios_del_dia_modal.dart';
import 'mis_rosarios_screen.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  late final Animation<double> _aparecer =
      CurvedAnimation(parent: _animacion, curve: const Interval(0, 0.6, curve: Curves.easeOut));
  late final Animation<Offset> _subir = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
      .animate(CurvedAnimation(parent: _animacion, curve: const Interval(0.3, 1, curve: Curves.easeOutCubic)));

  @override
  void dispose() {
    _animacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<RosarioSession>();
    final biblioteca = context.watch<BibliotecaService>();
    final oraciones = biblioteca.mapaOraciones;
    final rosario = rosarioDeInicio(
      id: context.watch<PreferencesService>().rosarioDeInicio,
      propios: biblioteca.rosariosPropios,
      oraciones: oraciones,
    );
    final secciones = context.secciones;
    final colores = secciones.iniciales;
    final textos = Theme.of(context).textTheme;
    final estiloSecundario = TextButton.styleFrom(foregroundColor: secciones.tituloInicio);
    // Qué rosario empieza; toda la línea abre la hoja para elegir otro.
    final cambiar = AnclaRecorrido(
      paso: PasoRecorrido.inicioCambiar,
      child: TextButton(
        onPressed: () => mostrarElegirRosarioDeInicio(context),
        style: estiloSecundario,
        child: Semantics(
          label: 'Rosario que empieza: ${rosario.nombre}. Cambiar',
          excludeSemantics: true,
          child: EtiquetaBoton('${rosario.nombre} · Cambiar'),
        ),
      ),
    );
    final misRosarios = TextButton(
      onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MisRosariosScreen())),
      style: estiloSecundario,
      child: const EtiquetaBoton('Mis rosarios'),
    );
    final baja = _pantallaBaja(context);
    final nombre = Text(
      'Santo Rosario',
      textAlign: TextAlign.center,
      style: AppTheme.nombreApp(context).copyWith(color: secciones.tituloInicio),
    );
    final misterio = _MisterioDelDia(dia: nombreDelDia(sesion.hoy), tipo: sesion.tipoMisterio, colores: colores);
    final frase = Text(
      'El Rosario es la oración más hermosa que podemos ofrecer a la Virgen María',
      textAlign: TextAlign.center,
      style: textos.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: secciones.tituloInicio),
    );
    final ilustracion = SlideTransition(position: _subir, child: const _Ilustracion());

    const menu = AnclaRecorrido(paso: PasoRecorrido.inicioMenu, child: DrawerButton());
    // El fondo es un degradado que cambia con el tema: los iconos de la barra de estado también.
    final barras = estiloBarras(iconosParaTema(Theme.of(context).brightness));

    return Scaffold(
      extendBodyBehindAppBar: true,
      // En una pantalla baja no hay barra, solo el botón en su esquina: la barra, aunque no se ve, ocupa todo el ancho
      // y se quedaría con los toques del texto que pasa por ahí al deslizar.
      appBar: baja
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: secciones.tituloInicio,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: menu,
              systemOverlayStyle: barras,
            ),
      drawer: const AppDrawer(),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: secciones.fondoInicio,
          ),
        ),
        child: _MenuEnLaEsquina(
          menu: baja ? menu : null,
          color: secciones.tituloInicio,
          barras: barras,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
              // Los botones quedan fijos abajo: con letra grande nunca se esconden tras el desplazamiento.
              child: Column(
                children: [
                  Expanded(
                    child: FadeTransition(
                      opacity: _aparecer,
                      child: baja
                          ? _DosColumnas(ilustracion: ilustracion, textos: [nombre, misterio, frase])
                          : _UnaColumna(nombre: nombre, ilustracion: ilustracion, textos: [misterio, frase]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppTokens.espacioL, AppTokens.espacioS, AppTokens.espacioL, AppTokens.espacioS),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnclaRecorrido(
                          paso: PasoRecorrido.inicioComenzar,
                          child: FilledButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              // El tradicional empieza exactamente como siempre: los mismos 93 pasos.
                              if (rosario.id == rosarioTradicional.id) {
                                sesion.comenzar();
                              } else {
                                sesion.comenzar(rosario: rosario, oraciones: oraciones);
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: colores.boton,
                              foregroundColor: colores.sobreBoton,
                            ),
                            // La etiqueta no se parte: si no cabe con letra grande, se reduce.
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.favorite_rounded),
                                  SizedBox(width: AppTokens.espacioS),
                                  Text('Comenzar a Rezar', maxLines: 1),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // En una pantalla baja van lado a lado: apilados no dejarían ver el contenido.
                        if (baja)
                          Row(
                            children: [
                              Expanded(child: cambiar),
                              const SizedBox(width: AppTokens.espacioS),
                              Expanded(child: misRosarios),
                            ],
                          )
                        else ...[cambiar, misRosarios],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// En horizontal y con poco alto: menos de 480, que es un teléfono acostado, o de siete botones si la letra o los
/// botones son grandes.
bool _pantallaBaja(BuildContext context) {
  final conLetra = MediaQuery.textScalerOf(context).scale(AppTokens.textoBoton) * 1.2 + AppTokens.espacioM;
  return MediaQuery.orientationOf(context) == Orientation.landscape &&
      MediaQuery.sizeOf(context).height < max(480, max(AppTheme.altoBoton(context), conLetra) * 7);
}

/// Deja libres las orillas del teléfono y, si hay [menu], lo pone arriba a la izquierda, donde lo tendría la barra.
class _MenuEnLaEsquina extends StatelessWidget {
  const _MenuEnLaEsquina({required this.menu, required this.color, required this.barras, required this.child});

  final Widget? menu;
  final Color color;
  final SystemUiOverlayStyle barras;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final contenido = SafeArea(child: child);
    final menu = this.menu;
    if (menu == null) return contenido;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: barras,
      child: Stack(
        fit: StackFit.expand,
        children: [
          contenido,
          Align(
            alignment: Alignment.topLeft,
            child: SafeArea(
              child: SizedBox.square(
                dimension: kToolbarHeight,
                child: IconTheme.merge(data: IconThemeData(color: color), child: Center(child: menu)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inicio de pie: si todo cabe, la columna mide lo que la pantalla y la ilustración toma el alto que sobra. Si no cabe
/// (letra grande o poca altura), la ilustración queda en su mínimo y se desliza.
class _UnaColumna extends StatelessWidget {
  const _UnaColumna({required this.nombre, required this.ilustracion, required this.textos});

  final Widget nombre;
  final Widget ilustracion;
  final List<Widget> textos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, limites) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: limites.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL, vertical: AppTokens.espacioM),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppTokens.espacioM,
                  children: [nombre, Flexible(child: ilustracion), ...textos],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Inicio en una pantalla baja: la ilustración se queda entera a la izquierda y solo se desliza el texto.
class _DosColumnas extends StatelessWidget {
  const _DosColumnas({required this.ilustracion, required this.textos});

  final Widget ilustracion;
  final List<Widget> textos;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTokens.espacioM,
          children: [
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioS),
                child: Center(child: ilustracion),
              ),
            ),
            Expanded(
              flex: 3,
              child: LayoutBuilder(
                builder: (context, limites) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioM),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: max(0, limites.maxHeight - AppTokens.espacioM * 2)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: AppTokens.espacioM,
                      children: textos,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// La ilustración ocupa el alto que sobra, entre [AppTokens.imagenInicioMinima] y
/// [AppTokens.imagenInicioMaxima].
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTokens.imagenInicioMinima, maxHeight: AppTokens.imagenInicioMaxima),
      // Un Stack sin hijos fuera de Positioned no pide alto propio: así la imagen no empuja a lo demás al medir.
      child: const Stack(children: [Positioned.fill(child: IlustracionRosario())]),
    );
  }
}

class _MisterioDelDia extends StatelessWidget {
  const _MisterioDelDia({required this.dia, required this.tipo, required this.colores});

  final String dia;
  final TipoMisterio tipo;
  final SeccionColores colores;

  @override
  Widget build(BuildContext context) =>
      AnclaRecorrido(paso: PasoRecorrido.inicioMisterios, child: _tarjeta(context));

  Widget _tarjeta(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    void abrir() =>
        showDialog<void>(context: context, builder: (_) => MisteriosDelDiaDialog(tipo: tipo, dia: dia));

    return Card(
      margin: EdgeInsets.zero,
      child: Semantics(
        button: true,
        label: '$dia: Misterios ${tipo.nombre}. Ver los 5 misterios',
        onTap: abrir,
        excludeSemantics: true,
        child: InkWell(
          onTap: abrir,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 20, color: colores.acento),
                    const SizedBox(width: AppTokens.espacioS),
                    Flexible(
                      child: Text(dia, textAlign: TextAlign.center, style: textos.titleMedium?.copyWith(color: colores.acento)),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.espacioS),
                DecoratedBox(
                  decoration: BoxDecoration(color: colores.boton, borderRadius: BorderRadius.circular(999)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL, vertical: AppTokens.espacioS),
                    // La píldora conserva su forma: el texto se reduce en vez de partirse.
                    child: _AltoYaReducido(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Misterios ${tipo.nombre}',
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: textos.titleLarge?.copyWith(color: colores.sobreBoton, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.espacioS),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Ver los 5 misterios',
                        textAlign: TextAlign.center,
                        style: textos.labelLarge?.copyWith(color: colores.acento),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: colores.acento),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un FittedBox mide su alto sin reducir cuando le preguntan (IntrinsicHeight) y después se reduce al dibujarse:
/// la columna de Inicio creía que el contenido era más alto y le daba el sobrante a la ilustración.
/// Aquí el alto que se informa es el ya reducido.
class _AltoYaReducido extends SingleChildRenderObjectWidget {
  const _AltoYaReducido({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAltoYaReducido();
}

class _RenderAltoYaReducido extends RenderProxyBox {
  @override
  double computeMinIntrinsicHeight(double width) => getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) => getDryLayout(BoxConstraints(maxWidth: width)).height;
}
