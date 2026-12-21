import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/rosario_de_inicio.dart';
import '../services/biblioteca_service.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Hoja "Elige qué rosario empieza": el tradicional y los rosarios propios que se pueden rezar, en el orden de
/// "Mis rosarios", con el elegido marcado. Tocar uno lo guarda y cierra la hoja.
Future<void> mostrarElegirRosarioDeInicio(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      // Con letra grande en horizontal, la hoja puede crecer hasta la pantalla entera: un nombre largo ocupa varias
      // líneas y debe caber completo.
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _ElegirRosarioDeInicio(),
    );

class _ElegirRosarioDeInicio extends StatelessWidget {
  const _ElegirRosarioDeInicio();

  @override
  Widget build(BuildContext context) {
    final preferencias = context.watch<PreferencesService>();
    final biblioteca = context.watch<BibliotecaService>();
    final oraciones = biblioteca.mapaOraciones;
    final propios = biblioteca.rosariosPropios;
    final elegido = rosarioDeInicio(id: preferencias.rosarioDeInicio, propios: propios, oraciones: oraciones);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTokens.espacioL, 0, AppTokens.espacioL, AppTokens.espacioS),
              child: Semantics(
                header: true,
                child: Text('Elige qué rosario empieza', style: AppTheme.tituloTarjeta(context)),
              ),
            ),
            for (final r in rosariosParaInicio(propios, oraciones))
              ListTile(
                selected: r.id == elegido.id,
                leading: Icon(r.id == elegido.id ? Icons.check_circle : Icons.circle_outlined),
                title: Text(r.nombre),
                onTap: () {
                  // El tradicional se guarda como "sin elección".
                  preferencias.elegirRosarioDeInicio(r.id == rosarioTradicional.id ? null : r.id);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}
