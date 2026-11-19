import '../models/oracion.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import 'oraciones.dart';

/// Las oraciones de la app se identifican con este prefijo.
const String prefijoApp = 'app:';

String idDeApp(String tipo) => '$prefijoApp$tipo';

Oracion _deLaApp(Prayer p) => Oracion(
      id: idDeApp(p.type),
      titulo: p.title,
      texto: p.text,
      origen: OrigenOracion.app,
      formato: p.type == 'letanias' ? FormatoOracion.letanias : FormatoOracion.normal,
    );

/// Oraciones que rezan los misterios, sin el anuncio, que el motor genera solo.
final List<Prayer> _delMisterio = [
  for (final p in oracionesPorMisterio)
    if (p.type != 'misterio') p,
];

/// Todas las oraciones que trae la app.
final Map<String, Oracion> oracionesDeLaApp = Map.unmodifiable({
  for (final p in [...oracionesIniciales, ..._delMisterio, ...oracionesFinales]) idDeApp(p.type): _deLaApp(p),
});

/// Las jaculatorias que reza el Rosario tradicional al final de cada misterio, en orden.
final List<String> jaculatoriasTradicionales = List<String>.unmodifiable([
  idDeApp('maria_madre'),
  idDeApp('sagrado_corazon'),
  idDeApp('oh_jesus'),
]);

List<ElementoParte> _elementos(String parte, List<Prayer> oraciones) => List<ElementoParte>.unmodifiable([
      for (final p in oraciones)
        ElementoParte(id: 'tradicional:$parte:${p.type}', oracionId: idDeApp(p.type), veces: p.count ?? 1),
    ]);

/// El rosario de siempre. Es fijo: nunca se guarda ni se edita.
final Rosario rosarioTradicional = Rosario(
  id: 'app:tradicional',
  nombre: 'Rosario tradicional',
  tipo: TipoRosario.tradicional,
  partes: List<ParteRosario>.unmodifiable([
    ParteLibre(
      id: 'tradicional:iniciales',
      nombre: 'Oraciones iniciales',
      elementos: _elementos('iniciales', oracionesIniciales),
      misterios: const SinMisterios(),
    ),
    BloqueMisterios(
      id: 'tradicional:misterios',
      anuncio: const AnuncioDelDia(),
      avesMarias: 10,
      jaculatorias: jaculatoriasTradicionales,
    ),
    ParteLibre(
      id: 'tradicional:finales',
      nombre: 'Oraciones finales',
      elementos: _elementos('finales', oracionesFinales),
      misterios: const SinMisterios(),
    ),
  ]),
);
