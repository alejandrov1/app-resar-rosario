import 'dart:convert';

import 'package:app_resar_rosario/models/reminder_model.dart';
import 'package:app_resar_rosario/services/notification_service.dart';
import 'package:app_resar_rosario/services/notifications_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_notifications_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late tz.Location mx;
  late FakeNotificationsGateway gateway;
  late NotificationService servicio;

  tz.TZDateTime lunes6am() => tz.TZDateTime(mx, 2026, 11, 9, 6);

  RosarioReminder borrador({List<int> dias = const [1, 3], ReminderType tipo = ReminderType.notification}) {
    return RosarioReminder(
      id: 0,
      title: 'Rosario',
      description: 'Es hora de tu oración',
      time: const TimeOfDay(hour: 7, minute: 0),
      daysOfWeek: dias,
      isActive: true,
      type: tipo,
      createdAt: DateTime(2026, 11, 1),
    );
  }

  Future<void> iniciar({Map<String, Object> guardado = const {}}) async {
    SharedPreferences.setMockInitialValues(guardado);
    servicio = NotificationService(gateway: gateway, now: lunes6am);
    await servicio.initialize();
  }

  setUpAll(() {
    tzdata.initializeTimeZones();
    mx = tz.getLocation('America/Mexico_City');
  });

  setUp(() => gateway = FakeNotificationsGateway());

  test('agregar asigna el ID 1, guarda y programa un aviso por día', () async {
    await iniciar();
    final resultado = await servicio.addReminder(borrador());

    expect(resultado.ok, isTrue);
    expect(servicio.reminders.single.id, 1);
    expect(gateway.scheduled.keys, unorderedEquals([11, 13]));
    expect(gateway.scheduled[11]!.date, tz.TZDateTime(mx, 2026, 11, 9, 7));
    expect(gateway.scheduled[13]!.date, tz.TZDateTime(mx, 2026, 11, 11, 7));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(NotificationService.storageKey), hasLength(1));
  });

  test('la alarma usa el canal de alarma', () async {
    await iniciar();
    await servicio.addReminder(borrador(tipo: ReminderType.alarm));
    expect(gateway.scheduled.values.every((a) => a.isAlarm), isTrue);
  });

  test('sin permiso de alarmas exactas programa en modo inexacto', () async {
    gateway.permissions = const NotificationPermissions(notifications: true, exactAlarms: false);
    await iniciar();
    await servicio.addReminder(borrador());
    expect(gateway.scheduled.values.every((a) => !a.exact), isTrue);
  });

  test('al conceder permisos se reprograma en modo exacto', () async {
    gateway
      ..permissions = const NotificationPermissions(notifications: true, exactAlarms: false)
      ..permissionsAfterRequest = const NotificationPermissions(notifications: true, exactAlarms: true);
    await iniciar();
    await servicio.addReminder(borrador());
    await servicio.requestPermissions();
    expect(servicio.permissions.exactAlarms, isTrue);
    expect(gateway.scheduled.values.every((a) => a.exact), isTrue);
  });

  test('editar cancela los 7 días anteriores y programa los nuevos', () async {
    await iniciar();
    await servicio.addReminder(borrador(dias: [1, 3]));
    await servicio.updateReminder(servicio.reminders.single.copyWith(daysOfWeek: [5]));
    expect(gateway.cancelled, containsAll([11, 12, 13, 14, 15, 16, 17]));
    expect(gateway.scheduled.keys, [15]);
  });

  test('desactivar cancela sin volver a programar', () async {
    await iniciar();
    await servicio.addReminder(borrador());
    await servicio.toggleReminder(1);
    expect(servicio.reminders.single.isActive, isFalse);
    expect(gateway.scheduled, isEmpty);
  });

  test('eliminar cancela y borra', () async {
    await iniciar();
    await servicio.addReminder(borrador());
    await servicio.removeReminder(1);
    expect(servicio.reminders, isEmpty);
    expect(gateway.scheduled, isEmpty);
  });

  test('si no se puede programar lo dice, pero conserva el recordatorio', () async {
    await iniciar();
    gateway.failSchedule = true;
    final resultado = await servicio.addReminder(borrador());
    expect(resultado.ok, isFalse);
    expect(resultado.message, contains('no se pudo programar'));
    expect(servicio.reminders, hasLength(1));
  });

  test('al iniciar migra IDs antiguos y el tipo "ambos", y descarta registros dañados', () async {
    Map<String, Object> registro(int id, int tipo) => {
          'id': id,
          'title': 'R$id',
          'description': 'd',
          'hour': 7,
          'minute': 0,
          'daysOfWeek': [1],
          'isActive': true,
          'type': tipo,
          'createdAt': '2026-11-01T00:00:00.000',
        };
    await iniciar(guardado: {
      NotificationService.storageKey: [
        jsonEncode(registro(1500000, 2)),
        'esto-no-es-json',
        jsonEncode(registro(2000000, 0)),
      ],
    });

    expect(servicio.reminders.map((r) => r.id), [1, 2]);
    expect(servicio.reminders.first.type, ReminderType.alarm);
    expect(gateway.cancelAllPendingCalls, 1);
    expect(gateway.scheduled.keys, unorderedEquals([11, 21]));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(NotificationService.storageKey), hasLength(2));
  });

  test('un recordatorio de todos los días programa un solo aviso diario', () async {
    await iniciar();
    await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]));
    expect(gateway.scheduled.keys, [10]);
    expect(gateway.scheduled[10]!.daily, isTrue);
    expect(gateway.scheduled[10]!.date, tz.TZDateTime(mx, 2026, 11, 9, 7));
  });

  test('pasar de todos los días a días sueltos cancela el aviso diario', () async {
    await iniciar();
    await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]));
    await servicio.updateReminder(servicio.reminders.single.copyWith(daysOfWeek: const [2]));
    expect(gateway.scheduled.keys, [12]);
  });

  test('pasar de días sueltos a todos los días deja solo el aviso diario', () async {
    await iniciar();
    await servicio.addReminder(borrador(dias: const [1, 3]));
    await servicio.updateReminder(servicio.reminders.single.copyWith(daysOfWeek: const [1, 2, 3, 4, 5, 6, 7]));
    expect(gateway.scheduled.keys, [10]);
  });

  test('al arrancar, los 7 avisos viejos de un recordatorio diario quedan en uno', () async {
    final diario = borrador(dias: const [1, 2, 3, 4, 5, 6, 7]).copyWith(id: 1);
    for (var dia = 1; dia <= 7; dia++) {
      gateway.scheduled[10 + dia] = AvisoProgramado(title: 'viejo', date: lunes6am(), isAlarm: false, exact: true);
    }
    await iniciar(guardado: {
      NotificationService.storageKey: [jsonEncode(diario.toMap())],
    });
    expect(gateway.scheduled.keys, [10]);
  });

  test('en iPhone no deja pasar de 64 avisos y explica por qué', () async {
    SharedPreferences.setMockInitialValues({});
    servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 3);
    await servicio.initialize();
    await servicio.addReminder(borrador(dias: const [1, 3]));
    final resultado = await servicio.addReminder(borrador(dias: const [2, 4]));
    expect(resultado.ok, isFalse);
    expect(resultado.message, contains('caben hasta 3 avisos'));
    expect(servicio.reminders, hasLength(1));
  });

  test('comprobarLimite avisa antes de guardar y deja pasar lo que no sube el total', () async {
    SharedPreferences.setMockInitialValues({});
    servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 3);
    await servicio.initialize();
    await servicio.addReminder(borrador(dias: const [1, 3]));
    final nuevo = servicio.comprobarLimite(borrador(dias: const [2, 4]));
    expect(nuevo?.ok, isFalse);
    expect(nuevo?.message, contains('caben hasta 3 avisos'));
    expect(servicio.comprobarLimite(borrador(dias: const [2])), isNull);
    final editado = servicio.reminders.single;
    expect(servicio.comprobarLimite(editado.copyWith(daysOfWeek: const [2, 5])), isNull);
    expect(servicio.comprobarLimite(editado.copyWith(daysOfWeek: const [1, 2, 3, 4])), isNotNull);
    expect(servicio.reminders, hasLength(1));
  });

  test('activar un recordatorio que pasaría del límite no lo activa', () async {
    SharedPreferences.setMockInitialValues({});
    servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 2);
    await servicio.initialize();
    await servicio.addReminder(borrador(dias: const [1, 3]));
    await servicio.addReminder(borrador(dias: const [5]).copyWith(isActive: false));
    final resultado = await servicio.toggleReminder(servicio.reminders.last.id);
    expect(resultado.ok, isFalse);
    expect(servicio.reminders.last.isActive, isFalse);
  });

  test('con el límite ya rebasado, desactivar y borrar siguen permitidos', () async {
    final guardados = [
      for (var id = 1; id <= 3; id++) jsonEncode(borrador(dias: const [1]).copyWith(id: id).toMap()),
    ];
    SharedPreferences.setMockInitialValues({NotificationService.storageKey: guardados});
    servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 2);
    await servicio.initialize();
    expect((await servicio.toggleReminder(1)).ok, isTrue);
    expect((await servicio.removeReminder(2)).ok, isTrue);
  });

  test('en iPhone caben 10 recordatorios diarios, con un aviso cada uno', () async {
    SharedPreferences.setMockInitialValues({});
    servicio = NotificationService(gateway: gateway, now: lunes6am, maxPending: 64);
    await servicio.initialize();
    for (var i = 0; i < 10; i++) {
      expect((await servicio.addReminder(borrador(dias: const [1, 2, 3, 4, 5, 6, 7]))).ok, isTrue);
    }
    expect(gateway.scheduled, hasLength(10));
  });

  test('si el plugin no inicia, queda no disponible con un mensaje', () async {
    gateway.failInitialize = true;
    await iniciar();
    expect(servicio.isAvailable, isFalse);
    expect(servicio.initError, isNotNull);
  });

  test('pedir alarmas exactas vuelve a revisar los permisos', () async {
    await iniciar();
    await servicio.requestExactAlarms();
    expect(gateway.requestExactAlarmsCalls, 1);
  });

  test('pedir pantalla completa llama al plugin, vuelve a revisar los permisos y avisa', () async {
    gateway.permissions =
        const NotificationPermissions(notifications: true, exactAlarms: true, fullScreen: false);
    await iniciar();
    expect(servicio.permissions.fullScreen, isFalse);
    gateway.permissions = const NotificationPermissions(notifications: true, exactAlarms: true);
    var avisos = 0;
    servicio.addListener(() => avisos++);

    await servicio.requestFullScreen();

    expect(gateway.requestFullScreenCalls, 1);
    expect(servicio.permissions.fullScreen, isTrue);
    expect(avisos, greaterThan(0));
  });

  test('dos cambios seguidos sin esperar no mezclan los avisos', () async {
    await iniciar();
    await servicio.addReminder(borrador(dias: const [1, 3, 5]).copyWith(isActive: false));
    gateway.delay = Duration.zero;
    final id = servicio.reminders.single.id;
    final primero = servicio.toggleReminder(id); // inactivo → activo
    final segundo = servicio.toggleReminder(id); // activo → inactivo
    await Future.wait([primero, segundo]);
    expect(servicio.reminders.single.isActive, isFalse);
    expect(gateway.scheduled, isEmpty);
  });

  test('sabe si un aviso abrió la app; si el plugin no está disponible, no', () async {
    await iniciar();
    expect(servicio.launchedByNotification, isFalse);
    gateway.launchedApp = true;
    await iniciar();
    expect(servicio.launchedByNotification, isTrue);
    gateway.failInitialize = true;
    await iniciar();
    expect(servicio.launchedByNotification, isFalse);
  });
}
