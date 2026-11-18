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

List<ElementoParte> _elementos(String parte, List<Prayer> oraciones) => [
      for (final p in oraciones)
        ElementoParte(id: 'tradicional:$parte:${p.type}', oracionId: idDeApp(p.type), veces: p.count ?? 1),
    ];

/// El rosario de siempre. Es fijo: nunca se guarda ni se edita.
final Rosario rosarioTradicional = Rosario(
  id: 'app:tradicional',
  nombre: 'Rosario tradicional',
  tipo: TipoRosario.tradicional,
  partes: [
    ParteRosario(
      id: 'tradicional:iniciales',
      nombre: 'Oraciones iniciales',
      elementos: _elementos('iniciales', oracionesIniciales),
      misterios: const SinMisterios(),
    ),
    ParteRosario(
      id: 'tradicional:misterios',
      nombre: 'Misterios del día',
      elementos: _elementos('misterios', _delMisterio),
      misterios: const MisteriosDelDia(),
    ),
    ParteRosario(
      id: 'tradicional:finales',
      nombre: 'Oraciones finales',
      elementos: _elementos('finales', oracionesFinales),
      misterios: const SinMisterios(),
    ),
  ],
);
