import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/voces_naturales.dart';
import '../theme/app_tokens.dart';

/// La licencia de uso de las voces naturales (OpenRAIL-M), tal como viene en la app.
class LicenciaVocesScreen extends StatelessWidget {
  const LicenciaVocesScreen({super.key});

  /// Abre la licencia encima de la pantalla actual; al volver, todo queda como estaba.
  static Future<void> abrir(BuildContext context) {
    return Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const LicenciaVocesScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: const Text('Licencia de las voces')),
      body: FutureBuilder<String>(
        future: rootBundle.loadString(licenciaDeLasVoces),
        builder: (context, instantanea) {
          if (instantanea.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppTokens.espacioM),
                child: Text('No se pudo abrir la licencia. Inténtalo de nuevo más tarde.'),
              ),
            );
          }
          final texto = instantanea.data;
          if (texto == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppTokens.espacioM + AppTokens.margenLateral(ancho),
              AppTokens.espacioM,
              AppTokens.espacioM + AppTokens.margenLateral(ancho),
              AppTokens.espacioM + MediaQuery.paddingOf(context).bottom,
            ),
            children: [SelectableText(texto, style: Theme.of(context).textTheme.bodyLarge)],
          );
        },
      ),
    );
  }
}
