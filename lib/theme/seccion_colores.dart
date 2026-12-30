import 'package:flutter/material.dart';

import '../models/prayer_models.dart';

/// Colores de una sección del rosario.
@immutable
class SeccionColores {
  const SeccionColores({
    required this.fondo,
    required this.boton,
    required this.sobreBoton,
    required this.suave,
    required this.acento,
    this.borde,
  });

  /// Degradado detrás de la tarjeta de la oración.
  final List<Color> fondo;

  /// Fondo del botón principal.
  final Color boton;

  /// Texto e íconos sobre [boton].
  final Color sobreBoton;

  /// Fondo de los recuadros de encabezado.
  final Color suave;

  /// Texto de acento sobre la tarjeta o sobre [suave].
  final Color acento;

  /// Borde de los recuadros (solo en alto contraste).
  final Color? borde;

  static SeccionColores lerp(SeccionColores a, SeccionColores b, double t) => SeccionColores(
        fondo: [for (var i = 0; i < a.fondo.length; i++) Color.lerp(a.fondo[i], b.fondo[i], t)!],
        boton: Color.lerp(a.boton, b.boton, t)!,
        sobreBoton: Color.lerp(a.sobreBoton, b.sobreBoton, t)!,
        suave: Color.lerp(a.suave, b.suave, t)!,
        acento: Color.lerp(a.acento, b.acento, t)!,
        borde: Color.lerp(a.borde, b.borde, t),
      );
}

/// Colores propios de la app que cambian con el tema.
@immutable
class SeccionesTema extends ThemeExtension<SeccionesTema> {
  const SeccionesTema({
    required this.iniciales,
    required this.misterio,
    required this.finales,
    required this.fondoInicio,
    required this.tituloInicio,
    required this.cabecera,
    required this.sobreCabecera,
    required this.dibujo,
    required this.cuenta,
    required this.bordeCuenta,
    required this.consejo,
    required this.sobreConsejo,
    this.bordeConsejo,
  });

  final SeccionColores iniciales;
  final SeccionColores misterio;
  final SeccionColores finales;

  /// Degradado de la pantalla de inicio.
  final List<Color> fondoInicio;

  /// Título y textos sobre [fondoInicio].
  final Color tituloInicio;

  /// Cabecera del menú y lo que va encima. En oscuro no es el color del botón: sería una franja clara que deslumbra.
  final Color cabecera;
  final Color sobreCabecera;

  /// Trazo y cuentas chicas del rosario dibujado sobre [fondoInicio].
  final Color dibujo;

  /// Relleno y borde de las cuentas del rosario ya rezadas.
  final Color cuenta;
  final Color bordeCuenta;

  /// Globo de los consejos en pantalla y lo que va encima.
  final Color consejo;
  final Color sobreConsejo;

  /// Borde del globo (solo en alto contraste).
  final Color? bordeConsejo;

  /// Lo que oscurece la app durante el recorrido guiado, y el anillo del control iluminado.
  Color get veloRecorrido => const Color(0xB8000000);
  Color get anilloRecorrido => bordeConsejo == null ? const Color(0xFFFBBF24) : const Color(0xFFFFFFFF);

  /// Punto de luz de las cuentas dibujadas.
  Color get brilloDibujo => Color.lerp(dibujo, const Color(0xFFFFFFFF), .6)!;

  /// Lo que va dibujado sobre [cuenta]: de los dos colores de Inicio, el que más se distingue.
  Color get sobreCuenta {
    double distancia(Color color) => (color.computeLuminance() - cuenta.computeLuminance()).abs();
    return distancia(tituloInicio) > distancia(fondoInicio.first) ? tituloInicio : fondoInicio.first;
  }

  /// Estilo actual de la app: azul (iniciales), morado (misterios), verde (finales).
  static const claro = SeccionesTema(
    iniciales: SeccionColores(
      fondo: [Color(0xFF1E40AF), Color(0xFF2563EB)],
      boton: Color(0xFF1D4ED8),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFE3F2FD),
      acento: Color(0xFF1E40AF),
    ),
    misterio: SeccionColores(
      fondo: [Color(0xFF6B21A8), Color(0xFF9333EA)],
      boton: Color(0xFF9333EA),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFF3E5F5),
      acento: Color(0xFF6B21A8),
    ),
    finales: SeccionColores(
      fondo: [Color(0xFF166534), Color(0xFF16A34A)],
      // Un tono más oscuro que el original para que el texto blanco cumpla contraste AA.
      boton: Color(0xFF15803D),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFE8F5E9),
      acento: Color(0xFF166534),
    ),
    fondoInicio: [Color(0xFFE0F2FE), Color(0xFFBAE6FD), Color(0xFF7DD3FC)],
    tituloInicio: Color(0xFF1E3A8A),
    cabecera: Color(0xFF1D4ED8),
    sobreCabecera: Color(0xFFFFFFFF),
    dibujo: Color(0xFF6D3FC0),
    cuenta: Color(0xFFFBBF24),
    bordeCuenta: Color(0xFFB45309),
    consejo: Color(0xFF172554),
    sobreConsejo: Color(0xFFFFFFFF),
  );

  static const oscuro = SeccionesTema(
    iniciales: SeccionColores(
      fondo: [Color(0xFF0B1220), Color(0xFF172554)],
      // Tono claro con letra oscura, como en Material 3: así el botón se distingue de la tarjeta.
      boton: Color(0xFFB6C4FF),
      sobreBoton: Color(0xFF132A6B),
      suave: Color(0xFF1E2B4D),
      acento: Color(0xFFBFDBFE),
    ),
    misterio: SeccionColores(
      fondo: [Color(0xFF140821), Color(0xFF3B0764)],
      boton: Color(0xFFDDB8FF),
      sobreBoton: Color(0xFF4A0C7A),
      suave: Color(0xFF2E1A47),
      acento: Color(0xFFE9D5FF),
    ),
    finales: SeccionColores(
      fondo: [Color(0xFF04140A), Color(0xFF052E16)],
      boton: Color(0xFF9BD5A8),
      sobreBoton: Color(0xFF06391A),
      suave: Color(0xFF15301F),
      acento: Color(0xFFBBF7D0),
    ),
    fondoInicio: [Color(0xFF0B1220), Color(0xFF0F1E3D), Color(0xFF172554)],
    tituloInicio: Color(0xFFBFDBFE),
    cabecera: Color(0xFF1E2B4D),
    sobreCabecera: Color(0xFFBFDBFE),
    dibujo: Color(0xFFB6A4F0),
    cuenta: Color(0xFFFBBF24),
    bordeCuenta: Color(0xFFFDE68A),
    consejo: Color(0xFFFFF3D1),
    sobreConsejo: Color(0xFF2A2000),
  );

  /// Fondo blanco liso, texto casi negro y bordes marcados.
  static const altoContrasteClaro = SeccionesTema(
    iniciales: SeccionColores(
      fondo: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
      boton: Color(0xFF172554),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFFFFFFF),
      acento: Color(0xFF172554),
      borde: Color(0xFF172554),
    ),
    misterio: SeccionColores(
      fondo: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
      boton: Color(0xFF3B0764),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFFFFFFF),
      acento: Color(0xFF3B0764),
      borde: Color(0xFF3B0764),
    ),
    finales: SeccionColores(
      fondo: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
      boton: Color(0xFF052E16),
      sobreBoton: Color(0xFFFFFFFF),
      suave: Color(0xFFFFFFFF),
      acento: Color(0xFF052E16),
      borde: Color(0xFF052E16),
    ),
    fondoInicio: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    tituloInicio: Color(0xFF172554),
    cabecera: Color(0xFF172554),
    sobreCabecera: Color(0xFFFFFFFF),
    dibujo: Color(0xFF172554),
    cuenta: Color(0xFF000000),
    bordeCuenta: Color(0xFF000000),
    consejo: Color(0xFF000000),
    sobreConsejo: Color(0xFFFFFFFF),
    bordeConsejo: Color(0xFFFFFFFF),
  );

  /// Fondo negro liso, texto claro y bordes marcados.
  static const altoContrasteOscuro = SeccionesTema(
    iniciales: SeccionColores(
      fondo: [Color(0xFF000000), Color(0xFF000000)],
      boton: Color(0xFFBFDBFE),
      sobreBoton: Color(0xFF000000),
      suave: Color(0xFF000000),
      acento: Color(0xFFBFDBFE),
      borde: Color(0xFFBFDBFE),
    ),
    misterio: SeccionColores(
      fondo: [Color(0xFF000000), Color(0xFF000000)],
      boton: Color(0xFFE9D5FF),
      sobreBoton: Color(0xFF000000),
      suave: Color(0xFF000000),
      acento: Color(0xFFE9D5FF),
      borde: Color(0xFFE9D5FF),
    ),
    finales: SeccionColores(
      fondo: [Color(0xFF000000), Color(0xFF000000)],
      boton: Color(0xFFBBF7D0),
      sobreBoton: Color(0xFF000000),
      suave: Color(0xFF000000),
      acento: Color(0xFFBBF7D0),
      borde: Color(0xFFBBF7D0),
    ),
    fondoInicio: [Color(0xFF000000), Color(0xFF000000), Color(0xFF000000)],
    tituloInicio: Color(0xFFFFFFFF),
    cabecera: Color(0xFFBFDBFE),
    sobreCabecera: Color(0xFF000000),
    dibujo: Color(0xFFFFFFFF),
    cuenta: Color(0xFFFFFFFF),
    bordeCuenta: Color(0xFFFFFFFF),
    consejo: Color(0xFFFFFFFF),
    sobreConsejo: Color(0xFF000000),
    bordeConsejo: Color(0xFF000000),
  );

  /// Variante que corresponde al tema.
  static SeccionesTema para({required Brightness brillo, required bool altoContraste}) =>
      switch ((brillo, altoContraste)) {
        (Brightness.light, false) => claro,
        (Brightness.dark, false) => oscuro,
        (Brightness.light, true) => altoContrasteClaro,
        (Brightness.dark, true) => altoContrasteOscuro,
      };

  SeccionColores de(SeccionRosario seccion) => switch (seccion) {
        SeccionRosario.iniciales => iniciales,
        SeccionRosario.misterio => misterio,
        SeccionRosario.finales => finales,
      };

  @override
  SeccionesTema copyWith({
    SeccionColores? iniciales,
    SeccionColores? misterio,
    SeccionColores? finales,
    List<Color>? fondoInicio,
    Color? tituloInicio,
    Color? cabecera,
    Color? sobreCabecera,
    Color? dibujo,
    Color? cuenta,
    Color? bordeCuenta,
    Color? consejo,
    Color? sobreConsejo,
    Color? bordeConsejo,
  }) {
    return SeccionesTema(
      iniciales: iniciales ?? this.iniciales,
      misterio: misterio ?? this.misterio,
      finales: finales ?? this.finales,
      fondoInicio: fondoInicio ?? this.fondoInicio,
      tituloInicio: tituloInicio ?? this.tituloInicio,
      cabecera: cabecera ?? this.cabecera,
      sobreCabecera: sobreCabecera ?? this.sobreCabecera,
      dibujo: dibujo ?? this.dibujo,
      cuenta: cuenta ?? this.cuenta,
      bordeCuenta: bordeCuenta ?? this.bordeCuenta,
      consejo: consejo ?? this.consejo,
      sobreConsejo: sobreConsejo ?? this.sobreConsejo,
      bordeConsejo: bordeConsejo ?? this.bordeConsejo,
    );
  }

  @override
  SeccionesTema lerp(covariant SeccionesTema? other, double t) {
    if (other == null) return this;
    return SeccionesTema(
      iniciales: SeccionColores.lerp(iniciales, other.iniciales, t),
      misterio: SeccionColores.lerp(misterio, other.misterio, t),
      finales: SeccionColores.lerp(finales, other.finales, t),
      fondoInicio: [
        for (var i = 0; i < fondoInicio.length; i++) Color.lerp(fondoInicio[i], other.fondoInicio[i], t)!,
      ],
      tituloInicio: Color.lerp(tituloInicio, other.tituloInicio, t)!,
      cabecera: Color.lerp(cabecera, other.cabecera, t)!,
      sobreCabecera: Color.lerp(sobreCabecera, other.sobreCabecera, t)!,
      dibujo: Color.lerp(dibujo, other.dibujo, t)!,
      cuenta: Color.lerp(cuenta, other.cuenta, t)!,
      bordeCuenta: Color.lerp(bordeCuenta, other.bordeCuenta, t)!,
      consejo: Color.lerp(consejo, other.consejo, t)!,
      sobreConsejo: Color.lerp(sobreConsejo, other.sobreConsejo, t)!,
      bordeConsejo: Color.lerp(bordeConsejo, other.bordeConsejo, t),
    );
  }
}

extension SeccionesDelContexto on BuildContext {
  SeccionesTema get secciones => Theme.of(this).extension<SeccionesTema>() ?? SeccionesTema.claro;

  SeccionColores coloresDe(SeccionRosario seccion) => secciones.de(seccion);
}

/// Colores del ícono de la app: no cambian con el tema.
abstract final class ColoresIcono {
  static const Color fondo = Color(0xFF1E3A8A);
  static const Color claro = Color(0xFFFFFFFF);
  static const Color dorado = Color(0xFFFBBF24);
}
