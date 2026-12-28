import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/theme/seccion_colores.dart';
import 'package:app_resar_rosario/widgets/dibujo_rosario.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contraste.dart';

void main() {
  test('es un rosario completo: 53 cuentas chicas y 6 grandes, en su orden', () {
    final cuentas = GeometriaRosario(const Size(320, 200)).cuentas;
    expect(cuentas.where((c) => c.tipo == TipoCuenta.chica), hasLength(53));
    final grandes = [for (var i = 0; i < cuentas.length; i++) if (cuentas[i].tipo == TipoCuenta.grande) i];
    // Entre decenas; después, las dos del tramo final con sus tres chicas en medio.
    expect(grandes, [10, 21, 32, 43, 54, 58]);
  });

  for (final lienzo in const [Size(312, 96), Size(312, 200), Size(552, 320), Size(120, 320)]) {
    test('en ${lienzo.width.round()}×${lienzo.height.round()} todo cabe y nada se encima', () {
      final g = GeometriaRosario(lienzo);
      final caja = Offset.zero & lienzo;
      bool dentro(Rect r) => caja.contains(r.topLeft) && caja.contains(r.bottomRight);
      expect(dentro(g.medalla) && dentro(g.cruz.getBounds()), isTrue);
      for (var i = 0; i < g.cuentas.length; i++) {
        final a = g.cuentas[i];
        final cajaA = Rect.fromCircle(center: a.centro, radius: a.radio);
        expect(dentro(cajaA), isTrue, reason: 'cuenta $i');
        expect(g.cruz.contains(a.centro), isFalse, reason: 'cuenta $i sobre la cruz');
        for (var j = i + 1; j < g.cuentas.length; j++) {
          final b = g.cuentas[j];
          expect((a.centro - b.centro).distance, greaterThan(a.radio + b.radio), reason: 'cuentas $i y $j');
        }
      }
    });
  }

  final temas = {
    'claro': AppTheme.claro(),
    'oscuro': AppTheme.oscuro(),
    'claro alto contraste': AppTheme.claro(altoContraste: true),
    'oscuro alto contraste': AppTheme.oscuro(altoContraste: true),
  };
  for (final MapEntry(key: nombre, value: tema) in temas.entries) {
    testWidgets('$nombre: se pinta, se anuncia y se distingue del fondo', (tester) async {
      await tester.pumpWidget(MaterialApp(theme: tema, home: const Scaffold(body: DibujoRosario())));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Imagen de un rosario'), findsOneWidget);
      final secciones = tema.extension<SeccionesTema>()!;
      for (final fondo in secciones.fondoInicio) {
        expect(contraste(secciones.dibujo, fondo), greaterThanOrEqualTo(3));
        // Las cuentas doradas se distinguen por su orilla.
        expect(contraste(secciones.bordeCuenta, fondo), greaterThanOrEqualTo(3));
      }
      expect(contraste(secciones.sobreCuenta, secciones.cuenta), greaterThanOrEqualTo(4.5));
    });
  }
}
