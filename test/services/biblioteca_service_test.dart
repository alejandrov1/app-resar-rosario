import 'dart:async';

import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';

/// Almacén cuyo primer guardado espera a que se libere.
class _AlmacenLento extends AlmacenEnMemoria {
  final primero = Completer<void>();
  final orden = <DatosUsuario>[];
  var _llamadas = 0;

  @override
  Future<void> guardar(DatosUsuario datos) async {
    if (_llamadas++ == 0) await primero.future;
    orden.add(datos);
    await super.guardar(datos);
  }
}

class _AlmacenQueFallaAlLeer extends AlmacenEnMemoria {
  @override
  Future<DatosUsuario> leer() async => throw StateError('No se puede leer');
}

void main() {
  late AlmacenEnMemoria almacen;
  late BibliotecaService biblioteca;

  setUp(() async {
    almacen = AlmacenEnMemoria();
    var n = 0;
    biblioteca = BibliotecaService(almacen: almacen, nuevoId: () => 'id${n++}');
    await biblioteca.cargar();
  });

  ParteLibre parteCon(String oracionId) => ParteLibre(
        id: 'p',
        nombre: 'Parte',
        elementos: [ElementoParte(id: 'e', oracionId: oracionId)],
        misterios: const SinMisterios(),
      );

  test('las oraciones de la app aparecen una sola vez aunque se recen en varias partes', () {
    final titulos = biblioteca.oracionesApp.map((o) => o.titulo).toList();
    expect(titulos.where((t) => t == 'Ave María'), hasLength(1));
    expect(titulos.where((t) => t == 'Gloria'), hasLength(1));
  });

  test('crear una oración la guarda', () async {
    final o = await biblioteca.guardarOracion(titulo: ' Por la paz ', texto: ' Señor, danos paz. ');
    expect(o.titulo, 'Por la paz');
    expect(o.texto, 'Señor, danos paz.');
    expect(almacen.datos.oraciones.single.id, o.id);
    expect(biblioteca.mapaOraciones[o.id], isNotNull);
  });

  test('editar conserva el id', () async {
    final o = await biblioteca.guardarOracion(titulo: 'Uno', texto: 'Texto');
    await biblioteca.guardarOracion(id: o.id, titulo: 'Dos', texto: 'Texto');
    expect(biblioteca.oracionesPropias.single.titulo, 'Dos');
  });

  test('crear mi versión copia una oración de la app como propia', () async {
    final base = oracionesDeLaApp[idDeApp('avemaria')]!;
    final copia = await biblioteca.crearMiVersion(base);
    expect(copia.esDeLaApp, isFalse);
    expect(copia.titulo, 'Ave María (mi versión)');
    expect(copia.texto, base.texto);
  });

  test('eliminar una oración la quita de los rosarios que la usan', () async {
    final o = await biblioteca.guardarOracion(titulo: 'Uno', texto: 'Texto');
    final r = await biblioteca.crearRosario('Mío');
    await biblioteca.guardarRosario(r.copyWith(partes: [parteCon(o.id)]));
    expect(biblioteca.rosariosQueUsan(o.id).single.id, r.id);

    await biblioteca.eliminarOracion(o.id);
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos, isEmpty);
    expect(biblioteca.oracionesPropias, isEmpty);
  });

  test('crear desde el tradicional hace una copia propia independiente', () async {
    final copia = await biblioteca.crearRosario('Mi versión', base: rosarioTradicional);
    expect(copia.tipo, TipoRosario.propio);
    expect(copia.partes, hasLength(3));
    expect(copia.partes.first.id, isNot(rosarioTradicional.partes.first.id));
  });

  test('un rosario protegido no se puede guardar ni eliminar', () async {
    expect(() => biblioteca.guardarRosario(rosarioTradicional), throwsStateError);
    expect(() => biblioteca.eliminarRosario(rosarioTradicional.id), throwsStateError);
  });

  test('duplicar y eliminar un rosario propio', () async {
    final r = await biblioteca.crearRosario('Mío');
    final d = await biblioteca.duplicarRosario(r.id);
    expect(d.nombre, 'Mío (copia)');
    await biblioteca.eliminarRosario(r.id);
    expect(biblioteca.rosariosPropios.single.id, d.id);
  });

  test('si falla el guardado lo avisa y conserva los datos en memoria', () async {
    almacen.fallarAlGuardar = true;
    await biblioteca.guardarOracion(titulo: 'Uno', texto: 'Texto');
    expect(biblioteca.errorAlGuardar, isTrue);
    expect(biblioteca.oracionesPropias, hasLength(1));
  });

  test('avisa si los datos se recuperaron de un respaldo', () async {
    final b = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true, incluidos: versionRosariosIncluidos)));
    await b.cargar();
    expect(b.datosRecuperados, isTrue);
  });

  test('crear mi versión de las letanías conserva su formato', () async {
    final base = oracionesDeLaApp[idDeApp('letanias')]!;
    expect(base.formato, FormatoOracion.letanias);
    final copia = await biblioteca.crearMiVersion(base);
    expect(copia.formato, FormatoOracion.letanias);
  });

  test('editar esa copia sin indicar formato lo conserva', () async {
    final copia = await biblioteca.crearMiVersion(oracionesDeLaApp[idDeApp('letanias')]!);
    final editada = await biblioteca.guardarOracion(id: copia.id, titulo: 'Otro título', texto: copia.texto);
    expect(editada.formato, FormatoOracion.letanias);
    expect(biblioteca.oracionesPropias.single.formato, FormatoOracion.letanias);
  });

  test('no se puede guardar una oración con el id de una de la app', () async {
    expect(
      () => biblioteca.guardarOracion(id: idDeApp('avemaria'), titulo: 'Otra', texto: 'Texto'),
      throwsStateError,
    );
    expect(almacen.datos.oraciones, isEmpty);
    expect(biblioteca.oracionesPropias, isEmpty);
  });

  test('no se puede eliminar una oración de la app y los rosarios conservan su elemento', () async {
    final id = idDeApp('avemaria');
    final r = await biblioteca.crearRosario('Mío');
    await biblioteca.guardarRosario(r.copyWith(partes: [parteCon(id)]));
    expect(() => biblioteca.eliminarOracion(id), throwsStateError);
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos, hasLength(1));
  });

  test('una oración guardada con id de la app no la sustituye', () async {
    final id = idDeApp('avemaria');
    final b = BibliotecaService(
      almacen: AlmacenEnMemoria(
        inicial: DatosUsuario(oraciones: [Oracion(id: id, titulo: 'Falsa', texto: 'Texto falso')]),
      ),
    );
    await b.cargar();
    expect(b.mapaOraciones[id]!.texto, oracionesDeLaApp[id]!.texto);
  });

  test('los guardados se hacen en orden y queda el más nuevo', () async {
    final lento = _AlmacenLento();
    final b = BibliotecaService(almacen: lento, nuevoId: () => 'x');
    await b.cargar();
    final uno = b.guardarOracion(id: 'a', titulo: 'Uno', texto: 'T');
    final dos = b.guardarOracion(id: 'b', titulo: 'Dos', texto: 'T');
    await Future<void>.delayed(Duration.zero);
    expect(lento.orden, isEmpty);
    lento.primero.complete();
    await Future.wait([uno, dos]);
    expect(lento.orden.map((d) => d.oraciones.length), [1, 2]);
    expect(lento.datos.oraciones.map((o) => o.id), ['a', 'b']);
  });

  test('si no se puede leer, cargar no lanza y quedan las oraciones de la app', () async {
    final b = BibliotecaService(almacen: _AlmacenQueFallaAlLeer());
    await b.cargar();
    expect(b.datosRecuperados, isTrue);
    expect(b.mapaOraciones[idDeApp('avemaria')], isNotNull);
  });

  test('los títulos y nombres con sufijo no pasan del límite', () async {
    final base = Oracion(id: 'base', titulo: 'a' * 80, texto: 'Texto', origen: OrigenOracion.app);
    final copia = await biblioteca.crearMiVersion(base);
    expect(copia.titulo.length, lessThanOrEqualTo(LimitesBiblioteca.tituloOracion));
    final r = await biblioteca.crearRosario('b' * 60);
    final d = await biblioteca.duplicarRosario(r.id);
    expect(d.nombre.length, lessThanOrEqualTo(LimitesBiblioteca.nombre));
  });

  test('crear desde el tradicional copia su bloque de misterios con un id nuevo', () async {
    final copia = await biblioteca.crearRosario('Mi versión', base: rosarioTradicional);
    final bloque = copia.partes[1] as BloqueMisterios;
    final original = rosarioTradicional.partes[1] as BloqueMisterios;
    expect(bloque.id, isNot(original.id));
    expect(bloque.anuncio, isA<AnuncioDelDia>());
    expect(bloque.avesMarias, 10);
    expect(bloque.jaculatorias, original.jaculatorias);
    expect(construirPasos(rosario: copia, oraciones: biblioteca.mapaOraciones), hasLength(93));
  });

  test('una jaculatoria propia cuenta como uso y se quita al eliminar la oración', () async {
    final o = await biblioteca.guardarOracion(titulo: 'Jesús, en ti confío', texto: 'Jesús, en ti confío.');
    final r = await biblioteca.crearRosario('Mío');
    await biblioteca.guardarRosario(r.copyWith(partes: [
      BloqueMisterios(id: 'b', jaculatorias: [o.id, idDeApp('oh_jesus')]),
    ]));
    expect(biblioteca.rosariosQueUsan(o.id).single.id, r.id);
    await biblioteca.eliminarOracion(o.id);
    expect((biblioteca.rosarioPorId(r.id)!.partes.single as BloqueMisterios).jaculatorias, [idDeApp('oh_jesus')]);
  });

  test('un rosario en blanco trae un bloque de 5 misterios con el anuncio elegido', () async {
    final conAnuncio = await biblioteca.crearRosarioEnBlanco(' Del día ', anunciarMisteriosDelDia: true);
    final bloque = conAnuncio.partes.single as BloqueMisterios;
    expect(conAnuncio.nombre, 'Del día');
    expect(conAnuncio.tipo, TipoRosario.propio);
    expect(bloque.anuncio, isA<AnuncioDelDia>());
    expect(bloque.avesMarias, 10);
    expect(bloque.jaculatorias, isEmpty);
    expect(construirPasos(rosario: conAnuncio, oraciones: biblioteca.mapaOraciones), hasLength(65));

    final sinAnuncio = await biblioteca.crearRosarioEnBlanco('Sin anuncio', anunciarMisteriosDelDia: false);
    expect((sinAnuncio.partes.single as BloqueMisterios).anuncio, isA<SinAnuncio>());
    expect(construirPasos(rosario: sinAnuncio, oraciones: biblioteca.mapaOraciones), hasLength(60));
    expect(almacen.datos.rosarios.map((r) => r.id), [conAnuncio.id, sinAnuncio.id]);
    expect(() => conAnuncio.partes.add(bloque), throwsUnsupportedError);
  });

  test('copiar un conjunto conserva su cantidad y su nombre', () {
    final original = BloqueMisterios(
      id: 'b',
      anuncio: AnuncioMeditaciones(const ['1', '2', '3', '4', '5', '6', '7']),
      avesMarias: 7,
      nombrePropio: 'Los siete dolores',
    );
    final copia = biblioteca.copiarParte(original) as BloqueMisterios;
    expect(copia.id, isNot('b'));
    expect(copia.toJson()..remove('id'), original.toJson()..remove('id'));
    expect(biblioteca.copiarParte(BloqueMisterios(id: 'c', cantidad: 9)).toJson()['cantidad'], 9);
  });

  test('al guardar conserva la marca de los rosarios incluidos que leyó', () async {
    final conMarca = AlmacenEnMemoria(inicial: const DatosUsuario(incluidos: 7));
    final b = BibliotecaService(almacen: conMarca);
    await b.cargar();
    await b.guardarOracion(titulo: 'Por la paz', texto: 'Señor, danos tu paz.');
    expect(conMarca.datos.incluidos, 7);
  });

  group('rosarios incluidos', () {
    test('se agregan una sola vez al final de los propios', () async {
      final almacen = AlmacenEnMemoria(
        inicial: const DatosUsuario(rosarios: [Rosario(id: 'mio', nombre: 'Mío', tipo: TipoRosario.propio, partes: [])]),
      );
      final b = BibliotecaService(almacen: almacen);
      await b.cargar();
      expect(b.rosariosPropios.map((r) => r.nombre), ['Mío', 'Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos']);
      expect(almacen.datos.incluidos, versionRosariosIncluidos);
      expect(almacen.datos.rosarios, hasLength(4));
      final otra = BibliotecaService(almacen: almacen);
      await otra.cargar();
      expect(otra.rosariosPropios, hasLength(4));
    });

    test('uno borrado no vuelve', () async {
      final almacen = AlmacenEnMemoria(inicial: const DatosUsuario());
      final b = BibliotecaService(almacen: almacen);
      await b.cargar();
      await b.eliminarRosario(b.rosariosPropios.first.id);
      final otra = BibliotecaService(almacen: almacen);
      await otra.cargar();
      expect(otra.rosariosPropios.map((r) => r.nombre), ['Siete Dolores de María', 'Por los difuntos']);
    });

    test('si no se pudo leer nada, no se agregan', () async {
      final b = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true, legible: false)));
      await b.cargar();
      expect(b.rosariosPropios, isEmpty);
      expect(b.datosRecuperados, isTrue);
    });

    test('se editan y se duplican como cualquier rosario propio', () async {
      final b = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario()));
      await b.cargar();
      final divina = b.rosariosPropios.first;
      await b.guardarRosario(divina.copyWith(nombre: 'Mi coronilla'));
      expect(b.rosarioPorId(divina.id)!.nombre, 'Mi coronilla');
      final copia = await b.duplicarRosario(divina.id);
      expect(copia.nombre, 'Mi coronilla (copia)');
    });

    test('sus oraciones se ven en De la app y están protegidas', () async {
      expect(biblioteca.oracionesApp.map((o) => o.id), containsAll(oracionesIncluidas.keys));
      expect(biblioteca.mapaOraciones[idDeApp('credo')]!.titulo, 'Credo');
      await expectLater(biblioteca.guardarOracion(id: idDeApp('credo'), titulo: 'x', texto: 'y'), throwsStateError);
      expect(() => biblioteca.eliminarOracion(idDeApp('credo')), throwsStateError);
    });
  });
}
