import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_tradicional.dart';

/// Un rosario incluido en la app. Sin validar sus textos, no aparece en la versión publicada.
class PlantillaRosario {
  const PlantillaRosario({required this.rosario, required this.textosValidados});

  final Rosario rosario;
  final bool textosValidados;
}

Oracion _oracion(String tipo, String titulo, String texto) =>
    Oracion(id: idDeApp(tipo), titulo: titulo, texto: texto, origen: OrigenOracion.app);

/// Oraciones que solo usan las plantillas.
final Map<String, Oracion> oracionesDePlantillas = Map.unmodifiable({
  for (final o in [
    _oracion(
      'credo',
      'Credo',
      'Creo en Dios, Padre todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, '
          'nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de santa María Virgen, '
          'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, '
          'al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, '
          'Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos. Creo en el Espíritu Santo, la '
          'santa Iglesia católica, la comunión de los santos, el perdón de los pecados, la resurrección de la '
          'carne y la vida eterna. Amén.',
    ),
    _oracion(
      'padre_eterno',
      'Padre Eterno',
      'Padre Eterno, te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de tu amadísimo Hijo, nuestro '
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
      'Ruega por nosotros, Virgen dolorosísima.\nPara que seamos dignos de alcanzar las promesas de Jesucristo.',
    ),
    _oracion(
      'descanso_eterno',
      'Dales, Señor, el descanso eterno',
      'Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.',
    ),
    _oracion(
      'descansen_en_paz',
      'Descansen en paz',
      'Que las almas de los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.',
    ),
  ])
    o.id: o,
});

ElementoParte _e(String parte, String tipo, [int veces = 1]) =>
    ElementoParte(id: 'plantilla:$parte:$tipo', oracionId: idDeApp(tipo), veces: veces);

ParteRosario _parte(
  String id,
  String nombre,
  List<ElementoParte> elementos, [
  FuenteMisterios misterios = const SinMisterios(),
]) => ParteRosario(id: 'plantilla:$id', nombre: nombre, elementos: elementos, misterios: misterios);

/// Cambiar `textosValidados` a `true` solo cuando el usuario apruebe `docs/plantillas-para-validar.md`.
final List<PlantillaRosario> plantillasRosario = List.unmodifiable([
  PlantillaRosario(
    textosValidados: false,
    rosario: Rosario(
      id: 'plantilla:divina_misericordia',
      nombre: 'Divina Misericordia',
      tipo: TipoRosario.plantilla,
      partes: [
        _parte('dm_inicio', 'Oraciones iniciales', [
          _e('dm_inicio', 'inicio'),
          _e('dm_inicio', 'padrenuestro'),
          _e('dm_inicio', 'avemaria'),
          _e('dm_inicio', 'credo'),
        ]),
        _parte(
          'dm_decenas',
          'Decenas',
          [_e('dm_decenas', 'padre_eterno'), _e('dm_decenas', 'dolorosa_pasion', 10)],
          const SinMisterios(vueltas: 5),
        ),
        _parte('dm_final', 'Oración final', [_e('dm_final', 'santo_dios', 3)]),
      ],
    ),
  ),
  PlantillaRosario(
    textosValidados: false,
    rosario: Rosario(
      id: 'plantilla:siete_dolores',
      nombre: 'Siete Dolores de María',
      tipo: TipoRosario.plantilla,
      partes: [
        _parte('sd_inicio', 'Oraciones iniciales', [_e('sd_inicio', 'inicio'), _e('sd_inicio', 'contricion')]),
        _parte(
          'sd_dolores',
          'Los siete dolores',
          [_e('sd_dolores', 'padrenuestro'), _e('sd_dolores', 'avemaria', 7)],
          const MeditacionesPropias([
            'La profecía de Simeón',
            'La huida a Egipto',
            'El Niño perdido en el templo',
            'María encuentra a Jesús camino del Calvario',
            'La crucifixión y muerte de Jesús',
            'María recibe en sus brazos el cuerpo de Jesús',
            'La sepultura de Jesús',
          ]),
        ),
        _parte('sd_final', 'Oración final', [_e('sd_final', 'virgen_dolorosa')]),
      ],
    ),
  ),
  PlantillaRosario(
    textosValidados: false,
    rosario: Rosario(
      id: 'plantilla:difuntos',
      nombre: 'Por los difuntos',
      tipo: TipoRosario.plantilla,
      partes: [
        _parte('df_inicio', 'Oraciones iniciales', [_e('df_inicio', 'inicio'), _e('df_inicio', 'contricion')]),
        _parte(
          'df_decenas',
          'Decenas',
          [
            _e('df_decenas', 'padrenuestro'),
            _e('df_decenas', 'descanso_eterno', 10),
            _e('df_decenas', 'descansen_en_paz'),
          ],
          const SinMisterios(vueltas: 5),
        ),
        _parte('df_final', 'Oración final', [_e('df_final', 'salve')]),
      ],
    ),
  ),
]);
