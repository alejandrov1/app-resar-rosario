import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Pregunta si un rosario nuevo anuncia los misterios del día. "Sí" y "No" se ven iguales: ninguna respuesta viene
/// marcada. Devuelve `true` (sí), `false` (no) o `null` si la persona cancela.
Future<bool?> preguntarAnuncioDelDia(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (dialogo) => AlertDialog(
      scrollable: true,
      title: const Text('¿Quieres que se anuncien los misterios del día?'),
      content: const Text(
        'Al empezar cada misterio, la app dice cuál toca según el día. Después puedes cambiarlo con «Editar».',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogo), child: const EtiquetaBoton('Cancelar')),
        OutlinedButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('No')),
        OutlinedButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Sí')),
      ],
    ),
  );
}
