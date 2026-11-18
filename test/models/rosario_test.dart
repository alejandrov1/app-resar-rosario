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
    expect(Rosario.fromJson(r.toJson()).toJson(), r.toJson());
  });

  test('el tradicional y las plantillas están protegidos', () {
    const base = Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.tradicional, partes: []);
    expect(base.esProtegido, isTrue);
    expect(base.copyWith().esProtegido, isTrue);
    expect(const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.plantilla, partes: []).esProtegido, isTrue);
    expect(const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.propio, partes: []).esProtegido, isFalse);
  });
}
