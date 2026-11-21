import 'package:flutter/foundation.dart';

import 'oracion.dart';
import 'prayer_models.dart';

/// Misterios que tiene cada grupo (gozosos, dolorosos, gloriosos y luminosos) y un conjunto nuevo.
const int misteriosPorGrupo = 5;

/// Qué se medita en cada vuelta de una parte libre.
@immutable
sealed class FuenteMisterios {
  const FuenteMisterios();

  factory FuenteMisterios.fromJson(Map<String, dynamic> json) => switch (json['fuente'] as String) {
        'ninguna' => SinMisterios(vueltas: json['vueltas'] as int),
        'del_dia' => MisteriosDelDia(vueltas: _vueltasDeGrupo(json)),
        'grupo' => GrupoMisterios(TipoMisterio.values.byName(json['grupo'] as String), vueltas: _vueltasDeGrupo(json)),
        'propias' => MeditacionesPropias(List<String>.unmodifiable(json['textos'] as List)),
        final otra => throw FormatException('Fuente de misterios desconocida: $otra'),
      };

  int get vueltas;

  /// Si cada vuelta empieza anunciando un misterio o una meditación.
  bool get anuncia => true;

  Map<String, dynamic> toJson();
}

/// Cuántos misterios de un grupo se rezan: de 1 a 5; un archivo sin el dato reza los 5.
int _vueltasDeGrupo(Map<String, dynamic> json) =>
    ((json['vueltas'] as int?) ?? misteriosPorGrupo).clamp(1, misteriosPorGrupo);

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
  const MisteriosDelDia({this.vueltas = misteriosPorGrupo});

  /// Se rezan los primeros [vueltas] misterios del grupo del día, de 1 a 5.
  @override
  final int vueltas;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'del_dia', if (vueltas != misteriosPorGrupo) 'vueltas': vueltas};
}

class GrupoMisterios extends FuenteMisterios {
  const GrupoMisterios(this.tipo, {this.vueltas = misteriosPorGrupo});

  final TipoMisterio tipo;

  /// Se rezan los primeros [vueltas] misterios del grupo, de 1 a 5.
  @override
  final int vueltas;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'grupo', 'grupo': tipo.name, if (vueltas != misteriosPorGrupo) 'vueltas': vueltas};
}

class MeditacionesPropias extends FuenteMisterios {
  const MeditacionesPropias(this.textos);

  final List<String> textos;

  @override
  int get vueltas => textos.length;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'propias', 'textos': textos};
}

/// Una oración dentro de una parte libre, con las veces seguidas que se reza.
@immutable
class ElementoParte {
  const ElementoParte({required this.id, required this.oracionId, this.veces = 1});

  factory ElementoParte.fromJson(Map<String, dynamic> json) => ElementoParte(
        id: json['id'] as String,
        oracionId: json['oracionId'] as String,
        veces: (json['veces'] as int).clamp(1, LimitesBiblioteca.veces),
      );

  final String id;
  final String oracionId;
  final int veces;

  ElementoParte copyWith({int? veces}) => ElementoParte(id: id, oracionId: oracionId, veces: veces ?? this.veces);

  Map<String, dynamic> toJson() => {'id': id, 'oracionId': oracionId, 'veces': veces};
}

/// Un tramo del rosario: una parte libre o un bloque de 5 misterios.
@immutable
sealed class ParteRosario {
  const ParteRosario();

  /// En la versión 1 del archivo las partes no tenían tipo: todas eran partes libres.
  factory ParteRosario.fromJson(Map<String, dynamic> json) => switch (json['tipo'] as String? ?? 'libre') {
        'libre' => ParteLibre.fromJson(json),
        'misterios' => BloqueMisterios.fromJson(json),
        final otro => throw FormatException('Tipo de parte desconocido: $otro'),
      };

  String get id;

  /// Lo que ve el usuario. El de un bloque sale de su anuncio.
  String get nombre;

  /// Las oraciones que eligió el usuario. El Padre Nuestro, el Ave María y el Gloria de un bloque son fijos.
  Iterable<String> get oracionesElegidas;

  Map<String, dynamic> toJson();
}

/// Una parte con nombre y sus oraciones, que se repite una o varias vueltas.
class ParteLibre extends ParteRosario {
  const ParteLibre({required this.id, required this.nombre, required this.elementos, required this.misterios});

  factory ParteLibre.fromJson(Map<String, dynamic> json) => ParteLibre(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        elementos: List<ElementoParte>.unmodifiable([
          for (final e in json['elementos'] as List) ElementoParte.fromJson(e as Map<String, dynamic>),
        ]),
        misterios: FuenteMisterios.fromJson(json['misterios'] as Map<String, dynamic>),
      );

  @override
  final String id;

  @override
  final String nombre;

  final List<ElementoParte> elementos;

  /// Lo que crea el usuario es siempre `SinMisterios`. Las partes de archivos viejos pueden anunciar misterios.
  final FuenteMisterios misterios;

  @override
  Iterable<String> get oracionesElegidas => elementos.map((e) => e.oracionId);

  ParteLibre copyWith({String? nombre, List<ElementoParte>? elementos, FuenteMisterios? misterios}) => ParteLibre(
        id: id,
        nombre: nombre ?? this.nombre,
        elementos: List<ElementoParte>.unmodifiable(elementos ?? this.elementos),
        misterios: misterios ?? this.misterios,
      );

  @override
  Map<String, dynamic> toJson() => {
        'tipo': 'libre',
        'id': id,
        'nombre': nombre,
        'elementos': [for (final e in elementos) e.toJson()],
        'misterios': misterios.toJson(),
      };
}

/// Qué se anuncia al empezar cada misterio de un bloque.
@immutable
sealed class AnuncioMisterios {
  const AnuncioMisterios();

  factory AnuncioMisterios.fromJson(Map<String, dynamic> json) => switch (json['anuncio'] as String) {
        'ninguno' => const SinAnuncio(),
        'del_dia' => const AnuncioDelDia(),
        'grupo' => AnuncioGrupo(TipoMisterio.values.byName(json['grupo'] as String)),
        'meditaciones' => AnuncioMeditaciones.fromJson(json),
        final otro => throw FormatException('Anuncio de misterios desconocido: $otro'),
      };

  /// Nombre visible del bloque.
  String get nombre;

  /// Lo que el motor medita en cada una de las [cantidad] vueltas del conjunto.
  FuenteMisterios fuente(int cantidad);

  /// Cuántos misterios admite: un grupo tiene 5; sin anuncio o con meditaciones, hasta 20.
  int get maximo => LimitesBiblioteca.misterios;

  Map<String, dynamic> toJson();
}

class SinAnuncio extends AnuncioMisterios {
  const SinAnuncio();

  @override
  String get nombre => 'Misterios';

  @override
  FuenteMisterios fuente(int cantidad) => SinMisterios(vueltas: cantidad);

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'ninguno'};
}

class AnuncioDelDia extends AnuncioMisterios {
  const AnuncioDelDia();

  @override
  String get nombre => 'Misterios del día';

  @override
  FuenteMisterios fuente(int cantidad) => MisteriosDelDia(vueltas: cantidad);

  @override
  int get maximo => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'del_dia'};
}

class AnuncioGrupo extends AnuncioMisterios {
  const AnuncioGrupo(this.tipo);

  final TipoMisterio tipo;

  @override
  String get nombre => 'Misterios ${tipo.nombre.toLowerCase()}';

  @override
  FuenteMisterios fuente(int cantidad) => GrupoMisterios(tipo, vueltas: cantidad);

  @override
  int get maximo => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'grupo', 'grupo': tipo.name};
}

/// Una meditación escrita por el usuario para cada misterio del conjunto, de 1 a 20.
class AnuncioMeditaciones extends AnuncioMisterios {
  AnuncioMeditaciones(List<String> textos)
      : assert(textos.isNotEmpty && textos.length <= LimitesBiblioteca.misterios, 'Un conjunto tiene de 1 a 20 meditaciones'),
        textos = List<String>.unmodifiable(textos);

  factory AnuncioMeditaciones.fromJson(Map<String, dynamic> json) {
    final textos = [for (final t in json['textos'] as List) t as String];
    if (textos.isEmpty || textos.length > LimitesBiblioteca.misterios) {
      throw FormatException('Un conjunto necesita de 1 a ${LimitesBiblioteca.misterios} meditaciones y tiene ${textos.length}');
    }
    return AnuncioMeditaciones(textos);
  }

  final List<String> textos;

  @override
  String get nombre => 'Mis meditaciones';

  @override
  FuenteMisterios fuente(int cantidad) => MeditacionesPropias(textos);

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'meditaciones', 'textos': textos};
}

/// Un conjunto de misterios. Cada uno se reza así: el anuncio (si hay), un Padre Nuestro, las Ave Marías, el Gloria y
/// las jaculatorias. Las Ave Marías y las jaculatorias son las mismas en todos.
class BloqueMisterios extends ParteRosario {
  BloqueMisterios({
    required this.id,
    this.anuncio = const SinAnuncio(),
    int cantidad = misteriosPorGrupo,
    this.avesMarias = avesMariasPorOmision,
    List<String> jaculatorias = const [],
    String? nombrePropio,
  })  : cantidad = switch (anuncio) {
          AnuncioMeditaciones(:final textos) => textos.length,
          _ => cantidad.clamp(1, anuncio.maximo),
        },
        nombrePropio = anuncio is AnuncioMeditaciones && (nombrePropio?.trim().isNotEmpty ?? false)
            ? _limitarNombre(nombrePropio!.trim())
            : null,
        jaculatorias = List<String>.unmodifiable(jaculatorias);

  /// Un archivo de la versión 2 no guardaba la cantidad: sus conjuntos tienen 5 misterios.
  factory BloqueMisterios.fromJson(Map<String, dynamic> json) => BloqueMisterios(
        id: json['id'] as String,
        anuncio: AnuncioMisterios.fromJson(json['anuncio'] as Map<String, dynamic>),
        cantidad: (json['cantidad'] as int?) ?? misteriosPorGrupo,
        avesMarias: (json['avesMarias'] as int).clamp(1, LimitesBiblioteca.avesMarias),
        jaculatorias: [for (final j in json['jaculatorias'] as List) j as String],
        nombrePropio: json['nombre'] as String?,
      );

  static const int avesMariasPorOmision = 10;

  /// Un archivo editado a mano puede traer un nombre más largo que el límite: se recorta al leer.
  static String _limitarNombre(String nombre) =>
      nombre.length <= LimitesBiblioteca.nombre ? nombre : nombre.substring(0, LimitesBiblioteca.nombre);

  @override
  final String id;

  final AnuncioMisterios anuncio;

  /// Cuántos misterios tiene: de 1 a 20, hasta 5 con un grupo; con meditaciones, una por misterio.
  final int cantidad;

  /// De 1 a 99.
  final int avesMarias;

  /// Identificadores de oraciones, en el orden en que se rezan después del Gloria.
  final List<String> jaculatorias;

  /// Solo con "Mis meditaciones" (por ejemplo, "Los siete dolores"). Sin él, el nombre sale del anuncio.
  final String? nombrePropio;

  @override
  String get nombre => nombrePropio ?? anuncio.nombre;

  @override
  Iterable<String> get oracionesElegidas => jaculatorias;

  /// Un [nombrePropio] vacío lo quita.
  BloqueMisterios copyWith({
    AnuncioMisterios? anuncio,
    int? cantidad,
    int? avesMarias,
    List<String>? jaculatorias,
    String? nombrePropio,
  }) =>
      BloqueMisterios(
        id: id,
        anuncio: anuncio ?? this.anuncio,
        cantidad: cantidad ?? this.cantidad,
        avesMarias: avesMarias ?? this.avesMarias,
        jaculatorias: jaculatorias ?? this.jaculatorias,
        nombrePropio: nombrePropio ?? this.nombrePropio,
      );

  @override
  Map<String, dynamic> toJson() => {
        'tipo': 'misterios',
        'id': id,
        'anuncio': anuncio.toJson(),
        'cantidad': cantidad,
        'avesMarias': avesMarias,
        'jaculatorias': jaculatorias,
        if (nombrePropio != null) 'nombre': nombrePropio,
      };
}

enum TipoRosario { tradicional, propio }

/// Un rosario: su nombre y sus partes en orden.
@immutable
class Rosario {
  const Rosario({required this.id, required this.nombre, required this.tipo, required this.partes});

  factory Rosario.fromJson(Map<String, dynamic> json) => Rosario(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        // Las plantillas ya no existen: un rosario guardado con ese tipo es del usuario.
        tipo: json['tipo'] == 'plantilla' ? TipoRosario.propio : TipoRosario.values.byName(json['tipo'] as String),
        partes: List<ParteRosario>.unmodifiable([
          for (final p in json['partes'] as List) ParteRosario.fromJson(p as Map<String, dynamic>),
        ]),
      );

  final String id;
  final String nombre;
  final TipoRosario tipo;
  final List<ParteRosario> partes;

  bool get esProtegido => tipo == TipoRosario.tradicional;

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
