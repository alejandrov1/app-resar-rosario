import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory carpeta;
  late AlmacenArchivo almacen;
  const oracion = Oracion(id: 'o1', titulo: 'Por la paz', texto: 'Señor, danos tu paz.');
  const rosario = Rosario(id: 'r1', nombre: 'Mío', tipo: TipoRosario.propio, partes: []);
  File archivo(String nombre) => File('${carpeta.path}/$nombre');

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('almacen_');
    almacen = AlmacenArchivo(carpeta);
  });
  tearDown(() => carpeta.deleteSync(recursive: true));

  test('sin archivo empieza vacío', () async {
    final datos = await almacen.leer();
    expect(datos.oraciones, isEmpty);
    expect(datos.rosarios, isEmpty);
    expect(datos.recuperado, isFalse);
  });

  test('guarda y vuelve a leer', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    final datos = await AlmacenArchivo(carpeta).leer();
    expect(datos.oraciones.single.titulo, 'Por la paz');
    expect(datos.rosarios.single.nombre, 'Mío');
    expect(archivo('rosarios_usuario.tmp').existsSync(), isFalse);
  });

  test('si el archivo se daña, recupera el respaldo y lo avisa', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion]));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado');

    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.oraciones.single.id, 'o1');
    expect(archivo('rosarios_usuario.danado').existsSync(), isTrue);
  });

  test('si también se daña el respaldo, empieza vacío sin fallar', () async {
    archivo('rosarios_usuario.json').writeAsStringSync('no es json');
    archivo('rosarios_usuario.bak').writeAsStringSync('tampoco');
    final datos = await almacen.leer();
    expect(datos.oraciones, isEmpty);
    expect(datos.recuperado, isTrue);
  });

  test('el archivo guarda su versión', () async {
    await almacen.guardar(const DatosUsuario());
    final json = jsonDecode(archivo('rosarios_usuario.json').readAsStringSync()) as Map<String, dynamic>;
    expect(json['version'], 1);
  });

  test('un archivo dañado no pisa un respaldo bueno al volver a guardar', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion]));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado');
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario, rosario]));
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado otra vez');

    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.oraciones.single.id, 'o1');
    expect(datos.rosarios, isEmpty);
  });

  test('si no se puede apartar el archivo dañado, igual recupera el respaldo', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion]));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado');
    Directory('${carpeta.path}/rosarios_usuario.danado').createSync();

    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.oraciones.single.id, 'o1');
  });

  test('si falta el archivo principal, usa el respaldo', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion]));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    archivo('rosarios_usuario.json').deleteSync();

    final datos = await almacen.leer();
    expect(datos.oraciones.single.id, 'o1');
  });
}
