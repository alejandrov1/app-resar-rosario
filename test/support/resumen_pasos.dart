import 'package:app_resar_rosario/logic/rosario_session.dart';

/// Lo que define a cada paso del rezo, en un formato que se puede comparar y guardar.
List<Map<String, Object?>> resumenPasos(List<PasoRosario> pasos) => [
      for (final p in pasos)
        {
          'seccion': p.seccion.name,
          'tipo': p.oracion.type,
          'titulo': p.oracion.title,
          'texto': p.oracion.text,
          'veces': p.oracion.count,
          'indice': p.indiceEnSeccion,
          'total': p.totalEnSeccion,
          'misterio': p.misterio,
          'repeticion': p.repeticion,
          'anuncio': p.esAnuncioDeMisterio,
        },
    ];
