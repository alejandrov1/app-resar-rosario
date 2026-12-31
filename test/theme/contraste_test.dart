import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/theme/seccion_colores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contraste.dart';

void main() {
  final temas = <String, ThemeData>{
    'claro': AppTheme.claro(),
    'oscuro': AppTheme.oscuro(),
    'alto contraste claro': AppTheme.claro(altoContraste: true),
    'alto contraste oscuro': AppTheme.oscuro(altoContraste: true),
  };

  for (final MapEntry(key: nombre, value: tema) in temas.entries) {
    group(nombre, () {
      final secciones = tema.extension<SeccionesTema>()!;
      final tarjeta = tema.colorScheme.surfaceContainerLow;
      final minimoAcento = nombre.startsWith('alto') ? 7.0 : 4.5;

      for (final seccion in SeccionRosario.values) {
        final c = secciones.de(seccion);
        test('${seccion.name}: texto del botón', () {
          expect(contraste(c.sobreBoton, c.boton), greaterThanOrEqualTo(4.5));
        });
        test('${seccion.name}: acento sobre el recuadro', () {
          expect(contraste(c.acento, c.suave), greaterThanOrEqualTo(minimoAcento));
        });
        test('${seccion.name}: acento sobre la tarjeta', () {
          expect(contraste(c.acento, tarjeta), greaterThanOrEqualTo(4.5));
        });
      }

      test('título del inicio sobre su fondo', () {
        for (final fondo in secciones.fondoInicio) {
          expect(contraste(secciones.tituloInicio, fondo), greaterThanOrEqualTo(4.5));
        }
      });

      test('borde de las cuentas rezadas visible (3:1)', () {
        expect(contraste(secciones.bordeCuenta, tarjeta), greaterThanOrEqualTo(3));
      });

      // Los estilos del tema se usan sobre el fondo de la pantalla y sobre las tarjetas.
      final fondos = {'fondo': tema.colorScheme.surface, 'tarjeta': tarjeta};
      final estilos = <String, (TextStyle Function(BuildContext), double)>{
        // Texto normal (17 pt): 4.5:1.
        'resumen': (AppTheme.resumen, 4.5),
        'encabezado': (AppTheme.encabezado, 4.5),
        // 20 pt en seminegrita cuenta como texto grande (18.66 px o más en negrita): 3:1.
        'tituloTarjeta': (AppTheme.tituloTarjeta, 3.0),
      };
      for (final MapEntry(key: estilo, value: (crear, minimo)) in estilos.entries) {
        for (final MapEntry(key: lugar, value: fondo) in fondos.entries) {
          testWidgets('$estilo sobre el $lugar', (tester) async {
            late TextStyle texto;
            await tester.pumpWidget(
              MaterialApp(theme: tema, home: Builder(builder: (contexto) {
                texto = crear(contexto);
                return const SizedBox();
              })),
            );
            expect(contraste(texto.color!, fondo), greaterThanOrEqualTo(minimo));
          });
        }
      }
    });
  }

  test('cada tema usa su propia variante', () {
    expect(AppTheme.claro().extension<SeccionesTema>(), same(SeccionesTema.claro));
    expect(AppTheme.oscuro().extension<SeccionesTema>(), same(SeccionesTema.oscuro));
    expect(AppTheme.claro(altoContraste: true).extension<SeccionesTema>(), same(SeccionesTema.altoContrasteClaro));
    expect(AppTheme.oscuro(altoContraste: true).extension<SeccionesTema>(), same(SeccionesTema.altoContrasteOscuro));
  });
}
