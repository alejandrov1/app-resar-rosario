import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/almacen_en_memoria.dart';

void main() {
  late AlmacenEnMemoria almacen;
  late BibliotecaService biblioteca;

  setUp(() async {
    almacen = AlmacenEnMemoria();
    var n = 0;
    biblioteca = BibliotecaService(almacen: almacen, nuevoId: () => 'id${n++}');
    await biblioteca.cargar();
  });

  ParteRosario parteCon(String oracionId) => ParteRosario(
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
    expect(biblioteca.rosarioPorId(r.id)!.partes.single.elementos, isEmpty);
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
    final b = BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true)));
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
}
