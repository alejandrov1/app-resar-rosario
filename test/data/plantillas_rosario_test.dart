import 'package:app_resar_rosario/data/plantillas_rosario.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';

void main() {
  final oraciones = {...oracionesDeLaApp, ...oracionesDePlantillas};

  Rosario plantilla(String id) => plantillasRosario.firstWhere((p) => p.rosario.id == id).rosario;
  int pasos(String id) => construirPasos(rosario: plantilla(id), oraciones: oraciones).length;

  test('son las tres plantillas acordadas y están protegidas', () {
    expect(plantillasRosario.map((p) => p.rosario.nombre), [
      'Divina Misericordia',
      'Siete Dolores de María',
      'Por los difuntos',
    ]);
    expect(plantillasRosario.every((p) => p.rosario.tipo == TipoRosario.plantilla), isTrue);
  });

  test('todas sus oraciones existen', () {
    for (final p in plantillasRosario) {
      for (final parte in p.rosario.partes) {
        for (final id in parte.oracionesElegidas) {
          expect(oraciones[id], isNotNull, reason: '${p.rosario.nombre}: $id');
        }
      }
    }
  });

  test('cada plantilla tiene la estructura esperada', () {
    expect(pasos('plantilla:divina_misericordia'), 62); // 4 + 5 × (1 + 10) + 3
    expect(pasos('plantilla:siete_dolores'), 66); // 2 + 7 × (anuncio + 1 + 7) + 1
    expect(pasos('plantilla:difuntos'), 63); // 2 + 5 × (1 + 10 + 1) + 1
  });

  Set<String> idsDe(Iterable<PlantillaRosario> ps) => {
        for (final p in ps)
          for (final parte in p.rosario.partes)
            ...parte.oracionesElegidas,
      };

  test('las plantillas sin validar no aparecen en la versión publicada', () {
    final publicada = BibliotecaService(almacen: AlmacenEnMemoria(), mostrarSinValidar: false);
    final validadas = plantillasRosario.where((p) => p.textosValidados).length;
    expect(publicada.plantillas, hasLength(validadas));
    final credoVisible = plantillasRosario.any(
      (p) =>
          p.textosValidados &&
          p.rosario.partes.any((x) => x.oracionesElegidas.contains(idDeApp('credo'))),
    );
    expect(publicada.oracionesApp.any((o) => o.titulo == 'Credo'), credoVisible);
  });

  test('la versión publicada no expone oraciones que solo usan plantillas sin validar', () {
    final publicada = BibliotecaService(almacen: AlmacenEnMemoria(), mostrarSinValidar: false);
    final visibles = publicada.oracionesApp.map((o) => '${o.titulo}\n${o.texto}').toSet();
    final usadasPorValidadas = idsDe(plantillasRosario.where((p) => p.textosValidados));
    for (final o in oracionesDePlantillas.values) {
      expect(visibles.contains('${o.titulo}\n${o.texto}'), usadasPorValidadas.contains(o.id), reason: o.titulo);
    }
    expect(publicada.plantillas, isEmpty);
  });

  test('en depuración se pueden revisar todas', () {
    final depuracion = BibliotecaService(almacen: AlmacenEnMemoria(), mostrarSinValidar: true);
    expect(depuracion.plantillas, hasLength(3));
    final titulos = depuracion.oracionesApp.map((o) => o.titulo).toSet();
    for (final o in oracionesDePlantillas.values) {
      expect(titulos, contains(o.titulo));
    }
  });

  test('las oraciones de una plantilla están protegidas', () async {
    final biblioteca = BibliotecaService(almacen: AlmacenEnMemoria(), mostrarSinValidar: false);
    for (final id in oracionesDePlantillas.keys) {
      expect(() => biblioteca.guardarOracion(id: id, titulo: 'Otra', texto: 'Otro texto'), throwsStateError);
      expect(() => biblioteca.eliminarOracion(id), throwsStateError);
    }
  });

  test('las plantillas conservan su forma: solo partes libres', () {
    for (final p in plantillasRosario) {
      expect(p.rosario.partes.every((parte) => parte is ParteLibre), isTrue, reason: p.rosario.nombre);
    }
  });
}
