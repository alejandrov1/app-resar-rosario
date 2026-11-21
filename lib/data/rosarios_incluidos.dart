import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_tradicional.dart';

/// Versión del conjunto de rosarios incluidos. Al subirla, la app agrega una sola vez lo que devuelve
/// [rosariosIncluidos]: por eso, al pasar a la versión 2, esa función debe devolver solo los rosarios nuevos de esa
/// versión; si siguiera devolviendo los tres actuales, se agregarían otra vez a quien ya los tiene.
const int versionRosariosIncluidos = 1;

Oracion _oracion(String tipo, String titulo, String texto) =>
    Oracion(id: idDeApp(tipo), titulo: titulo, texto: texto, origen: OrigenOracion.app);

/// Oraciones de los rosarios incluidos que no reza el tradicional. Sus fuentes están en `docs/fuentes-oraciones.md`:
/// un texto no se cambia sin actualizar ese documento.
final Map<String, Oracion> oracionesIncluidas = Map.unmodifiable({
  for (final o in [
    _oracion(
      'credo',
      'Credo',
      'Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, '
          'nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, '
          'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, '
          'al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, '
          'Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.\n'
          'Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los '
          'pecados, la resurrección de la carne y la vida eterna. Amén.',
    ),
    _oracion(
      'padre_eterno',
      'Padre Eterno',
      'Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro '
          'Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.',
    ),
    _oracion(
      'dolorosa_pasion',
      'Por su dolorosa Pasión',
      'Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.',
    ),
    _oracion(
      'santo_dios',
      'Santo Dios',
      'Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.',
    ),
    _oracion(
      'virgen_dolorosa',
      'Virgen dolorosísima',
      'Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo.',
    ),
    _oracion(
      'oracion_dolores',
      'Oración de Nuestra Señora de los Dolores',
      'Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la '
          'Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por '
          'Jesucristo nuestro Señor. Amén.',
    ),
    _oracion(
      'descanso_eterno',
      'Dales, Señor, el descanso eterno',
      'Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén.',
    ),
    _oracion(
      'descansen_en_paz',
      'Que las almas de los fieles difuntos',
      'Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.',
    ),
  ])
    o.id: o,
});

/// Los rosarios que la app agrega una sola vez a los del usuario. Son propios: se editan, se duplican y se borran.
/// Cada llamada usa identificadores nuevos de [nuevoId].
List<Rosario> rosariosIncluidos(String Function() nuevoId) {
  ElementoParte e(String tipo, [int veces = 1]) => ElementoParte(id: nuevoId(), oracionId: idDeApp(tipo), veces: veces);
  ParteLibre parte(String nombre, List<ElementoParte> elementos, [int vueltas = 1]) =>
      ParteLibre(id: nuevoId(), nombre: nombre, elementos: elementos, misterios: SinMisterios(vueltas: vueltas));
  // Las oraciones de una parte del tradicional, con identificadores nuevos.
  List<ElementoParte> delTradicional(String id) => [
        for (final x in (rosarioTradicional.partes.firstWhere((p) => p.id == id) as ParteLibre).elementos)
          ElementoParte(id: nuevoId(), oracionId: x.oracionId, veces: x.veces),
      ];
  Rosario rosario(String nombre, List<ParteRosario> partes) =>
      Rosario(id: nuevoId(), nombre: nombre, tipo: TipoRosario.propio, partes: List.unmodifiable(partes));

  return List.unmodifiable([
    rosario('Divina Misericordia', [
      parte('Oraciones iniciales', [e('inicio'), e('padrenuestro'), e('avemaria'), e('credo')]),
      parte('Decenas', [e('padre_eterno'), e('dolorosa_pasion', 10)], 5),
      parte('Oración final', [e('santo_dios', 3)]),
    ]),
    rosario('Siete Dolores de María', [
      parte('Oraciones iniciales', [e('inicio'), e('contricion')]),
      BloqueMisterios(
        id: nuevoId(),
        anuncio: AnuncioMeditaciones(const [
          'La profecía de Simeón',
          'La huida a Egipto',
          'El Niño perdido en el templo',
          'María encuentra a Jesús camino del Calvario',
          'La crucifixión y muerte de Jesús',
          'María recibe en sus brazos el cuerpo de Jesús',
          'La sepultura de Jesús',
        ]),
        avesMarias: 7,
        nombrePropio: 'Los siete dolores',
      ),
      parte('Oraciones finales', [e('avemaria', 3), e('virgen_dolorosa'), e('oracion_dolores')]),
    ]),
    rosario('Por los difuntos', [
      parte('Oraciones iniciales', delTradicional('tradicional:iniciales')),
      BloqueMisterios(id: nuevoId(), anuncio: const AnuncioDelDia(), jaculatorias: [idDeApp('descanso_eterno')]),
      parte('Oraciones finales', [...delTradicional('tradicional:finales'), e('descansen_en_paz')]),
    ]),
  ]);
}
