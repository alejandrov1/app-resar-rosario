import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Acción que borra o pierde algo, dentro de un aviso: en rojo y sin relleno, para que no sea lo más llamativo.
class BotonDestructivo extends StatelessWidget {
  const BotonDestructivo({super.key, required this.texto, required this.onPressed});

  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
      child: EtiquetaBoton(texto),
    );
  }
}
