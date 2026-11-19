import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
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

  test('cada parte de la versión 1 se lee como parte libre con su fuente de misterios', () async {
    final partes = (await AlmacenArchivo(carpeta).leer()).rosarios.first.partes;
    expect(partes.every((p) => p is ParteLibre), isTrue);
    final libres = partes.cast<ParteLibre>();
    expect((libres[0].misterios as SinMisterios).vueltas, 1);
    expect(libres[0].elementos.map((e) => (e.oracionId, e.veces)), [('app:inicio', 1), ('mi9k2a8f-0', 3)]);
    expect(libres[1].misterios, isA<MisteriosDelDia>());
    expect((libres[2].misterios as GrupoMisterios).tipo, TipoMisterio.dolorosos);
    expect((libres[3].misterios as MeditacionesPropias).textos, ['Por la paz', 'Por los enfermos']);
    expect((libres[4].misterios as SinMisterios).vueltas, 3);
  });

  test('el siguiente guardado escribe la versión 2 con el tipo de cada parte', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final json = jsonDecode(principal().readAsStringSync()) as Map<String, dynamic>;
    expect(json['version'], 2);
    final partes = [
      for (final r in (json['rosarios'] as List).cast<Map<String, dynamic>>())
        ...(r['partes'] as List).cast<Map<String, dynamic>>(),
    ];
    expect(partes, hasLength(5));
    expect(partes.map((p) => p['tipo']).toSet(), {'libre'});
  });

  test('el primer guardado deja el archivo de la versión 1 como respaldo', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final respaldo = File('${carpeta.path}/rosarios_usuario.bak').readAsStringSync();
    expect(jsonDecode(respaldo), jsonDecode(_referencia.readAsStringSync()));
  });
}
