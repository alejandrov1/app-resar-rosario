import 'package:flutter/foundation.dart';

/// El tipo de voz, si el teléfono lo informa.
enum TipoVoz { femenina, masculina, desconocida }

/// Una voz para rezar: una de las instaladas en el teléfono o una de las voces naturales que se descargan.
@immutable
class VozDisponible {
  const VozDisponible({required this.nombre, required this.idioma, this.tipo = TipoVoz.desconocida, this.natural = false});

  /// Identificador que usa el motor de voz. No se muestra.
  final String nombre;

  /// Idioma y región, como `es-MX`.
  final String idioma;
  final TipoVoz tipo;

  /// Una de las voces naturales (Supertonic) que se descargan desde Configuración.
  final bool natural;

  /// Lo que se guarda en las preferencias para reconocerla después.
  ({String nombre, String idioma}) get clave => (nombre: nombre, idioma: idioma);

  @override
  bool operator ==(Object other) =>
      other is VozDisponible &&
      other.nombre == nombre &&
      other.idioma == idioma &&
      other.tipo == tipo &&
      other.natural == natural;

  @override
  int get hashCode => Object.hash(nombre, idioma, tipo, natural);

  @override
  String toString() => 'VozDisponible($nombre, $idioma, ${tipo.name}${natural ? ', natural' : ''})';
}

/// La velocidad de la voz: una fracción de la velocidad normal del motor de voz. Lenta se nota claramente.
enum VelocidadVoz {
  lenta('Lenta', 0.7),
  normal('Normal', 1.0),
  rapida('Rápida', 1.25);

  const VelocidadVoz(this.nombre, this.factor);

  final String nombre;
  final double factor;
}

/// El aviso cuando el teléfono no tiene ninguna voz en español, en el rezo y en Configuración.
const String avisoSinVozEnEspanol =
    'Tu teléfono no tiene una voz en español. Puedes instalarla en los ajustes del teléfono, en «Texto a voz».';

/// Lo que dice "Escuchar" con cada voz en Configuración.
const String muestraDeVoz = 'Dios te salve, María, llena eres de gracia.';
