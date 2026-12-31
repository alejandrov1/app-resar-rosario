import 'package:flutter/foundation.dart';

/// Límites de lo que el usuario puede crear.
abstract final class LimitesBiblioteca {
  static const int tituloOracion = 80;
  static const int textoOracion = 10000;
  static const int nombre = 60;
  static const int partes = 30;
  static const int elementos = 50;
  static const int veces = 99;
  static const int vueltas = 20;
  static const int misterios = 20;
  static const int avesMarias = 99;
  static const int jaculatorias = 50;
  static const int pasos = 1000;
}

enum OrigenOracion { app, propia }

enum FormatoOracion { normal, letanias }

/// Una oración de la biblioteca.
@immutable
class Oracion {
  const Oracion({
    required this.id,
    required this.titulo,
    required this.texto,
    this.origen = OrigenOracion.propia,
    this.formato = FormatoOracion.normal,
  });

  /// En el archivo solo se guardan oraciones propias.
  factory Oracion.fromJson(Map<String, dynamic> json) => Oracion(
        id: json['id'] as String,
        titulo: json['titulo'] as String,
        texto: json['texto'] as String,
        formato: FormatoOracion.values.byName(json['formato'] as String? ?? FormatoOracion.normal.name),
      );

  final String id;
  final String titulo;
  final String texto;
  final OrigenOracion origen;
  final FormatoOracion formato;

  bool get esDeLaApp => origen == OrigenOracion.app;

  Oracion copyWith({String? titulo, String? texto}) => Oracion(
        id: id,
        titulo: titulo ?? this.titulo,
        texto: texto ?? this.texto,
        origen: origen,
        formato: formato,
      );

  Map<String, dynamic> toJson() => {'id': id, 'titulo': titulo, 'texto': texto, 'formato': formato.name};
}
