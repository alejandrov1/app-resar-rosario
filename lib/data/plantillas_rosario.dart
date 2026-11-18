import '../models/oracion.dart';
import '../models/rosario.dart';

/// Un rosario incluido en la app. Sin validar sus textos, no aparece en la versión publicada.
class PlantillaRosario {
  const PlantillaRosario({required this.rosario, required this.textosValidados});

  final Rosario rosario;
  final bool textosValidados;
}

/// Oraciones que solo usan las plantillas.
final Map<String, Oracion> oracionesDePlantillas = Map.unmodifiable(<String, Oracion>{});

final List<PlantillaRosario> plantillasRosario = List.unmodifiable(<PlantillaRosario>[]);
