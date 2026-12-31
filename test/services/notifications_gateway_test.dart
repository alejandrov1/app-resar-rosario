import 'package:app_resar_rosario/services/notifications_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registra solo las llamadas de cancelación; el resto del plugin no se usa aquí.
class _PluginStub implements FlutterLocalNotificationsPlugin {
  _PluginStub({this.android, this.ios, this.lanzamiento});

  final AndroidFlutterLocalNotificationsPlugin? android;
  final IOSFlutterLocalNotificationsPlugin? ios;
  final List<String> llamadas = [];

  /// Lo que responde `getNotificationAppLaunchDetails`; `null` hace que falle.
  final NotificationAppLaunchDetails? lanzamiento;

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() async {
    final detalles = lanzamiento;
    if (detalles == null) throw PlatformException(code: 'error');
    return detalles;
  }

  @override
  Future<void> cancelAll() async => llamadas.add('cancelAll');

  @override
  Future<void> cancelAllPendingNotifications() async => llamadas.add('cancelAllPendingNotifications');

  @override
  T? resolvePlatformSpecificImplementation<T extends FlutterLocalNotificationsPlatform>() {
    if (T == AndroidFlutterLocalNotificationsPlugin) return android as T?;
    if (T == IOSFlutterLocalNotificationsPlugin) return ios as T?;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AndroidStub implements AndroidFlutterLocalNotificationsPlugin {
  int pidioPantallaCompleta = 0;

  @override
  Future<bool?> areNotificationsEnabled() async => true;

  @override
  Future<bool?> canScheduleExactNotifications() async => true;

  @override
  Future<bool?> requestFullScreenIntentPermission() async {
    pidioPantallaCompleta++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IosStub implements IOSFlutterLocalNotificationsPlugin {
  @override
  Future<NotificationsEnabledOptions?> checkPermissions() async => const NotificationsEnabledOptions(
        isEnabled: true,
        isSoundEnabled: true,
        isAlertEnabled: true,
        isBadgeEnabled: true,
        isProvisionalEnabled: false,
        isCriticalEnabled: false,
        isProvidesAppNotificationSettingsEnabled: false,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('santo_rosario/pantalla_completa');

  void responderCanal(Future<Object?> Function(MethodCall) respuesta) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(canal, respuesta);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(canal, null),
    );
  }

  test('cancelAllPending cancela solo lo pendiente y no borra los avisos que ya se muestran', () async {
    final plugin = _PluginStub();
    final gateway = FlutterNotificationsGateway(plugin);

    await gateway.cancelAllPending();

    expect(plugin.llamadas, ['cancelAllPendingNotifications']);
    expect(plugin.llamadas, isNot(contains('cancelAll')));
  });

  test('en Android, fullScreen sale del canal propio', () async {
    final llamadas = <String>[];
    responderCanal((llamada) async {
      llamadas.add(llamada.method);
      return false;
    });
    final permisos = await FlutterNotificationsGateway(_PluginStub(android: _AndroidStub())).checkPermissions();
    expect(llamadas, ['puedeUsar']);
    expect(permisos.fullScreen, isFalse);
  });

  test('si el canal falla, fullScreen vale true para no mostrar un aviso falso', () async {
    responderCanal((_) async => throw PlatformException(code: 'error'));
    final permisos = await FlutterNotificationsGateway(_PluginStub(android: _AndroidStub())).checkPermissions();
    expect(permisos.fullScreen, isTrue);
    expect(permisos.notifications, isTrue);
  });

  test('en iPhone fullScreen vale true y no se consulta el canal', () async {
    var consultas = 0;
    responderCanal((_) async {
      consultas++;
      return false;
    });
    final permisos = await FlutterNotificationsGateway(_PluginStub(ios: _IosStub())).checkPermissions();
    expect(permisos.fullScreen, isTrue);
    expect(consultas, 0);
  });

  test('requestFullScreen pide el permiso al plugin de Android', () async {
    final android = _AndroidStub();
    await FlutterNotificationsGateway(_PluginStub(android: android)).requestFullScreen();
    expect(android.pidioPantallaCompleta, 1);
  });

  test('sabe si un aviso abrió la app, y si el plugin falla dice que no', () async {
    Future<bool> abrio(NotificationAppLaunchDetails? detalles) =>
        FlutterNotificationsGateway(_PluginStub(lanzamiento: detalles)).didNotificationLaunchApp();
    expect(await abrio(const NotificationAppLaunchDetails(true)), isTrue);
    expect(await abrio(const NotificationAppLaunchDetails(false)), isFalse);
    expect(await abrio(null), isFalse);
  });
}
