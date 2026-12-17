import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'logic/voces_naturales.dart';
import 'services/almacen_rosarios.dart';
import 'services/biblioteca_service.dart';
import 'services/notification_service.dart';
import 'services/notifications_gateway.dart';
import 'services/preferences_service.dart';
import 'services/servicios_dispositivo.dart';
import 'services/zona_horaria.dart';
import 'theme/barras_sistema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // La app dibuja hasta el borde (Android 15 ya lo hace): las barras del sistema son transparentes.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(estiloBarras(Brightness.dark));
  LicenseRegistry.addLicense(() async* {
    final licencia = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Lora'], licencia);
  });
  LicenseRegistry.addLicense(() async* {
    final licencia = await rootBundle.loadString(licenciaDeLasVoces);
    yield LicenseEntryWithLineBreaks(const ['Supertonic 3 (voces naturales, Supertone)'], licencia);
  });
  await configurarZonaHoraria();

  final preferencias = PreferencesService(await SharedPreferences.getInstance());
  final notificaciones = NotificationService(
    gateway: FlutterNotificationsGateway(),
    maxPending: Platform.isIOS ? 64 : null, // iOS guarda como máximo 64 avisos pendientes
  );
  await notificaciones.initialize(); // nunca lanza: si algo falla queda "no disponible"

  Directory carpeta;
  try {
    carpeta = await getApplicationSupportDirectory();
  } catch (error) {
    debugPrint('No se encontró la carpeta de datos: $error');
    carpeta = Directory.systemTemp;
  }
  final biblioteca = BibliotecaService(almacen: AlmacenArchivo(carpeta));
  await biblioteca.cargar(); // nunca lanza: si algo falla, la app sigue con lo protegido

  final servicios = ServiciosDispositivo.reales(preferencias: preferencias);
  await servicios.descargaVoces.revisar(); // nunca lanza: si falta algo, quedan "no descargadas"

  runApp(SantoRosarioApp(
    preferencias: preferencias,
    notificaciones: notificaciones,
    biblioteca: biblioteca,
    servicios: servicios,
  ));
}
