import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Encabezado de una sección de la pantalla. El lector de pantalla lo anuncia como encabezado.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.espacioS),
        child: Text(texto, style: AppTheme.encabezado(context)),
      ),
    );
  }
}
