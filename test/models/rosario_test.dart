import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('una oración propia se guarda y se recupera', () {
    const o = Oracion(id: 'a1', titulo: 'Por mi familia', texto: 'Señor, cuida a mi familia.');
    final copia = Oracion.fromJson(o.toJson());
    expect(copia.toJson(), o.toJson());
    expect(copia.esDeLaApp, isFalse);
    expect(copia.id, 'a1');
    expect(copia.titulo, 'Por mi familia');
    expect(copia.texto, 'Señor, cuida a mi familia.');
  });

  test('una oración con formato de letanías conserva su formato', () {
    const o = Oracion(id: 'a2', titulo: 'Letanías', texto: 'Señor, ten piedad.', formato: FormatoOracion.letanias);
    final copia = Oracion.fromJson(o.toJson());
    expect(copia.toJson(), o.toJson());
    expect(copia.formato, FormatoOracion.letanias);
  });

  test('cada fuente de misterios conserva sus datos y sus vueltas', () {
    final fuentes = <FuenteMisterios, int>{
      const SinMisterios(vueltas: 3): 3,
      const MisteriosDelDia(): 5,
      const GrupoMisterios(TipoMisterio.luminosos): 5,
      const MeditacionesPropias(['Una', 'Dos']): 2,
    };
    fuentes.forEach((fuente, vueltas) {
      final copia = FuenteMisterios.fromJson(fuente.toJson());
      expect(copia.toJson(), fuente.toJson());
      expect(copia.vueltas, vueltas);
    });
  });

  test('cada fuente de misterios recupera sus campos tipados', () {
    final sin = FuenteMisterios.fromJson(const SinMisterios(vueltas: 3).toJson());
    expect((sin as SinMisterios).vueltas, 3);

    final grupo = FuenteMisterios.fromJson(const GrupoMisterios(TipoMisterio.luminosos).toJson());
    expect((grupo as GrupoMisterios).tipo, TipoMisterio.luminosos);

    final propias = FuenteMisterios.fromJson(const MeditacionesPropias(['Una', 'Dos']).toJson());
    expect((propias as MeditacionesPropias).textos, ['Una', 'Dos']);
  });

  test('solo se anuncia algo cuando hay misterios o meditaciones', () {
    expect(const SinMisterios().anuncia, isFalse);
    expect(const MisteriosDelDia().anuncia, isTrue);
    expect(const MeditacionesPropias(['Una']).anuncia, isTrue);
  });

  test('un rosario completo se guarda y se recupera', () {
    const r = Rosario(id: 'r1', nombre: 'De mi familia', tipo: TipoRosario.propio, partes: [
      ParteLibre(
        id: 'p1',
        nombre: 'Decenas',
        elementos: [ElementoParte(id: 'e1', oracionId: 'app:avemaria', veces: 10)],
        misterios: GrupoMisterios(TipoMisterio.gozosos),
      ),
    ]);
    final copia = Rosario.fromJson(r.toJson());
    expect(copia.toJson(), r.toJson());
    expect(copia.id, 'r1');
    expect(copia.nombre, 'De mi familia');
    expect(copia.tipo, TipoRosario.propio);
    expect(copia.partes.first.nombre, 'Decenas');
    expect((copia.partes.first as ParteLibre).elementos.first.oracionId, 'app:avemaria');
    expect((copia.partes.first as ParteLibre).elementos.first.veces, 10);
  });

  test('solo el tradicional está protegido', () {
    const base = Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.tradicional, partes: []);
    expect(base.esProtegido, isTrue);
    expect(base.copyWith().esProtegido, isTrue);
    expect(const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.propio, partes: []).esProtegido, isFalse);
  });

  test('las listas de partes y elementos no se pueden modificar', () {
    final elementos = [const ElementoParte(id: 'e1', oracionId: 'app:avemaria')];
    final partes = [
      ParteLibre(id: 'p1', nombre: 'Decenas', elementos: elementos, misterios: const SinMisterios()),
    ];
    final r = Rosario(id: 'r1', nombre: 'Mío', tipo: TipoRosario.propio, partes: partes);
    const extra = ElementoParte(id: 'e2', oracionId: 'app:padrenuestro');

    expect(() => Rosario.fromJson(r.toJson()).partes.add(partes.first), throwsUnsupportedError);
    expect(() => r.copyWith(partes: partes).partes.add(partes.first), throwsUnsupportedError);
    expect(() => r.copyWith().partes.add(partes.first), throwsUnsupportedError);
    expect(() => ParteLibre.fromJson(partes.first.toJson()).elementos.add(extra), throwsUnsupportedError);
    expect(() => partes.first.copyWith(elementos: elementos).elementos.add(extra), throwsUnsupportedError);
    expect(() => partes.first.copyWith().elementos.add(extra), throwsUnsupportedError);
  });

  test('un bloque de misterios guarda y recupera cada anuncio', () {
    final bloques = [
      BloqueMisterios(id: 'b1'),
      BloqueMisterios(id: 'b2', anuncio: const AnuncioDelDia(), avesMarias: 7, jaculatorias: const ['app:oh_jesus', 'mia']),
      BloqueMisterios(id: 'b3', anuncio: const AnuncioGrupo(TipoMisterio.luminosos)),
      BloqueMisterios(id: 'b4', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco'])),
    ];
    for (final b in bloques) {
      final copia = ParteRosario.fromJson(b.toJson());
      expect(copia, isA<BloqueMisterios>());
      expect(copia.toJson(), b.toJson());
    }
    final dia = ParteRosario.fromJson(bloques[1].toJson()) as BloqueMisterios;
    expect(dia.anuncio, isA<AnuncioDelDia>());
    expect(dia.avesMarias, 7);
    expect(dia.jaculatorias, ['app:oh_jesus', 'mia']);
    final grupo = ParteRosario.fromJson(bloques[2].toJson()) as BloqueMisterios;
    expect((grupo.anuncio as AnuncioGrupo).tipo, TipoMisterio.luminosos);
    final propias = ParteRosario.fromJson(bloques[3].toJson()) as BloqueMisterios;
    expect((propias.anuncio as AnuncioMeditaciones).textos, ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco']);
  });

  test('un bloque nuevo trae 10 Ave Marías, sin anuncio ni jaculatorias', () {
    final b = BloqueMisterios(id: 'b');
    expect(b.avesMarias, 10);
    expect(BloqueMisterios.avesMariasPorOmision, 10);
    expect(b.anuncio, isA<SinAnuncio>());
    expect(b.jaculatorias, isEmpty);
    expect(b.oracionesElegidas, isEmpty);
  });

  test('el nombre de un bloque sale de su anuncio', () {
    expect(BloqueMisterios(id: 'b').nombre, 'Misterios');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()).nombre, 'Misterios del día');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.gozosos)).nombre, 'Misterios gozosos');
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2', '3', '4', '5'])).nombre, 'Mis meditaciones');
  });

  test('cada anuncio entrega la fuente con la cantidad de misterios', () {
    expect(const SinAnuncio().fuente(7).vueltas, 7);
    expect(const SinAnuncio().fuente(7).anuncia, isFalse);
    expect(const AnuncioDelDia().fuente(3), isA<MisteriosDelDia>());
    expect(const AnuncioDelDia().fuente(3).vueltas, 3);
    final grupo = const AnuncioGrupo(TipoMisterio.dolorosos).fuente(2) as GrupoMisterios;
    expect(grupo.tipo, TipoMisterio.dolorosos);
    expect(grupo.vueltas, 2);
    expect((AnuncioMeditaciones(const ['1', '2', '3']).fuente(3) as MeditacionesPropias).textos, hasLength(3));
  });

  test('cada anuncio tiene su máximo de misterios', () {
    expect(LimitesBiblioteca.misterios, 20);
    expect(const SinAnuncio().maximo, 20);
    expect(const AnuncioDelDia().maximo, 5);
    expect(const AnuncioGrupo(TipoMisterio.gozosos).maximo, 5);
    expect(AnuncioMeditaciones(const ['1']).maximo, 20);
  });
  test('una parte sin tipo, como en la versión 1, se lee como parte libre', () {
    final json = const ParteLibre(id: 'p', nombre: 'Inicio', elementos: [], misterios: SinMisterios(vueltas: 2)).toJson()
      ..remove('tipo');
    final parte = ParteRosario.fromJson(json);
    expect(parte, isA<ParteLibre>());
    expect(((parte as ParteLibre).misterios as SinMisterios).vueltas, 2);
  });

  test('un tipo de parte o un anuncio desconocido es un error de formato', () {
    expect(() => ParteRosario.fromJson({'tipo': 'otro', 'id': 'x'}), throwsFormatException);
    expect(() => AnuncioMisterios.fromJson({'anuncio': 'otro'}), throwsFormatException);
  });

  test('las meditaciones de un conjunto son de 1 a 20', () {
    expect(() => AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': <String>[]}), throwsFormatException);
    expect(
      () => AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': [for (var i = 0; i < 21; i++) '$i']}),
      throwsFormatException,
    );
    final siete = AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': ['1', '2', '3', '4', '5', '6', '7']});
    expect((siete as AnuncioMeditaciones).textos, hasLength(7));
  });
  test('las jaculatorias y las meditaciones no se pueden modificar', () {
    final lista = ['app:oh_jesus'];
    final b = BloqueMisterios(id: 'b', jaculatorias: lista);
    lista.add('otra');
    expect(b.jaculatorias, ['app:oh_jesus']);
    expect(() => b.jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => b.copyWith().jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => (ParteRosario.fromJson(b.toJson()) as BloqueMisterios).jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => AnuncioMeditaciones(['1', '2', '3', '4', '5']).textos.add('6'), throwsUnsupportedError);
  });

  test('los conteos leídos del archivo se limitan al rango permitido', () {
    ElementoParte elemento(int veces) =>
        ElementoParte.fromJson({'id': 'e', 'oracionId': 'app:gloria', 'veces': veces});
    expect(elemento(0).veces, 1);
    expect(elemento(-5).veces, 1);
    expect(elemento(100000).veces, LimitesBiblioteca.veces);
    expect(elemento(7).veces, 7);
    BloqueMisterios bloque(int aves) => BloqueMisterios.fromJson({
          'id': 'b',
          'anuncio': const SinAnuncio().toJson(),
          'avesMarias': aves,
          'jaculatorias': <String>[],
        });
    expect(bloque(0).avesMarias, 1);
    expect(bloque(100000).avesMarias, LimitesBiblioteca.avesMarias);
    expect(bloque(10).avesMarias, 10);
  });

  test('la cantidad de un conjunto respeta el máximo de su anuncio', () {
    expect(BloqueMisterios(id: 'b').cantidad, 5);
    expect(BloqueMisterios(id: 'b', cantidad: 7).cantidad, 7);
    expect(BloqueMisterios(id: 'b', cantidad: 0).cantidad, 1);
    expect(BloqueMisterios(id: 'b', cantidad: 99).cantidad, 20);
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 7).cantidad, 5);
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.gloriosos), cantidad: 2).cantidad, 2);
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2', '3']), cantidad: 9).cantidad, 3);
  });

  test('al cambiar a los del día, la cantidad baja a 5', () {
    expect(BloqueMisterios(id: 'b', cantidad: 7).copyWith(anuncio: const AnuncioDelDia()).cantidad, 5);
  });

  test('un nombre de conjunto de 80 caracteres se lee con 60', () {
    final json = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1'])).toJson();
    json['nombre'] = 'a' * 80;
    expect(BloqueMisterios.fromJson(json).nombrePropio, 'a' * 60);
  });

  test('el nombre propio solo vale con mis meditaciones', () {
    final dolores = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1']), nombrePropio: '  Los siete dolores ');
    expect(dolores.nombrePropio, 'Los siete dolores');
    expect(dolores.nombre, 'Los siete dolores');
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1']), nombrePropio: '  ').nombre, 'Mis meditaciones');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), nombrePropio: 'Otro').nombre, 'Misterios del día');
    expect(dolores.copyWith(anuncio: const SinAnuncio()).nombrePropio, isNull);
    expect(dolores.copyWith(nombrePropio: '').nombrePropio, isNull);
  });

  test('un conjunto guarda su cantidad y su nombre', () {
    final original = BloqueMisterios(
      id: 'b',
      anuncio: AnuncioMeditaciones(const ['1', '2', '3', '4', '5', '6', '7']),
      avesMarias: 7,
      nombrePropio: 'Los siete dolores',
    );
    final copia = ParteRosario.fromJson(original.toJson()) as BloqueMisterios;
    expect(copia.cantidad, 7);
    expect(copia.nombre, 'Los siete dolores');
    expect(copia.toJson(), original.toJson());
    expect((ParteRosario.fromJson(BloqueMisterios(id: 'c', cantidad: 3).toJson()) as BloqueMisterios).cantidad, 3);
    expect(BloqueMisterios(id: 'c').toJson().containsKey('nombre'), isFalse);
  });

  test('un conjunto de la versión 2, sin cantidad, tiene 5 misterios', () {
    final json = BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()).toJson()..remove('cantidad');
    expect((ParteRosario.fromJson(json) as BloqueMisterios).cantidad, 5);
  });

  test('los misterios del día o de un grupo guardan cuántos se rezan solo si no son 5', () {
    expect(const MisteriosDelDia().toJson(), {'fuente': 'del_dia'});
    expect(const MisteriosDelDia(vueltas: 3).toJson(), {'fuente': 'del_dia', 'vueltas': 3});
    expect(FuenteMisterios.fromJson(const MisteriosDelDia(vueltas: 3).toJson()).vueltas, 3);
    expect(FuenteMisterios.fromJson(const GrupoMisterios(TipoMisterio.luminosos, vueltas: 2).toJson()).vueltas, 2);
    expect(FuenteMisterios.fromJson({'fuente': 'grupo', 'grupo': 'gozosos', 'vueltas': 9}).vueltas, 5);
  });
  test('un rosario guardado como plantilla se lee como propio', () {
    final json = const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.propio, partes: []).toJson()..['tipo'] = 'plantilla';
    final leido = Rosario.fromJson(json);
    expect(leido.tipo, TipoRosario.propio);
    expect(leido.esProtegido, isFalse);
  });
}
