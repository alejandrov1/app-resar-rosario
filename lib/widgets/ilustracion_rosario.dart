import 'package:flutter/material.dart';

/// La Virgen en oración, con el rosario en las manos, en Inicio. Sigue el tema: con fondo oscuro el manto es más
/// claro. Las imágenes salen de `tool/virgen_del_rosario.py`.
class IlustracionRosario extends StatelessWidget {
  const IlustracionRosario({super.key});

  @override
  Widget build(BuildContext context) {
    final version = Theme.of(context).brightness == Brightness.dark ? 'oscuro' : 'claro';
    return Image.asset(
      'assets/images/virgen-$version.webp',
      semanticLabel: 'La Virgen María en oración, con un rosario en las manos',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Al cambiar de tema se queda la anterior hasta que la nueva está lista: no parpadea.
      gaplessPlayback: true,
    );
  }
}
