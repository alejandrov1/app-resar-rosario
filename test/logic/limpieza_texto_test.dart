import 'package:app_resar_rosario/logic/limpieza_texto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('une los renglones de un párrafo', () {
    expect(
      limpiarTextoLeido([
        ['Dios te salve, María,', 'llena eres de gracia;'],
      ]),
      'Dios te salve, María, llena eres de gracia;',
    );
  });

  test('une las palabras cortadas con guion al final del renglón', () {
    expect(
      limpiarTextoLeido([
        ['bendita Tú eres en-', 'tre todas las mujeres'],
      ]),
      'bendita Tú eres entre todas las mujeres',
    );
  });

  test('conserva el guion si el renglón siguiente empieza con mayúscula', () {
    expect(
      limpiarTextoLeido([
        ['Oración -', 'Amén'],
      ]),
      'Oración - Amén',
    );
  });

  test('separa los bloques en párrafos', () {
    expect(
      limpiarTextoLeido([
        ['Primer párrafo'],
        ['Segundo párrafo'],
      ]),
      'Primer párrafo\n\nSegundo párrafo',
    );
  });

  test('limpia espacios de más y descarta bloques vacíos', () {
    expect(
      limpiarTextoLeido([
        ['  Señor   mío  ', '   '],
        ['   '],
      ]),
      'Señor mío',
    );
  });

  test('sin texto devuelve vacío', () {
    expect(limpiarTextoLeido(const []), '');
  });

  test('sugiere como título el primer renglón', () {
    expect(
      tituloSugerido([
        ['Oración a San José'],
        ['Glorioso patriarca'],
      ]),
      'Oración a San José',
    );
  });

  test('el título no invade el cuerpo cuando el primer párrafo tiene varios renglones', () {
    expect(
      tituloSugerido([
        ['Oración a San José', 'Glorioso patriarca,', 'ruega por nosotros'],
      ]),
      'Oración a San José',
    );
  });

  test('el título salta renglones y bloques vacíos', () {
    expect(
      tituloSugerido([
        ['  '],
        ['', '  Oración al Ángel  ', 'Cuerpo'],
      ]),
      'Oración al Ángel',
    );
  });

  test('sin renglones el título es vacío', () {
    expect(tituloSugerido(const []), '');
  });

  test('un título largo se corta en una palabra completa', () {
    final titulo = tituloSugerido([
      ['Señor mío Jesucristo, Dios y hombre verdadero, Creador, Padre y Redentor mío, por ser Tú quien eres'],
    ]);
    expect(titulo.length, lessThanOrEqualTo(60));
    expect(titulo, 'Señor mío Jesucristo, Dios y hombre verdadero, Creador,');
  });
}
