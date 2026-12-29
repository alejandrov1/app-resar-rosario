import 'package:app_resar_rosario/app.dart';
import 'package:app_resar_rosario/logic/consejos.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:app_resar_rosario/services/notification_service.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/rezo_con_voz.dart';
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';
import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/consejos_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'almacen_en_memoria.dart';
import 'fake_notifications_gateway.dart';
import 'servicios_falsos.dart';

/// Lunes 9 de noviembre de 2026, 8:00: tocan los misterios Gozosos.
final DateTime lunes = DateTime(2026, 11, 9, 8);

/// Preferencias de prueba, vacías o con [valores] ya guardados. La bienvenida y los consejos se dan por vistos para que
/// la app abra en Inicio y nada flote encima. Una prueba de la bienvenida pasa `{'pref_guia_vista': false}`; una de los
/// consejos, [sinConsejosVistos].
Future<PreferencesService> preferenciasDePrueba([Map<String, Object> valores = const {}]) async {
  SharedPreferences.setMockInitialValues({
    'pref_guia_vista': true,
    'pref_consejos_vistos': [for (final c in Consejo.values) c.id],
    ...valores,
  });
  return PreferencesService(await SharedPreferences.getInstance());
}

/// Preferencias de quien todavía no ha visto ningún consejo.
const Map<String, Object> sinConsejosVistos = {'pref_consejos_vistos': <String>[]};

/// Servicio de recordatorios con el doble del sistema. Usa las preferencias simuladas que ya estén puestas.
Future<NotificationService> notificacionesDePrueba(
  FakeNotificationsGateway gateway, {
  tz.TZDateTime Function()? ahora,
}) async {
  final servicio = NotificationService(
    gateway: gateway,
    now: ahora ?? () => tz.TZDateTime(tz.UTC, 2026, 11, 9, 6),
  );
  await servicio.initialize();
  return servicio;
}

/// Todo lo que necesita la app completa, con dobles.
Future<({PreferencesService preferencias, NotificationService notificaciones, FakeNotificationsGateway gateway, BibliotecaService biblioteca})>
    dependenciasDePrueba({Map<String, Object> preferencias = const {}, FakeNotificationsGateway? gateway, BibliotecaService? biblioteca}) async {
  final prefs = await preferenciasDePrueba(preferencias);
  final g = gateway ?? FakeNotificationsGateway();
  final b = biblioteca ?? BibliotecaService(almacen: AlmacenEnMemoria());
  await b.cargar();
  return (preferencias: prefs, notificaciones: await notificacionesDePrueba(g), gateway: g, biblioteca: b);
}

/// La app completa, lista para `pumpWidget`.
Future<Widget> appDePrueba({
  Map<String, Object> preferencias = const {},
  FakeNotificationsGateway? gateway,
  BibliotecaService? biblioteca,
  ServiciosDispositivo? servicios,
}) async {
  final d = await dependenciasDePrueba(preferencias: preferencias, gateway: gateway, biblioteca: biblioteca);
  return SantoRosarioApp(
    preferencias: d.preferencias,
    notificaciones: d.notificaciones,
    biblioteca: d.biblioteca,
    servicios: servicios ?? serviciosDePrueba(),
    reloj: () => lunes,
  );
}

/// Pone [hijo] dentro de una MaterialApp con los proveedores que usan las pantallas.
Widget envolver(
  Widget hijo, {
  required PreferencesService preferencias,
  RosarioSession? sesion,
  NotificationService? notificaciones,
  BibliotecaService? biblioteca,
  ServiciosDispositivo? servicios,
  ThemeData? tema,
}) {
  final laSesion = sesion ?? RosarioSession(reloj: () => lunes);
  final dispositivo = servicios ?? serviciosDePrueba();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PreferencesService>.value(value: preferencias),
      ChangeNotifierProvider<RosarioSession>.value(value: laSesion),
      ChangeNotifierProvider<BibliotecaService>.value(
        value: biblioteca ?? BibliotecaService(almacen: AlmacenEnMemoria()),
      ),
      Provider<ServiciosDispositivo>.value(value: dispositivo),
      ChangeNotifierProvider<DescargaVoces>.value(value: dispositivo.descargaVoces),
      ChangeNotifierProvider<RezoConVoz>(
        create: (_) => RezoConVoz(
          sesion: laSesion,
          motor: dispositivo.voz,
          pantalla: dispositivo.pantalla,
          preferencias: preferencias,
        ),
      ),
      if (notificaciones != null) ChangeNotifierProvider<NotificationService>.value(value: notificaciones),
    ],
    child: MaterialApp(theme: tema ?? AppTheme.claro(), navigatorObservers: [observadorPantallas], home: hijo),
  );
}
