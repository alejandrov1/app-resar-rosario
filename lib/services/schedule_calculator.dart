import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_model.dart';

/// Siguiente fecha, estrictamente posterior a [now], que cae en [weekday] (1 = lunes … 7 = domingo)
/// a la hora indicada, en la zona horaria de [now]. Se avanza por días de calendario (no por 24 horas)
/// para conservar la hora local cuando cambia el horario de verano.
tz.TZDateTime nextWeeklyDate({
  required tz.TZDateTime now,
  required int weekday,
  required int hour,
  required int minute,
}) {
  RangeError.checkValueInInterval(weekday, DateTime.monday, DateTime.sunday, 'weekday');
  var candidata = tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute);
  while (candidata.weekday != weekday || !candidata.isAfter(now)) {
    candidata = tz.TZDateTime(now.location, candidata.year, candidata.month, candidata.day + 1, hour, minute);
  }
  return candidata;
}

/// ID único de la notificación de un recordatorio para un día de la semana.
int notificationIdFor(int reminderId, int weekday) {
  RangeError.checkValueInInterval(reminderId, 1, maxReminderId, 'reminderId');
  RangeError.checkValueInInterval(weekday, DateTime.monday, DateTime.sunday, 'weekday');
  return reminderId * 10 + weekday;
}

/// Siguiente fecha, estrictamente posterior a [now], a la hora indicada. Avanza por días de calendario.
tz.TZDateTime nextDailyDate({required tz.TZDateTime now, required int hour, required int minute}) {
  var candidata = tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute);
  while (!candidata.isAfter(now)) {
    candidata = tz.TZDateTime(now.location, candidata.year, candidata.month, candidata.day + 1, hour, minute);
  }
  return candidata;
}

/// ID del aviso diario de un recordatorio que se repite todos los días.
int dailyNotificationIdFor(int reminderId) {
  RangeError.checkValueInInterval(reminderId, 1, maxReminderId, 'reminderId');
  return reminderId * 10;
}

/// Avisos que ocupan los recordatorios activos: 1 si es diario; si no, uno por día elegido.
int pendingNotificationsFor(Iterable<RosarioReminder> reminders) {
  var total = 0;
  for (final r in reminders.where((r) => r.isActive)) {
    total += r.isEveryDay ? 1 : r.daysOfWeek.toSet().length;
  }
  return total;
}

/// Siguiente ID libre para un recordatorio nuevo.
int nextReminderId(Iterable<int> existing) => existing.isEmpty ? 1 : existing.reduce(math.max) + 1;
