import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/preferences_service.dart';
import '../theme/app_tokens.dart';
import '../theme/barras_sistema.dart';
import '../theme/seccion_colores.dart';
import '../widgets/control_tamano_texto.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/titulo_tarjeta.dart';

/// La primera vez que se abre la app: elegir el tamaño de la letra y empezar. Lo demás lo explican los consejos en
/// pantalla. Cerrarla con Empezar o con el botón Atrás del sistema la deja vista.
class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  /// El segundo toque de un doble toque no cierra también la pantalla de abajo.
  void _empezar(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    final colores = secciones.iniciales;
    final margen = AppTokens.espacioL + AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    return PopScope(
      onPopInvokedWithResult: (cerrada, _) {
        if (cerrada) context.read<PreferencesService>().marcarGuiaVista();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: estiloBarras(iconosParaTema(Theme.of(context).brightness)),
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: secciones.fondoInicio,
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // El contenido se desplaza si no cabe; el botón queda fijo y a la vista.
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: margen, vertical: AppTokens.espacioL),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Con letra muy grande el título se reduce lo justo para no partir una palabra.
                            Semantics(header: true, child: const TituloTarjeta('Bienvenido a Santo Rosario')),
                            const SizedBox(height: AppTokens.espacioS),
                            Text(
                              'Elige el tamaño de la letra. Después, la app te irá explicando cada cosa '
                              'mientras la usas.',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            const SizedBox(height: AppTokens.espacioL),
                            const Card(margin: EdgeInsets.zero, child: ControlTamanoTexto()),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: margen, vertical: AppTokens.espacioM),
                    child: FilledButton(
                      onPressed: () => _empezar(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: colores.boton,
                        foregroundColor: colores.sobreBoton,
                      ),
                      child: const EtiquetaBoton('Empezar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
