import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'logic/rosario_session.dart';
import 'screens/principal_screen.dart';
import 'services/biblioteca_service.dart';
import 'services/descarga_voces.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'services/rezo_con_voz.dart';
import 'services/servicios_dispositivo.dart';
import 'theme/app_theme.dart';
import 'theme/barras_sistema.dart';
import 'widgets/consejos_pantalla.dart';

/// Raíz de la app: proveedores, temas, idioma y escalado de texto.
class SantoRosarioApp extends StatelessWidget {
  const SantoRosarioApp({super.key, required this.preferencias, required this.notificaciones, required this.biblioteca, required this.servicios, this.reloj});

  final PreferencesService preferencias;
  final NotificationService notificaciones;
  final BibliotecaService biblioteca;

  /// Lo que la app pide al teléfono; en pruebas, dobles.
  final ServiciosDispositivo servicios;

  /// Reloj para pruebas; en la app es `DateTime.now`.
  final DateTime Function()? reloj;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: preferencias),
        ChangeNotifierProvider<NotificationService>.value(value: notificaciones),
        ChangeNotifierProvider<BibliotecaService>.value(value: biblioteca),
        Provider<ServiciosDispositivo>.value(value: servicios),
        ChangeNotifierProvider<DescargaVoces>.value(value: servicios.descargaVoces),
        ChangeNotifierProvider<RosarioSession>(create: (_) => RosarioSession(reloj: reloj)),
        ChangeNotifierProvider<RezoConVoz>(
          create: (context) {
            final dispositivo = context.read<ServiciosDispositivo>();
            return RezoConVoz(
              sesion: context.read<RosarioSession>(),
              motor: dispositivo.voz,
              pantalla: dispositivo.pantalla,
              preferencias: preferencias,
            );
          },
        ),
      ],
      child: Consumer<PreferencesService>(
        builder: (context, prefs, _) => MaterialApp(
          title: 'Santo Rosario',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.claro(altoContraste: prefs.useHighContrast, botonesGrandes: prefs.useLargeButtons),
          darkTheme: AppTheme.oscuro(altoContraste: prefs.useHighContrast, botonesGrandes: prefs.useLargeButtons),
          themeMode: prefs.themeMode,
          locale: const Locale('es', 'MX'),
          supportedLocales: const [Locale('es', 'MX'), Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            // El tamaño elegido en la app se suma al del sistema, una sola vez.
            final sistema = MediaQuery.textScalerOf(context).scale(16) / 16;
            final escala = (sistema * prefs.textScaleFactor).clamp(0.8, 3.0);
            // Los iconos de la barra de navegación siguen al tema; cada pantalla ajusta los de la barra de estado.
            final iconos = iconosParaTema(Theme.of(context).brightness);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: estiloBarras(iconos),
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
                child: child!,
              ),
            );
          },
          navigatorObservers: [observadorPantallas],
          home: const PrincipalScreen(),
        ),
      ),
    );
  }
}
