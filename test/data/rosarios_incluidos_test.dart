import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var n = 0;
  String nuevoId() => 'x${n++}';
  final oraciones = {...oracionesDeLaApp, ...oracionesIncluidas};
  final rosarios = rosariosIncluidos(nuevoId);
  Rosario llamado(String nombre) => rosarios.firstWhere((r) => r.nombre == nombre);
  int pasos(String nombre) => construirPasos(rosario: llamado(nombre), oraciones: oraciones).length;

  test('son los tres rosarios acordados, propios y editables', () {
    expect(rosarios.map((r) => r.nombre), ['Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos']);
    expect(rosarios.every((r) => r.tipo == TipoRosario.propio && !r.esProtegido), isTrue);
  });

  test('cada rosario tiene sus pasos exactos', () {
    expect(pasos('Divina Misericordia'), 62); // 4 + 5 × 11 + 3
    expect(pasos('Siete Dolores de María'), 77); // 2 + 7 × 10 + 5
    expect(pasos('Por los difuntos'), 84); // 3 + 5 × 14 + 11
  });

  test('todas sus oraciones existen', () {
    for (final r in rosarios) {
      for (final p in r.partes) {
        for (final id in p.oracionesElegidas) {
          expect(oraciones.containsKey(id), isTrue, reason: '${r.nombre}: $id');
        }
      }
    }
  });

  test('la Divina Misericordia: inicio, 5 decenas y Santo Dios 3 veces', () {
    final partes = llamado('Divina Misericordia').partes.cast<ParteLibre>();
    expect(partes.map((p) => p.nombre), ['Oraciones iniciales', 'Decenas', 'Oración final']);
    expect(partes[0].elementos.map((e) => e.oracionId), [idDeApp('inicio'), idDeApp('padrenuestro'), idDeApp('avemaria'), idDeApp('credo')]);
    expect((partes[1].misterios as SinMisterios).vueltas, 5);
    expect(partes[1].elementos.map((e) => (e.oracionId, e.veces)), [(idDeApp('padre_eterno'), 1), (idDeApp('dolorosa_pasion'), 10)]);
    expect(partes[2].elementos.single.veces, 3);
  });

  test('Siete Dolores: 7 meditaciones con 7 Ave Marías y el cierre completo', () {
    final partes = llamado('Siete Dolores de María').partes;
    final dolores = partes[1] as BloqueMisterios;
    expect(dolores.nombre, 'Los siete dolores');
    expect(dolores.cantidad, 7);
    expect(dolores.avesMarias, 7);
    expect((dolores.anuncio as AnuncioMeditaciones).textos, [
      'La profecía de Simeón',
      'La huida a Egipto',
      'El Niño perdido en el templo',
      'María encuentra a Jesús camino del Calvario',
      'La crucifixión y muerte de Jesús',
      'María recibe en sus brazos el cuerpo de Jesús',
      'La sepultura de Jesús',
    ]);
    expect(
      (partes[2] as ParteLibre).elementos.map((e) => (e.oracionId, e.veces)),
      [(idDeApp('avemaria'), 3), (idDeApp('virgen_dolorosa'), 1), (idDeApp('oracion_dolores'), 1)],
    );
  });

  test('Por los difuntos: los del día con la jaculatoria por los difuntos', () {
    final partes = llamado('Por los difuntos').partes;
    final misterios = partes[1] as BloqueMisterios;
    expect(misterios.anuncio, isA<AnuncioDelDia>());
    expect(misterios.cantidad, 5);
    expect(misterios.avesMarias, 10);
    expect(misterios.jaculatorias, [idDeApp('descanso_eterno')]);
    final finales = (partes[2] as ParteLibre).elementos.map((e) => e.oracionId).toList();
    expect(finales.last, idDeApp('descansen_en_paz'));
    expect(finales, hasLength(11));
  });

  test('cada llamada usa identificadores nuevos y sin repetir', () {
    List<String> ids(List<Rosario> rs) => [
          for (final r in rs) ...[
            r.id,
            for (final p in r.partes) ...[
              p.id,
              if (p is ParteLibre) ...p.elementos.map((e) => e.id),
            ],
          ],
        ];
    final primeros = ids(rosarios);
    final segundos = ids(rosariosIncluidos(nuevoId));
    expect(primeros.toSet(), hasLength(primeros.length));
    expect(primeros.toSet().intersection(segundos.toSet()), isEmpty);
  });

  test('las oraciones incluidas tienen el texto verificado', () {
    expect({for (final o in oracionesIncluidas.values) o.id: (o.titulo, o.texto)}, {
      idDeApp('credo'): (
        'Credo',
        'Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, '
            'nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, '
            'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, '
            'al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, '
            'Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.\n'
            'Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los '
            'pecados, la resurrección de la carne y la vida eterna. Amén.',
      ),
      idDeApp('padre_eterno'): (
        'Padre Eterno',
        'Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro '
            'Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.',
      ),
      idDeApp('dolorosa_pasion'): (
        'Por su dolorosa Pasión',
        'Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.',
      ),
      idDeApp('santo_dios'): (
        'Santo Dios',
        'Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.',
      ),
      idDeApp('virgen_dolorosa'): (
        'Virgen dolorosísima',
        'Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo.',
      ),
      idDeApp('oracion_dolores'): (
        'Oración de Nuestra Señora de los Dolores',
        'Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la '
            'Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por '
            'Jesucristo nuestro Señor. Amén.',
      ),
      idDeApp('descanso_eterno'): (
        'Dales, Señor, el descanso eterno',
        'Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén.',
      ),
      idDeApp('descansen_en_paz'): (
        'Que las almas de los fieles difuntos',
        'Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.',
      ),
    });
    expect(oracionesIncluidas.values.every((o) => o.esDeLaApp), isTrue);
  });
}
