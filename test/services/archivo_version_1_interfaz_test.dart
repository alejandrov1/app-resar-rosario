import 'dart:io';

import 'package:app_resar_rosario/logic/edicion_rosario.dart';
import 'package:app_resar_rosario/screens/constructor_rosario_screen.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('un archivo de la versión 1 se ve en el constructor como tarjetas con su resumen', (tester) async {
    final carpeta = Directory.systemTemp.createTempSync('version_1_interfaz_');
    try {
      final biblioteca = await tester.runAsync(() async {
        File('${carpeta.path}/rosarios_usuario.json')
            .writeAsStringSync(File('test/fixtures/datos_version_1.json').readAsStringSync());
        final b = BibliotecaService(almacen: AlmacenArchivo(carpeta));
        await b.cargar();
        return b;
      });
      final familia = biblioteca!.rosariosPropios.firstWhere((r) => r.nombre == 'De mi familia');
      expect(familia.partes, hasLength(5));

      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(envolver(
        ConstructorRosarioScreen(rosarioId: familia.id),
        preferencias: await preferenciasDePrueba(),
        biblioteca: biblioteca,
      ));
      await tester.pumpAndSettle();

      expect(find.text('De mi familia'), findsWidgets);
      for (final parte in familia.partes) {
        final resumen = resumenParte(parte, biblioteca.mapaOraciones);
        expect(resumen, isNotEmpty);
        expect(find.text(parte.nombre), findsOneWidget, reason: 'tarjeta de ${parte.nombre}');
        expect(find.text(resumen), findsOneWidget, reason: 'resumen de ${parte.nombre}');
      }
      expect(find.text('Por mi familia'), findsNothing, reason: 'una oración no es una parte');
      expect(find.text('Editar'), findsNWidgets(5));
    } finally {
      carpeta.deleteSync(recursive: true);
    }
  });
}
