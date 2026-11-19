import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/oracion.dart';
import '../models/rosario.dart';

/// Lo que crea el usuario. Lo protegido vive en el código y nunca se guarda.
@immutable
class DatosUsuario {
  const DatosUsuario({this.oraciones = const [], this.rosarios = const [], this.recuperado = false});

  final List<Oracion> oraciones;
  final List<Rosario> rosarios;

  /// El archivo estaba dañado y se usó el respaldo o se empezó de nuevo.
  final bool recuperado;
}

abstract interface class AlmacenRosarios {
  Future<DatosUsuario> leer();
  Future<void> guardar(DatosUsuario datos);
}

/// Guarda en un archivo JSON. Escribe primero en un temporal para no dejar nunca un archivo a medias.
class AlmacenArchivo implements AlmacenRosarios {
  AlmacenArchivo(this.carpeta);

  /// Versión que se escribe. En la 2 cada parte dice si es libre o un bloque de misterios.
  static const int _version = 2;

  /// La versión 1 se sigue leyendo sin pérdida: sus partes no tenían tipo y todas eran libres.
  static const Set<int> _versionesQueSeLeen = {1, _version};

  final Directory carpeta;

  File _archivo(String extension) => File('${carpeta.path}/rosarios_usuario.$extension');

  DatosUsuario _interpretar(String contenido) {
    final json = jsonDecode(contenido) as Map<String, dynamic>;
    if (!_versionesQueSeLeen.contains(json['version'])) throw const FormatException('Versión desconocida');
    return DatosUsuario(
      oraciones: [for (final o in json['oraciones'] as List) Oracion.fromJson(o as Map<String, dynamic>)],
      rosarios: [for (final r in json['rosarios'] as List) Rosario.fromJson(r as Map<String, dynamic>)],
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
      return DatosUsuario(oraciones: datos.oraciones, rosarios: datos.rosarios, recuperado: true);
    } catch (error) {
      debugPrint('No se pudo leer el respaldo de rosarios: $error');
      return const DatosUsuario(recuperado: true);
    }
  }

  @override
  Future<void> guardar(DatosUsuario datos) async {
    await carpeta.create(recursive: true);
    final temporal = _archivo('tmp');
    await temporal.writeAsString(
      jsonEncode({
        'version': _version,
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
