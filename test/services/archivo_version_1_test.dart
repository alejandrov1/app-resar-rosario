import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un archivo real de la versión 1, tal como lo escribía `toJson` en el commit 5f6a71f. Nunca se modifica.
final File _referencia = File('test/fixtures/datos_version_1.json');

Map<String, dynamic> _sinTipo(Map<String, dynamic> parte) => {...parte}..remove('tipo');

/// Lo que guardó el usuario, sin lo que agrega la versión 2: el número de versión y el tipo de cada parte.
Map<String, dynamic> _contenido(Map<String, dynamic> archivo) => {
      'oraciones': archivo['oraciones'],
      'rosarios': [
        for (final r in (archivo['rosarios'] as List).cast<Map<String, dynamic>>())
          {
            ...r,
            'partes': [for (final p in (r['partes'] as List).cast<Map<String, dynamic>>()) _sinTipo(p)],
          },
      ],
    };

void main() {
  late Directory carpeta;
  File principal() => File('${carpeta.path}/rosarios_usuario.json');

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('version_1_');
    principal().writeAsStringSync(_referencia.readAsStringSync());
  });
  tearDown(() => carpeta.deleteSync(recursive: true));

  test('un archivo de la versión 1 se abre sin perder rosarios ni oraciones', () async {
    final datos = await AlmacenArchivo(carpeta).leer();
    expect(datos.recuperado, isFalse);
    expect(datos.oraciones.map((o) => o.titulo), ['Por mi familia', 'Letanías de la Santísima Virgen (mi versión)']);
    expect(datos.rosarios.map((r) => r.nombre), ['De mi familia', 'Vacío']);
    expect(
      datos.rosarios.first.partes.map((p) => p.nombre),
      ['Oraciones iniciales', 'Misterios del día', 'Dolorosos', 'Mis intenciones', 'Para terminar'],
    );
  });

  test('guardarlo de nuevo conserva todo lo que tenía', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final antes = jsonDecode(_referencia.readAsStringSync()) as Map<String, dynamic>;
    final despues = jsonDecode(principal().readAsStringSync()) as Map<String, dynamic>;
    expect(_contenido(despues), _contenido(antes));
  });
}
