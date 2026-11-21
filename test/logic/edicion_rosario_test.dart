import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/edicion_rosario.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ParteLibre parte(String id, [List<String> elementos = const []]) => ParteLibre(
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
    expect(
      motivoParaNoRezar(largo, oracionesDeLaApp),
      'Este rosario es muy largo: tiene 1980 pasos y el máximo es de 1000. '
      'Quita alguna parte o reduce las veces para poder rezarlo.',
    );
  });

  BloqueMisterios bloque([List<String> jaculatorias = const []]) => BloqueMisterios(id: 'b', jaculatorias: jaculatorias);

  test('las Ave Marías de un bloque van de 1 a 99', () {
    expect(cambiarAvesMarias(bloque(), 150).avesMarias, 99);
    expect(cambiarAvesMarias(bloque(), 0).avesMarias, 1);
    expect(cambiarAvesMarias(bloque(), 7).avesMarias, 7);
  });

  test('agregar, mover y quitar jaculatorias', () {
    var b = agregarJaculatoria(bloque(), idDeApp('maria_madre'));
    b = agregarJaculatoria(b, idDeApp('oh_jesus'));
    expect(b.jaculatorias, [idDeApp('maria_madre'), idDeApp('oh_jesus')]);
    b = moverJaculatoria(b, 1, 0);
    expect(b.jaculatorias, [idDeApp('oh_jesus'), idDeApp('maria_madre')]);
    expect(quitarJaculatoria(b, 0).jaculatorias, [idDeApp('maria_madre')]);
  });

  test('un bloque admite hasta 50 jaculatorias', () {
    final lleno = bloque(List.filled(LimitesBiblioteca.jaculatorias, idDeApp('gloria')));
    expect(agregarJaculatoria(lleno, idDeApp('oh_jesus')).jaculatorias, hasLength(50));
  });

  test('una parte libre se repite de 1 a 20 veces y una que anuncia misterios los conserva', () {
    expect((cambiarVueltas(parte('a'), 25).misterios as SinMisterios).vueltas, 20);
    expect((cambiarVueltas(parte('a'), 0).misterios as SinMisterios).vueltas, 1);
    final conMeditaciones = parte('a').copyWith(misterios: const MeditacionesPropias(['Una', 'Dos']));
    expect(cambiarVueltas(conMeditaciones, 5).misterios, same(conMeditaciones.misterios));
  });

  test('la copia de una parte queda justo después del original', () {
    final r = insertarDespues(rosario([parte('a'), parte('b')]), 'a', parte('copia'));
    expect(r.partes.map((p) => p.id), ['a', 'copia', 'b']);
    expect(insertarDespues(rosario([parte('a')]), 'no-existe', parte('z')).partes.map((p) => p.id), ['a', 'z']);
  });

  group('resumen en palabras', () {
    final oraciones = {...oracionesDeLaApp, 'mia': const Oracion(id: 'mia', titulo: 'Por mi familia', texto: 'Señor')};

    test('un bloque dice sus misterios, sus Ave Marías y sus jaculatorias', () {
      expect(
        resumenParte(BloqueMisterios(id: 'b', jaculatorias: [idDeApp('oh_jesus')]), oraciones),
        '5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: Oh, Jesús mío',
      );
      expect(resumenParte(BloqueMisterios(id: 'b', avesMarias: 1), oraciones), '5 misterios · Padre Nuestro, 1 Ave María y Gloria');
    });

    test('una parte libre dice sus oraciones, sus veces y cuántas veces se repite', () {
      final p = ParteLibre(
        id: 'p',
        nombre: 'P',
        elementos: [ElementoParte(id: '1', oracionId: idDeApp('inicio')), const ElementoParte(id: '2', oracionId: 'mia', veces: 3)],
        misterios: const SinMisterios(vueltas: 2),
      );
      expect(resumenParte(p, oraciones), 'Señal de la Cruz, Por mi familia (3 veces) · Se repite 2 veces');
    });

    test('con más de tres oraciones dice cuántas faltan', () {
      final p = parte('a', ['1', '2', '3', '4']);
      expect(resumenParte(p, oraciones), 'Gloria, Gloria, Gloria y 1 más');
    });

    test('una parte vacía lo dice', () {
      expect(resumenParte(parte('a'), oraciones), 'Sin oraciones todavía');
    });

    test('una parte que anuncia misterios dice lo que anuncia', () {
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const GrupoMisterios(TipoMisterio.dolorosos)), oraciones),
        'Gloria · Anuncia los misterios dolorosos',
      );
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const MisteriosDelDia()), oraciones),
        'Gloria · Anuncia los misterios del día',
      );
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const MeditacionesPropias(['1', '2', '3', '4', '5', '6', '7'])), oraciones),
        'Gloria · 7 meditaciones',
      );
    });
  });

  group('misterios de un conjunto', () {
    test('agregar un misterio sin anuncio o con un grupo de menos de 5', () {
      expect(agregarMisterio(BloqueMisterios(id: 'b')).cantidad, 6);
      expect(agregarMisterio(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 2)).cantidad, 3);
    });

    test('un grupo con 5 o un conjunto con 20 no crece', () {
      final delDia = BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia());
      expect(puedeAgregarMisterio(delDia), isFalse);
      expect(agregarMisterio(delDia), same(delDia));
      final veinte = BloqueMisterios(id: 'b', cantidad: 20);
      expect(puedeAgregarMisterio(veinte), isFalse);
      expect(agregarMisterio(veinte).cantidad, 20);
    });

    test('con meditaciones, agregar suma un texto y quitar deja al menos uno', () {
      var b = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno']));
      b = agregarMisterio(b, meditacion: '  Dos ');
      expect((b.anuncio as AnuncioMeditaciones).textos, ['Uno', 'Dos']);
      expect(b.cantidad, 2);
      b = quitarMeditacion(b, 0);
      expect((b.anuncio as AnuncioMeditaciones).textos, ['Dos']);
      expect(quitarMeditacion(b, 0), same(b));
    });

    test('cambiar la cantidad respeta los límites y no toca las meditaciones', () {
      expect(cambiarCantidad(BloqueMisterios(id: 'b'), 25).cantidad, 20);
      expect(cambiarCantidad(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()), 9).cantidad, 5);
      final meditaciones = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2']));
      expect(cambiarCantidad(meditaciones, 5), same(meditaciones));
    });

    test('los nombres de los misterios según su anuncio', () {
      expect(nombresMisterios(BloqueMisterios(id: 'b', cantidad: 2), TipoMisterio.gozosos), ['Misterio 1', 'Misterio 2']);
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 2), TipoMisterio.luminosos),
        misteriosPorTipo[TipoMisterio.luminosos]!.take(2),
      );
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.dolorosos)), TipoMisterio.gozosos),
        misteriosPorTipo[TipoMisterio.dolorosos],
      );
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['A', 'B'])), TipoMisterio.gozosos),
        ['A', 'B'],
      );
    });

    test('el resumen dice cuántos misterios tiene', () {
      expect(resumenParte(BloqueMisterios(id: 'b', cantidad: 7), oracionesDeLaApp), startsWith('7 misterios · '));
      expect(resumenParte(BloqueMisterios(id: 'b', cantidad: 1), oracionesDeLaApp), startsWith('1 misterio · '));
    });
  });
}
