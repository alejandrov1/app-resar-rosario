# Etapa 6b — Parte 1: lógica y servicios (V1, V2a, V2b)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Índice y reglas:** `docs/superpowers/plans/2026-11-21-rezo-con-voz.md` (Global Constraints, las 17 reglas aprendidas y los ajustes valen para cada tarea). **Spec:** `docs/superpowers/specs/2026-11-21-rezo-con-voz-design.md`, secciones 2 a 5.

Estas tareas no tienen pantallas: no hace falta Frontend Design.

---

### Task V1: Lo que dice la voz en cada paso

**Files:**
- Create: `lib/logic/lectura_voz.dart`
- Test: `test/logic/lectura_voz_test.dart`

**Interfaces:**
- Consumes: `PasoRosario` (`esAnuncioDeMisterio`, `misterio`, `meditacion`, `fuente`, `oracion.text`) de `lib/logic/rosario_session.dart`; `MisteriosDelDia`, `GrupoMisterios` de `lib/models/rosario.dart`; `TipoMisterio.singular` de `lib/models/prayer_models.dart`.
- Produces:
  - `String textoParaVoz(PasoRosario paso, TipoMisterio delDia)`
  - `bool esAnuncio(PasoRosario paso)`
  - `List<String> fragmentosParaVoz(String texto)`
  - `String numeroEnPalabras(int numero)`, `String ordinalEnPalabras(int numero)`
  - `const int maximoFragmento = 1000`

- [ ] **Step 1: Escribir las pruebas**

Crear `test/logic/lectura_voz_test.dart`:

```dart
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
}
```

- [ ] **Step 2: Ver que fallan**

Run: `flutter test test/logic/lectura_voz_test.dart`
Expected: FAIL al compilar (`lectura_voz.dart` no existe).

- [ ] **Step 3: Escribir la lógica**

Crear `lib/logic/lectura_voz.dart`:

```dart
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

const List<String> _ordinales = ['Primer', 'Segundo', 'Tercer', 'Cuarto', 'Quinto'];

const List<String> _numeros = [
  'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez', //
  'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis', 'diecisiete', 'dieciocho', 'diecinueve', 'veinte',
];

/// "Primer" a "Quinto"; fuera de ese rango, el número en cifras.
String ordinalEnPalabras(int numero) =>
    numero >= 1 && numero <= _ordinales.length ? _ordinales[numero - 1] : '$numero';

/// "uno" a "veinte"; fuera de ese rango, el número en cifras.
String numeroEnPalabras(int numero) => numero >= 1 && numero <= _numeros.length ? _numeros[numero - 1] : '$numero';

/// Si el paso anuncia un misterio o una meditación: después viene el silencio largo, para meditar.
bool esAnuncio(PasoRosario paso) => paso.esAnuncioDeMisterio;

/// Lo que dice la voz en un paso. En una oración, su texto sin el título. En un anuncio, el misterio en palabras y lo
/// que se medita: "Primer misterio gozoso. La Encarnación del Hijo de Dios." o "Meditación uno. La profecía de
/// Simeón.".
String textoParaVoz(PasoRosario paso, TipoMisterio delDia) {
  if (!esAnuncio(paso)) return paso.oracion.text;
  final numero = (paso.misterio ?? 0) + 1;
  final encabezado = switch (paso.fuente) {
    MisteriosDelDia() => '${ordinalEnPalabras(numero)} misterio ${delDia.singular.toLowerCase()}',
    GrupoMisterios(tipo: final grupo) => '${ordinalEnPalabras(numero)} misterio ${grupo.singular.toLowerCase()}',
    _ => 'Meditación ${numeroEnPalabras(numero)}',
  };
  final meditacion = paso.meditacion?.trim() ?? '';
  return meditacion.isEmpty ? '$encabezado.' : '$encabezado. ${_conPuntoFinal(meditacion)}';
}

final RegExp _signoFinal = RegExp(r'[.!?…]$');

String _conPuntoFinal(String texto) => _signoFinal.hasMatch(texto) ? texto : '$texto.';

/// Lo más que se le pasa al motor de voz de una vez. Android admite hasta 4000 letras; con menos, pausar responde
/// enseguida.
const int maximoFragmento = 1000;

/// Las partes que la voz dice una tras otra: cada línea con texto es una, y el corte entre líneas es la pausa natural
/// (así se leen las letanías). Una línea más larga que [maximoFragmento] se parte al final de una frase o, si no hay,
/// entre palabras.
List<String> fragmentosParaVoz(String texto) => [
      for (final linea in texto.split('\n'))
        if (linea.trim().isNotEmpty) ..._partir(_ambasFormas(linea.trim())),
    ];

final RegExp _generoSingular = RegExp(r'(\p{L}+)o/a(?!\p{L})', unicode: true);
final RegExp _generoPlural = RegExp(r'(\p{L}+)os/as(?!\p{L})', unicode: true);

/// "solo/a" se dice "solo o sola"; "hijos/as", "hijos o hijas". El texto escrito no cambia.
String _ambasFormas(String linea) => linea
    .replaceAllMapped(_generoPlural, (m) => '${m[1]}os o ${m[1]}as')
    .replaceAllMapped(_generoSingular, (m) => '${m[1]}o o ${m[1]}a');

final RegExp _finDeFrase = RegExp(r'[.!?;:…]\s');

List<String> _partir(String linea) {
  final partes = <String>[];
  var resto = linea;
  while (resto.length > maximoFragmento) {
    final tramo = resto.substring(0, maximoFragmento);
    // Después del último signo de fin de frase; si no hay, en el último espacio; si tampoco, a la medida.
    var corte = -1;
    for (final signo in _finDeFrase.allMatches(tramo)) {
      corte = signo.start + 1;
    }
    if (corte <= 0) corte = tramo.lastIndexOf(' ');
    if (corte <= 0) corte = maximoFragmento;
    partes.add(resto.substring(0, corte).trim());
    resto = resto.substring(corte).trim();
  }
  if (resto.isNotEmpty) partes.add(resto);
  return partes;
}
```

- [ ] **Step 4: Ver que pasan**

Run: `flutter test test/logic/lectura_voz_test.dart`
Expected: PASS.

- [ ] **Step 5: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Comprobar por bytes que los dos archivos nuevos no tienen espacios duros invisibles (Git Bash): `grep -c -F "$(printf '\xc2\xa0')" lib/logic/lectura_voz.dart test/logic/lectura_voz_test.dart` debe dar `0` en ambos.

- [ ] **Step 6: Commit**

```bash
git add lib/logic/lectura_voz.dart test/logic/lectura_voz_test.dart
git commit -m "feat: lo que dice la voz en cada paso del rezo" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task V2a: Voces del teléfono, motor de voz, pantalla encendida y preferencias

**Files:**
- Create: `lib/models/voz.dart`
- Create: `lib/logic/voces_telefono.dart`
- Create: `lib/services/motor_voz.dart`
- Create: `lib/services/pantalla_encendida.dart`
- Modify: `lib/services/servicios_dispositivo.dart`
- Modify: `lib/services/preferences_service.dart`
- Modify: `test/support/servicios_falsos.dart`
- Test: `test/logic/voces_telefono_test.dart`, `test/services/motor_voz_test.dart`, `test/services/preferences_service_test.dart`

**Interfaces:**
- Consumes: `flutter_tts` y `wakelock_plus` (V0; los nombres de su API se confirmaron en la V0, Step 2).
- Produces:
  - `lib/models/voz.dart`: `enum TipoVoz { femenina, masculina, desconocida }`; `class VozDisponible` (`nombre`, `idioma`, `tipo`, `({String nombre, String idioma}) get clave`); `enum VelocidadVoz { lenta, normal, rapida }` con `nombre` ("Lenta", "Normal", "Rápida") y `factor` (0.8, 1.0, 1.2); `const String avisoSinVozEnEspanol`.
  - `lib/logic/voces_telefono.dart`: `List<VozDisponible> vocesDesdeMotor(List<Object?> crudas)`, `bool esIdiomaEspanol(String idioma)`, `String idiomaPreferido(List<VozDisponible> voces)`, `List<String> nombresDeVoces(List<VozDisponible> voces)`, `String regionDeVoz(String idioma)`.
  - `lib/services/motor_voz.dart`: `enum ResultadoVoz { termino, detenida, fallo }`; `abstract interface class MotorVoz` con `Future<List<VozDisponible>> vocesEnEspanol()`, `Future<void> usarVoz(VozDisponible? voz)`, `Future<void> fijarVelocidad(VelocidadVoz velocidad)`, `Future<ResultadoVoz> hablar(String texto)`, `Future<void> detener()`; `class MotorVozDelTelefono implements MotorVoz`; `const double velocidadNormalDelPlugin = 0.5`.
  - `lib/services/pantalla_encendida.dart`: `abstract interface class PantallaEncendida` con `Future<void> mantener()` y `Future<void> soltar()`; `class PantallaEncendidaDelTelefono`.
  - `ServiciosDispositivo` gana `final MotorVoz voz` y `final PantallaEncendida pantalla` (obligatorios).
  - `PreferencesService` gana `({String nombre, String idioma})? get voz`, `VelocidadVoz get velocidadVoz`, `void elegirVoz(VozDisponible? voz)` y `void cambiarVelocidadVoz(VelocidadVoz velocidad)`; `resetToDefaults()` también las borra.
  - `test/support/servicios_falsos.dart`: `MotorVozFalso` (`voces`, `dichos`, `usadas`, `velocidades`, `detenciones`, `hablaSola`, `hablando`, `terminar()`, `fallar()`, `interrumpir()`), `PantallaFalsa` (`encendida`) y `serviciosDePrueba({..., MotorVozFalso? voz, PantallaFalsa? pantalla})`.

- [ ] **Step 1: Escribir las pruebas de las voces del teléfono**

Crear `test/logic/voces_telefono_test.dart`:

```dart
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
    expect(VelocidadVoz.values.map((v) => v.factor), [0.8, 1.0, 1.2]);
    expect(VelocidadVoz.values.map((v) => v.name), ['lenta', 'normal', 'rapida']);
  });
}
```

- [ ] **Step 2: Ver que fallan**

Run: `flutter test test/logic/voces_telefono_test.dart`
Expected: FAIL al compilar.

- [ ] **Step 3: Escribir los tipos y la lista de voces**

Crear `lib/models/voz.dart`:

```dart
import 'package:flutter/foundation.dart';

/// El tipo de voz, si el teléfono lo informa.
enum TipoVoz { femenina, masculina, desconocida }

/// Una voz de texto a voz instalada en el teléfono.
@immutable
class VozDisponible {
  const VozDisponible({required this.nombre, required this.idioma, this.tipo = TipoVoz.desconocida});

  /// Identificador que usa el motor de voz del teléfono. No se muestra.
  final String nombre;

  /// Idioma y región, como `es-MX`.
  final String idioma;
  final TipoVoz tipo;

  /// Lo que se guarda en las preferencias para reconocerla después.
  ({String nombre, String idioma}) get clave => (nombre: nombre, idioma: idioma);

  @override
  bool operator ==(Object other) =>
      other is VozDisponible && other.nombre == nombre && other.idioma == idioma && other.tipo == tipo;

  @override
  int get hashCode => Object.hash(nombre, idioma, tipo);

  @override
  String toString() => 'VozDisponible($nombre, $idioma, ${tipo.name})';
}

/// La velocidad de la voz: una fracción de la velocidad normal del motor de voz del teléfono.
enum VelocidadVoz {
  lenta('Lenta', 0.8),
  normal('Normal', 1.0),
  rapida('Rápida', 1.2);

  const VelocidadVoz(this.nombre, this.factor);

  final String nombre;
  final double factor;
}

/// El aviso cuando el teléfono no tiene ninguna voz en español, en el rezo y en Configuración.
const String avisoSinVozEnEspanol =
    'Tu teléfono no tiene una voz en español. Puedes instalarla en los ajustes del teléfono, en «Texto a voz».';
```

Crear `lib/logic/voces_telefono.dart`:

```dart
import '../models/voz.dart';

/// Las voces en español de la lista que entrega el motor de voz: sin las que necesitan internet ni las que no están
/// instaladas (la voz se genera en el teléfono), sin repetir y primero las de México. Las demás quedan en el orden del
/// teléfono.
List<VozDisponible> vocesDesdeMotor(List<Object?> crudas) {
  final voces = <VozDisponible>[];
  final vistas = <({String nombre, String idioma})>{};
  for (final cruda in crudas) {
    if (cruda is! Map) continue;
    final nombre = '${cruda['name'] ?? ''}'.trim();
    final idioma = '${cruda['locale'] ?? ''}'.trim().replaceAll('_', '-');
    if (nombre.isEmpty || !esIdiomaEspanol(idioma)) continue;
    if ('${cruda['network_required'] ?? ''}' == '1') continue;
    if ('${cruda['features'] ?? ''}'.contains('notInstalled')) continue;
    final voz = VozDisponible(nombre: nombre, idioma: idioma, tipo: _tipo('${cruda['gender'] ?? ''}'));
    if (vistas.add(voz.clave)) voces.add(voz);
  }
  return [...voces.where(_deMexico), ...voces.where((v) => !_deMexico(v))];
}

bool esIdiomaEspanol(String idioma) {
  final minusculas = idioma.toLowerCase();
  return minusculas == 'es' || minusculas.startsWith('es-');
}

bool _deMexico(VozDisponible voz) => voz.idioma.toLowerCase() == 'es-mx';

TipoVoz _tipo(String genero) => switch (genero.toLowerCase()) {
      'female' => TipoVoz.femenina,
      'male' => TipoVoz.masculina,
      _ => TipoVoz.desconocida,
    };

/// El español de "La del teléfono" cuando su voz predeterminada no es en español: México, Estados Unidos,
/// Latinoamérica o el primero que haya.
String idiomaPreferido(List<VozDisponible> voces) {
  for (final preferido in const ['es-mx', 'es-us', 'es-419']) {
    for (final voz in voces) {
      if (voz.idioma.toLowerCase() == preferido) return voz.idioma;
    }
  }
  return voces.isEmpty ? 'es-MX' : voces.first.idioma;
}

/// Cómo se llama cada voz en la app, en el mismo orden: "Femenina" o "Masculina" si el teléfono informa el tipo
/// ("Femenina 2" si ya hubo otra); si no, "Voz 1", "Voz 2"…
List<String> nombresDeVoces(List<VozDisponible> voces) {
  final cuenta = <TipoVoz, int>{};
  return [
    for (final voz in voces) _nombre(voz.tipo, cuenta.update(voz.tipo, (n) => n + 1, ifAbsent: () => 1)),
  ];
}

String _nombre(TipoVoz tipo, int numero) => switch (tipo) {
      TipoVoz.femenina => numero == 1 ? 'Femenina' : 'Femenina $numero',
      TipoVoz.masculina => numero == 1 ? 'Masculina' : 'Masculina $numero',
      TipoVoz.desconocida => 'Voz $numero',
    };

const Map<String, String> _paises = {
  'MX': 'México',
  'US': 'Estados Unidos',
  'ES': 'España',
  '419': 'Latinoamérica',
  'AR': 'Argentina',
  'BO': 'Bolivia',
  'CL': 'Chile',
  'CO': 'Colombia',
  'CR': 'Costa Rica',
  'CU': 'Cuba',
  'EC': 'Ecuador',
  'GT': 'Guatemala',
  'HN': 'Honduras',
  'NI': 'Nicaragua',
  'PA': 'Panamá',
  'PE': 'Perú',
  'PR': 'Puerto Rico',
  'PY': 'Paraguay',
  'SV': 'El Salvador',
  'UY': 'Uruguay',
  'VE': 'Venezuela',
};

/// "Español de México"; sin una región conocida, "Español".
String regionDeVoz(String idioma) {
  final partes = idioma.split('-');
  final pais = partes.length > 1 ? _paises[partes.last.toUpperCase()] : null;
  return pais == null ? 'Español' : 'Español de $pais';
}
```

- [ ] **Step 4: Ver que pasan**

Run: `flutter test test/logic/voces_telefono_test.dart`
Expected: PASS.

- [ ] **Step 5: Escribir las pruebas del motor de voz**

Los nombres del canal, de los métodos y de los avisos son los que confirmó la V0 (Step 2). Si la bitácora anota otros, usar esos.

Crear `test/services/motor_voz_test.dart`:

```dart
import 'dart:async';

import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canal = MethodChannel('flutter_tts');
  final mensajero = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const local = {'name': 'es-es-x-eea-local', 'locale': 'es-ES', 'network_required': '0', 'features': ''};
  late List<MethodCall> llamadas;
  late Object? respuestaHablar;
  late Object? predeterminada;

  setUp(() {
    llamadas = [];
    respuestaHablar = 1;
    predeterminada = {'name': 'en-us-x-sfg-local', 'locale': 'en-US', 'network_required': '0', 'features': ''};
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      llamadas.add(llamada);
      return switch (llamada.method) {
        'getVoices' => [
            local,
            {'name': 'es-us-x-esd-network', 'locale': 'es-US', 'network_required': '1', 'features': ''},
            {'name': 'es-us-x-esc-local', 'locale': 'es-US', 'network_required': '0', 'features': ''},
          ],
        'getDefaultVoice' => predeterminada,
        'speak' => respuestaHablar,
        _ => 1,
      };
    });
  });

  tearDown(() => mensajero.setMockMethodCallHandler(canal, null));

  /// Un aviso del teléfono hacia la app, como "speak.onStart".
  Future<void> avisar(String metodo, [Object? argumentos]) async {
    await mensajero.handlePlatformMessage(canal.name, canal.codec.encodeMethodCall(MethodCall(metodo, argumentos)), (_) {});
  }

  Iterable<String> metodos() => llamadas.map((l) => l.method);

  test('lee solo las voces en español instaladas', () async {
    final voces = await MotorVozDelTelefono().vocesEnEspanol();
    expect(voces.map((v) => v.nombre), ['es-es-x-eea-local', 'es-us-x-esc-local']);
  });

  test('hablar termina cuando el teléfono avisa que acabó la frase', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    expect(metodos(), contains('speak'));
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    expect(await frase, ResultadoVoz.termino);
  });

  test('el aviso tardío del fin de una frase anterior no termina la nueva', () async {
    final motor = MotorVozDelTelefono();
    final primera = motor.hablar('Primera.');
    await pumpEventQueue();
    await avisar('speak.onStart');
    final segunda = motor.hablar('Segunda.');
    expect(await primera, ResultadoVoz.detenida);
    var terminada = false;
    unawaited(segunda.then((_) => terminada = true));
    await avisar('speak.onComplete'); // el fin de la primera llega tarde
    await pumpEventQueue();
    expect(terminada, isFalse);
    await avisar('speak.onStart');
    await avisar('speak.onComplete');
    expect(await segunda, ResultadoVoz.termino);
  });

  test('detener termina la frase como detenida y calla al teléfono', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.detener();
    expect(await frase, ResultadoVoz.detenida);
    expect(metodos(), contains('stop'));
  });

  test('un error del teléfono termina la frase como fallo', () async {
    final motor = MotorVozDelTelefono();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await avisar('speak.onError', 'Error from TextToSpeech (speak)');
    expect(await frase, ResultadoVoz.fallo);
  });

  test('si el teléfono no acepta la frase, termina como fallo', () async {
    respuestaHablar = 0;
    expect(await MotorVozDelTelefono().hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('una voz elegida se pide por nombre e idioma', () async {
    await MotorVozDelTelefono().usarVoz(const VozDisponible(nombre: 'es-es-x-eea-local', idioma: 'es-ES'));
    expect(llamadas.singleWhere((l) => l.method == 'setVoice').arguments, {'name': 'es-es-x-eea-local', 'locale': 'es-ES'});
  });

  test('la del teléfono: su voz predeterminada si es en español', () async {
    predeterminada = local;
    await MotorVozDelTelefono().usarVoz(null);
    expect(llamadas.singleWhere((l) => l.method == 'setVoice').arguments, {'name': 'es-es-x-eea-local', 'locale': 'es-ES'});
    expect(metodos(), isNot(contains('setLanguage')));
  });

  test('la del teléfono: si su voz predeterminada no es en español, el español preferido', () async {
    await MotorVozDelTelefono().usarVoz(null);
    expect(llamadas.singleWhere((l) => l.method == 'setLanguage').arguments, 'es-US');
    expect(metodos(), isNot(contains('setVoice')));
  });

  test('la velocidad normal del plugin es 0.5; lenta 0.4 y rápida 0.6', () async {
    final motor = MotorVozDelTelefono();
    for (final velocidad in VelocidadVoz.values) {
      await motor.fijarVelocidad(velocidad);
    }
    final valores = [for (final l in llamadas.where((l) => l.method == 'setSpeechRate')) l.arguments as double];
    expect(valores, [closeTo(0.4, 1e-9), closeTo(0.5, 1e-9), closeTo(0.6, 1e-9)]);
  });

  test('detener sin haber hablado no prepara el motor de voz', () async {
    await MotorVozDelTelefono().detener();
    expect(llamadas, isEmpty);
  });
}
```

- [ ] **Step 6: Escribir el motor de voz y la pantalla encendida**

Crear `lib/services/motor_voz.dart`:

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../logic/voces_telefono.dart';
import '../models/voz.dart';

/// Cómo terminó una frase: la dijo completa, se detuvo a pedido o el motor falló.
enum ResultadoVoz { termino, detenida, fallo }

/// El motor de texto a voz del teléfono. La voz se genera en el teléfono: no se envía nada.
abstract interface class MotorVoz {
  /// Las voces en español instaladas, sin las que necesitan internet; primero las de México.
  Future<List<VozDisponible>> vocesEnEspanol();

  /// Usa [voz]; con `null`, la del teléfono.
  Future<void> usarVoz(VozDisponible? voz);

  Future<void> fijarVelocidad(VelocidadVoz velocidad);

  /// Dice [texto]. Termina cuando acaba de decirlo, cuando se llama a [detener] o cuando el motor falla.
  Future<ResultadoVoz> hablar(String texto);

  /// Calla lo que se está diciendo.
  Future<void> detener();
}

/// En `flutter_tts`, 0.5 es la velocidad normal del motor (en Android el plugin la multiplica por 2).
const double velocidadNormalDelPlugin = 0.5;

/// El motor de voz del teléfono, con `flutter_tts`. Se prepara la primera vez que se usa, no al abrir la app.
class MotorVozDelTelefono implements MotorVoz {
  FlutterTts? _tts;
  Completer<ResultadoVoz>? _pendiente;

  /// El aviso "terminó" de una frase anterior puede llegar tarde: solo cuenta después de que empezó la actual.
  bool _empezo = false;

  FlutterTts get _motor => _tts ??= _crear();

  // El aviso de "cancelado" no se escucha: es el eco de detener(), que ya terminó la frase.
  FlutterTts _crear() => FlutterTts()
    ..setStartHandler(() => _empezo = true)
    ..setCompletionHandler(() {
      if (_empezo) _completar(_pendiente, ResultadoVoz.termino);
    })
    ..setErrorHandler((mensaje) {
      debugPrint('Falló la voz: $mensaje');
      _completar(_pendiente, ResultadoVoz.fallo);
    });

  void _completar(Completer<ResultadoVoz>? frase, ResultadoVoz resultado) {
    if (frase == null || frase.isCompleted) return;
    if (identical(frase, _pendiente)) _pendiente = null;
    frase.complete(resultado);
  }

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async {
    try {
      final crudas = await _motor.getVoices;
      return vocesDesdeMotor(crudas is List ? crudas : const []);
    } catch (error) {
      debugPrint('No se pudieron leer las voces: $error');
      return const [];
    }
  }

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    try {
      final elegida = voz ?? await _predeterminada();
      if (elegida != null) {
        await _motor.setVoice({'name': elegida.nombre, 'locale': elegida.idioma});
      } else {
        await _motor.setLanguage(idiomaPreferido(await vocesEnEspanol()));
      }
    } catch (error) {
      debugPrint('No se pudo elegir la voz: $error');
    }
  }

  /// La voz predeterminada del teléfono, si es en español e instalada. En iOS no se informa: `null`.
  Future<VozDisponible?> _predeterminada() async {
    try {
      final voces = vocesDesdeMotor([await _motor.getDefaultVoice]);
      return voces.isEmpty ? null : voces.first;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    try {
      await _motor.setSpeechRate(velocidadNormalDelPlugin * velocidad.factor);
    } catch (error) {
      debugPrint('No se pudo cambiar la velocidad de la voz: $error');
    }
  }

  @override
  Future<ResultadoVoz> hablar(String texto) async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final frase = _pendiente = Completer<ResultadoVoz>();
    _empezo = false;
    try {
      final aceptada = await _motor.speak(texto);
      if (aceptada != 1) _completar(frase, ResultadoVoz.fallo);
    } catch (error) {
      debugPrint('No se pudo hablar: $error');
      _completar(frase, ResultadoVoz.fallo);
    }
    return frase.future;
  }

  @override
  Future<void> detener() async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final tts = _tts;
    if (tts == null) return;
    try {
      await tts.stop();
    } catch (error) {
      debugPrint('No se pudo detener la voz: $error');
    }
  }
}
```

Crear `lib/services/pantalla_encendida.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Mantiene la pantalla encendida mientras la voz reza.
abstract interface class PantallaEncendida {
  Future<void> mantener();

  /// La pantalla vuelve a apagarse como siempre.
  Future<void> soltar();
}

class PantallaEncendidaDelTelefono implements PantallaEncendida {
  @override
  Future<void> mantener() async {
    try {
      await WakelockPlus.enable();
    } catch (error) {
      debugPrint('No se pudo mantener la pantalla encendida: $error');
    }
  }

  @override
  Future<void> soltar() async {
    try {
      await WakelockPlus.disable();
    } catch (error) {
      debugPrint('No se pudo soltar la pantalla: $error');
    }
  }
}
```

- [ ] **Step 7: Ver que pasan las pruebas del motor**

Run: `flutter test test/services/motor_voz_test.dart`
Expected: PASS. Si una prueba falla solo por la forma de los argumentos (por ejemplo, `setLanguage` recibe un mapa), corregir la prueba con lo que anotó la V0, no el adaptador.

- [ ] **Step 8: Agregar la voz y la pantalla a `ServiciosDispositivo` y a sus dobles**

Reemplazar `lib/services/servicios_dispositivo.dart` completo por:

```dart
import 'compartir_texto.dart';
import 'lector_texto.dart';
import 'motor_voz.dart';
import 'pantalla_encendida.dart';
import 'selector_imagen.dart';
import 'texto_recibido.dart';

/// Lo que la app le pide al teléfono. En pruebas se reemplaza por dobles.
class ServiciosDispositivo {
  const ServiciosDispositivo({
    required this.compartir,
    required this.lector,
    required this.selectorImagen,
    required this.textoRecibido,
    required this.voz,
    required this.pantalla,
  });

  factory ServiciosDispositivo.reales() => ServiciosDispositivo(
        compartir: CompartirTextoSistema(),
        lector: LectorTextoMlKit(),
        selectorImagen: SelectorImagenSistema(),
        textoRecibido: TextoRecibidoSistema(),
        voz: MotorVozDelTelefono(),
        pantalla: PantallaEncendidaDelTelefono(),
      );

  final CompartirTexto compartir;
  final LectorTexto lector;
  final SelectorImagen selectorImagen;
  final TextoRecibido textoRecibido;

  /// La voz para rezar.
  final MotorVoz voz;

  /// Mantiene la pantalla encendida mientras la voz reza.
  final PantallaEncendida pantalla;
}
```

En `test/support/servicios_falsos.dart`, agregar a los imports:

```dart
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/pantalla_encendida.dart';
```

Agregar, antes de `serviciosDePrueba`:

```dart
/// Un motor de voz que no suena. Cada frase queda "hablando" hasta que la prueba llama a [terminar], [fallar] o
/// [interrumpir], o hasta [detener]; con [hablaSola], termina en cuanto empieza.
class MotorVozFalso implements MotorVoz {
  List<VozDisponible> voces = const [
    VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'),
    VozDisponible(nombre: 'es-es-x-voz2-local', idioma: 'es-ES', tipo: TipoVoz.femenina),
  ];

  final List<String> dichos = [];
  final List<VozDisponible?> usadas = [];
  final List<VelocidadVoz> velocidades = [];
  int detenciones = 0;
  bool hablaSola = false;
  Completer<ResultadoVoz>? _actual;

  /// Si hay una frase sin terminar.
  bool get hablando => _actual != null;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async => voces;

  @override
  Future<void> usarVoz(VozDisponible? voz) async => usadas.add(voz);

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async => velocidades.add(velocidad);

  @override
  Future<ResultadoVoz> hablar(String texto) {
    _cerrar(ResultadoVoz.detenida);
    dichos.add(texto);
    if (hablaSola) return Future.value(ResultadoVoz.termino);
    final frase = _actual = Completer<ResultadoVoz>();
    return frase.future;
  }

  @override
  Future<void> detener() async {
    detenciones++;
    _cerrar(ResultadoVoz.detenida);
  }

  /// La frase actual termina completa.
  void terminar() => _cerrar(ResultadoVoz.termino);

  /// El motor falla en la frase actual.
  void fallar() => _cerrar(ResultadoVoz.fallo);

  /// El teléfono calla la frase sin que la app lo pida.
  void interrumpir() => _cerrar(ResultadoVoz.detenida);

  void _cerrar(ResultadoVoz resultado) {
    final frase = _actual;
    _actual = null;
    if (frase != null && !frase.isCompleted) frase.complete(resultado);
  }
}

class PantallaFalsa implements PantallaEncendida {
  bool encendida = false;

  @override
  Future<void> mantener() async => encendida = true;

  @override
  Future<void> soltar() async => encendida = false;
}
```

Y reemplazar `serviciosDePrueba` por:

```dart
ServiciosDispositivo serviciosDePrueba({
  CompartirFalso? compartir,
  LectorFalso? lector,
  SelectorFalso? selector,
  TextoRecibidoFalso? textoRecibido,
  MotorVozFalso? voz,
  PantallaFalsa? pantalla,
}) =>
    ServiciosDispositivo(
      compartir: compartir ?? CompartirFalso(),
      lector: lector ?? LectorFalso(),
      selectorImagen: selector ?? SelectorFalso(),
      textoRecibido: textoRecibido ?? TextoRecibidoFalso(),
      voz: voz ?? MotorVozFalso(),
      pantalla: pantalla ?? PantallaFalsa(),
    );
```

Run: `flutter analyze`
Expected: `No issues found!` (si otra prueba construye `ServiciosDispositivo(...)` directamente, pasarle `voz: MotorVozFalso(), pantalla: PantallaFalsa()`).

- [ ] **Step 9: Escribir las pruebas de las preferencias de voz**

En `test/services/preferences_service_test.dart`, agregar el import `import 'package:app_resar_rosario/models/voz.dart';` y, al final de `main()`:

```dart
  group('voz para rezar', () {
    test('por omisión, la del teléfono a velocidad normal', () async {
      final p = await preferenciasDePrueba();
      expect(p.voz, isNull);
      expect(p.velocidadVoz, VelocidadVoz.normal);
    });

    test('la voz y la velocidad se guardan y se recuperan al volver a abrir la app', () async {
      final p = await preferenciasDePrueba();
      p
        ..elegirVoz(const VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'))
        ..cambiarVelocidadVoz(VelocidadVoz.lenta);
      final guardado = await SharedPreferences.getInstance();
      expect(guardado.getString('pref_voz'), 'es-mx-x-voz1-local|es-MX');
      expect(guardado.getString('pref_voz_velocidad'), 'lenta');
      final reabierta = PreferencesService(guardado);
      expect(reabierta.voz, (nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'));
      expect(reabierta.velocidadVoz, VelocidadVoz.lenta);
    });

    test('volver a la del teléfono borra la voz guardada', () async {
      final p = await preferenciasDePrueba({'pref_voz': 'es-mx-x-voz1-local|es-MX'});
      expect(p.voz, (nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'));
      p.elegirVoz(null);
      expect(p.voz, isNull);
      expect((await SharedPreferences.getInstance()).containsKey('pref_voz'), isFalse);
    });

    test('lo guardado dañado vuelve a la del teléfono y a la velocidad normal', () async {
      for (final guardado in <Map<String, Object>>[
        {'pref_voz': 7, 'pref_voz_velocidad': 'turbo'},
        {'pref_voz': 'sin-separador', 'pref_voz_velocidad': 3},
        {'pref_voz': '|es-MX'},
        {'pref_voz': 'es-mx-x-voz1-local|'},
      ]) {
        final p = await preferenciasDePrueba(guardado);
        expect(p.voz, isNull, reason: '$guardado');
        expect(p.velocidadVoz, VelocidadVoz.normal, reason: '$guardado');
      }
    });

    test('restablecer vuelve a la del teléfono y a la velocidad normal', () async {
      final p = await preferenciasDePrueba({'pref_voz': 'es-mx-x-voz1-local|es-MX', 'pref_voz_velocidad': 'rapida'});
      p.resetToDefaults();
      expect(p.voz, isNull);
      expect(p.velocidadVoz, VelocidadVoz.normal);
      final reabierta = PreferencesService(await SharedPreferences.getInstance());
      expect(reabierta.voz, isNull);
      expect(reabierta.velocidadVoz, VelocidadVoz.normal);
    });

    test('avisa a quien escucha al cambiar la voz o la velocidad', () async {
      final p = await preferenciasDePrueba();
      var avisos = 0;
      p.addListener(() => avisos++);
      p
        ..elegirVoz(null)
        ..cambiarVelocidadVoz(VelocidadVoz.rapida);
      expect(avisos, 2);
    });
  });
```

Run: `flutter test test/services/preferences_service_test.dart`
Expected: FAIL al compilar (`voz`, `velocidadVoz`, `elegirVoz` y `cambiarVelocidadVoz` no existen).

- [ ] **Step 10: Agregar la voz a las preferencias**

En `lib/services/preferences_service.dart`:

1. Agregar el import `import '../models/voz.dart';` después del de `shared_preferences`.
2. Cambiar el comentario de la clase a `/// Preferencias de accesibilidad, apariencia y voz, guardadas en el teléfono.`
3. En la lista de inicialización del constructor, después de `_themeMode = _leerTema(_prefs);` (cambiando ese `;` por `,`), agregar:

```dart
        _voz = _leerVoz(_prefs),
        _velocidadVoz = _leerVelocidad(_prefs);
```

4. Después de `static const String _kTema = 'pref_theme_mode';`, agregar:

```dart
  static const String _kVoz = 'pref_voz';
  static const String _kVelocidadVoz = 'pref_voz_velocidad';
```

5. Después de `ThemeMode _themeMode;`, agregar:

```dart
  ({String nombre, String idioma})? _voz;
  VelocidadVoz _velocidadVoz;
```

6. Después de `ThemeMode get themeMode => _themeMode;`, agregar:

```dart
  /// La voz elegida para rezar; `null` es "La del teléfono".
  ({String nombre, String idioma})? get voz => _voz;

  VelocidadVoz get velocidadVoz => _velocidadVoz;

  /// Con `null`, vuelve a "La del teléfono".
  void elegirVoz(VozDisponible? voz) {
    _voz = voz?.clave;
    if (voz == null) {
      unawaited(_prefs.remove(_kVoz));
    } else {
      unawaited(_prefs.setString(_kVoz, '${voz.nombre}|${voz.idioma}'));
    }
    notifyListeners();
  }

  void cambiarVelocidadVoz(VelocidadVoz velocidad) {
    _velocidadVoz = velocidad;
    unawaited(_prefs.setString(_kVelocidadVoz, velocidad.name));
    notifyListeners();
  }
```

7. Reemplazar `resetToDefaults` por:

```dart
  void resetToDefaults() {
    _textScaleFactor = 1.0;
    _useHighContrast = false;
    _useLargeButtons = false;
    _themeMode = ThemeMode.system;
    _voz = null;
    _velocidadVoz = VelocidadVoz.normal;
    for (final clave in [_kEscala, _kContraste, _kBotones, _kTema, _kVoz, _kVelocidadVoz]) {
      unawaited(_prefs.remove(clave));
    }
    notifyListeners();
  }
```

8. Al final de la clase, después de `_leerTema`, agregar:

```dart
  /// "nombre|idioma". Lo que no tenga esa forma se ignora: se usa la del teléfono.
  static ({String nombre, String idioma})? _leerVoz(SharedPreferences prefs) {
    final valor = prefs.get(_kVoz);
    if (valor is! String) return null;
    final separador = valor.lastIndexOf('|');
    if (separador <= 0 || separador == valor.length - 1) return null;
    return (nombre: valor.substring(0, separador), idioma: valor.substring(separador + 1));
  }

  static VelocidadVoz _leerVelocidad(SharedPreferences prefs) {
    final valor = prefs.get(_kVelocidadVoz);
    return (valor is String ? VelocidadVoz.values.asNameMap()[valor] : null) ?? VelocidadVoz.normal;
  }
```

- [ ] **Step 11: Ver que pasan**

Run: `flutter test test/services/preferences_service_test.dart test/logic/voces_telefono_test.dart test/services/motor_voz_test.dart`
Expected: PASS.

- [ ] **Step 12: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Comprobar por bytes (Git Bash) que ningún archivo nuevo o tocado tiene espacios duros invisibles:

```bash
grep -c -F "$(printf '\xc2\xa0')" lib/models/voz.dart lib/logic/voces_telefono.dart lib/services/motor_voz.dart lib/services/pantalla_encendida.dart lib/services/servicios_dispositivo.dart lib/services/preferences_service.dart test/support/servicios_falsos.dart test/logic/voces_telefono_test.dart test/services/motor_voz_test.dart test/services/preferences_service_test.dart
```

Expected: `0` en todos.

- [ ] **Step 13: Commit**

```bash
git add lib/models/voz.dart lib/logic/voces_telefono.dart lib/services/motor_voz.dart lib/services/pantalla_encendida.dart lib/services/servicios_dispositivo.dart lib/services/preferences_service.dart test/support/servicios_falsos.dart test/logic/voces_telefono_test.dart test/services/motor_voz_test.dart test/services/preferences_service_test.dart
git commit -m "feat: voces del teléfono, motor de voz, pantalla encendida y preferencias de voz" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task V2b: El controlador `RezoConVoz`

**Files:**
- Create: `lib/services/rezo_con_voz.dart`
- Test: `test/services/rezo_con_voz_test.dart`

**Interfaces:**
- Consumes: `textoParaVoz`, `esAnuncio`, `fragmentosParaVoz` (V1); `MotorVoz`, `ResultadoVoz`, `PantallaEncendida`, `VelocidadVoz`, `PreferencesService.voz`, `.velocidadVoz`, `.cambiarVelocidadVoz` (V2a); `RosarioSession` (`enInicio`, `indice`, `esUltimo`, `pasoActual`, `tipoMisterio`, `siguiente()`, y que avisa a sus oyentes en cada cambio de paso); `MotorVozFalso` y `PantallaFalsa` (V2a).
- Produces (para la V3):
  - `enum EstadoVoz { apagada, rezando, enPausa }`
  - `enum InicioVoz { empezo, sinVozEnEspanol }`
  - `class RezoConVoz extends ChangeNotifier` con el constructor `RezoConVoz({required RosarioSession sesion, required MotorVoz motor, required PantallaEncendida pantalla, required PreferencesService preferencias, Future<void> Function(Duration duracion)? esperar})`; `EstadoVoz get estado`, `bool get activa`, `VelocidadVoz get velocidad`, `Stream<void> get fallos`; `Future<InicioVoz> empezar()`, `Future<void> pausar()`, `Future<void> reanudar()`, `Future<void> detener()`, `Future<void> cambiarVelocidad(VelocidadVoz nueva)`, `@visibleForTesting void alCambiarCicloDeVida(AppLifecycleState estado)`; `static const silencioEntreOraciones` (1 s) y `silencioTrasAnuncio` (3 s).

- [ ] **Step 1: Escribir las pruebas**

Crear `test/services/rezo_con_voz_test.dart`:

```dart
import 'dart:async';

import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/preferences_service.dart';
import 'package:app_resar_rosario/services/rezo_con_voz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/servicios_falsos.dart';

/// Un rosario corto de 6 pasos: la Señal de la Cruz y un misterio glorioso con dos Ave Marías.
final Rosario _corto = Rosario(
  id: 'corto',
  nombre: 'Corto',
  tipo: TipoRosario.propio,
  partes: [
    ParteLibre(
      id: 'inicio',
      nombre: 'Inicio',
      elementos: [ElementoParte(id: 'e1', oracionId: idDeApp('inicio'))],
      misterios: const SinMisterios(),
    ),
    BloqueMisterios(id: 'misterios', anuncio: const AnuncioGrupo(TipoMisterio.gloriosos), cantidad: 1, avesMarias: 2),
  ],
);

const String _anuncio = 'Primer misterio glorioso. La Resurrección del Hijo de Dios.';

List<String> _lineas(String tipo) => oracionesDeLaApp[idDeApp(tipo)]!.texto.split('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final senal = oracionesDeLaApp[idDeApp('inicio')]!.texto;
  late MotorVozFalso motor;
  late PantallaFalsa pantalla;
  late PreferencesService preferencias;
  late RosarioSession sesion;
  late List<Duration> esperas;
  late RezoConVoz voz;

  RezoConVoz crear({Future<void> Function(Duration duracion)? esperar}) => RezoConVoz(
        sesion: sesion,
        motor: motor,
        pantalla: pantalla,
        preferencias: preferencias,
        esperar: esperar ?? ((duracion) async => esperas.add(duracion)),
      );

  setUp(() async {
    motor = MotorVozFalso();
    pantalla = PantallaFalsa();
    preferencias = await preferenciasDePrueba();
    sesion = RosarioSession(reloj: () => lunes)..comenzar(rosario: _corto);
    esperas = [];
    voz = crear();
  });

  tearDown(() => voz.dispose());

  test('reza el rosario completo en orden, con 1 s entre oraciones y 3 s tras el anuncio', () async {
    motor.hablaSola = true;
    expect(await voz.empezar(), InicioVoz.empezo);
    await pumpEventQueue();
    expect(motor.dichos, [
      ..._lineas('inicio'),
      _anuncio,
      ..._lineas('padrenuestro'),
      ..._lineas('avemaria'),
      ..._lineas('avemaria'),
      ..._lineas('gloria'),
    ]);
    expect(esperas, const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 1),
      Duration(seconds: 1),
      Duration(seconds: 1),
    ]);
    expect(sesion.indice, 5, reason: 'después del último paso la pantalla se queda en ese paso');
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
  });

  test('empieza en el paso donde está la persona y mantiene la pantalla encendida', () async {
    sesion.siguiente(); // el anuncio
    await voz.empezar();
    await pumpEventQueue();
    expect(motor.dichos, [_anuncio]);
    expect(voz.estado, EstadoVoz.rezando);
    expect(pantalla.encendida, isTrue);
  });

  test('cuando termina la oración pasa sola al paso siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.terminar();
    await pumpEventQueue();
    expect(sesion.indice, 1);
    expect(motor.dichos.last, _anuncio);
  });

  test('usa la voz y la velocidad guardadas', () async {
    final femenina = motor.voces[1];
    preferencias
      ..elegirVoz(femenina)
      ..cambiarVelocidadVoz(VelocidadVoz.rapida);
    await voz.empezar();
    expect(motor.usadas.last, femenina);
    expect(motor.velocidades.last, VelocidadVoz.rapida);
  });

  test('si la voz guardada ya no está en el teléfono, reza con la del teléfono', () async {
    preferencias.elegirVoz(const VozDisponible(nombre: 'ya-no-existe', idioma: 'es-AR'));
    await voz.empezar();
    expect(motor.usadas.last, isNull);
    expect(voz.estado, EstadoVoz.rezando);
  });

  test('sin voz en español no empieza', () async {
    motor.voces = const [];
    expect(await voz.empezar(), InicioVoz.sinVozEnEspanol);
    await pumpEventQueue();
    expect(motor.dichos, isEmpty);
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
  });

  test('dos toques seguidos en la bocina empiezan una sola vez', () async {
    await Future.wait([voz.empezar(), voz.empezar()]);
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
  });

  test('pausar calla y suelta la pantalla; reanudar repite el paso desde el principio', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    expect(voz.estado, EstadoVoz.enPausa);
    expect(pantalla.encendida, isFalse);
    expect(motor.hablando, isFalse);
    await voz.reanudar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.rezando);
    expect(pantalla.encendida, isTrue);
    expect(motor.dichos, [senal, senal]);
  });

  test('detener apaga la voz y la persona sigue sin ella', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.detener();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
  });

  test('Continuar y Paso anterior cortan lo que se dice y la voz sigue desde el nuevo paso', () async {
    await voz.empezar();
    await pumpEventQueue();
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
    expect(motor.detenciones, greaterThan(0));
    sesion.anterior();
    await pumpEventQueue();
    expect(motor.dichos.last, senal);
    expect(voz.estado, EstadoVoz.rezando);
  });

  test('en pausa, saltar mueve el paso y sigue en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    sesion.siguiente();
    await pumpEventQueue();
    expect(motor.dichos, [senal]);
    expect(voz.estado, EstadoVoz.enPausa);
    await voz.reanudar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
  });

  test('si la persona salta durante el silencio, la voz no se salta otro paso', () async {
    final silencio = Completer<void>();
    final otra = crear(esperar: (_) => silencio.future);
    addTearDown(otra.dispose);
    await otra.empezar();
    await pumpEventQueue();
    motor.terminar(); // acaba la Señal de la Cruz y empieza el silencio de 1 s
    await pumpEventQueue();
    sesion.siguiente(); // la persona toca Continuar durante el silencio
    await pumpEventQueue();
    silencio.complete();
    await pumpEventQueue();
    expect(sesion.indice, 1);
    expect(motor.dichos.last, _anuncio);
  });

  test('salir del rosario detiene la voz', () async {
    await voz.empezar();
    await pumpEventQueue();
    sesion.reiniciar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
    expect(motor.hablando, isFalse);
  });

  test('si la app deja de verse, la voz queda en pausa; al volver sigue en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    voz.alCambiarCicloDeVida(AppLifecycleState.inactive);
    expect(voz.estado, EstadoVoz.rezando, reason: 'bajar la cortina de notificaciones no pausa');
    voz.alCambiarCicloDeVida(AppLifecycleState.hidden);
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.enPausa);
    expect(pantalla.encendida, isFalse);
    voz.alCambiarCicloDeVida(AppLifecycleState.resumed);
    expect(voz.estado, EstadoVoz.enPausa);
  });

  test('si el teléfono calla la voz sin que se pida, queda en pausa', () async {
    await voz.empezar();
    await pumpEventQueue();
    motor.interrumpir();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.enPausa);
  });

  test('si el motor falla, la voz se detiene y avisa', () async {
    var avisos = 0;
    final suscripcion = voz.fallos.listen((_) => avisos++);
    addTearDown(suscripcion.cancel);
    await voz.empezar();
    await pumpEventQueue();
    motor.fallar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(pantalla.encendida, isFalse);
    expect(avisos, 1);
  });

  test('cambiar la velocidad la guarda y repite el paso con la nueva velocidad', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.cambiarVelocidad(VelocidadVoz.lenta);
    await pumpEventQueue();
    expect(preferencias.velocidadVoz, VelocidadVoz.lenta);
    expect(voz.velocidad, VelocidadVoz.lenta);
    expect(motor.velocidades.last, VelocidadVoz.lenta);
    expect(motor.dichos, [senal, senal]);
  });

  test('en pausa, cambiar la velocidad la guarda sin hablar', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    await voz.cambiarVelocidad(VelocidadVoz.rapida);
    await pumpEventQueue();
    expect(preferencias.velocidadVoz, VelocidadVoz.rapida);
    expect(motor.dichos, [senal]);
    expect(voz.estado, EstadoVoz.enPausa);
  });
}
```

- [ ] **Step 2: Ver que fallan**

Run: `flutter test test/services/rezo_con_voz_test.dart`
Expected: FAIL al compilar (`rezo_con_voz.dart` no existe).

- [ ] **Step 3: Escribir el controlador**

Crear `lib/services/rezo_con_voz.dart`:

```dart
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../logic/lectura_voz.dart';
import '../logic/rosario_session.dart';
import '../models/voz.dart';
import 'motor_voz.dart';
import 'pantalla_encendida.dart';
import 'preferences_service.dart';

/// Lo que hace la voz en el rezo.
enum EstadoVoz { apagada, rezando, enPausa }

/// Lo que pasó al tocar la bocina.
enum InicioVoz { empezo, sinVozEnEspanol }

/// Reza en voz alta el rosario de [RosarioSession]: dice el paso actual, guarda un silencio y pasa al siguiente.
///
/// Escucha a la sesión: si la persona cambia de paso, corta y sigue desde el nuevo; si sale del rosario, se detiene.
/// Si la app deja de verse, queda en pausa.
class RezoConVoz extends ChangeNotifier {
  RezoConVoz({
    required RosarioSession sesion,
    required MotorVoz motor,
    required PantallaEncendida pantalla,
    required PreferencesService preferencias,
    Future<void> Function(Duration duracion)? esperar,
  })  : _sesion = sesion,
        _motor = motor,
        _pantalla = pantalla,
        _preferencias = preferencias,
        _esperar = esperar ?? ((duracion) => Future<void>.delayed(duracion)) {
    _sesion.addListener(_alCambiarSesion);
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }

  /// Silencio entre una oración y la siguiente.
  static const Duration silencioEntreOraciones = Duration(seconds: 1);

  /// Silencio después del anuncio de un misterio, para meditar.
  static const Duration silencioTrasAnuncio = Duration(seconds: 3);

  final RosarioSession _sesion;
  final MotorVoz _motor;
  final PantallaEncendida _pantalla;
  final PreferencesService _preferencias;
  final Future<void> Function(Duration duracion) _esperar;
  late final AppLifecycleListener _ciclo;
  final StreamController<void> _fallos = StreamController<void>.broadcast();

  EstadoVoz _estado = EstadoVoz.apagada;

  /// Sube cada vez que la voz deja lo que hacía (pausa, salto, fin): una vuelta vieja del ciclo ve que su turno ya
  /// pasó y termina sin tocar nada.
  int _turno = 0;

  /// El paso que la voz conoce. Si la sesión pasa a otro sin que la voz avance, fue la persona.
  int _indiceVisto = -1;
  bool _avanzandoSola = false;

  /// Mientras se preparan la voz y la velocidad, otro toque en la bocina no hace nada.
  bool _preparando = false;

  EstadoVoz get estado => _estado;
  bool get activa => _estado != EstadoVoz.apagada;
  VelocidadVoz get velocidad => _preferencias.velocidadVoz;

  /// Avisa cada vez que el motor de voz falla mientras reza.
  Stream<void> get fallos => _fallos.stream;

  /// La bocina: empieza a rezar desde el paso actual con la voz y la velocidad guardadas.
  Future<InicioVoz> empezar() async {
    if (activa || _preparando || _sesion.enInicio) return InicioVoz.empezo;
    _preparando = true;
    try {
      final voces = await _motor.vocesEnEspanol();
      if (voces.isEmpty) return InicioVoz.sinVozEnEspanol;
      // Una voz guardada que ya no está en el teléfono no falla: se usa la del teléfono.
      final guardada = _preferencias.voz;
      await _motor.usarVoz(voces.where((v) => v.clave == guardada).firstOrNull);
      await _motor.fijarVelocidad(velocidad);
    } finally {
      _preparando = false;
    }
    if (activa || _sesion.enInicio) return InicioVoz.empezo;
    _estado = EstadoVoz.rezando;
    notifyListeners();
    _arrancar();
    return InicioVoz.empezo;
  }

  Future<void> pausar() async {
    if (_estado != EstadoVoz.rezando) return;
    _estado = EstadoVoz.enPausa;
    _turno++;
    notifyListeners();
    await _callar();
  }

  /// Sigue desde el principio del paso actual.
  Future<void> reanudar() async {
    if (_estado != EstadoVoz.enPausa || _sesion.enInicio) return;
    _estado = EstadoVoz.rezando;
    notifyListeners();
    _arrancar();
  }

  Future<void> detener() async {
    if (_estado == EstadoVoz.apagada) return;
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    await _callar();
  }

  /// Guarda la velocidad. Si la voz está rezando, el paso actual vuelve a empezar para que se oiga el cambio.
  Future<void> cambiarVelocidad(VelocidadVoz nueva) async {
    if (nueva == velocidad) return;
    _preferencias.cambiarVelocidadVoz(nueva);
    notifyListeners();
    await _motor.fijarVelocidad(nueva);
    if (_estado != EstadoVoz.rezando) return;
    _turno++;
    await _motor.detener();
    if (_estado == EstadoVoz.rezando) _arrancar();
  }

  /// La app dejó de verse (otra app, la pantalla bloqueada, una llamada): la voz queda en pausa. `inactive` no
  /// cuenta: bajar la cortina de notificaciones no pausa.
  @visibleForTesting
  void alCambiarCicloDeVida(AppLifecycleState estado) {
    if (estado == AppLifecycleState.hidden || estado == AppLifecycleState.paused || estado == AppLifecycleState.detached) {
      unawaited(pausar());
    }
  }

  void _arrancar() {
    final turno = ++_turno;
    _indiceVisto = _sesion.indice;
    unawaited(_pantalla.mantener());
    unawaited(_rezar(turno));
  }

  Future<void> _callar() async {
    await _motor.detener();
    await _pantalla.soltar();
  }

  bool _vigente(int turno) => turno == _turno && _estado == EstadoVoz.rezando && !_sesion.enInicio;

  /// Dice el paso, guarda el silencio y avanza, hasta que se acaba el rosario o cambia el turno.
  Future<void> _rezar(int turno) async {
    while (_vigente(turno)) {
      final paso = _sesion.pasoActual;
      for (final fragmento in fragmentosParaVoz(textoParaVoz(paso, _sesion.tipoMisterio))) {
        final resultado = await _motor.hablar(fragmento);
        if (!_vigente(turno)) return;
        if (resultado == ResultadoVoz.fallo) return _fallar();
        // El teléfono la calló sin que la app lo pidiera: queda en pausa y la persona decide.
        if (resultado == ResultadoVoz.detenida) return pausar();
      }
      // Después del último paso la voz calla y la pantalla se queda ahí: la persona toca "Terminar Rosario".
      if (_sesion.esUltimo) return _terminar();
      await _esperar(esAnuncio(paso) ? silencioTrasAnuncio : silencioEntreOraciones);
      if (!_vigente(turno)) return;
      _avanzandoSola = true;
      try {
        _sesion.siguiente();
      } finally {
        _avanzandoSola = false;
      }
    }
  }

  Future<void> _terminar() async {
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    await _pantalla.soltar();
  }

  Future<void> _fallar() async {
    _estado = EstadoVoz.apagada;
    _turno++;
    notifyListeners();
    _fallos.add(null);
    await _callar();
  }

  void _alCambiarSesion() {
    if (_estado == EstadoVoz.apagada) return;
    if (_sesion.enInicio) {
      unawaited(detener());
      return;
    }
    if (_sesion.indice == _indiceVisto) return;
    _indiceVisto = _sesion.indice;
    if (_avanzandoSola) return;
    // La persona cambió de paso: se corta lo que se decía; si no está en pausa, sigue desde el nuevo paso.
    _turno++;
    unawaited(_motor.detener());
    if (_estado == EstadoVoz.rezando) unawaited(_rezar(_turno));
  }

  @override
  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    _ciclo.dispose();
    _turno++;
    if (activa) {
      _estado = EstadoVoz.apagada;
      unawaited(_callar());
    }
    unawaited(_fallos.close());
    super.dispose();
  }
}
```

- [ ] **Step 4: Ver que pasan**

Run: `flutter test test/services/rezo_con_voz_test.dart`
Expected: PASS.

- [ ] **Step 5: Cierre de la tarea**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Comprobar por bytes (Git Bash): `grep -c -F "$(printf '\xc2\xa0')" lib/services/rezo_con_voz.dart test/services/rezo_con_voz_test.dart` debe dar `0` en ambos.

- [ ] **Step 6: Commit**

```bash
git add lib/services/rezo_con_voz.dart test/services/rezo_con_voz_test.dart
git commit -m "feat: RezoConVoz reza en voz alta, pausa, salta y se detiene" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
