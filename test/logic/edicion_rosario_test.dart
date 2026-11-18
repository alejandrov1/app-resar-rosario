import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/edicion_rosario.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ParteRosario parte(String id, [List<String> elementos = const []]) => ParteRosario(
        id: id,
        nombre: id,
        elementos: [for (final e in elementos) ElementoParte(id: e, oracionId: idDeApp('gloria'))],
        misterios: const SinMisterios(),
      );
  Rosario rosario(List<ParteRosario> partes) => Rosario(id: 'r', nombre: 'R', tipo: TipoRosario.propio, partes: partes);

  test('mover una parte a otra posición', () {
    final r = moverParte(rosario([parte('a'), parte('b'), parte('c')]), 0, 2);
    expect(r.partes.map((p) => p.id), ['b', 'c', 'a']);
  });

  test('mover fuera de los límites la deja en el extremo', () {
    final r = moverParte(rosario([parte('a'), parte('b')]), 1, -1);
    expect(r.partes.map((p) => p.id), ['b', 'a']);
  });

  test('agregar, reemplazar y quitar partes', () {
    var r = agregarParte(rosario([parte('a')]), parte('b'));
    r = reemplazarParte(r, parte('a').copyWith(nombre: 'Nuevo'));
    expect(r.partes.first.nombre, 'Nuevo');
    expect(quitarParte(r, 'a').partes.map((p) => p.id), ['b']);
  });

  test('mover, agregar y quitar oraciones de una parte', () {
    var p = moverElemento(parte('a', ['1', '2', '3']), 2, 0);
    expect(p.elementos.map((e) => e.id), ['3', '1', '2']);
    p = agregarElemento(p, ElementoParte(id: '4', oracionId: idDeApp('gloria')));
    expect(p.elementos.last.id, '4');
    expect(quitarElemento(p, '1').elementos.map((e) => e.id), ['3', '2', '4']);
  });

  test('las veces se mantienen entre 1 y 99', () {
    expect(cambiarVeces(parte('a', ['1']), '1', 150).elementos.single.veces, 99);
    expect(cambiarVeces(parte('a', ['1']), '1', 0).elementos.single.veces, 1);
  });

  test('explica por qué no se puede rezar', () {
    expect(motivoParaNoRezar(rosario([]), oracionesDeLaApp), 'Agrega al menos una oración para poder rezar.');
    expect(motivoParaNoRezar(rosario([parte('a', ['1'])]), oracionesDeLaApp), isNull);
    final largo = rosario([
      parte('a').copyWith(
        elementos: [ElementoParte(id: '1', oracionId: idDeApp('gloria'), veces: 99)],
        misterios: const SinMisterios(vueltas: 20),
      ),
    ]);
    expect(motivoParaNoRezar(largo, oracionesDeLaApp), 'Este rosario es muy largo: el máximo es de 1000 pasos.');
  });
}
