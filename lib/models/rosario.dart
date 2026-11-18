import 'package:flutter/foundation.dart';

import 'prayer_models.dart';

/// Misterios que tiene cada grupo.
const int misteriosPorGrupo = 5;

/// Qué se medita en cada vuelta de una parte.
@immutable
sealed class FuenteMisterios {
  const FuenteMisterios();

  factory FuenteMisterios.fromJson(Map<String, dynamic> json) => switch (json['fuente'] as String) {
        'ninguna' => SinMisterios(vueltas: json['vueltas'] as int),
        'del_dia' => const MisteriosDelDia(),
        'grupo' => GrupoMisterios(TipoMisterio.values.byName(json['grupo'] as String)),
        'propias' => MeditacionesPropias(List<String>.unmodifiable(json['textos'] as List)),
        final otra => throw FormatException('Fuente de misterios desconocida: $otra'),
      };

  int get vueltas;

  /// Si cada vuelta empieza anunciando un misterio o una meditación.
  bool get anuncia => true;

  Map<String, dynamic> toJson();
}

class SinMisterios extends FuenteMisterios {
  const SinMisterios({this.vueltas = 1});

  @override
  final int vueltas;

  @override
  bool get anuncia => false;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'ninguna', 'vueltas': vueltas};
}

class MisteriosDelDia extends FuenteMisterios {
  const MisteriosDelDia();

  @override
  int get vueltas => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'del_dia'};
}

class GrupoMisterios extends FuenteMisterios {
  const GrupoMisterios(this.tipo);

  final TipoMisterio tipo;

  @override
  int get vueltas => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'grupo', 'grupo': tipo.name};
}

class MeditacionesPropias extends FuenteMisterios {
  const MeditacionesPropias(this.textos);

  final List<String> textos;

  @override
  int get vueltas => textos.length;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'propias', 'textos': textos};
}

/// Una oración dentro de una parte, con las veces seguidas que se reza.
@immutable
class ElementoParte {
  const ElementoParte({required this.id, required this.oracionId, this.veces = 1});

  factory ElementoParte.fromJson(Map<String, dynamic> json) => ElementoParte(
        id: json['id'] as String,
        oracionId: json['oracionId'] as String,
        veces: json['veces'] as int,
      );

  final String id;
  final String oracionId;
  final int veces;

  ElementoParte copyWith({int? veces}) => ElementoParte(id: id, oracionId: oracionId, veces: veces ?? this.veces);

  Map<String, dynamic> toJson() => {'id': id, 'oracionId': oracionId, 'veces': veces};
}

/// Un tramo del rosario.
@immutable
class ParteRosario {
  const ParteRosario({required this.id, required this.nombre, required this.elementos, required this.misterios});

  factory ParteRosario.fromJson(Map<String, dynamic> json) => ParteRosario(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        elementos: List<ElementoParte>.unmodifiable([
          for (final e in json['elementos'] as List) ElementoParte.fromJson(e as Map<String, dynamic>),
        ]),
        misterios: FuenteMisterios.fromJson(json['misterios'] as Map<String, dynamic>),
      );

  final String id;
  final String nombre;
  final List<ElementoParte> elementos;
  final FuenteMisterios misterios;

  ParteRosario copyWith({String? nombre, List<ElementoParte>? elementos, FuenteMisterios? misterios}) => ParteRosario(
        id: id,
        nombre: nombre ?? this.nombre,
        elementos: List<ElementoParte>.unmodifiable(elementos ?? this.elementos),
        misterios: misterios ?? this.misterios,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'elementos': [for (final e in elementos) e.toJson()],
        'misterios': misterios.toJson(),
      };
}

enum TipoRosario { tradicional, plantilla, propio }

/// Un rosario: su nombre y sus partes en orden.
@immutable
class Rosario {
  const Rosario({required this.id, required this.nombre, required this.tipo, required this.partes});

  factory Rosario.fromJson(Map<String, dynamic> json) => Rosario(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        tipo: TipoRosario.values.byName(json['tipo'] as String),
        partes: List<ParteRosario>.unmodifiable([
          for (final p in json['partes'] as List) ParteRosario.fromJson(p as Map<String, dynamic>),
        ]),
      );

  final String id;
  final String nombre;
  final TipoRosario tipo;
  final List<ParteRosario> partes;

  bool get esProtegido => tipo != TipoRosario.propio;

  Rosario copyWith({String? nombre, List<ParteRosario>? partes}) => Rosario(
        id: id,
        nombre: nombre ?? this.nombre,
        tipo: tipo,
        partes: List<ParteRosario>.unmodifiable(partes ?? this.partes),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'tipo': tipo.name,
        'partes': [for (final p in partes) p.toJson()],
      };
}
