import 'package:flutter/material.dart';

import 'boton_destructivo.dart';
import 'etiqueta_boton.dart';

/// Pregunta si se descartan los cambios sin guardar. Devuelve `true` solo si la persona elige descartar.
Future<bool> confirmarDescarte(BuildContext context) async {
  final descartar = await showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      scrollable: true,
      title: const Text('¿Descartar los cambios?'),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Seguir editando')),
        BotonDestructivo(texto: 'Descartar', onPressed: () => Navigator.pop(dialogo, true)),
      ],
    ),
  );
  return descartar ?? false;
}
