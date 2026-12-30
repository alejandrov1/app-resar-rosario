import 'package:flutter/material.dart';

/// La Virgen rodeada por el rosario, en Inicio. Sigue el tema: con fondo oscuro las cuentas son más claras. Las imágenes
/// salen de `tool/virgen_del_rosario.py`.
class IlustracionRosario extends StatelessWidget {
  const IlustracionRosario({super.key});

  @override
  Widget build(BuildContext context) {
    final version = Theme.of(context).brightness == Brightness.dark ? 'oscuro' : 'claro';
    return Image.asset(
      'assets/images/virgen-$version.webp',
      semanticLabel: 'La Virgen María rodeada por un rosario',
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Al cambiar de tema se queda la anterior hasta que la nueva está lista: no parpadea.
      gaplessPlayback: true,
    );
  }
}
