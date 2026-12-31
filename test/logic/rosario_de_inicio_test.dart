import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_de_inicio.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Rosario conMisterios(String id, String nombre) =>
      Rosario(id: id, nombre: nombre, tipo: TipoRosario.propio, partes: [BloqueMisterios(id: '$id-b')]);

  final propio = conMisterios('r1', 'De mi familia');
  const vacio = Rosario(id: 'r2', nombre: 'Vacío', tipo: TipoRosario.propio, partes: []);
  final largo = Rosario(id: 'r3', nombre: 'Muy largo', tipo: TipoRosario.propio, partes: [
    ParteLibre(
      id: 'p1',
      nombre: 'Glorias',
      elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('gloria'), veces: 99)],
      misterios: const SinMisterios(vueltas: 20),
    ),
  ]);
  final otro = conMisterios('r4', 'Por la paz');

  Rosario resolver(String? id) =>
      rosarioDeInicio(id: id, propios: [propio, vacio, largo, otro], oraciones: oracionesDeLaApp);

  test('sin id empieza el tradicional', () {
    expect(resolver(null), same(rosarioTradicional));
  });

  test('con el id del tradicional empieza el tradicional', () {
    expect(resolver(rosarioTradicional.id), same(rosarioTradicional));
  });

  test('con el id de un rosario propio que se puede rezar empieza ese', () {
    expect(resolver('r1'), same(propio));
    expect(resolver('r4'), same(otro));
  });

  test('si el rosario elegido se borró empieza el tradicional', () {
    expect(resolver('borrado'), same(rosarioTradicional));
  });

  test('si el rosario elegido quedó vacío o es demasiado largo empieza el tradicional', () {
    expect(resolver('r2'), same(rosarioTradicional));
    expect(resolver('r3'), same(rosarioTradicional));
  });

  test('se elige entre el tradicional y los propios que se pueden rezar, en el orden de Mis rosarios', () {
    expect(rosariosParaInicio([propio, vacio, otro, largo], oracionesDeLaApp), [rosarioTradicional, propio, otro]);
    expect(rosariosParaInicio(const [], oracionesDeLaApp), [rosarioTradicional]);
  });
}
