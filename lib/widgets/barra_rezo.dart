import 'package:flutter/material.dart';

import '../logic/recorrido.dart';
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import 'capa_recorrido.dart';
import 'etiqueta_boton.dart';

/// Nombre de la parte: "Oraciones iniciales", "Misterios Gozosos" o el que eligió el usuario.
String nombreSeccion(PasoRosario paso, TipoMisterio tipo) => switch (paso.fuente) {
      MisteriosDelDia() => 'Misterios ${tipo.nombre}',
      GrupoMisterios(tipo: final grupo) => 'Misterios ${grupo.nombre}',
      _ => paso.nombreParte,
    };

/// Avance dentro de la parte: la vuelta si se repite; si no, la oración.
/// Los espacios son duros ("1 de 10" nunca se parte con letra grande).
String avanceSeccion(PasoRosario paso) => paso.totalVueltas > 1
    ? '${paso.vuelta + 1} de ${paso.totalVueltas}'
    : '${paso.indiceEnSeccion + 1} de ${paso.totalEnSeccion}';

/// Contexto del rezo, dicho una sola vez: inicio, sección con su avance y avance del rosario completo.
class BarraRezo extends StatelessWidget {
  const BarraRezo({
    super.key,
    required this.paso,
    required this.tipo,
    required this.progreso,
    required this.colores,
    required this.onSalir,
    this.onRezarConVoz,
  });

  final PasoRosario paso;
  final TipoMisterio tipo;

  /// Avance del rosario completo, de 0 a 1.
  final double progreso;
  final SeccionColores colores;

  /// Se llama solo si la persona confirma que quiere salir.
  final VoidCallback onSalir;

  /// La bocina "Rezar con voz". Con `null` (la voz ya está activa) no se muestra.
  final VoidCallback? onRezarConVoz;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AnclaRecorrido(
              paso: PasoRecorrido.rezoCasa,
              child: IconButton(
                onPressed: () => confirmarSalida(context, onSalir),
                icon: const Icon(Icons.home_outlined),
                tooltip: 'Volver al inicio',
                color: colores.acento,
                // La casita queda al ras del borde del contenido; el área de toque sigue siendo de 48 dp.
                alignment: AlignmentDirectional.centerStart,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  minimumSize: Size.square(AppTheme.altoBoton(context)),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.espacioXS),
            Expanded(
              child: Text(
                '${nombreSeccion(paso, tipo)} · ${avanceSeccion(paso)}',
                style: textos.titleSmall?.copyWith(color: colores.acento, fontWeight: FontWeight.w600),
              ),
            ),
            if (onRezarConVoz case final rezar?) ...[
              const SizedBox(width: AppTokens.espacioXS),
              AnclaRecorrido(
                paso: PasoRecorrido.rezoVoz,
                child: IconButton(
                  onPressed: rezar,
                  icon: const Icon(Icons.volume_up_outlined),
                  tooltip: 'Rezar con voz',
                  color: colores.acento,
                  // En espejo con la casita: al ras del borde derecho, con 48 dp de área de toque.
                  alignment: AlignmentDirectional.centerEnd,
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    minimumSize: Size.square(AppTheme.altoBoton(context)),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTokens.espacioS),
        Semantics(
          label: 'Progreso del rosario: ${(progreso * 100).round()} por ciento',
          excludeSemantics: true,
          child: AnclaRecorrido(
            paso: PasoRecorrido.rezoAvance,
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 6,
              borderRadius: BorderRadius.circular(AppTokens.radioS),
              color: colores.acento,
              backgroundColor: colores.suave,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pregunta antes de salir del rosario; si se confirma, llama a [onSalir].
Future<void> confirmarSalida(BuildContext context, VoidCallback onSalir) async {
  final salir = await showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      scrollable: true,
      title: const Text('¿Salir del rosario?'),
      content: const Text('Se perderá el avance de este rosario.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Salir')),
        FilledButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Seguir rezando')),
      ],
    ),
  );
  if (salir ?? false) onSalir();
}
