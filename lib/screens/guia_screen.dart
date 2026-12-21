import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import '../widgets/control_tamano_texto.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/ilustracion_guia.dart';
import '../widgets/titulo_tarjeta.dart';

/// Un paso de la guía: su dibujo, su título y su texto.
typedef _Paso = ({Ilustracion ilustracion, String titulo, String texto});

const List<_Paso> _pasos = [
  (
    ilustracion: Ilustracion.bienvenida,
    titulo: 'Bienvenido a Santo Rosario',
    texto: 'Te mostramos en un minuto cómo usar la app. Puedes saltar esta guía cuando quieras y volver a verla '
        'desde el menú.',
  ),
  (
    ilustracion: Ilustracion.rezo,
    titulo: 'Reza paso a paso',
    texto: 'Toca «Comenzar a Rezar». La app te muestra cada oración en orden: toca «Continuar» para avanzar y la '
        'flecha para regresar. La barra de arriba te dice cuánto llevas.',
  ),
  (
    ilustracion: Ilustracion.voz,
    titulo: 'Reza en voz alta',
    texto: 'Toca la bocina para que la app rece contigo. En Configuración eliges la voz y la velocidad; las voces con '
        'IA suenan más naturales.',
  ),
  (
    ilustracion: Ilustracion.rosarios,
    titulo: 'Tus rosarios',
    texto: 'En «Mis rosarios» puedes crear tu propia versión: agrega partes y oraciones y cambia su orden. También '
        'eliges qué rosario empieza al tocar «Comenzar a Rezar».',
  ),
  (
    ilustracion: Ilustracion.oraciones,
    titulo: 'Tus oraciones',
    texto: 'En «Mis oraciones» guardas tus oraciones: escríbelas, pégalas o léelas de una hoja impresa con la cámara. '
        'También puedes copiarlas y compartirlas.',
  ),
  (
    ilustracion: Ilustracion.recordatorios,
    titulo: 'Recordatorios',
    texto: 'En «Agendar Rosario» programas un aviso o una alarma para rezar a tu hora, los días que tú elijas.',
  ),
  (
    ilustracion: Ilustracion.letra,
    titulo: 'A tu medida',
    texto: 'Elige aquí el tamaño de la letra. En Configuración también puedes activar alto contraste, botones grandes '
        'y el tema oscuro.',
  ),
];

/// La guía de la app: 7 pasos que se cambian con los botones o deslizando. Terminarla, saltarla o cerrarla con el
/// botón Atrás del sistema la deja vista.
class GuiaScreen extends StatefulWidget {
  const GuiaScreen({super.key});

  @override
  State<GuiaScreen> createState() => _GuiaScreenState();
}

class _GuiaScreenState extends State<GuiaScreen> {
  /// Tras cada cambio de paso, los botones Atrás, Siguiente y Empezar no responden este tiempo: el paso cambia a
  /// mitad de la animación (o al instante, sin animaciones) y el segundo toque de un doble toque caería en el paso
  /// nuevo, saltándose uno o cerrando la guía antes del último.
  static const Duration _pausaTrasCambio = Duration(milliseconds: 400);

  final PageController _paginas = PageController();
  Timer? _pausa;
  bool _enPausa = false;
  int _paso = 0;

  bool get _esUltimo => _paso == _pasos.length - 1;

  @override
  void dispose() {
    _pausa?.cancel();
    _paginas.dispose();
    super.dispose();
  }

  /// Empieza la pausa en la que los botones de paso ignoran los toques.
  void _pausar() {
    _enPausa = true;
    _pausa?.cancel();
    _pausa = Timer(_pausaTrasCambio, () => _enPausa = false);
  }

  /// Sin animaciones (lo pide el teléfono), el paso cambia de golpe.
  void _irA(int paso) {
    if (_enPausa) return;
    _pausar();
    if (MediaQuery.disableAnimationsOf(context)) {
      _paginas.jumpToPage(paso);
    } else {
      _paginas.animateToPage(paso, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final colores = secciones.iniciales;
    final margen = AppTokens.espacioL + AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    return PopScope(
      // Empezar, Saltar y el botón Atrás del sistema cierran la guía: las tres la dejan vista.
      onPopInvokedWithResult: (cerrada, _) {
        if (cerrada) context.read<PreferencesService>().marcarGuiaVista();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarras(iconosParaTema(Theme.of(context).brightness)),
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: secciones.fondoInicio,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _Barra(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                        child: const EtiquetaBoton('Saltar'),
                      ),
                    ),
                  ),
                  // Cada paso se desplaza solo si no cabe; los botones quedan fijos y a la vista.
                  Expanded(
                    child: PageView.builder(
                      controller: _paginas,
                      itemCount: _pasos.length,
                      onPageChanged: (paso) {
                        _pausar();
                        setState(() => _paso = paso);
                      },
                      itemBuilder: (_, i) => _Pagina(_pasos[i], margen: margen),
                    ),
                  ),
                  _Barra(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          container: true,
                          liveRegion: true,
                          label: 'Paso ${_paso + 1}\u00A0de\u00A0${_pasos.length}',
                          child: ExcludeSemantics(child: _Puntos(actual: _paso, total: _pasos.length)),
                        ),
                        const SizedBox(height: AppTokens.espacioS),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (_paso > 0)
                              Flexible(
                                child: TextButton(
                                  onPressed: () => _irA(_paso - 1),
                                  style: TextButton.styleFrom(foregroundColor: secciones.tituloInicio),
                                  child: const EtiquetaBoton('Atrás'),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            const SizedBox(width: AppTokens.espacioM),
                            Flexible(
                              child: FilledButton(
                                onPressed: _esUltimo
                                    ? () {
                                        if (!_enPausa) Navigator.pop(context);
                                      }
                                    : () => _irA(_paso + 1),
                                style: FilledButton.styleFrom(
                                  backgroundColor: colores.boton,
                                  foregroundColor: colores.sobreBoton,
                                ),
                                child: EtiquetaBoton(_esUltimo ? 'Empezar' : 'Siguiente'),
                              ),
                            ),
                          ],
                        ),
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

/// Franja fija de arriba o de abajo, con el ancho máximo del contenido.
class _Barra extends StatelessWidget {
  const _Barra({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioL, vertical: AppTokens.espacioS),
          child: child,
        ),
      ),
    );
  }
}

class _Pagina extends StatelessWidget {
  const _Pagina(this.paso, {required this.margen});

  final _Paso paso;

  /// Margen a cada lado: con el ancho máximo del contenido en tabletas.
  final double margen;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(margen, AppTokens.espacioM, margen, AppTokens.espacioM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IlustracionGuia(paso.ilustracion),
          const SizedBox(height: AppTokens.espacioL),
          // Con letra muy grande el título se reduce lo justo para no partir una palabra.
          Semantics(header: true, child: TituloTarjeta(paso.titulo)),
          const SizedBox(height: AppTokens.espacioS),
          Text(paso.texto, style: Theme.of(context).textTheme.bodyLarge),
          // El último paso trae el control de Configuración: al moverlo, la guía cambia de tamaño en ese momento.
          if (paso.ilustracion == Ilustracion.letra) ...[
            const SizedBox(height: AppTokens.espacioL),
            const Card(margin: EdgeInsets.zero, child: ControlTamanoTexto()),
          ],
        ],
      ),
    );
  }
}

/// Un punto por paso; el actual, más largo y del color del botón.
class _Puntos extends StatelessWidget {
  const _Puntos({required this.actual, required this.total});

  final int actual;
  final int total;

  @override
  Widget build(BuildContext context) {
    final activo = context.secciones.iniciales.boton;
    final inactivo = Theme.of(context).colorScheme.outlineVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioXS),
            child: SizedBox(
              width: i == actual ? 24 : 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i == actual ? activo : inactivo,
                  borderRadius: BorderRadius.circular(AppTokens.radioS),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
