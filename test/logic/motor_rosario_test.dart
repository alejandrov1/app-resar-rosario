import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/rezo_screen.dart';
import 'package:app_resar_rosario/widgets/barra_rezo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const propia = Oracion(id: 'o1', titulo: 'Mi oración', texto: 'Señor, escúchame.');
  final oraciones = {...oracionesDeLaApp, propia.id: propia};

  Rosario conParte(FuenteMisterios fuente, {int veces = 1}) => Rosario(
        id: 'r',
        nombre: 'Prueba',
        tipo: TipoRosario.propio,
        partes: [
          ParteLibre(
            id: 'p',
            nombre: 'Mi parte',
            elementos: [ElementoParte(id: 'e', oracionId: propia.id, veces: veces)],
            misterios: fuente,
          ),
        ],
      );

  Rosario conPartes(List<ParteRosario> partes) =>
      Rosario(id: 'r', nombre: 'Prueba', tipo: TipoRosario.propio, partes: partes);

  ParteLibre libre(String id) => ParteLibre(
        id: id,
        nombre: id,
        elementos: [ElementoParte(id: 'e-$id', oracionId: propia.id)],
        misterios: const SinMisterios(),
      );

  test('una parte simple da un paso por oración y usa su nombre', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios()), oraciones: oraciones);
    expect(pasos, hasLength(1));
    expect(nombreSeccion(pasos.single, TipoMisterio.gozosos), 'Mi parte');
    expect(avanceSeccion(pasos.single), '1 de 1');
  });

  test('las veces repiten la oración y se cuentan', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios(), veces: 3), oraciones: oraciones);
    expect(pasos.map((p) => p.repeticion), [0, 1, 2]);
    expect(tituloOracion(pasos[1]), 'Mi oración · 2 de 3');
  });

  test('las vueltas sin misterios repiten la parte sin anunciar nada', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios(vueltas: 2)), oraciones: oraciones);
    expect(pasos, hasLength(2));
    expect(pasos.any((p) => p.esAnuncioDeMisterio), isFalse);
    expect(avanceSeccion(pasos[1]), '2 de 2');
  });

  test('un grupo fijo anuncia sus 5 misterios aunque hoy toque otro', () {
    final pasos = construirPasos(
      rosario: conParte(const GrupoMisterios(TipoMisterio.dolorosos)),
      oraciones: oraciones,
      tipoDelDia: TipoMisterio.gozosos,
    );
    expect(pasos, hasLength(10));
    expect(pasos.first.esAnuncioDeMisterio, isTrue);
    expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), '1.º Misterio Doloroso');
    expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Misterios Dolorosos');
  });

  test('las meditaciones propias se anuncian una por vuelta', () {
    final pasos = construirPasos(rosario: conParte(const MeditacionesPropias(['Por la paz', 'Por los enfermos'])), oraciones: oraciones);
    expect(pasos.where((p) => p.esAnuncioDeMisterio).map((p) => p.meditacion), ['Por la paz', 'Por los enfermos']);
    expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), 'Meditación 1');
    expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Mi parte');
  });

  test('una oración que ya no existe se omite sin romper el rezo', () {
    expect(construirPasos(rosario: conParte(const SinMisterios()), oraciones: oracionesDeLaApp), isEmpty);
  });

  test('la sesión reza un rosario propio y lo fija al comenzar', () {
    final sesion = RosarioSession(reloj: () => DateTime(2026, 11, 9, 8))
      ..comenzar(rosario: conParte(const SinMisterios(vueltas: 2)), oraciones: oraciones);
    expect(sesion.pasos, hasLength(2));
    sesion.siguiente();
    expect(sesion.esUltimo, isTrue);
    sesion.siguiente();
    expect(sesion.enInicio, isTrue);
  });

  test('un rosario sin pasos no se puede comenzar', () {
    final sesion = RosarioSession(reloj: () => DateTime(2026, 11, 9, 8))
      ..comenzar(rosario: const Rosario(id: 'v', nombre: 'Vacío', tipo: TipoRosario.propio, partes: []));
    expect(sesion.enInicio, isTrue);
  });

  group('bloques de misterios', () {
    test('sin anuncio reza 5 misterios de Padre Nuestro, 10 Ave Marías y Gloria', () {
      final pasos = construirPasos(rosario: conPartes([BloqueMisterios(id: 'b')]), oraciones: oraciones);
      expect(pasos, hasLength(60));
      expect(pasos.take(12).map((p) => p.oracion.type), [
        'padrenuestro',
        for (var i = 0; i < 10; i++) 'avemaria',
        'gloria',
      ]);
      expect(pasos.any((p) => p.esAnuncioDeMisterio), isFalse);
      expect(pasos.every((p) => p.seccion == SeccionRosario.misterio), isTrue);
      expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Misterios');
      expect(avanceSeccion(pasos.first), '1\u00A0de\u00A05');
      expect(avanceSeccion(pasos.last), '5\u00A0de\u00A05');
    });

    test('las Ave Marías elegidas valen para los 5 misterios', () {
      final pasos = construirPasos(rosario: conPartes([BloqueMisterios(id: 'b', avesMarias: 3)]), oraciones: oraciones);
      expect(pasos, hasLength(25));
      expect(pasos.where((p) => p.oracion.type == 'avemaria'), hasLength(15));
      expect(tituloOracion(pasos[3]), 'Ave María · 3\u00A0de\u00A03');
    });

    test('las jaculatorias van después del Gloria, en el orden elegido', () {
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', avesMarias: 1, jaculatorias: [propia.id, idDeApp('oh_jesus')])]),
        oraciones: oraciones,
      );
      expect(pasos, hasLength(25));
      expect(pasos.take(5).map((p) => p.oracion.title), ['Padre Nuestro', 'Ave María', 'Gloria', 'Mi oración', 'Oh, Jesús mío']);
    });

    test('con los misterios del día anuncia los que tocan', () {
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia())]),
        oraciones: oraciones,
        tipoDelDia: TipoMisterio.luminosos,
      );
      expect(pasos, hasLength(65));
      expect(pasos.first.esAnuncioDeMisterio, isTrue);
      expect(pasos.first.meditacion, 'El Bautismo de Jesús en el Jordán');
      expect(tituloAnuncio(pasos.first, TipoMisterio.luminosos), '1.º Misterio Luminoso');
      expect(nombreSeccion(pasos.first, TipoMisterio.luminosos), 'Misterios Luminosos');
    });

    test('con un grupo fijo anuncia ese grupo aunque hoy toque otro', () {
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.dolorosos))]),
        oraciones: oraciones,
        tipoDelDia: TipoMisterio.gozosos,
      );
      expect(pasos.first.meditacion, 'La Oración de Jesús en el huerto');
      expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), '1.º Misterio Doloroso');
      expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Misterios Dolorosos');
    });

    test('con mis meditaciones anuncia una por misterio', () {
      const textos = ['Por la paz', 'Por los enfermos', 'Por mi familia', 'Por los difuntos', 'Por la Iglesia'];
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(textos))]),
        oraciones: oraciones,
      );
      expect(pasos.where((p) => p.esAnuncioDeMisterio).map((p) => p.meditacion), textos);
      expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), 'Meditación 1');
      expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Mis meditaciones');
    });

    test('varios bloques y partes libres en cualquier orden, con sus colores', () {
      final pasos = construirPasos(
        rosario: conPartes([
          libre('a'),
          BloqueMisterios(id: 'b1', avesMarias: 1),
          libre('c'),
          BloqueMisterios(id: 'b2', avesMarias: 1),
          libre('d'),
        ]),
        oraciones: oraciones,
      );
      expect(pasos, hasLength(1 + 15 + 1 + 15 + 1));
      expect(pasos.first.seccion, SeccionRosario.iniciales);
      expect(pasos[16].nombreParte, 'c');
      expect(pasos[16].seccion, SeccionRosario.misterio);
      expect(pasos.last.nombreParte, 'd');
      expect(pasos.last.seccion, SeccionRosario.finales);
      expect(pasos.where((p) => p.seccion == SeccionRosario.misterio), hasLength(31));
    });

    test('una jaculatoria que ya no existe se omite sin romper el rezo', () {
      final pasos = construirPasos(rosario: conPartes([BloqueMisterios(id: 'b', jaculatorias: const ['no-existe'])]), oraciones: oraciones);
      expect(pasos, hasLength(60));
    });

    test('el tradicional reza un bloque de los misterios del día con sus tres jaculatorias', () {
      final bloque = rosarioTradicional.partes[1] as BloqueMisterios;
      expect(bloque.anuncio, isA<AnuncioDelDia>());
      expect(bloque.avesMarias, 10);
      expect(bloque.jaculatorias, jaculatoriasTradicionales);
      expect(
        jaculatoriasTradicionales.map((id) => oracionesDeLaApp[id]!.titulo),
        ['María, Madre de gracia', 'Sagrado Corazón', 'Oh, Jesús mío'],
      );
      expect(rosarioTradicional.partes.first, isA<ParteLibre>());
      expect(rosarioTradicional.partes.last, isA<ParteLibre>());
      expect(() => rosarioTradicional.partes.add(bloque), throwsUnsupportedError);
      expect(() => bloque.jaculatorias.add('x'), throwsUnsupportedError);
    });
  });

  group('conjuntos de misterios de otro tamaño', () {
    test('sin anuncio se rezan tantos misterios como tenga', () {
      final pasos = construirPasos(rosario: conPartes([BloqueMisterios(id: 'b', cantidad: 7, avesMarias: 1)]), oraciones: oraciones);
      expect(pasos, hasLength(7 * 3)); // Padre Nuestro, 1 Ave María y Gloria
      expect(pasos.last.totalVueltas, 7);
    });

    test('con los del día y menos de 5 se rezan los primeros del grupo', () {
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 2, avesMarias: 1)]),
        oraciones: oraciones,
        tipoDelDia: TipoMisterio.luminosos,
      );
      expect(pasos.where((p) => p.esAnuncioDeMisterio).map((p) => p.meditacion), misteriosPorTipo[TipoMisterio.luminosos]!.take(2));
    });

    test('siete meditaciones anuncian siete misterios', () {
      final textos = ['1', '2', '3', '4', '5', '6', '7'];
      final pasos = construirPasos(
        rosario: conPartes([BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(textos), avesMarias: 7)]),
        oraciones: oraciones,
      );
      expect(pasos.where((p) => p.esAnuncioDeMisterio).map((p) => p.meditacion), textos);
      expect(pasos, hasLength(7 * 10)); // anuncio, Padre Nuestro, 7 Ave Marías y Gloria
    });

    test('un conjunto de un solo misterio se reza en el color de los misterios', () {
      final pasos = construirPasos(
        rosario: conPartes([libre('a'), BloqueMisterios(id: 'b', cantidad: 1, avesMarias: 1), libre('c')]),
        oraciones: oraciones,
      );
      expect(pasos.map((p) => p.seccion), [
        SeccionRosario.iniciales,
        SeccionRosario.misterio,
        SeccionRosario.misterio,
        SeccionRosario.misterio,
        SeccionRosario.finales,
      ]);
    });
  });
}
