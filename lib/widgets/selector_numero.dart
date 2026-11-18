import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Elegir un número con botones de menos y más.
class SelectorNumero extends StatelessWidget {
  const SelectorNumero({
    super.key,
    required this.valor,
    required this.minimo,
    required this.maximo,
    required this.etiqueta,
    required this.onCambio,
  });

  final int valor;
  final int minimo;
  final int maximo;
  final String etiqueta;
  final ValueChanged<int> onCambio;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.outlined(
          onPressed: valor > minimo ? () => onCambio(valor - 1) : null,
          icon: const Icon(Icons.remove),
          tooltip: 'Menos',
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            label: '$etiqueta: $valor',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$valor', style: Theme.of(context).textTheme.headlineMedium),
              ),
            ),
          ),
        ),
        IconButton.outlined(
          onPressed: valor < maximo ? () => onCambio(valor + 1) : null,
          icon: const Icon(Icons.add),
          tooltip: 'Más',
        ),
      ],
    );
  }
}
