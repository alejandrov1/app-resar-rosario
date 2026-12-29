import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/consejos.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import 'consejos_pantalla.dart';
import 'etiqueta_boton.dart';

/// Los controles de abajo mientras la voz reza o está en pausa.
@immutable
class ControlesVoz {
  const ControlesVoz({
    required this.enPausa,
    required this.velocidad,
    required this.onPausarOReanudar,
    required this.onVelocidad,
    required this.onDetener,
    this.preparando = false,
    this.onConsejoEntendido,
    this.anunciarConsejo = true,
  });

  final bool enPausa;

  /// La velocidad actual: "Lenta", "Normal" o "Rápida".
  final String velocidad;
  final VoidCallback onPausarOReanudar;
  final VoidCallback onVelocidad;
  final VoidCallback onDetener;

  /// La voz se está generando: arriba de la fila aparece "Preparando la voz…".
  final bool preparando;

  /// Si no es `null`, encima de la fila va el consejo que explica estos controles, y "Entendido" llama a esto. No
  /// flota: ocupa su renglón y no tapa lo que se reza.
  final VoidCallback? onConsejoEntendido;

  /// Falso cuando la voz ya avanzó de paso: el lector de pantalla no lo repite encima de cada oración.
  final bool anunciarConsejo;
}

/// Estructura de cada paso del rezo: el fondo de la sección y una tarjeta con la [barra] arriba,
/// el [cuerpo] que se desplaza y los botones fijos abajo.
class PasoOracionLayout extends StatelessWidget {
  const PasoOracionLayout({
    super.key,
    required this.colores,
    required this.barra,
    required this.cuerpo,
    required this.onSiguiente,
    this.onAnterior,
    this.textoSiguiente = 'Continuar',
    this.claveCuerpo,
    this.voz,
  });

  /// Con menos alto que esto (horizontal con letra grande), la barra se desplaza junto con el cuerpo
  /// para que los botones nunca se corten.
  static const double altoMinimoBarraFija = 400;

  /// Hasta esta escala de letra el mínimo es [altoMinimoBarraFija]. Por encima crece en proporción a la letra,
  /// porque la barra (con su contador sin partir) ocupa más líneas.
  static const double escalaSinAjusteBarra = 2;

  /// De los 200 dp que [altoMinimoBarraFija] deja al texto, lo que puede tomar el consejo de la voz.
  static const double cedidoAlConsejo = 96;

  final SeccionColores colores;
  final Widget barra;

  /// Contenido del paso. No debe tener su propio desplazamiento: el layout ya lo da.
  final Widget cuerpo;
  final VoidCallback onSiguiente;

  /// Si es `null`, no se muestra el botón para retroceder.
  final VoidCallback? onAnterior;
  final String textoSiguiente;

  /// Cambia en cada paso para que el cuerpo empiece arriba.
  final Key? claveCuerpo;

  /// Con la voz activa: "Pausar" o "Reanudar" pasa a ser la acción principal, "Continuar" queda como botón cuadrado y
  /// aparecen "Velocidad" y "Detener voz".
  final ControlesVoz? voz;

  @override
  Widget build(BuildContext context) {
    // El fondo cambia con la variante (degradado saturado, blanco o negro): los iconos se eligen según el color
    // real de arriba (barra de estado) y de abajo (barra de navegación).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: estiloBarras(iconosSobre(colores.fondo.first), iconosNavegacion: iconosSobre(colores.fondo.last)),
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colores.fondo),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.espacioM),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      key: const ValueKey('relleno-tarjeta-rezo'),
                      padding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioL),
                      child: LayoutBuilder(
                        builder: (context, limites) {
                          final escala = MediaQuery.textScalerOf(context).scale(1);
                          final factor = escala > escalaSinAjusteBarra ? escala / escalaSinAjusteBarra : 1.0;
                          final voz = this.voz;
                          // Con "Botones grandes" crecen la barra, los botones de abajo y la fila de la voz.
                          final extraBotones =
                              (AppTheme.altoBoton(context) - AppTokens.botonNormal) * (voz == null ? 2 : 3);
                          final extraConsejo = voz?.onConsejoEntendido == null
                              ? 0.0
                              : max(
                                  0.0,
                                  TextoConsejo.alto(context, Consejo.vozControles, limites.maxWidth) +
                                      AppTokens.espacioS -
                                      cedidoAlConsejo,
                                );
                          final barraFija =
                              limites.maxHeight >= altoMinimoBarraFija * factor + extraBotones + extraConsejo;
                          final tira = voz == null ? null : _TiraVoz(colores: colores, voz: voz);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (barraFija) ...[barra, const SizedBox(height: AppTokens.espacioM)],
                              Expanded(
                                child: SingleChildScrollView(
                                  key: claveCuerpo,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // Con el consejo de la voz abierto, él y su fila van primero: más abajo podrían
                                      // quedar fuera de la vista.
                                      if (!barraFija && voz?.onConsejoEntendido != null) ...[
                                        ?tira,
                                        const SizedBox(height: AppTokens.espacioM),
                                      ],
                                      if (!barraFija) ...[barra, const SizedBox(height: AppTokens.espacioM)],
                                      // Con poco alto, la fila de la voz se desplaza con el texto para que el botón
                                      // principal siempre quepa.
                                      if (!barraFija && tira != null && voz?.onConsejoEntendido == null) ...[
                                        tira,
                                        const SizedBox(height: AppTokens.espacioM),
                                      ],
                                      cuerpo,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTokens.espacioM),
                              if (barraFija && tira != null) ...[tira, const SizedBox(height: AppTokens.espacioS)],
                              _Botones(
                                colores: colores,
                                onAnterior: onAnterior,
                                onSiguiente: onSiguiente,
                                texto: textoSiguiente,
                                voz: voz,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Velocidad" y "Detener voz" en una fila, con el mismo tamaño de letra: el botón de velocidad muestra solo "Lenta",
/// "Normal" o "Rápida", y el lector de pantalla oye "Velocidad: Normal".
class _TiraVoz extends StatelessWidget {
  const _TiraVoz({required this.colores, required this.voz});

  final SeccionColores colores;
  final ControlesVoz voz;

  @override
  Widget build(BuildContext context) {
    final estilo = TextButton.styleFrom(
      foregroundColor: colores.acento,
      minimumSize: Size.square(AppTheme.altoBoton(context)),
    );
    final fila = Row(
      // Con clave: al aparecer o desaparecer el aviso, estos botones son los mismos y el lector de pantalla no pierde
      // su lugar.
      key: const ValueKey('tira-voz'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Semantics(
            label: 'Velocidad: ${voz.velocidad}',
            container: true,
            button: true,
            excludeSemantics: true,
            onTap: voz.onVelocidad,
            child: TextButton.icon(
              key: const ValueKey('velocidad-voz'),
              onPressed: voz.onVelocidad,
              style: estilo,
              icon: const Icon(Icons.speed),
              label: EtiquetaBoton(voz.velocidad),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.espacioS),
        Flexible(
          child: TextButton.icon(
            onPressed: voz.onDetener,
            style: estilo,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const EtiquetaBoton('Detener voz'),
          ),
        ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (voz.onConsejoEntendido case final entendido?) ...[
          Material(
            color: context.secciones.consejo,
            shape: FormaConsejo(punta: null, arriba: false, borde: context.secciones.bordeConsejo),
            child: TextoConsejo(
              consejo: Consejo.vozControles,
              onEntendido: entendido,
              anunciar: voz.anunciarConsejo,
            ),
          ),
          const SizedBox(height: AppTokens.espacioS),
        ],
        if (voz.preparando) ...[
          Semantics(
            liveRegion: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: colores.acento)),
                const SizedBox(width: AppTokens.espacioS),
                Flexible(
                  child: Text(
                    'Preparando la voz…',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colores.acento),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.espacioS),
        ],
        fila,
      ],
    );
  }
}

/// Botón cuadrado para retroceder y botón principal que ocupa el resto. Las etiquetas no se parten:
/// si no caben, se reducen. Con la voz activa, el principal es "Pausar" o "Reanudar" y "Continuar" queda cuadrado.
class _Botones extends StatelessWidget {
  const _Botones({
    required this.colores,
    required this.onAnterior,
    required this.onSiguiente,
    required this.texto,
    required this.voz,
  });

  final SeccionColores colores;
  final VoidCallback? onAnterior;
  final VoidCallback onSiguiente;
  final String texto;
  final ControlesVoz? voz;

  @override
  Widget build(BuildContext context) {
    final alto = AppTheme.altoBoton(context);
    final cuadrado = IconButton.styleFrom(
      minimumSize: Size.square(alto),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radioM)),
    );
    final colorPrincipal = FilledButton.styleFrom(backgroundColor: colores.boton, foregroundColor: colores.sobreBoton);
    final voz = this.voz;
    return Row(
      children: [
        if (onAnterior != null) ...[
          AnclaConsejo(
            consejo: Consejo.rezoAnterior,
            builder: (_, _) => IconButton.outlined(
              onPressed: onAnterior,
              tooltip: 'Paso anterior',
              icon: const Icon(Icons.chevron_left),
              style: cuadrado,
            ),
          ),
          const SizedBox(width: AppTokens.espacioM),
        ],
        Expanded(
          child: EvitarConsejo(
            child: voz == null
                ? AnclaConsejo(
                    consejo: Consejo.rezoContinuar,
                    builder: (_, _) => FilledButton(
                      onPressed: onSiguiente,
                      style: colorPrincipal,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(texto, maxLines: 1),
                            const SizedBox(width: AppTokens.espacioS),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: voz.onPausarOReanudar,
                    style: colorPrincipal,
                    icon: Icon(voz.enPausa ? Icons.play_arrow : Icons.pause),
                    label: EtiquetaBoton(voz.enPausa ? 'Reanudar' : 'Pausar'),
                  ),
          ),
        ),
        if (voz != null) ...[
          const SizedBox(width: AppTokens.espacioM),
          IconButton.outlined(
            onPressed: onSiguiente,
            tooltip: texto,
            icon: const Icon(Icons.chevron_right),
            style: cuadrado,
          ),
        ],
      ],
    );
  }
}
