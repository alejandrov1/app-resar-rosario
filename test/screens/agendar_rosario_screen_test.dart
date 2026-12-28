import 'package:app_resar_rosario/screens/agendar_rosario_screen.dart';
import 'package:app_resar_rosario/services/notifications_gateway.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/widgets/boton_destructivo.dart';
import 'package:app_resar_rosario/widgets/etiqueta_boton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_notifications_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<FakeNotificationsGateway> mostrar(WidgetTester tester, {FakeNotificationsGateway? gateway}) async {
    final preferencias = await preferenciasDePrueba();
    final g = gateway ?? FakeNotificationsGateway();
    final notificaciones = await notificacionesDePrueba(g);
    await tester.pumpWidget(envolver(
      const AgendarRosarioScreen(),
      preferencias: preferencias,
      notificaciones: notificaciones,
    ));
    await tester.pumpAndSettle();
    return g;
  }

  Future<void> crearRecordatorioDelLunes(WidgetTester tester) async {
    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Lunes'));
    await tester.tap(find.byTooltip('Lunes'));
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
  }

  testWidgets('en un teléfono de 360 dp la tarjeta no toca las orillas y en una tableta sigue centrada',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(360, 800);
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    final tarjeta = tester.getRect(find.byType(Card).first);
    expect(tarjeta.left, greaterThanOrEqualTo(AppTokens.espacioM));
    expect(360 - tarjeta.right, greaterThanOrEqualTo(AppTokens.espacioM));

    tester.view.physicalSize = const Size(1000, 800);
    await tester.pumpAndSettle();
    final centrada = tester.getRect(find.byType(Card).first);
    expect(centrada.left, closeTo(1000 - centrada.right, 0.5));
    expect(centrada.width, lessThanOrEqualTo(AppTokens.anchoMaximo));
  });

  testWidgets('sin recordatorios muestra el estado vacío', (tester) async {
    await mostrar(tester);
    expect(find.text('No hay recordatorios'), findsOneWidget);
  });

  testWidgets('crear un recordatorio lo muestra y lo programa', (tester) async {
    final gateway = await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    expect(find.text('Rezar el Santo Rosario'), findsOneWidget);
    expect(gateway.scheduled.keys, [11]);
  });

  testWidgets('eliminar pide confirmar, sin destacar el botón que borra', (tester) async {
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(BotonDestructivo, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('No hay recordatorios'), findsOneWidget);
  });

  testWidgets('tocar la tarjeta abre la edición', (tester) async {
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    await tester.tap(find.text('Rezar el Santo Rosario'));
    await tester.pumpAndSettle();
    expect(find.text('Editar recordatorio'), findsOneWidget);
  });

  testWidgets('la tarjeta anuncia su acción de editar al lector de pantalla', (tester) async {
    final semantica = tester.ensureSemantics();
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    final datos = tester.getSemantics(find.byType(InkWell).first).getSemanticsData();
    final pistas = [
      for (final id in datos.customSemanticsActionIds ?? <int>[]) CustomSemanticsAction.getAction(id)?.hint,
    ];
    expect(datos.hasAction(SemanticsAction.tap), isTrue);
    expect(pistas, contains('Editar Rezar el Santo Rosario'));
    semantica.dispose();
  });

  testWidgets('el último recordatorio no queda tapado por el botón Nuevo', (tester) async {
    await mostrar(tester);
    for (var i = 0; i < 4; i++) {
      await crearRecordatorioDelLunes(tester);
    }
    expect(find.text('Rezar el Santo Rosario', skipOffstage: false), findsNWidgets(4));
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final ultima = tester.getRect(find.byType(Card).last);
    final boton = tester.getRect(find.byType(FloatingActionButton));
    expect(ultima.bottom, lessThanOrEqualTo(boton.top), reason: 'la tarjeta termina en ${ultima.bottom}, el botón empieza en ${boton.top}');
  });

  testWidgets('si no se puede programar, lo dice', (tester) async {
    final gateway = await mostrar(tester);
    gateway.failSchedule = true;
    await crearRecordatorioDelLunes(tester);
    expect(find.textContaining('no se pudo programar'), findsOneWidget);
  });

  testWidgets('sin permiso de notificaciones lo avisa y ofrece abrir los ajustes', (tester) async {
    final gateway = FakeNotificationsGateway()
      ..permissions = NotificationPermissions.none
      ..permissionsAfterRequest = NotificationPermissions.none;
    await mostrar(tester, gateway: gateway);

    expect(find.textContaining('notificaciones están desactivadas'), findsOneWidget);
    await tester.tap(find.text('Permitir notificaciones'));
    await tester.pumpAndSettle();
    expect(gateway.openSettingsCalls, 1);
  });

  testWidgets('el aviso no tiene margen propio y deja entreTarjetas antes de la primera tarjeta', (tester) async {
    final gateway = FakeNotificationsGateway()
      ..permissions = NotificationPermissions.none
      ..permissionsAfterRequest = NotificationPermissions.none;
    await mostrar(tester, gateway: gateway);
    await crearRecordatorioDelLunes(tester);

    final aviso = tester.widget<Card>(find.ancestor(
      of: find.textContaining('notificaciones están desactivadas'),
      matching: find.byType(Card),
    ));
    expect(aviso.margin, EdgeInsets.zero);

    final avisoRect = tester.getRect(find.ancestor(
      of: find.textContaining('notificaciones están desactivadas'),
      matching: find.byType(Card),
    ));
    final primeraTarjeta = tester.getRect(find.byType(Card).last);
    expect(primeraTarjeta.top - avisoRect.bottom, AppTokens.entreTarjetas);
  });

  testWidgets('sin alarmas exactas ofrece permitirlas', (tester) async {
    final gateway = FakeNotificationsGateway()
      ..permissions = const NotificationPermissions(notifications: true, exactAlarms: false);
    await mostrar(tester, gateway: gateway);

    await tester.tap(find.text('Permitir'));
    await tester.pumpAndSettle();
    expect(gateway.requestExactAlarmsCalls, 1);
  });

  group('aviso de pantalla completa', () {
    const sinPantallaCompleta = NotificationPermissions(notifications: true, exactAlarms: true, fullScreen: false);
    const texto = 'Tus alarmas sonarán, pero no aparecerán en pantalla completa. '
        'Para verlas así, toca Permitir y activa el permiso.';

    Future<void> crearAlarma(WidgetTester tester) async {
      await tester.tap(find.text('Nuevo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Lunes'));
      await tester.tap(find.byTooltip('Lunes'));
      await tester.ensureVisible(find.text('Alarma'));
      await tester.tap(find.text('Alarma'));
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
    }

    testWidgets('con una alarma activa y sin el permiso, se ve y Permitir lo pide', (tester) async {
      final gateway = FakeNotificationsGateway()..permissions = sinPantallaCompleta;
      await mostrar(tester, gateway: gateway);
      await crearAlarma(tester);

      expect(find.text(texto), findsOneWidget);
      expect(find.byIcon(Icons.alarm_outlined), findsWidgets);
      await tester.tap(find.text('Permitir'));
      await tester.pumpAndSettle();
      expect(gateway.requestFullScreenCalls, 1);
    });

    testWidgets('sin alarmas, o con solo notificaciones, no se ve', (tester) async {
      final gateway = FakeNotificationsGateway()..permissions = sinPantallaCompleta;
      await mostrar(tester, gateway: gateway);
      expect(find.text(texto), findsNothing);
      await crearRecordatorioDelLunes(tester);
      expect(find.text(texto), findsNothing);
    });

    testWidgets('si la única alarma está desactivada, no se ve', (tester) async {
      final gateway = FakeNotificationsGateway()..permissions = sinPantallaCompleta;
      await mostrar(tester, gateway: gateway);
      await crearAlarma(tester);
      expect(find.text(texto), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text(texto), findsNothing);
    });

    testWidgets('con el permiso concedido, no se ve', (tester) async {
      final gateway = FakeNotificationsGateway();
      await mostrar(tester, gateway: gateway);
      await crearAlarma(tester);
      expect(find.text(texto), findsNothing);
    });

    testWidgets('con las notificaciones apagadas sale el aviso de notificaciones y no este', (tester) async {
      final gateway = FakeNotificationsGateway()
        ..permissions = const NotificationPermissions(notifications: true, exactAlarms: true, fullScreen: false);
      await mostrar(tester, gateway: gateway);
      await crearAlarma(tester);
      gateway.permissions = const NotificationPermissions(notifications: false, exactAlarms: true, fullScreen: false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.textContaining('notificaciones están desactivadas'), findsOneWidget);
      expect(find.text(texto), findsNothing);
    });
  });

  testWidgets('la tarjeta de un recordatorio usa el título del tema y no tiene margen propio', (tester) async {
    await mostrar(tester);
    await crearRecordatorioDelLunes(tester);
    final tarjeta = find.byType(Card).last;
    final textos = tester.widgetList<Text>(find.descendant(of: tarjeta, matching: find.byType(Text)));
    expect(textos.any((t) => t.style?.fontSize == AppTokens.tituloTarjeta), isTrue);
    expect(tester.widget<Card>(tarjeta).margin, EdgeInsets.zero);
  });

  testWidgets('el botón Nuevo usa la etiqueta que no se parte', (tester) async {
    await mostrar(tester);
    expect(find.descendant(of: find.byType(FloatingActionButton), matching: find.byType(EtiquetaBoton)), findsOneWidget);
  });
}
