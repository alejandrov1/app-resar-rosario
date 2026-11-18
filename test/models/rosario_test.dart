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
      ParteRosario(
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
    expect(copia.partes.first.elementos.first.oracionId, 'app:avemaria');
    expect(copia.partes.first.elementos.first.veces, 10);
  });

  test('el tradicional y las plantillas están protegidos', () {
    const base = Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.tradicional, partes: []);
    expect(base.esProtegido, isTrue);
    expect(base.copyWith().esProtegido, isTrue);
    expect(const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.plantilla, partes: []).esProtegido, isTrue);
    expect(const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.propio, partes: []).esProtegido, isFalse);
  });

  test('las listas de partes y elementos no se pueden modificar', () {
    final elementos = [const ElementoParte(id: 'e1', oracionId: 'app:avemaria')];
    final partes = [
      ParteRosario(id: 'p1', nombre: 'Decenas', elementos: elementos, misterios: const SinMisterios()),
    ];
    final r = Rosario(id: 'r1', nombre: 'Mío', tipo: TipoRosario.propio, partes: partes);
    const extra = ElementoParte(id: 'e2', oracionId: 'app:padrenuestro');

    expect(() => Rosario.fromJson(r.toJson()).partes.add(partes.first), throwsUnsupportedError);
    expect(() => r.copyWith(partes: partes).partes.add(partes.first), throwsUnsupportedError);
    expect(() => r.copyWith().partes.add(partes.first), throwsUnsupportedError);
    expect(() => ParteRosario.fromJson(partes.first.toJson()).elementos.add(extra), throwsUnsupportedError);
    expect(() => partes.first.copyWith(elementos: elementos).elementos.add(extra), throwsUnsupportedError);
    expect(() => partes.first.copyWith().elementos.add(extra), throwsUnsupportedError);
  });
}
