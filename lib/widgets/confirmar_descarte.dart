import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Pregunta si se descartan los cambios sin guardar. Devuelve `true` solo si la persona elige descartar.
Future<bool> confirmarDescarte(BuildContext context) async {
  final descartar = await showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      scrollable: true,
      title: const Text('¿Descartar los cambios?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Seguir editando')),
        FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Descartar')),
      ],
    ),
  );
  return descartar ?? false;
}
