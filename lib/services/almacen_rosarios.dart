import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/oracion.dart';
import '../models/rosario.dart';

/// Lo que crea el usuario. Lo protegido vive en el código y nunca se guarda.
@immutable
class DatosUsuario {
  const DatosUsuario({
    this.oraciones = const [],
    this.rosarios = const [],
    this.incluidos = 0,
    this.recuperado = false,
    this.legible = true,
  });

  final List<Oracion> oraciones;
  final List<Rosario> rosarios;

  /// Hasta qué versión de los rosarios incluidos ya se agregaron (0: ninguna).
  final int incluidos;

  /// El archivo estaba dañado y se usó el respaldo o se empezó de nuevo.
  final bool recuperado;

  /// `false` cuando no se pudo leer ni el archivo ni su respaldo: no hay datos en los que confiar.
  final bool legible;
}

abstract interface class AlmacenRosarios {
  Future<DatosUsuario> leer();
  Future<void> guardar(DatosUsuario datos);
}

/// Guarda en un archivo JSON. Escribe primero en un temporal para no dejar nunca un archivo a medias.
class AlmacenArchivo implements AlmacenRosarios {
  AlmacenArchivo(this.carpeta);

  /// Versión que se escribe. En la 3 cada conjunto guarda cuántos misterios tiene y el archivo guarda la marca de
  /// los rosarios incluidos.
  static const int _version = 3;

  /// Las versiones 1 y 2 se siguen leyendo sin pérdida: en la 1 todas las partes eran libres y en la 2 los conjuntos
  /// tenían siempre 5 misterios.
  static const Set<int> _versionesQueSeLeen = {1, 2, _version};

  final Directory carpeta;

  File _archivo(String extension) => File('${carpeta.path}/rosarios_usuario.$extension');

  DatosUsuario _interpretar(String contenido) {
    final json = jsonDecode(contenido) as Map<String, dynamic>;
    if (!_versionesQueSeLeen.contains(json['version'])) throw const FormatException('Versión desconocida');
    return DatosUsuario(
      oraciones: [for (final o in json['oraciones'] as List) Oracion.fromJson(o as Map<String, dynamic>)],
      rosarios: [for (final r in json['rosarios'] as List) Rosario.fromJson(r as Map<String, dynamic>)],
      incluidos: (json['incluidos'] as int?) ?? 0,
    );
  }

  /// Solo un archivo que se puede interpretar merece ser respaldo.
  Future<bool> _esValido(File archivo) async {
    if (!archivo.existsSync()) return false;
    try {
      _interpretar(await archivo.readAsString());
      return true;
    } catch (error) {
      debugPrint('El archivo de rosarios está dañado, no se respalda: $error');
      return false;
    }
  }

  @override
  Future<DatosUsuario> leer() async {
    final principal = _archivo('json');
    final respaldo = _archivo('bak');
    if (!principal.existsSync() && !respaldo.existsSync()) return const DatosUsuario();
    try {
      return _interpretar(await principal.readAsString());
    } catch (error) {
      debugPrint('No se pudo leer el archivo de rosarios: $error');
    }
    if (principal.existsSync()) {
      try {
        await principal.copy(_archivo('danado').path);
      } catch (error) {
        debugPrint('No se pudo apartar el archivo dañado de rosarios: $error');
      }
    }
    try {
      final datos = _interpretar(await respaldo.readAsString());
      return DatosUsuario(oraciones: datos.oraciones, rosarios: datos.rosarios, incluidos: datos.incluidos, recuperado: true);
    } catch (error) {
      debugPrint('No se pudo leer el respaldo de rosarios: $error');
      return const DatosUsuario(recuperado: true, legible: false);
    }
  }

  @override
  Future<void> guardar(DatosUsuario datos) async {
    await carpeta.create(recursive: true);
    final temporal = _archivo('tmp');
    await temporal.writeAsString(
      jsonEncode({
        'version': _version,
        'incluidos': datos.incluidos,
        'oraciones': [for (final o in datos.oraciones) o.toJson()],
        'rosarios': [for (final r in datos.rosarios) r.toJson()],
      }),
      flush: true,
    );
    final principal = _archivo('json');
    if (await _esValido(principal)) await principal.copy(_archivo('bak').path);
    await temporal.rename(principal.path);
  }
}
