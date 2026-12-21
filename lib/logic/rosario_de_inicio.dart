import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'edicion_rosario.dart';

/// El rosario que empieza con «Comenzar a Rezar»: el de [id] entre los [propios] si se puede rezar; si no hay [id],
/// si ese rosario ya no existe o si no se puede rezar, el tradicional. Nunca borra la elección: si el rosario vuelve
/// (por ejemplo, con "Deshacer"), vuelve a empezar ese.
Rosario rosarioDeInicio({
  required String? id,
  required List<Rosario> propios,
  required Map<String, Oracion> oraciones,
}) {
  if (id == null) return rosarioTradicional;
  for (final r in propios) {
    if (r.id == id) return motivoParaNoRezar(r, oraciones) == null ? r : rosarioTradicional;
  }
  return rosarioTradicional;
}

/// Los rosarios que se pueden elegir para «Comenzar a Rezar», en el orden de "Mis rosarios": el tradicional y los
/// [propios] que se pueden rezar.
List<Rosario> rosariosParaInicio(List<Rosario> propios, Map<String, Oracion> oraciones) => [
      rosarioTradicional,
      for (final r in propios)
        if (motivoParaNoRezar(r, oraciones) == null) r,
    ];
