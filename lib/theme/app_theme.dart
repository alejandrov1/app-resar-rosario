import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'seccion_colores.dart';

/// Temas de la app. El tamaño de letra NO se escala aquí: lo hace `MaterialApp.builder`.
abstract final class AppTheme {
  static const Color semilla = Color(0xFF1E3A8A);

  /// El azul del tema claro: el de la semilla sale grisáceo y no combina con el de Inicio y el rezo.
  static const Color azul = Color(0xFF1D4ED8);

  /// Letra de las oraciones y del nombre "Santo Rosario".
  static const String letraOraciones = 'Lora';

  static ThemeData claro({bool altoContraste = false, bool botonesGrandes = false}) =>
      _crear(Brightness.light, altoContraste: altoContraste, botonesGrandes: botonesGrandes);

  static ThemeData oscuro({bool altoContraste = false, bool botonesGrandes = false}) =>
      _crear(Brightness.dark, altoContraste: altoContraste, botonesGrandes: botonesGrandes);

  /// Estilo del texto de las oraciones.
  static TextStyle oracion(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!.copyWith(fontFamily: letraOraciones, fontSize: 18, height: 1.6);

  /// El nombre "Santo Rosario", con la letra de las oraciones.
  static TextStyle nombreApp(BuildContext context) =>
      Theme.of(context).textTheme.displaySmall!.copyWith(fontFamily: letraOraciones, fontWeight: FontWeight.w500);

  /// Título de una tarjeta: 20 puntos en seminegrita.
  static TextStyle tituloTarjeta(BuildContext context) => Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: AppTokens.tituloTarjeta,
        fontWeight: FontWeight.w600,
        height: 1.3,
      );

  /// Resumen o texto de apoyo: la letra normal en un tono más suave.
  static TextStyle resumen(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

  /// Encabezado de una sección dentro de una pantalla.
  static TextStyle encabezado(BuildContext context) => Theme.of(context).textTheme.titleMedium!.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w600,
      );

  static ThemeData _crear(Brightness brillo, {required bool altoContraste, required bool botonesGrandes}) {
    final deSemilla = ColorScheme.fromSeed(
      seedColor: semilla,
      brightness: brillo,
      contrastLevel: altoContraste ? 1.0 : 0.0,
    );
    final esquema =
        brillo == Brightness.light && !altoContraste ? deSemilla.copyWith(primary: azul, surfaceTint: azul) : deSemilla;
    final alto = botonesGrandes ? AppTokens.botonGrande : AppTokens.botonNormal;
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radioM));
    const textoBoton = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
    final base = ThemeData(colorScheme: esquema);
    // Tamaños de la escala M3 con los colores del tema, en el mismo orden que ThemeData.localize.
    // Al revés (base.merge(englishLike)) se pierde el color: esos estilos tienen inherit: false.
    final textos = Typography.englishLike2021.merge(base.textTheme);

    return base.copyWith(
      // El texto normal de la interfaz: 17 puntos con interlineado de 1.4.
      textTheme: textos.copyWith(
        bodyLarge: textos.bodyLarge!.copyWith(fontSize: AppTokens.textoNormal, height: AppTokens.interlineado),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: Size(64, alto), shape: forma, textStyle: textoBoton),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: Size(64, alto), shape: forma, textStyle: textoBoton),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: Size(64, alto), shape: forma),
      ),
      // Todas las tarjetas comparten el mismo borde y la misma sombra.
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: AppTokens.elevacionTarjeta,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radioL),
          side: altoContraste ? BorderSide(color: esquema.onSurface, width: 2) : BorderSide.none,
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[SeccionesTema.para(brillo: brillo, altoContraste: altoContraste)],
    );
  }
}
