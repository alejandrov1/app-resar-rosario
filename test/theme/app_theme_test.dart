import 'dart:io';

import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/theme/app_tokens.dart';
import 'package:app_resar_rosario/theme/seccion_colores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contraste.dart';

double altoMinimo(ButtonStyle? estilo) => estilo!.minimumSize!.resolve(<WidgetState>{})!.height;

void main() {
  test('botones de 48 de alto por defecto', () {
    final tema = AppTheme.claro();
    expect(altoMinimo(tema.filledButtonTheme.style), 48);
    expect(altoMinimo(tema.outlinedButtonTheme.style), 48);
  });

  test('botones grandes de 64 de alto', () {
    final tema = AppTheme.oscuro(botonesGrandes: true);
    expect(altoMinimo(tema.filledButtonTheme.style), 64);
    expect(altoMinimo(tema.outlinedButtonTheme.style), 64);
  });

  group('todos los botones comparten letra y alto', () {
    for (final (grandes, alto) in [(false, 48.0), (true, 64.0)]) {
      test(grandes ? 'botones grandes' : 'tamaño normal', () {
        for (final tema in [
          AppTheme.claro(botonesGrandes: grandes),
          AppTheme.oscuro(botonesGrandes: grandes),
          AppTheme.claro(altoContraste: true, botonesGrandes: grandes),
          AppTheme.oscuro(altoContraste: true, botonesGrandes: grandes),
        ]) {
          final estilos = {
            'relleno': tema.filledButtonTheme.style,
            'con borde': tema.outlinedButtonTheme.style,
            'elevado': tema.elevatedButtonTheme.style,
            'de texto': tema.textButtonTheme.style,
          };
          for (final MapEntry(key: nombre, value: estilo) in estilos.entries) {
            final letra = estilo!.textStyle!.resolve(<WidgetState>{})!;
            expect(altoMinimo(estilo), alto, reason: nombre);
            expect(letra.fontSize, AppTokens.textoBoton, reason: nombre);
            expect(letra.fontWeight, FontWeight.w600, reason: nombre);
            expect(letra.fontFamily, tema.textTheme.labelLarge!.fontFamily, reason: nombre);
          }
          expect(altoMinimo(tema.iconButtonTheme.style), alto);
          expect(tema.appBarTheme.toolbarHeight, grandes ? 72 : null);
          final flotante = tema.floatingActionButtonTheme;
          expect(flotante.extendedTextStyle!.fontSize, AppTokens.textoBoton);
          expect(flotante.extendedTextStyle!.fontFamily, tema.textTheme.labelLarge!.fontFamily);
          expect(flotante.extendedSizeConstraints!.minHeight, grandes ? 64 : 56);
        }
      });
    }
  });

  test('claro y oscuro', () {
    expect(AppTheme.claro().brightness, Brightness.light);
    expect(AppTheme.oscuro().brightness, Brightness.dark);
  });

  test('alto contraste cambia los colores del esquema', () {
    expect(AppTheme.claro(altoContraste: true).colorScheme.primary, isNot(AppTheme.claro().colorScheme.primary));
  });

  test('el tema no escala el texto: el tamaño se aplica una sola vez en la app (E4)', () {
    expect(AppTheme.claro().textTheme.bodyLarge!.fontSize, AppTokens.textoNormal);
  });

  test('incluye los colores de cada sección', () {
    final secciones = AppTheme.claro().extension<SeccionesTema>()!;
    expect(secciones.de(SeccionRosario.misterio), same(secciones.misterio));
  });

  testWidgets('las oraciones usan Lora', (tester) async {
    late TextStyle estilo;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Builder(builder: (context) {
        estilo = AppTheme.oracion(context);
        return const SizedBox.shrink();
      }),
    ));
    expect(estilo.fontFamily, 'Lora');
  });

  test('la fuente y su licencia están en el proyecto', () {
    for (final archivo in ['Lora-Variable.ttf', 'Lora-Italic-Variable.ttf', 'OFL.txt']) {
      expect(File('assets/fonts/$archivo').existsSync(), isTrue, reason: archivo);
    }
  });

  group('cada estilo de texto del tema tiene color legible (H1)', () {
    final temas = <String, ThemeData>{
      'claro': AppTheme.claro(),
      'oscuro': AppTheme.oscuro(),
      'claro alto contraste': AppTheme.claro(altoContraste: true),
      'oscuro alto contraste': AppTheme.oscuro(altoContraste: true),
    };
    for (final MapEntry(key: nombre, value: tema) in temas.entries) {
      testWidgets(nombre, (tester) async {
        late TextTheme textos;
        await tester.pumpWidget(MaterialApp(
          theme: tema,
          home: Builder(builder: (context) {
            textos = Theme.of(context).textTheme;
            return const SizedBox();
          }),
        ));
        final estilos = <String, TextStyle?>{
          'displayLarge': textos.displayLarge,
          'displayMedium': textos.displayMedium,
          'displaySmall': textos.displaySmall,
          'headlineLarge': textos.headlineLarge,
          'headlineMedium': textos.headlineMedium,
          'headlineSmall': textos.headlineSmall,
          'titleLarge': textos.titleLarge,
          'titleMedium': textos.titleMedium,
          'titleSmall': textos.titleSmall,
          'bodyLarge': textos.bodyLarge,
          'bodyMedium': textos.bodyMedium,
          'bodySmall': textos.bodySmall,
          'labelLarge': textos.labelLarge,
          'labelMedium': textos.labelMedium,
          'labelSmall': textos.labelSmall,
        };
        for (final MapEntry(key: n, value: estilo) in estilos.entries) {
          expect(estilo?.color, isNotNull, reason: '$nombre: $n sin color');
          expect(estilo!.fontSize, isNotNull, reason: '$nombre: $n sin tamaño');
          expect(contraste(estilo.color!, tema.colorScheme.surface), greaterThanOrEqualTo(4.5),
              reason: '$nombre: $n');
        }
      });
    }
  });

  test('el texto normal mide 17 con interlineado de 1.4 en todos los temas', () {
    for (final tema in [AppTheme.claro(), AppTheme.oscuro(), AppTheme.claro(altoContraste: true), AppTheme.oscuro(altoContraste: true)]) {
      expect(tema.textTheme.bodyLarge!.fontSize, 17);
      expect(tema.textTheme.bodyLarge!.height, 1.4);
    }
  });

  testWidgets('títulos de tarjeta de 20 en seminegrita, resúmenes en tono suave y Lora en el nombre', (tester) async {
    late TextStyle titulo;
    late TextStyle resumen;
    late TextStyle encabezado;
    late TextStyle nombre;
    late ColorScheme esquema;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Builder(builder: (context) {
        titulo = AppTheme.tituloTarjeta(context);
        resumen = AppTheme.resumen(context);
        encabezado = AppTheme.encabezado(context);
        nombre = AppTheme.nombreApp(context);
        esquema = Theme.of(context).colorScheme;
        return const SizedBox.shrink();
      }),
    ));
    expect(titulo.fontSize, 20);
    expect(titulo.fontWeight, FontWeight.w600);
    expect(resumen.fontSize, 17);
    expect(resumen.color, esquema.onSurfaceVariant);
    expect(encabezado.color, esquema.primary);
    expect(nombre.fontFamily, 'Lora');
  });

  test('todas las tarjetas comparten borde y sombra', () {
    for (final tema in [AppTheme.claro(), AppTheme.oscuro(), AppTheme.claro(altoContraste: true)]) {
      expect(tema.cardTheme.elevation, AppTokens.elevacionTarjeta);
      expect((tema.cardTheme.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(AppTokens.radioL));
    }
  });
}
