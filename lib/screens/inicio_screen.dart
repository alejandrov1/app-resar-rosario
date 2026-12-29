import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/consejos.dart';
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
import '../widgets/consejos_pantalla.dart';
import '../widgets/dibujo_rosario.dart';
import '../widgets/elegir_rosario_de_inicio.dart';
import '../widgets/etiqueta_boton.dart';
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

  /// Con el menú abierto los consejos se esconden.
  bool _menuAbierto = false;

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
    final cambiar = AnclaConsejo(
      consejo: Consejo.inicioCambiar,
      builder: (context, usar) => TextButton(
        onPressed: () {
          usar();
          mostrarElegirRosarioDeInicio(context);
        },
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

    final pantalla = Scaffold(
      extendBodyBehindAppBar: true,
      onDrawerChanged: (abierto) => setState(() => _menuAbierto = abierto),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: secciones.tituloInicio,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: AnclaConsejo(
          consejo: Consejo.inicioMenu,
          builder: (context, usar) => DrawerButton(
            onPressed: () {
              usar();
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        // El fondo es un degradado que cambia con el tema: los iconos de la barra de estado también.
        systemOverlayStyle: estiloBarras(iconosParaTema(Theme.of(context).brightness)),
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
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
              // Los botones quedan fijos abajo: con letra grande nunca se esconden tras el desplazamiento.
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, limites) => SingleChildScrollView(
                        child: ConstrainedBox(
                          // Si todo cabe, la columna mide lo que la pantalla y la ilustración toma el alto que sobra.
                          // Si no cabe (letra grande o poca altura), la ilustración queda en su mínimo y se desliza.
                          constraints: BoxConstraints(minHeight: limites.maxHeight),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppTokens.espacioL,
                                AppTokens.espacioM,
                                AppTokens.espacioL,
                                AppTokens.espacioM,
                              ),
                              child: FadeTransition(
                                opacity: _aparecer,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Santo Rosario',
                                      textAlign: TextAlign.center,
                                      style: AppTheme.nombreApp(context).copyWith(color: secciones.tituloInicio),
                                    ),
                                    const SizedBox(height: AppTokens.espacioM),
                                    Flexible(child: SlideTransition(position: _subir, child: const _Ilustracion())),
                                    const SizedBox(height: AppTokens.espacioM),
                                    _MisterioDelDia(dia: nombreDelDia(sesion.hoy), tipo: sesion.tipoMisterio, colores: colores),
                                    const SizedBox(height: AppTokens.espacioM),
                                    Text(
                                      'El Rosario es la oración más hermosa que podemos ofrecer a la Virgen María',
                                      textAlign: TextAlign.center,
                                      style: textos.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: secciones.tituloInicio),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppTokens.espacioL, AppTokens.espacioS, AppTokens.espacioL, AppTokens.espacioS),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        EvitarConsejo(
                          child: AnclaConsejo(
                            consejo: Consejo.inicioComenzar,
                            // Al tocarlo la pantalla cambia al rezo, y eso ya cierra su consejo.
                            builder: (_, _) => FilledButton(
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
                        ),
                        // En una pantalla baja van lado a lado: apilados no dejarían ver el contenido.
                        if (_pantallaBaja(context))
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
    return ConsejosPantalla(
      consejos: const [Consejo.inicioComenzar, Consejo.inicioMisterios, Consejo.inicioCambiar, Consejo.inicioMenu],
      activo: sesion.enInicio,
      escondido: _menuAbierto,
      child: pantalla,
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

/// El dibujo del rosario ocupa el alto que sobra, entre [AppTokens.imagenInicioMinima] y
/// [AppTokens.imagenInicioMaxima].
class _Ilustracion extends StatelessWidget {
  const _Ilustracion();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTokens.imagenInicioMinima, maxHeight: AppTokens.imagenInicioMaxima),
      // Un Stack sin hijos fuera de Positioned no pide alto propio: así el dibujo no empuja a lo demás al medir.
      child: const Stack(children: [Positioned.fill(child: DibujoRosario())]),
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
      AnclaConsejo(consejo: Consejo.inicioMisterios, builder: _tarjeta);

  Widget _tarjeta(BuildContext context, VoidCallback usar) {
    final textos = Theme.of(context).textTheme;
    void abrir() {
      usar();
      showDialog<void>(context: context, builder: (_) => MisteriosDelDiaDialog(tipo: tipo, dia: dia));
    }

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
