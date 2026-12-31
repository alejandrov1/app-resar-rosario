import 'package:app_resar_rosario/data/oraciones.dart';
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/logic/lectura_voz.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tradicional = construirPasos(); // lunes: gozosos

  List<String> anuncios(List<PasoRosario> pasos, TipoMisterio delDia) => [
        for (final paso in pasos)
          if (esAnuncio(paso)) textoParaVoz(paso, delDia),
      ];

  List<PasoRosario> pasosDeUnConjunto(BloqueMisterios conjunto) =>
      construirPasos(rosario: Rosario(id: 'r', nombre: 'R', tipo: TipoRosario.propio, partes: [conjunto]));

  test('los números van de uno a veinte y los ordinales de Primer a Quinto', () {
    expect([for (var i = 1; i <= 20; i++) numeroEnPalabras(i)], [
      'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez', //
      'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis', 'diecisiete', 'dieciocho', 'diecinueve', 'veinte',
    ]);
    expect([for (var i = 1; i <= 5; i++) ordinalEnPalabras(i)], ['Primer', 'Segundo', 'Tercer', 'Cuarto', 'Quinto']);
    expect(numeroEnPalabras(21), '21');
  });

  test('en un paso de oración dice el texto, sin el título', () {
    final senal = tradicional[0];
    expect(esAnuncio(senal), isFalse);
    expect(textoParaVoz(senal, TipoMisterio.gozosos), senal.oracion.text);
    expect(textoParaVoz(senal, TipoMisterio.gozosos), startsWith('Por la señal'));
  });

  test('cada Ave María de la decena dice su texto completo', () {
    final aves = tradicional.where((p) => p.repeticion != null).take(10);
    expect(aves, hasLength(10));
    expect(aves.map((p) => textoParaVoz(p, TipoMisterio.gozosos)).toSet(), {aves.first.oracion.text});
  });

  test('los anuncios del tradicional dicen el misterio del día en palabras', () {
    expect(anuncios(tradicional, TipoMisterio.gozosos), [
      'Primer misterio gozoso. La Encarnación del Hijo de Dios.',
      'Segundo misterio gozoso. La Visitación de Nuestra Señora a su prima santa Isabel.',
      'Tercer misterio gozoso. El Nacimiento del Hijo de Dios.',
      'Cuarto misterio gozoso. La Presentación de Jesús en el templo.',
      'Quinto misterio gozoso. El Niño Jesús perdido y hallado en el templo.',
    ]);
    expect(anuncios(construirPasos(tipoDelDia: TipoMisterio.luminosos), TipoMisterio.luminosos), [
      'Primer misterio luminoso. El Bautismo de Jesús en el Jordán.',
      'Segundo misterio luminoso. La autorrevelación de Jesús en las bodas de Caná.',
      'Tercer misterio luminoso. El anuncio del Reino de Dios invitando a la conversión.',
      'Cuarto misterio luminoso. La Transfiguración.',
      'Quinto misterio luminoso. La Institución de la Eucaristía.',
    ]);
    expect(esAnuncio(tradicional[3]), isTrue);
  });

  test('un grupo fijo dice su grupo aunque el día sea otro', () {
    final pasos = pasosDeUnConjunto(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.dolorosos), cantidad: 2));
    expect(anuncios(pasos, TipoMisterio.gozosos), [
      'Primer misterio doloroso. La Oración de Jesús en el huerto.',
      'Segundo misterio doloroso. La Flagelación del Señor.',
    ]);
  });

  test('una meditación que ya termina en signo no lleva otro punto', () {
    final pasos = pasosDeUnConjunto(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['¿Quién es mi prójimo?', 'La paz.'])));
    expect(anuncios(pasos, TipoMisterio.gozosos), ['Meditación uno. ¿Quién es mi prójimo?', 'Meditación dos. La paz.']);
  });

  group('rosarios incluidos', () {
    var n = 0;
    final rosarios = rosariosIncluidos(() => 'v${n++}');
    final oraciones = {...oracionesDeLaApp, ...oracionesIncluidas};
    List<PasoRosario> pasosDe(String nombre) =>
        construirPasos(rosario: rosarios.firstWhere((r) => r.nombre == nombre), oraciones: oraciones);

    test('Siete Dolores anuncia cada meditación con su número en palabras', () {
      expect(anuncios(pasosDe('Siete Dolores de María'), TipoMisterio.gozosos), [
        'Meditación uno. La profecía de Simeón.',
        'Meditación dos. La huida a Egipto.',
        'Meditación tres. El Niño perdido en el templo.',
        'Meditación cuatro. María encuentra a Jesús camino del Calvario.',
        'Meditación cinco. La crucifixión y muerte de Jesús.',
        'Meditación seis. María recibe en sus brazos el cuerpo de Jesús.',
        'Meditación siete. La sepultura de Jesús.',
      ]);
    });

    test('Por los difuntos anuncia los misterios del día', () {
      final dichos = anuncios(pasosDe('Por los difuntos'), TipoMisterio.gozosos);
      expect(dichos, hasLength(5));
      expect(dichos.first, 'Primer misterio gozoso. La Encarnación del Hijo de Dios.');
      expect(dichos.last, 'Quinto misterio gozoso. El Niño Jesús perdido y hallado en el templo.');
    });

    test('Divina Misericordia no anuncia misterios', () {
      expect(anuncios(pasosDe('Divina Misericordia'), TipoMisterio.gozosos), isEmpty);
    });
  });

  group('fragmentosParaVoz', () {
    test('cada línea con texto se dice aparte y se saltan las vacías', () {
      expect(fragmentosParaVoz('Señor, ten piedad\nCristo, ten piedad\n\n  Cristo, óyenos  \n'), [
        'Señor, ten piedad',
        'Cristo, ten piedad',
        'Cristo, óyenos',
      ]);
    });

    test('las letanías del tradicional se dicen línea por línea', () {
      final letanias = tradicional.firstWhere((p) => p.oracion.type == 'letanias').oracion.text;
      final lineas = [
        for (final linea in letanias.split('\n'))
          if (linea.trim().isNotEmpty) linea.trim(),
      ];
      expect(fragmentosParaVoz(letanias), lineas);
      expect(fragmentosParaVoz(letanias).first, 'Señor, ten piedad');
    });

    test('"solo/a" se dice "solo o sola" y "hijos/as", "hijos o hijas"', () {
      expect(fragmentosParaVoz('y solo/a nunca me dejes'), ['y solo o sola nunca me dejes']);
      expect(fragmentosParaVoz('Bendice a mis hijos/as.'), ['Bendice a mis hijos o hijas.']);
      final dulceMadre = tradicional[92];
      expect(dulceMadre.oracion.title, 'Dulce Madre');
      expect(fragmentosParaVoz(dulceMadre.oracion.text).first, contains('y solo o sola nunca me dejes'));
    });

    test('una línea larga se parte al final de una frase, sin perder nada', () {
      final linea = List.filled(80, 'Señor, ten piedad de nosotros.').join(' '); // 2479 letras
      final partes = fragmentosParaVoz(linea);
      expect(partes.length, greaterThan(2));
      expect(partes.every((p) => p.length <= maximoFragmento), isTrue);
      expect(partes.every((p) => p.endsWith('.')), isTrue);
      expect(partes.join(' '), linea);
    });

    test('sin signos se parte entre palabras; sin espacios, a la medida', () {
      final palabras = List.filled(500, 'amor').join(' '); // 2499 letras
      final partes = fragmentosParaVoz(palabras);
      expect(partes.every((p) => p.length <= maximoFragmento), isTrue);
      expect(partes.join(' '), palabras);
      expect(fragmentosParaVoz('a' * 2500).map((p) => p.length), [1000, 1000, 500]);
    });
  });

  group('frases de la voz natural', () {
    test('el Ave María, primera línea, pasa de 120 letras y se corta en su único punto y coma', () {
      expect(
        frasesParaVozNatural('Dios te salve, María, llena eres de gracia; el Señor es contigo, bendita Tú eres entre '
            'todas las mujeres y bendito es el fruto de tu vientre, Jesús.'),
        [
          'Dios te salve, María, llena eres de gracia;',
          'el Señor es contigo, bendita Tú eres entre todas las mujeres y bendito es el fruto de tu vientre, Jesús.',
        ],
      );
    });

    test('ya no corta en punto y coma ni en dos puntos: solo después de . ! ? o …', () {
      // Con la regla vieja salían 4 frases (cada parte mide 25 letras o más, así que no se volvían a unir).
      expect(
        frasesParaVozNatural('Primera parte de la frase; segunda parte de la frase: tercera parte de la frase. '
            'Esta es otra frase completa.'),
        [
          'Primera parte de la frase; segunda parte de la frase: tercera parte de la frase.',
          'Esta es otra frase completa.',
        ],
      );
    });

    test('el Padre Nuestro, primera línea, queda en 2 frases y corta en el último punto y coma antes del límite', () {
      final linea = oracionesPorMisterio[1].text.split('\n').first;
      expect(frasesParaVozNatural(linea), [
        'Padre nuestro, que estás en el cielo, santificado sea tu Nombre; venga a nosotros tu reino;',
        'hágase tu voluntad en la tierra como en el cielo.',
      ]);
    });

    test('una frase de más de 120 letras se corta en el último punto y coma antes que en una coma', () {
      // La regla vieja la partía en cada punto y coma: 3 frases. Ahora corta una vez, en el último antes del límite.
      expect(
        frasesParaVozNatural('Primera parte de la frase; segunda parte de la frase; tercera parte de la frase, con '
            'otra coma, y sigue hasta pasar el límite.'),
        [
          'Primera parte de la frase; segunda parte de la frase;',
          'tercera parte de la frase, con otra coma, y sigue hasta pasar el límite.',
        ],
      );
    });

    test('una frase de más de 120 letras con dos puntos y una coma antes del límite se corta en los dos puntos', () {
      // La regla vieja la partía en cada dos puntos: 3 frases. Ahora corta una vez, en el último antes del límite.
      expect(
        frasesParaVozNatural('Primera parte de la frase: segunda parte de la frase: tercera parte de la frase, con '
            'otra coma, y sigue hasta pasar el límite.'),
        [
          'Primera parte de la frase: segunda parte de la frase:',
          'tercera parte de la frase, con otra coma, y sigue hasta pasar el límite.',
        ],
      );
    });

    test('una frase de menos de 20 letras va con la anterior: "Amén." cierra la frase', () {
      expect(
        frasesParaVozNatural('Por la señal de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro. '
            'En el nombre del Padre y del Hijo y del Espíritu Santo. Amén.'),
        [
          'Por la señal de la Santa Cruz, de nuestros enemigos líbranos Señor Dios Nuestro.',
          'En el nombre del Padre y del Hijo y del Espíritu Santo. Amén.',
        ],
      );
      expect(frasesParaVozNatural('Amén.'), ['Amén.']);
    });

    test('una frase de más de 120 letras se corta en la última coma antes del límite', () {
      expect(
        frasesParaVozNatural('Ayudado de tu divina gracia propongo firmemente nunca más pecar, confesarme y cumplir '
            'la penitencia que me fuere impuesta. Amén.'),
        [
          'Ayudado de tu divina gracia propongo firmemente nunca más pecar,',
          'confesarme y cumplir la penitencia que me fuere impuesta. Amén.',
        ],
      );
    });

    test('sin comas, se corta en el último espacio antes del límite', () {
      final frases = frasesParaVozNatural('${List.filled(20, 'palabra').join(' ')}.');
      expect(frases, hasLength(2));
      expect(frases.first.length, lessThanOrEqualTo(maximoFraseNatural));
      expect(frases.join(' '), '${List.filled(20, 'palabra').join(' ')}.');
    });

    test('el Acto de contrición queda en 5 frases y ninguna pasa del límite', () {
      final frases = frasesParaVozNatural(oracionesIniciales[1].text);
      expect(frases, hasLength(5));
      expect(frases.every((f) => f.length <= maximoFraseNatural), isTrue);
      expect(frases.join(' '), oracionesIniciales[1].text);
    });

    test('un texto vacío no tiene frases', () {
      expect(frasesParaVozNatural('   '), isEmpty);
    });

    test('una primera frase de menos de 20 letras va con la siguiente', () {
      const texto = 'Oh Jesús mío. Perdona nuestros pecados, líbranos del fuego del infierno.';
      expect(frasesParaVozNatural(texto), [texto]);
      expect(frasesParaVozNatural('Señor, ten piedad.'), ['Señor, ten piedad.']);
    });
  });
}
