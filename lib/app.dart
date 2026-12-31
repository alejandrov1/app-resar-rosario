import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'logic/recorrido.dart';
import 'logic/rosario_session.dart';
import 'screens/agendar_rosario_screen.dart';
import 'screens/configuracion_screen.dart';
import 'screens/mis_oraciones_screen.dart';
import 'screens/mis_rosarios_screen.dart';
import 'screens/principal_screen.dart';
import 'services/biblioteca_service.dart';
import 'services/descarga_voces.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'services/recorrido_guiado.dart';
import 'services/rezo_con_voz.dart';
import 'services/servicios_dispositivo.dart';
import 'theme/app_theme.dart';
import 'theme/barras_sistema.dart';
import 'widgets/capa_recorrido.dart';

/// Raíz de la app: proveedores, temas, idioma y escalado de texto.
class SantoRosarioApp extends StatefulWidget {
  const SantoRosarioApp({super.key, required this.preferencias, required this.notificaciones, required this.biblioteca, required this.servicios, this.reloj});

  final PreferencesService preferencias;
  final NotificationService notificaciones;
  final BibliotecaService biblioteca;

  /// Lo que la app pide al teléfono; en pruebas, dobles.
  final ServiciosDispositivo servicios;

  /// Reloj para pruebas; en la app es `DateTime.now`.
  final DateTime Function()? reloj;

  @override
  State<SantoRosarioApp> createState() => _SantoRosarioAppState();
}

class _SantoRosarioAppState extends State<SantoRosarioApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navegador = GlobalKey<NavigatorState>();
  late final RosarioSession _sesion = RosarioSession(reloj: widget.reloj);
  late final RecorridoGuiado _recorrido = RecorridoGuiado(
    preferencias: widget.preferencias,
    sesion: _sesion,
    navegador: _navegador,
    pantallas: {
      LugarRecorrido.misRosarios: () => MaterialPageRoute<void>(builder: (_) => const MisRosariosScreen()),
      LugarRecorrido.misOraciones: () => MaterialPageRoute<void>(builder: (_) => const MisOracionesScreen()),
      LugarRecorrido.agendar: () => MaterialPageRoute<void>(builder: (_) => const AgendarRosarioScreen()),
      LugarRecorrido.configuracion: () => MaterialPageRoute<void>(builder: (_) => const ConfiguracionScreen()),
    },
  );

  /// Lo último que dijo el navegador: si Atrás tiene algo que cerrar dentro de la app.
  bool _navegadorPuedeRegresar = false;

  @override
  void initState() {
    super.initState();
    // Antes de que exista MaterialApp: así, durante el recorrido, Atrás llega primero aquí.
    WidgetsBinding.instance.addObserver(this);
    _recorrido.addListener(_avisarAtras);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recorrido.dispose();
    _sesion.dispose();
    super.dispose();
  }

  /// En Inicio, Android cierra la app con Atrás sin preguntar, salvo que se le avise que aquí se atiende.
  void _avisarAtras() =>
      SystemNavigator.setFrameworkHandlesBack(_navegadorPuedeRegresar || _recorrido.activo);

  bool _alNavegar(NavigationNotification aviso) {
    _navegadorPuedeRegresar = aviso.canHandlePop;
    final estado = WidgetsBinding.instance.lifecycleState;
    if (estado != null && estado != AppLifecycleState.detached) _avisarAtras();
    return true;
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_recorrido.activo) return false;
    _recorrido.anterior();
    return true;
  }

  /// El gesto de Atrás de Android 14 y posteriores, que anima la pantalla que se va: aquí solo retrocede un paso.
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _recorrido.activo;

  @override
  void handleCommitBackGesture() => _recorrido.anterior();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PreferencesService>.value(value: widget.preferencias),
        ChangeNotifierProvider<NotificationService>.value(value: widget.notificaciones),
        ChangeNotifierProvider<BibliotecaService>.value(value: widget.biblioteca),
        Provider<ServiciosDispositivo>.value(value: widget.servicios),
        ChangeNotifierProvider<DescargaVoces>.value(value: widget.servicios.descargaVoces),
        ChangeNotifierProvider<RosarioSession>.value(value: _sesion),
        ChangeNotifierProvider<RecorridoGuiado>.value(value: _recorrido),
        ChangeNotifierProvider<RezoConVoz>(
          create: (context) {
            final dispositivo = context.read<ServiciosDispositivo>();
            return RezoConVoz(
              sesion: context.read<RosarioSession>(),
              motor: dispositivo.voz,
              pantalla: dispositivo.pantalla,
              preferencias: widget.preferencias,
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
                child: CapaRecorrido(child: child!),
              ),
            );
          },
          navigatorKey: _navegador,
          onNavigationNotification: _alNavegar,
          home: const PrincipalScreen(),
        ),
      ),
    );
  }
}
