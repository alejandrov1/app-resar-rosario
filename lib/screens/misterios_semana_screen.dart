import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/oraciones.dart';
import '../logic/rosario_session.dart';
import '../models/prayer_models.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Orden de siempre de los grupos de misterios.
const List<TipoMisterio> ordenDeLosMisterios = [
  TipoMisterio.gozosos,
  TipoMisterio.luminosos,
  TipoMisterio.dolorosos,
  TipoMisterio.gloriosos,
];

/// Los días en que se reza [tipo], por ejemplo "Lunes y sábado".
String diasDe(TipoMisterio tipo) {
  final dias = [
    for (var d = DateTime.monday; d <= DateTime.sunday; d++)
      if (misterioPorDia[d] == tipo) nombresDias[d - 1],
  ];
  return [dias.first, ...dias.skip(1).map((d) => d.toLowerCase())].join(' y ');
}

/// Qué se medita cada día de la semana. Es solo de lectura y abre en el grupo de hoy.
class MisteriosSemanaScreen extends StatefulWidget {
  const MisteriosSemanaScreen({super.key});

  @override
  State<MisteriosSemanaScreen> createState() => _MisteriosSemanaScreenState();
}

class _MisteriosSemanaScreenState extends State<MisteriosSemanaScreen> {
  final _hoy = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _hoy.currentContext;
      if (contexto != null) Scrollable.ensureVisible(contexto);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hoy = misterioDelDia(context.read<RosarioSession>().hoy);
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    return Scaffold(
      appBar: AppBar(title: const Text('Misterios de la semana')),
      // Las 4 tarjetas se construyen siempre: así se puede llevar a la vista la de hoy al abrir.
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          AppTokens.entreTarjetas + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < ordenDeLosMisterios.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
              _TarjetaGrupo(
                key: ordenDeLosMisterios[i] == hoy ? _hoy : null,
                tipo: ordenDeLosMisterios[i],
                esHoy: ordenDeLosMisterios[i] == hoy,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TarjetaGrupo extends StatelessWidget {
  const _TarjetaGrupo({super.key, required this.tipo, required this.esHoy});

  final TipoMisterio tipo;
  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme.bodyLarge;
    final misterios = misteriosPorTipo[tipo]!;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Misterios ${tipo.nombre.toLowerCase()}', style: AppTheme.tituloTarjeta(context))),
                if (esHoy) const _MarcaHoy(),
              ],
            ),
            const SizedBox(height: AppTokens.espacioXS),
            Text(diasDe(tipo), style: AppTheme.resumen(context)),
            const SizedBox(height: AppTokens.espacioS),
            for (var m = 0; m < misterios.length; m++)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.espacioXS),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${m + 1}.', style: texto),
                    const SizedBox(width: AppTokens.espacioS),
                    Expanded(child: Text(misterios[m], style: texto)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Etiqueta "Hoy" de la tarjeta del grupo que se reza hoy.
class _MarcaHoy extends StatelessWidget {
  const _MarcaHoy();

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: esquema.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radioS),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS, vertical: AppTokens.espacioXS),
        child: Text('Hoy', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: esquema.onSecondaryContainer)),
      ),
    );
  }
}
