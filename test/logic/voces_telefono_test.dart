import 'package:app_resar_rosario/logic/voces_telefono.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('quedan las voces en español instaladas en el teléfono, sin repetir y primero las de México', () {
    final voces = vocesDesdeMotor([
      {'name': 'es-es-x-eea-local', 'locale': 'es-ES', 'network_required': '0', 'features': ''},
      {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'network_required': '0'},
      {'name': 'es-us-x-esd-network', 'locale': 'es-US', 'network_required': '1'},
      {'name': 'es-us-x-esf-local', 'locale': 'es-US', 'features': 'notInstalled\tnetworkTimeoutMs'},
      {'name': 'es-mx-x-mxa-local', 'locale': 'es_MX'},
      {'name': 'voz-ios-1', 'locale': 'es-MX', 'gender': 'female'},
      {'name': 'es-es-x-eea-local', 'locale': 'es-ES'},
      'no es una voz',
      {'name': '', 'locale': 'es-ES'},
      {'name': 'voz-estonia', 'locale': 'et-EE'},
      {'name': 'voz-ios-2', 'locale': 'es', 'gender': 'male'},
    ]);
    expect(voces, const [
      VozDisponible(nombre: 'es-mx-x-mxa-local', idioma: 'es-MX'),
      VozDisponible(nombre: 'voz-ios-1', idioma: 'es-MX', tipo: TipoVoz.femenina),
      VozDisponible(nombre: 'es-es-x-eea-local', idioma: 'es-ES'),
      VozDisponible(nombre: 'voz-ios-2', idioma: 'es', tipo: TipoVoz.masculina),
    ]);
  });

  test('una lista que no viene del motor no rompe nada', () {
    expect(vocesDesdeMotor(const []), isEmpty);
    expect(vocesDesdeMotor(const [null, 3, 'x']), isEmpty);
  });

  test('reconoce el español con o sin región', () {
    expect(esIdiomaEspanol('es-MX'), isTrue);
    expect(esIdiomaEspanol('ES-mx'), isTrue);
    expect(esIdiomaEspanol('es'), isTrue);
    expect(esIdiomaEspanol('est'), isFalse);
    expect(esIdiomaEspanol('en-US'), isFalse);
  });

  test('el español preferido: México, Estados Unidos, Latinoamérica o el primero', () {
    VozDisponible voz(String idioma) => VozDisponible(nombre: 'v-$idioma', idioma: idioma);
    expect(idiomaPreferido([voz('es-ES'), voz('es-MX')]), 'es-MX');
    expect(idiomaPreferido([voz('es-ES'), voz('es-US')]), 'es-US');
    expect(idiomaPreferido([voz('es-ES'), voz('es-419')]), 'es-419');
    expect(idiomaPreferido([voz('es-AR'), voz('es-ES')]), 'es-AR');
    expect(idiomaPreferido(const []), 'es-MX');
  });

  test('nombres: el tipo si el teléfono lo informa, numerado si se repite; si no, Voz 1, Voz 2…', () {
    const d = TipoVoz.desconocida;
    VozDisponible voz(String nombre, TipoVoz tipo) => VozDisponible(nombre: nombre, idioma: 'es-MX', tipo: tipo);
    expect(
      nombresDeVoces([voz('a', d), voz('b', TipoVoz.femenina), voz('c', d), voz('d', TipoVoz.femenina), voz('e', TipoVoz.masculina)]),
      ['Voz 1', 'Femenina', 'Voz 2', 'Femenina 2', 'Masculina'],
    );
  });

  test('la región de cada voz en palabras', () {
    expect(regionDeVoz('es-MX'), 'Español de México');
    expect(regionDeVoz('es-US'), 'Español de Estados Unidos');
    expect(regionDeVoz('es-ES'), 'Español de España');
    expect(regionDeVoz('es-419'), 'Español de Latinoamérica');
    expect(regionDeVoz('es-ar'), 'Español de Argentina');
    expect(regionDeVoz('es'), 'Español');
    expect(regionDeVoz('es-ZZ'), 'Español');
  });

  test('las tres velocidades', () {
    expect(VelocidadVoz.values.map((v) => v.nombre), ['Lenta', 'Normal', 'Rápida']);
    expect(VelocidadVoz.values.map((v) => v.factor), [0.7, 1.0, 1.25]);
    expect(VelocidadVoz.values.map((v) => v.name), ['lenta', 'normal', 'rapida']);
  });
}
