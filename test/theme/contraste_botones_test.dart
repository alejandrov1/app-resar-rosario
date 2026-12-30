import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/theme/seccion_colores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contraste.dart';

/// Los botones principales se distinguen de lo que tienen detrás (3:1) y su texto se lee (4.5:1).
void main() {
  final temas = <String, ThemeData>{
    'claro': AppTheme.claro(),
    'oscuro': AppTheme.oscuro(),
    'claro alto contraste': AppTheme.claro(altoContraste: true),
    'oscuro alto contraste': AppTheme.oscuro(altoContraste: true),
  };

  for (final MapEntry(key: nombre, value: tema) in temas.entries) {
    final secciones = tema.extension<SeccionesTema>()!;
    final esquema = tema.colorScheme;

    group(nombre, () {
      for (final seccion in SeccionRosario.values) {
        test('el botón de ${seccion.name} se distingue de la tarjeta y su texto se lee', () {
          final colores = secciones.de(seccion);
          expect(contraste(colores.boton, esquema.surfaceContainerLow), greaterThanOrEqualTo(3));
          expect(contraste(colores.sobreBoton, colores.boton), greaterThanOrEqualTo(4.5));
        });
      }

      test('el botón de Inicio se distingue de todo el degradado', () {
        for (final fondo in secciones.fondoInicio) {
          expect(contraste(secciones.iniciales.boton, fondo), greaterThanOrEqualTo(3), reason: '$fondo');
        }
      });

      test('el color principal se lee como texto y como botón', () {
        for (final fondo in [esquema.surface, esquema.surfaceContainerLow, esquema.surfaceContainerHigh]) {
          expect(contraste(esquema.primary, fondo), greaterThanOrEqualTo(4.5), reason: '$fondo');
        }
        expect(contraste(esquema.onPrimary, esquema.primary), greaterThanOrEqualTo(4.5));
      });

      test('el recorrido se lee y su anillo se distingue del velo', () {
        expect(contraste(secciones.sobreConsejo, secciones.consejo), greaterThanOrEqualTo(4.5));
        expect(secciones.bordeConsejo != null, nombre.contains('contraste'));
        for (final fondo in [esquema.surface, ...secciones.fondoInicio]) {
          final velo = Color.alphaBlend(secciones.veloRecorrido, fondo);
          expect(contraste(secciones.anilloRecorrido, velo), greaterThanOrEqualTo(3), reason: '$fondo');
        }
      });

      test('la cabecera del menú se lee', () {
        expect(contraste(secciones.sobreCabecera, secciones.cabecera), greaterThanOrEqualTo(4.5));
      });
    });
  }

  test('en oscuro la cabecera del menú no deslumbra', () {
    expect(AppTheme.oscuro().extension<SeccionesTema>()!.cabecera.computeLuminance(), lessThan(0.1));
  });

  test('en claro hay un solo azul', () {
    final tema = AppTheme.claro();
    expect(tema.colorScheme.primary, tema.extension<SeccionesTema>()!.iniciales.boton);
  });
}
