# Ronda 3c — Parte 1: modelo, archivo y rosarios incluidos (C1–C3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Índice y reglas:** `docs/superpowers/plans/2026-11-20-ronda-3c.md` (Global Constraints y las 17 reglas aprendidas valen para cada tarea). **Spec:** `docs/superpowers/specs/2026-11-20-ronda-3c-design.md`.

---

### Task C1: Conjunto de misterios de 1 a 20 en el modelo, el motor y la edición

**Files:**
- Modify: `lib/models/oracion.dart` (`LimitesBiblioteca`)
- Modify: `lib/models/rosario.dart` (`FuenteMisterios`, `MisteriosDelDia`, `GrupoMisterios`, `AnuncioMisterios` y sus 4 variantes, `BloqueMisterios`)
- Modify: `lib/logic/rosario_session.dart` (`expandirBloque`, `construirPasos`)
- Modify: `lib/logic/edicion_rosario.dart` (funciones nuevas y `_resumenBloque`)
- Modify: `lib/services/biblioteca_service.dart` (`copiarParte`)
- Modify: `lib/screens/editor_parte_libre_screen.dart` (`_descripcionMisterios`)
- Test: `test/models/rosario_test.dart`, `test/logic/motor_rosario_test.dart`, `test/logic/edicion_rosario_test.dart`, `test/services/biblioteca_service_test.dart`

**Interfaces:**
- Consumes: el modelo de 3b (`BloqueMisterios`, `AnuncioMisterios`, `FuenteMisterios`), `misteriosPorTipo` (`lib/data/oraciones.dart`).
- Produces:
  - `LimitesBiblioteca.misterios` = 20.
  - `MisteriosDelDia({int vueltas = misteriosPorGrupo})`, `GrupoMisterios(TipoMisterio tipo, {int vueltas = misteriosPorGrupo})`.
  - `AnuncioMisterios.fuente(int cantidad) → FuenteMisterios` (reemplaza al getter `fuente`) y `AnuncioMisterios.maximo → int`.
  - `AnuncioMeditaciones(List<String> textos)` con 1 a 20 textos.
  - `BloqueMisterios({required String id, AnuncioMisterios anuncio, int cantidad = 5, int avesMarias = 10, List<String> jaculatorias = const [], String? nombrePropio})` con los campos `cantidad` y `nombrePropio`; `copyWith({AnuncioMisterios? anuncio, int? cantidad, int? avesMarias, List<String>? jaculatorias, String? nombrePropio})`. JSON: `"cantidad"` siempre, `"nombre"` solo si hay nombre propio.
  - En `lib/logic/edicion_rosario.dart`: `bool puedeAgregarMisterio(BloqueMisterios b)`, `BloqueMisterios agregarMisterio(BloqueMisterios b, {String meditacion = ''})`, `BloqueMisterios quitarMeditacion(BloqueMisterios b, int indice)`, `BloqueMisterios cambiarCantidad(BloqueMisterios b, int cantidad)`, `List<String> nombresMisterios(BloqueMisterios b, TipoMisterio delDia)`.

- [ ] **Step 1: Escribir las pruebas del modelo**

En `test/models/rosario_test.dart`:

1. Reemplazar la prueba completa `'cada anuncio dice qué medita el motor en las 5 vueltas'` por:

```dart
  test('cada anuncio entrega la fuente con la cantidad de misterios', () {
    expect(const SinAnuncio().fuente(7).vueltas, 7);
    expect(const SinAnuncio().fuente(7).anuncia, isFalse);
    expect(const AnuncioDelDia().fuente(3), isA<MisteriosDelDia>());
    expect(const AnuncioDelDia().fuente(3).vueltas, 3);
    final grupo = const AnuncioGrupo(TipoMisterio.dolorosos).fuente(2) as GrupoMisterios;
    expect(grupo.tipo, TipoMisterio.dolorosos);
    expect(grupo.vueltas, 2);
    expect((AnuncioMeditaciones(const ['1', '2', '3']).fuente(3) as MeditacionesPropias).textos, hasLength(3));
  });

  test('cada anuncio tiene su máximo de misterios', () {
    expect(LimitesBiblioteca.misterios, 20);
    expect(const SinAnuncio().maximo, 20);
    expect(const AnuncioDelDia().maximo, 5);
    expect(const AnuncioGrupo(TipoMisterio.gozosos).maximo, 5);
    expect(AnuncioMeditaciones(const ['1']).maximo, 20);
  });
```

2. Reemplazar la prueba completa `'las meditaciones de un bloque son exactamente 5'` por:

```dart
  test('las meditaciones de un conjunto son de 1 a 20', () {
    expect(() => AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': <String>[]}), throwsFormatException);
    expect(
      () => AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': [for (var i = 0; i < 21; i++) '$i']}),
      throwsFormatException,
    );
    final siete = AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': ['1', '2', '3', '4', '5', '6', '7']});
    expect((siete as AnuncioMeditaciones).textos, hasLength(7));
  });
```

3. Agregar al final de `main()`:

```dart
  test('la cantidad de un conjunto respeta el máximo de su anuncio', () {
    expect(BloqueMisterios(id: 'b').cantidad, 5);
    expect(BloqueMisterios(id: 'b', cantidad: 7).cantidad, 7);
    expect(BloqueMisterios(id: 'b', cantidad: 0).cantidad, 1);
    expect(BloqueMisterios(id: 'b', cantidad: 99).cantidad, 20);
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 7).cantidad, 5);
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.gloriosos), cantidad: 2).cantidad, 2);
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2', '3']), cantidad: 9).cantidad, 3);
  });

  test('al cambiar a los del día, la cantidad baja a 5', () {
    expect(BloqueMisterios(id: 'b', cantidad: 7).copyWith(anuncio: const AnuncioDelDia()).cantidad, 5);
  });

  test('el nombre propio solo vale con mis meditaciones', () {
    final dolores = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1']), nombrePropio: '  Los siete dolores ');
    expect(dolores.nombrePropio, 'Los siete dolores');
    expect(dolores.nombre, 'Los siete dolores');
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1']), nombrePropio: '  ').nombre, 'Mis meditaciones');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), nombrePropio: 'Otro').nombre, 'Misterios del día');
    expect(dolores.copyWith(anuncio: const SinAnuncio()).nombrePropio, isNull);
    expect(dolores.copyWith(nombrePropio: '').nombrePropio, isNull);
  });

  test('un conjunto guarda su cantidad y su nombre', () {
    final original = BloqueMisterios(
      id: 'b',
      anuncio: AnuncioMeditaciones(const ['1', '2', '3', '4', '5', '6', '7']),
      avesMarias: 7,
      nombrePropio: 'Los siete dolores',
    );
    final copia = ParteRosario.fromJson(original.toJson()) as BloqueMisterios;
    expect(copia.cantidad, 7);
    expect(copia.nombre, 'Los siete dolores');
    expect(copia.toJson(), original.toJson());
    expect((ParteRosario.fromJson(BloqueMisterios(id: 'c', cantidad: 3).toJson()) as BloqueMisterios).cantidad, 3);
    expect(BloqueMisterios(id: 'c').toJson().containsKey('nombre'), isFalse);
  });

  test('un conjunto de la versión 2, sin cantidad, tiene 5 misterios', () {
    final json = BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()).toJson()..remove('cantidad');
    expect((ParteRosario.fromJson(json) as BloqueMisterios).cantidad, 5);
  });

  test('los misterios del día o de un grupo guardan cuántos se rezan solo si no son 5', () {
    expect(const MisteriosDelDia().toJson(), {'fuente': 'del_dia'});
    expect(const MisteriosDelDia(vueltas: 3).toJson(), {'fuente': 'del_dia', 'vueltas': 3});
    expect(FuenteMisterios.fromJson(const MisteriosDelDia(vueltas: 3).toJson()).vueltas, 3);
    expect(FuenteMisterios.fromJson(const GrupoMisterios(TipoMisterio.luminosos, vueltas: 2).toJson()).vueltas, 2);
    expect(FuenteMisterios.fromJson({'fuente': 'grupo', 'grupo': 'gozosos', 'vueltas': 9}).vueltas, 5);
  });
```

- [ ] **Step 2: Escribir las pruebas del motor**

En `test/logic/motor_rosario_test.dart`, agregar el import `import 'package:app_resar_rosario/data/oraciones.dart';` y, al final de `main()`:

```dart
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
```

(`conPartes`, `libre` y `oraciones` ya existen al inicio del archivo; `SeccionRosario` viene de `prayer_models.dart`, que ya se importa.)

- [ ] **Step 3: Escribir las pruebas de la edición**

En `test/logic/edicion_rosario_test.dart`, agregar el import `import 'package:app_resar_rosario/data/oraciones.dart';` y, al final de `main()`:

```dart
  group('misterios de un conjunto', () {
    test('agregar un misterio sin anuncio o con un grupo de menos de 5', () {
      expect(agregarMisterio(BloqueMisterios(id: 'b')).cantidad, 6);
      expect(agregarMisterio(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 2)).cantidad, 3);
    });

    test('un grupo con 5 o un conjunto con 20 no crece', () {
      final delDia = BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia());
      expect(puedeAgregarMisterio(delDia), isFalse);
      expect(agregarMisterio(delDia), same(delDia));
      final veinte = BloqueMisterios(id: 'b', cantidad: 20);
      expect(puedeAgregarMisterio(veinte), isFalse);
      expect(agregarMisterio(veinte).cantidad, 20);
    });

    test('con meditaciones, agregar suma un texto y quitar deja al menos uno', () {
      var b = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['Uno']));
      b = agregarMisterio(b, meditacion: '  Dos ');
      expect((b.anuncio as AnuncioMeditaciones).textos, ['Uno', 'Dos']);
      expect(b.cantidad, 2);
      b = quitarMeditacion(b, 0);
      expect((b.anuncio as AnuncioMeditaciones).textos, ['Dos']);
      expect(quitarMeditacion(b, 0), same(b));
    });

    test('cambiar la cantidad respeta los límites y no toca las meditaciones', () {
      expect(cambiarCantidad(BloqueMisterios(id: 'b'), 25).cantidad, 20);
      expect(cambiarCantidad(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()), 9).cantidad, 5);
      final meditaciones = BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2']));
      expect(cambiarCantidad(meditaciones, 5), same(meditaciones));
    });

    test('los nombres de los misterios según su anuncio', () {
      expect(nombresMisterios(BloqueMisterios(id: 'b', cantidad: 2), TipoMisterio.gozosos), ['Misterio 1', 'Misterio 2']);
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia(), cantidad: 2), TipoMisterio.luminosos),
        misteriosPorTipo[TipoMisterio.luminosos]!.take(2),
      );
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.dolorosos)), TipoMisterio.gozosos),
        misteriosPorTipo[TipoMisterio.dolorosos],
      );
      expect(
        nombresMisterios(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['A', 'B'])), TipoMisterio.gozosos),
        ['A', 'B'],
      );
    });

    test('el resumen dice cuántos misterios tiene', () {
      expect(resumenParte(BloqueMisterios(id: 'b', cantidad: 7), oracionesDeLaApp), startsWith('7 misterios · '));
      expect(resumenParte(BloqueMisterios(id: 'b', cantidad: 1), oracionesDeLaApp), startsWith('1 misterio · '));
    });
  });
```

En `test/services/biblioteca_service_test.dart`, agregar al final de `main()`:

```dart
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
```

- [ ] **Step 4: Ver que fallan**

Run: `flutter test test/models/rosario_test.dart test/logic/motor_rosario_test.dart test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart`
Expected: FAIL de compilación (`fuente` no es un método, `maximo`, `cantidad`, `nombrePropio`, `vueltas` en `MisteriosDelDia`, `agregarMisterio`… no existen).

- [ ] **Step 5: Límite de misterios**

En `lib/models/oracion.dart`, dentro de `LimitesBiblioteca`, después de `static const int vueltas = 20;`, agregar:

```dart
  static const int misterios = 20;
```

- [ ] **Step 6: Fuentes con vueltas**

En `lib/models/rosario.dart`:

1. En `FuenteMisterios.fromJson`, reemplazar las dos líneas de `'del_dia'` y `'grupo'` por:

```dart
        'del_dia' => MisteriosDelDia(vueltas: _vueltasDeGrupo(json)),
        'grupo' => GrupoMisterios(TipoMisterio.values.byName(json['grupo'] as String), vueltas: _vueltasDeGrupo(json)),
```

y agregar, justo antes de `class SinMisterios`, la función:

```dart
/// Cuántos misterios de un grupo se rezan: de 1 a 5; un archivo sin el dato reza los 5.
int _vueltasDeGrupo(Map<String, dynamic> json) =>
    ((json['vueltas'] as int?) ?? misteriosPorGrupo).clamp(1, misteriosPorGrupo);
```

2. Reemplazar las clases `MisteriosDelDia` y `GrupoMisterios` completas por:

```dart
class MisteriosDelDia extends FuenteMisterios {
  const MisteriosDelDia({this.vueltas = misteriosPorGrupo});

  /// Se rezan los primeros [vueltas] misterios del grupo del día, de 1 a 5.
  @override
  final int vueltas;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'del_dia', if (vueltas != misteriosPorGrupo) 'vueltas': vueltas};
}

class GrupoMisterios extends FuenteMisterios {
  const GrupoMisterios(this.tipo, {this.vueltas = misteriosPorGrupo});

  final TipoMisterio tipo;

  /// Se rezan los primeros [vueltas] misterios del grupo, de 1 a 5.
  @override
  final int vueltas;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'grupo', 'grupo': tipo.name, if (vueltas != misteriosPorGrupo) 'vueltas': vueltas};
}
```

- [ ] **Step 7: Anuncios con cantidad y máximo**

En `lib/models/rosario.dart`, en `sealed class AnuncioMisterios`, reemplazar:

```dart
  /// Lo que el motor medita en cada una de las 5 vueltas del bloque.
  FuenteMisterios get fuente;
```

por:

```dart
  /// Lo que el motor medita en cada una de las [cantidad] vueltas del conjunto.
  FuenteMisterios fuente(int cantidad);

  /// Cuántos misterios admite: un grupo tiene 5; sin anuncio o con meditaciones, hasta 20.
  int get maximo => LimitesBiblioteca.misterios;
```

Y en cada variante, reemplazar su `fuente`:

- `SinAnuncio`: `FuenteMisterios fuente(int cantidad) => SinMisterios(vueltas: cantidad);`
- `AnuncioDelDia`: `FuenteMisterios fuente(int cantidad) => MisteriosDelDia(vueltas: cantidad);` y agregar `@override int get maximo => misteriosPorGrupo;`
- `AnuncioGrupo`: `FuenteMisterios fuente(int cantidad) => GrupoMisterios(tipo, vueltas: cantidad);` y agregar `@override int get maximo => misteriosPorGrupo;`
- `AnuncioMeditaciones`: `FuenteMisterios fuente(int cantidad) => MeditacionesPropias(textos);`

(cada uno con `@override` en su línea anterior, como hoy).

Reemplazar el constructor, el comentario y `fromJson` de `AnuncioMeditaciones` por:

```dart
/// Una meditación escrita por el usuario para cada misterio del conjunto, de 1 a 20.
class AnuncioMeditaciones extends AnuncioMisterios {
  AnuncioMeditaciones(List<String> textos)
      : assert(textos.isNotEmpty && textos.length <= LimitesBiblioteca.misterios, 'Un conjunto tiene de 1 a 20 meditaciones'),
        textos = List<String>.unmodifiable(textos);

  factory AnuncioMeditaciones.fromJson(Map<String, dynamic> json) {
    final textos = [for (final t in json['textos'] as List) t as String];
    if (textos.isEmpty || textos.length > LimitesBiblioteca.misterios) {
      throw FormatException('Un conjunto necesita de 1 a ${LimitesBiblioteca.misterios} meditaciones y tiene ${textos.length}');
    }
    return AnuncioMeditaciones(textos);
  }
```

(el resto de la clase —`textos`, `nombre`, `toJson`— no cambia).

- [ ] **Step 8: Conjunto con cantidad y nombre propio**

En `lib/models/rosario.dart`, reemplazar la clase `BloqueMisterios` completa (desde su comentario `/// Cinco misterios.` hasta su `}` final) por:

```dart
/// Un conjunto de misterios. Cada uno se reza así: el anuncio (si hay), un Padre Nuestro, las Ave Marías, el Gloria y
/// las jaculatorias. Las Ave Marías y las jaculatorias son las mismas en todos.
class BloqueMisterios extends ParteRosario {
  BloqueMisterios({
    required this.id,
    this.anuncio = const SinAnuncio(),
    int cantidad = misteriosPorGrupo,
    this.avesMarias = avesMariasPorOmision,
    List<String> jaculatorias = const [],
    String? nombrePropio,
  })  : cantidad = switch (anuncio) {
          AnuncioMeditaciones(:final textos) => textos.length,
          _ => cantidad.clamp(1, anuncio.maximo),
        },
        nombrePropio = anuncio is AnuncioMeditaciones && (nombrePropio?.trim().isNotEmpty ?? false) ? nombrePropio!.trim() : null,
        jaculatorias = List<String>.unmodifiable(jaculatorias);

  /// Un archivo de la versión 2 no guardaba la cantidad: sus conjuntos tienen 5 misterios.
  factory BloqueMisterios.fromJson(Map<String, dynamic> json) => BloqueMisterios(
        id: json['id'] as String,
        anuncio: AnuncioMisterios.fromJson(json['anuncio'] as Map<String, dynamic>),
        cantidad: (json['cantidad'] as int?) ?? misteriosPorGrupo,
        avesMarias: (json['avesMarias'] as int).clamp(1, LimitesBiblioteca.avesMarias),
        jaculatorias: [for (final j in json['jaculatorias'] as List) j as String],
        nombrePropio: json['nombre'] as String?,
      );

  static const int avesMariasPorOmision = 10;

  @override
  final String id;

  final AnuncioMisterios anuncio;

  /// Cuántos misterios tiene: de 1 a 20, hasta 5 con un grupo; con meditaciones, una por misterio.
  final int cantidad;

  /// De 1 a 99.
  final int avesMarias;

  /// Identificadores de oraciones, en el orden en que se rezan después del Gloria.
  final List<String> jaculatorias;

  /// Solo con "Mis meditaciones" (por ejemplo, "Los siete dolores"). Sin él, el nombre sale del anuncio.
  final String? nombrePropio;

  @override
  String get nombre => nombrePropio ?? anuncio.nombre;

  @override
  Iterable<String> get oracionesElegidas => jaculatorias;

  /// Un [nombrePropio] vacío lo quita.
  BloqueMisterios copyWith({
    AnuncioMisterios? anuncio,
    int? cantidad,
    int? avesMarias,
    List<String>? jaculatorias,
    String? nombrePropio,
  }) =>
      BloqueMisterios(
        id: id,
        anuncio: anuncio ?? this.anuncio,
        cantidad: cantidad ?? this.cantidad,
        avesMarias: avesMarias ?? this.avesMarias,
        jaculatorias: jaculatorias ?? this.jaculatorias,
        nombrePropio: nombrePropio ?? this.nombrePropio,
      );

  @override
  Map<String, dynamic> toJson() => {
        'tipo': 'misterios',
        'id': id,
        'anuncio': anuncio.toJson(),
        'cantidad': cantidad,
        'avesMarias': avesMarias,
        'jaculatorias': jaculatorias,
        if (nombrePropio != null) 'nombre': nombrePropio,
      };
}
```

Cambiar también el comentario de `misteriosPorGrupo` (línea 7) a `/// Misterios que tiene cada grupo (gozosos, dolorosos, gloriosos y luminosos) y un conjunto nuevo.`

- [ ] **Step 9: El motor reza la cantidad y cuenta todo conjunto como misterios**

En `lib/logic/rosario_session.dart`:

1. Cambiar el comentario y la última línea de `expandirBloque`:

```dart
/// Un conjunto se reza como una parte libre con una vuelta por misterio: Padre Nuestro, las Ave Marías, el Gloria y
/// las jaculatorias.
```

y `misterios: bloque.anuncio.fuente,` por `misterios: bloque.anuncio.fuente(bloque.cantidad),`.

2. En `construirPasos`, reemplazar desde `// Cada bloque se reza como la parte libre que lo expresa; el resto del motor no cambia.` hasta la línea `final ultima = partes.lastIndexWhere((p) => p.misterios.vueltas > 1);` por:

```dart
  // Cada conjunto se reza como la parte libre que lo expresa; el resto del motor no cambia.
  final originales = (rosario ?? rosarioTradicional).partes;
  final partes = [
    for (final parte in originales)
      switch (parte) {
        ParteLibre() => parte,
        BloqueMisterios() => expandirBloque(parte),
      },
  ];
  final mapa = oraciones ?? oracionesDeLaApp;
  // Un conjunto es de misterios aunque tenga uno solo; una parte libre, si se repite.
  var primera = -1;
  var ultima = -1;
  for (var i = 0; i < partes.length; i++) {
    if (originales[i] is BloqueMisterios || partes[i].misterios.vueltas > 1) {
      if (primera < 0) primera = i;
      ultima = i;
    }
  }
```

(`seccionDe` y el resto no cambian.)

- [ ] **Step 10: Edición de los misterios de un conjunto**

En `lib/logic/edicion_rosario.dart`, agregar los imports `import '../data/oraciones.dart';` y `import '../models/prayer_models.dart';`, y después de `moverJaculatoria` agregar:

```dart
/// Si se puede agregar otro misterio sin cambiar el anuncio.
bool puedeAgregarMisterio(BloqueMisterios b) => b.cantidad < b.anuncio.maximo;

/// Un misterio más al final. Con meditaciones, [meditacion] es lo que se medita en él.
BloqueMisterios agregarMisterio(BloqueMisterios b, {String meditacion = ''}) {
  if (!puedeAgregarMisterio(b)) return b;
  return switch (b.anuncio) {
    AnuncioMeditaciones(:final textos) => b.copyWith(anuncio: AnuncioMeditaciones([...textos, meditacion.trim()])),
    _ => b.copyWith(cantidad: b.cantidad + 1),
  };
}

/// Quita la meditación [indice]; siempre queda al menos una.
BloqueMisterios quitarMeditacion(BloqueMisterios b, int indice) => switch (b.anuncio) {
      AnuncioMeditaciones(:final textos) when textos.length > 1 =>
        b.copyWith(anuncio: AnuncioMeditaciones([...textos]..removeAt(indice))),
      _ => b,
    };

/// Cuántos misterios tiene, dentro de lo que permite su anuncio. Con meditaciones no cambia: se agregan o se quitan
/// una por una.
BloqueMisterios cambiarCantidad(BloqueMisterios b, int cantidad) =>
    b.anuncio is AnuncioMeditaciones ? b : b.copyWith(cantidad: cantidad);

/// Lo que se ve de cada misterio en la tarjeta. [delDia] es el grupo que toca hoy.
List<String> nombresMisterios(BloqueMisterios b, TipoMisterio delDia) => switch (b.anuncio) {
      SinAnuncio() => [for (var i = 1; i <= b.cantidad; i++) 'Misterio $i'],
      AnuncioDelDia() => misteriosPorTipo[delDia]!.take(b.cantidad).toList(),
      AnuncioGrupo(:final tipo) => misteriosPorTipo[tipo]!.take(b.cantidad).toList(),
      AnuncioMeditaciones(:final textos) => textos,
    };
```

En `_resumenBloque`, reemplazar la línea `'$misteriosPorGrupo misterios',` por:

```dart
    b.cantidad == 1 ? '1 misterio' : '${b.cantidad} misterios',
```

y el comentario de `resumenParte` por `/// Lo que reza una parte, en palabras: "7 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: …".`

Si después de esto `misteriosPorGrupo` ya no se usa en el archivo, el analizador no avisa (viene de un import que sigue en uso); no hace falta tocar nada más.

- [ ] **Step 11: Copiar conserva la cantidad y el nombre**

En `lib/services/biblioteca_service.dart`, en `copiarParte`, reemplazar el caso `BloqueMisterios()` por:

```dart
        BloqueMisterios() => BloqueMisterios(
            id: nuevoId(),
            anuncio: parte.anuncio,
            cantidad: parte.cantidad,
            avesMarias: parte.avesMarias,
            jaculatorias: parte.jaculatorias,
            nombrePropio: parte.nombrePropio,
          ),
```

- [ ] **Step 12: Descripción de una parte vieja que anuncia**

En `lib/screens/editor_parte_libre_screen.dart`, en `_descripcionMisterios`, reemplazar las líneas de `MisteriosDelDia()` y `GrupoMisterios(:final tipo)` por:

```dart
      MisteriosDelDia(:final vueltas) => 'En cada una de sus $vueltas vueltas se anuncia el misterio del día.',
      GrupoMisterios(:final tipo, :final vueltas) =>
        'En cada una de sus $vueltas vueltas se anuncia un misterio ${tipo.singular.toLowerCase()}.',
```

- [ ] **Step 13: Buscar otros usos del getter `fuente`**

Run: `git grep -n "anuncio.fuente\b\|\.fuente\.vueltas\|\.fuente," -- lib test`
Expected: ningún resultado que use `fuente` como getter de un anuncio (los `paso.fuente` de `PasoRosario` son otra cosa y no cambian). Si aparece alguno, cambiarlo a `fuente(cantidad)` con la cantidad del conjunto.

- [ ] **Step 14: Ver que pasan**

Run: `flutter test test/models/rosario_test.dart test/logic/motor_rosario_test.dart test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart test/logic/pasos_tradicional_test.dart`
Expected: `All tests passed!` (la referencia de 93 pasos sigue intacta).

- [ ] **Step 15: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`.

```bash
git add lib/models/oracion.dart lib/models/rosario.dart lib/logic/rosario_session.dart lib/logic/edicion_rosario.dart lib/services/biblioteca_service.dart lib/screens/editor_parte_libre_screen.dart test/models/rosario_test.dart test/logic/motor_rosario_test.dart test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart
git commit -m "feat: conjuntos de 1 a 20 misterios en el modelo, el motor y la edición" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C2: Archivo versión 3 con la marca de rosarios incluidos

**Files:**
- Modify: `lib/services/almacen_rosarios.dart`
- Modify: `lib/services/biblioteca_service.dart` (`_incluidos`, `cargar`, `_persistir`)
- Test: `test/services/almacen_rosarios_test.dart`, `test/services/archivo_version_1_test.dart`, `test/services/biblioteca_service_test.dart`

**Interfaces:**
- Consumes: `BloqueMisterios.toJson`/`fromJson` con `"cantidad"` y `"nombre"` (C1).
- Produces: `DatosUsuario({List<Oracion> oraciones, List<Rosario> rosarios, int incluidos = 0, bool recuperado = false, bool legible = true})`. `AlmacenArchivo` escribe `"version": 3` y `"incluidos"`, y lee las versiones 1, 2 y 3. `BibliotecaService` conserva el `incluidos` que leyó al guardar (la C3 lo usa para agregar los rosarios).

- [ ] **Step 1: Escribir las pruebas**

En `test/services/almacen_rosarios_test.dart`:

1. En la prueba que hoy espera `expect(json['version'], 2);` (línea 59), cambiar el `2` por `3`.
2. En las dos pruebas que escriben un archivo con `'version': 3` para probar una versión desconocida (líneas 115 y 124), cambiar `'version': 3` por `'version': 4`.
3. Agregar al final de `main()`:

```dart
  test('escribe la versión 3 con la marca de los rosarios incluidos', () async {
    await almacen.guardar(const DatosUsuario(incluidos: 1));
    final json = jsonDecode(archivo('rosarios_usuario.json').readAsStringSync()) as Map<String, dynamic>;
    expect(json['version'], 3);
    expect(json['incluidos'], 1);
    expect((await AlmacenArchivo(carpeta).leer()).incluidos, 1);
  });

  test('un archivo de la versión 2 se lee sin marca y con conjuntos de 5 misterios', () async {
    archivo('rosarios_usuario.json').writeAsStringSync(jsonEncode({
      'version': 2,
      'oraciones': [],
      'rosarios': [
        {
          'id': 'r',
          'nombre': 'Mío',
          'tipo': 'propio',
          'partes': [
            {'tipo': 'misterios', 'id': 'b', 'anuncio': {'anuncio': 'del_dia'}, 'avesMarias': 10, 'jaculatorias': []},
          ],
        },
      ],
    }));
    final datos = await almacen.leer();
    expect(datos.incluidos, 0);
    expect(datos.recuperado, isFalse);
    expect(datos.legible, isTrue);
    expect((datos.rosarios.single.partes.single as BloqueMisterios).cantidad, 5);
  });

  test('si no se puede leer ni el archivo ni el respaldo, lo dice', () async {
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado');
    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.legible, isFalse);
  });

  test('el respaldo conserva la marca de los rosarios incluidos', () async {
    await almacen.guardar(const DatosUsuario(incluidos: 1));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], incluidos: 1));
    archivo('rosarios_usuario.json').writeAsStringSync('{dañado');
    final datos = await AlmacenArchivo(carpeta).leer();
    expect(datos.recuperado, isTrue);
    expect(datos.legible, isTrue);
    expect(datos.incluidos, 1);
  });
```

En `test/services/archivo_version_1_test.dart`, en la prueba `'el siguiente guardado escribe la versión 2 con el tipo de cada parte'`, cambiar su descripción a `'el siguiente guardado escribe la versión 3 con el tipo de cada parte'` y `expect(json['version'], 2);` por `expect(json['version'], 3);`. Nada más de ese archivo cambia.

En `test/services/biblioteca_service_test.dart`, agregar al final de `main()`:

```dart
  test('al guardar conserva la marca de los rosarios incluidos que leyó', () async {
    final conMarca = AlmacenEnMemoria(inicial: const DatosUsuario(incluidos: 7));
    final b = BibliotecaService(almacen: conMarca);
    await b.cargar();
    await b.guardarOracion(titulo: 'Por la paz', texto: 'Señor, danos tu paz.');
    expect(conMarca.datos.incluidos, 7);
  });
```

- [ ] **Step 2: Ver que fallan**

Run: `flutter test test/services/almacen_rosarios_test.dart test/services/archivo_version_1_test.dart test/services/biblioteca_service_test.dart`
Expected: FAIL (`incluidos` y `legible` no existen; se escribe la versión 2).

- [ ] **Step 3: Datos del usuario con marca y legibilidad**

En `lib/services/almacen_rosarios.dart`, reemplazar la clase `DatosUsuario` completa por:

```dart
/// Lo que crea el usuario. Lo protegido vive en el código y nunca se guarda.
@immutable
class DatosUsuario {
  const DatosUsuario({
    this.oraciones = const [],
    this.rosarios = const [],
    this.incluidos = 0,
    this.recuperado = false,
    this.legible = true,
  });

  final List<Oracion> oraciones;
  final List<Rosario> rosarios;

  /// Hasta qué versión de los rosarios incluidos ya se agregaron (0: ninguna).
  final int incluidos;

  /// El archivo estaba dañado y se usó el respaldo o se empezó de nuevo.
  final bool recuperado;

  /// `false` cuando no se pudo leer ni el archivo ni su respaldo: no hay datos en los que confiar.
  final bool legible;
}
```

- [ ] **Step 4: Versión 3**

En `AlmacenArchivo`:

1. Reemplazar las constantes de versión por:

```dart
  /// Versión que se escribe. En la 3 cada conjunto guarda cuántos misterios tiene y el archivo guarda la marca de
  /// los rosarios incluidos.
  static const int _version = 3;

  /// Las versiones 1 y 2 se siguen leyendo sin pérdida: en la 1 todas las partes eran libres y en la 2 los conjuntos
  /// tenían siempre 5 misterios.
  static const Set<int> _versionesQueSeLeen = {1, 2, _version};
```

2. En `_interpretar`, agregar `incluidos: (json['incluidos'] as int?) ?? 0,` después de la línea de `rosarios:`.
3. En `leer`, cambiar `return DatosUsuario(oraciones: datos.oraciones, rosarios: datos.rosarios, recuperado: true);` por:

```dart
      return DatosUsuario(oraciones: datos.oraciones, rosarios: datos.rosarios, incluidos: datos.incluidos, recuperado: true);
```

y `return const DatosUsuario(recuperado: true);` por `return const DatosUsuario(recuperado: true, legible: false);`.
4. En `guardar`, agregar `'incluidos': datos.incluidos,` después de `'version': _version,`.

- [ ] **Step 5: La biblioteca conserva la marca**

En `lib/services/biblioteca_service.dart`:

1. Después de `int _contador = 0;`, agregar:

```dart
  /// Hasta qué versión de los rosarios incluidos ya se agregaron.
  int _incluidos = 0;
```

2. En `cargar`, después de `_rosarios = datos.rosarios;`, agregar `_incluidos = datos.incluidos;`.
3. En `_persistir`, cambiar `final datos = DatosUsuario(oraciones: _oraciones, rosarios: _rosarios);` por `final datos = DatosUsuario(oraciones: _oraciones, rosarios: _rosarios, incluidos: _incluidos);`.

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/services/`
Expected: `All tests passed!`

- [ ] **Step 7: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`.

```bash
git add lib/services/almacen_rosarios.dart lib/services/biblioteca_service.dart test/services/almacen_rosarios_test.dart test/services/archivo_version_1_test.dart test/services/biblioteca_service_test.dart
git commit -m "feat: archivo versión 3 con la cantidad de misterios y la marca de rosarios incluidos" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task C3: Rosarios y oraciones incluidos, sin plantillas

**Files:**
- Create: `lib/data/rosarios_incluidos.dart`
- Delete: `lib/data/plantillas_rosario.dart`, `test/data/plantillas_rosario_test.dart`, `docs/plantillas-para-validar.md`
- Create: `docs/fuentes-oraciones.md`, `test/data/rosarios_incluidos_test.dart`
- Modify: `lib/models/rosario.dart` (`TipoRosario`, `Rosario.fromJson`, `esProtegido`, comentario de `ParteLibre.misterios`)
- Modify: `lib/services/biblioteca_service.dart`
- Modify: `lib/screens/mis_rosarios_screen.dart`
- Modify: `lib/logic/edicion_rosario.dart` y `lib/screens/editor_parte_libre_screen.dart` (solo comentarios)
- Modify: `test/support/almacen_en_memoria.dart`, `test/models/rosario_test.dart`, `test/services/biblioteca_service_test.dart`, `test/screens/mis_rosarios_screen_test.dart`, `test/screens/constructor_rosario_screen_test.dart`, `test/logic/edicion_rosario_test.dart`, `test/screens/editor_parte_libre_screen_test.dart`

**Interfaces:**
- Consumes: `DatosUsuario.incluidos` y `legible` (C2); `BloqueMisterios(cantidad, nombrePropio)` y `AnuncioMeditaciones` de 1 a 20 (C1); `rosarioTradicional` y `idDeApp` (`lib/data/rosario_tradicional.dart`).
- Produces:
  - `const int versionRosariosIncluidos = 1;`
  - `final Map<String, Oracion> oracionesIncluidas` (8 oraciones "De la app").
  - `List<Rosario> rosariosIncluidos(String Function() nuevoId)` (Divina Misericordia, Siete Dolores de María, Por los difuntos; propios, con ids nuevos).
  - `enum TipoRosario { tradicional, propio }`.
  - `BibliotecaService` sin `plantillas` ni el parámetro `mostrarSinValidar`; `cargar()` agrega los incluidos una sola vez.
  - `AlmacenEnMemoria()` empieza con `DatosUsuario(incluidos: versionRosariosIncluidos)`.
  - En Mis rosarios, la opción "A partir de un rosario existente" con el diálogo "A partir de".

**Textos de las oraciones incluidas (copiar exactamente; `\n` es salto de línea):**

| Id | Título | Texto |
|---|---|---|
| `app:credo` | Credo | `Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.\nCreo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los pecados, la resurrección de la carne y la vida eterna. Amén.` |
| `app:padre_eterno` | Padre Eterno | `Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.` |
| `app:dolorosa_pasion` | Por su dolorosa Pasión | `Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.` |
| `app:santo_dios` | Santo Dios | `Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.` |
| `app:virgen_dolorosa` | Virgen dolorosísima | `Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo.` |
| `app:oracion_dolores` | Oración de Nuestra Señora de los Dolores | `Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por Jesucristo nuestro Señor. Amén.` |
| `app:descanso_eterno` | Dales, Señor, el descanso eterno | `Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén.` |
| `app:descansen_en_paz` | Que las almas de los fieles difuntos | `Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.` |

- [ ] **Step 1: Escribir la prueba de los rosarios incluidos**

Crear `test/data/rosarios_incluidos_test.dart`:

```dart
import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var n = 0;
  String nuevoId() => 'x${n++}';
  final oraciones = {...oracionesDeLaApp, ...oracionesIncluidas};
  final rosarios = rosariosIncluidos(nuevoId);
  Rosario llamado(String nombre) => rosarios.firstWhere((r) => r.nombre == nombre);
  int pasos(String nombre) => construirPasos(rosario: llamado(nombre), oraciones: oraciones).length;

  test('son los tres rosarios acordados, propios y editables', () {
    expect(rosarios.map((r) => r.nombre), ['Divina Misericordia', 'Siete Dolores de María', 'Por los difuntos']);
    expect(rosarios.every((r) => r.tipo == TipoRosario.propio && !r.esProtegido), isTrue);
  });

  test('cada rosario tiene sus pasos exactos', () {
    expect(pasos('Divina Misericordia'), 62); // 4 + 5 × 11 + 3
    expect(pasos('Siete Dolores de María'), 77); // 2 + 7 × 10 + 5
    expect(pasos('Por los difuntos'), 84); // 3 + 5 × 14 + 11
  });

  test('todas sus oraciones existen', () {
    for (final r in rosarios) {
      for (final p in r.partes) {
        for (final id in p.oracionesElegidas) {
          expect(oraciones.containsKey(id), isTrue, reason: '${r.nombre}: $id');
        }
      }
    }
  });

  test('la Divina Misericordia: inicio, 5 decenas y Santo Dios 3 veces', () {
    final partes = llamado('Divina Misericordia').partes.cast<ParteLibre>();
    expect(partes.map((p) => p.nombre), ['Oraciones iniciales', 'Decenas', 'Oración final']);
    expect(partes[0].elementos.map((e) => e.oracionId), [idDeApp('inicio'), idDeApp('padrenuestro'), idDeApp('avemaria'), idDeApp('credo')]);
    expect((partes[1].misterios as SinMisterios).vueltas, 5);
    expect(partes[1].elementos.map((e) => (e.oracionId, e.veces)), [(idDeApp('padre_eterno'), 1), (idDeApp('dolorosa_pasion'), 10)]);
    expect(partes[2].elementos.single.veces, 3);
  });

  test('Siete Dolores: 7 meditaciones con 7 Ave Marías y el cierre completo', () {
    final partes = llamado('Siete Dolores de María').partes;
    final dolores = partes[1] as BloqueMisterios;
    expect(dolores.nombre, 'Los siete dolores');
    expect(dolores.cantidad, 7);
    expect(dolores.avesMarias, 7);
    expect((dolores.anuncio as AnuncioMeditaciones).textos, [
      'La profecía de Simeón',
      'La huida a Egipto',
      'El Niño perdido en el templo',
      'María encuentra a Jesús camino del Calvario',
      'La crucifixión y muerte de Jesús',
      'María recibe en sus brazos el cuerpo de Jesús',
      'La sepultura de Jesús',
    ]);
    expect(
      (partes[2] as ParteLibre).elementos.map((e) => (e.oracionId, e.veces)),
      [(idDeApp('avemaria'), 3), (idDeApp('virgen_dolorosa'), 1), (idDeApp('oracion_dolores'), 1)],
    );
  });

  test('Por los difuntos: los del día con la jaculatoria por los difuntos', () {
    final partes = llamado('Por los difuntos').partes;
    final misterios = partes[1] as BloqueMisterios;
    expect(misterios.anuncio, isA<AnuncioDelDia>());
    expect(misterios.cantidad, 5);
    expect(misterios.avesMarias, 10);
    expect(misterios.jaculatorias, [idDeApp('descanso_eterno')]);
    final finales = (partes[2] as ParteLibre).elementos.map((e) => e.oracionId).toList();
    expect(finales.last, idDeApp('descansen_en_paz'));
    expect(finales, hasLength(11));
  });

  test('cada llamada usa identificadores nuevos y sin repetir', () {
    List<String> ids(List<Rosario> rs) => [
          for (final r in rs) ...[
            r.id,
            for (final p in r.partes) ...[
              p.id,
              if (p is ParteLibre) ...p.elementos.map((e) => e.id),
            ],
          ],
        ];
    final primeros = ids(rosarios);
    final segundos = ids(rosariosIncluidos(nuevoId));
    expect(primeros.toSet(), hasLength(primeros.length));
    expect(primeros.toSet().intersection(segundos.toSet()), isEmpty);
  });

  test('las oraciones incluidas tienen el texto verificado', () {
    expect({for (final o in oracionesIncluidas.values) o.id: (o.titulo, o.texto)}, {
      idDeApp('credo'): (
        'Credo',
        'Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, '
            'nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, '
            'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, '
            'al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, '
            'Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.\n'
            'Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los '
            'pecados, la resurrección de la carne y la vida eterna. Amén.',
      ),
      idDeApp('padre_eterno'): (
        'Padre Eterno',
        'Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro '
            'Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.',
      ),
      idDeApp('dolorosa_pasion'): (
        'Por su dolorosa Pasión',
        'Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.',
      ),
      idDeApp('santo_dios'): (
        'Santo Dios',
        'Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.',
      ),
      idDeApp('virgen_dolorosa'): (
        'Virgen dolorosísima',
        'Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo.',
      ),
      idDeApp('oracion_dolores'): (
        'Oración de Nuestra Señora de los Dolores',
        'Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la '
            'Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por '
            'Jesucristo nuestro Señor. Amén.',
      ),
      idDeApp('descanso_eterno'): (
        'Dales, Señor, el descanso eterno',
        'Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén.',
      ),
      idDeApp('descansen_en_paz'): (
        'Que las almas de los fieles difuntos',
        'Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.',
      ),
    });
    expect(oracionesIncluidas.values.every((o) => o.esDeLaApp), isTrue);
  });
}
```

- [ ] **Step 2: Escribir las pruebas de la biblioteca, el modelo y Mis rosarios**

En `test/services/biblioteca_service_test.dart`:

1. Agregar los imports `import 'package:app_resar_rosario/data/rosarios_incluidos.dart';` (y `import 'package:app_resar_rosario/data/rosario_tradicional.dart';` si aún no está, para `idDeApp`).
2. En la prueba de la línea 117 (`AlmacenEnMemoria(inicial: const DatosUsuario(recuperado: true))`), cambiar ese `DatosUsuario` por `const DatosUsuario(recuperado: true, incluidos: versionRosariosIncluidos)`.
3. Borrar las pruebas que usen `plantillas`, `mostrarSinValidar` u `oracionesDePlantillas`, si las hay (`git grep -n "plantilla" test/services/biblioteca_service_test.dart`).
4. Agregar al final de `main()`:

```dart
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
```

En `test/models/rosario_test.dart`, en la prueba `'el tradicional y las plantillas están protegidos'` (línea 74), cambiar su descripción a `'solo el tradicional está protegido'` y borrar su línea con `TipoRosario.plantilla`; agregar al final de `main()`:

```dart
  test('un rosario guardado como plantilla se lee como propio', () {
    final json = const Rosario(id: 'x', nombre: 'x', tipo: TipoRosario.propio, partes: []).toJson()..['tipo'] = 'plantilla';
    final leido = Rosario.fromJson(json);
    expect(leido.tipo, TipoRosario.propio);
    expect(leido.esProtegido, isFalse);
  });
```

En `test/screens/mis_rosarios_screen_test.dart`:

1. En la prueba de la línea 149, cambiar `const DatosUsuario(recuperado: true)` por `const DatosUsuario(recuperado: true, incluidos: versionRosariosIncluidos)` y agregar el import `import 'package:app_resar_rosario/data/rosarios_incluidos.dart';`.
2. En la prueba que toca `'Partir de una plantilla o del tradicional'` (línea 117), cambiar ese texto por `'A partir de un rosario existente'` (el resto de esa prueba, que elige el tradicional, no cambia).
3. Agregar al final de `main()` (con los ayudantes `mostrar` y `tocar` que ya usa el archivo):

```dart
  testWidgets('A partir de un rosario existente lista el tradicional y todos los propios', (tester) async {
    await biblioteca.crearRosario('De mi familia');
    await mostrar(tester);
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('A partir de un rosario existente'));
    final dialogo = find.byType(SimpleDialog);
    expect(find.descendant(of: dialogo, matching: find.text('A partir de')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.text('Rosario tradicional')), findsOneWidget);
    expect(find.descendant(of: dialogo, matching: find.text('De mi familia')), findsOneWidget);
  });

  testWidgets('ya no hay sección de plantillas', (tester) async {
    await mostrar(tester);
    expect(find.text('Plantillas'), findsNothing);
    expect(find.text('Partir de una plantilla o del tradicional'), findsNothing);
  });
```

Si `mostrar` en ese archivo no recibe la biblioteca del `setUp`, seguir el patrón de las demás pruebas del archivo para crear el rosario antes de mostrar la pantalla.

En `test/screens/constructor_rosario_screen_test.dart`, borrar el import de `plantillas_rosario.dart` y la prueba completa `'una plantilla también se ve de solo lectura'`.

En `test/logic/edicion_rosario_test.dart` y `test/screens/editor_parte_libre_screen_test.dart`, cambiar solo las descripciones que dicen "plantilla": `'una parte libre se repite de 1 a 20 veces y una de plantilla conserva sus misterios'` → `'una parte libre se repite de 1 a 20 veces y una que anuncia misterios los conserva'`; `'una parte de una plantilla dice lo que anuncia'` → `'una parte que anuncia misterios dice lo que anuncia'`; `'una parte de una plantilla muestra lo que anuncia y lo conserva'` → `'una parte que anuncia misterios lo muestra y lo conserva'`.

Borrar `test/data/plantillas_rosario_test.dart` con `git rm test/data/plantillas_rosario_test.dart`.

- [ ] **Step 3: El doble de pruebas empieza con los incluidos al día**

Reemplazar `test/support/almacen_en_memoria.dart` completo por:

```dart
import 'package:app_resar_rosario/data/rosarios_incluidos.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';

/// Doble del almacén: guarda en memoria. Por omisión los rosarios incluidos ya se agregaron, así que una prueba
/// empieza sin rosarios propios; para probar cómo se agregan, pasar `inicial: const DatosUsuario()`.
class AlmacenEnMemoria implements AlmacenRosarios {
  AlmacenEnMemoria({DatosUsuario? inicial}) : datos = inicial ?? const DatosUsuario(incluidos: versionRosariosIncluidos);

  DatosUsuario datos;
  bool fallarAlGuardar = false;

  @override
  Future<DatosUsuario> leer() async => datos;

  @override
  Future<void> guardar(DatosUsuario datos) async {
    if (fallarAlGuardar) throw StateError('Fallo simulado al guardar');
    this.datos = datos;
  }
}
```

- [ ] **Step 4: Ver que fallan**

Run: `flutter test test/data/rosarios_incluidos_test.dart test/services/biblioteca_service_test.dart test/models/rosario_test.dart test/screens/mis_rosarios_screen_test.dart`
Expected: FAIL de compilación (`rosarios_incluidos.dart` no existe).

- [ ] **Step 5: Crear los rosarios y las oraciones incluidos**

Crear `lib/data/rosarios_incluidos.dart`:

```dart
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_tradicional.dart';

/// Versión del conjunto de rosarios incluidos. Al subirla, la app agrega los nuevos una sola vez.
const int versionRosariosIncluidos = 1;

Oracion _oracion(String tipo, String titulo, String texto) =>
    Oracion(id: idDeApp(tipo), titulo: titulo, texto: texto, origen: OrigenOracion.app);

/// Oraciones de los rosarios incluidos que no reza el tradicional. Sus fuentes están en `docs/fuentes-oraciones.md`:
/// un texto no se cambia sin actualizar ese documento.
final Map<String, Oracion> oracionesIncluidas = Map.unmodifiable({
  for (final o in [
    _oracion(
      'credo',
      'Credo',
      'Creo en Dios, Padre Todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, '
          'nuestro Señor, que fue concebido por obra y gracia del Espíritu Santo, nació de Santa María Virgen, '
          'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, '
          'al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, '
          'Padre todopoderoso. Desde allí ha de venir a juzgar a vivos y muertos.\n'
          'Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los '
          'pecados, la resurrección de la carne y la vida eterna. Amén.',
    ),
    _oracion(
      'padre_eterno',
      'Padre Eterno',
      'Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro '
          'Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero.',
    ),
    _oracion(
      'dolorosa_pasion',
      'Por su dolorosa Pasión',
      'Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero.',
    ),
    _oracion(
      'santo_dios',
      'Santo Dios',
      'Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero.',
    ),
    _oracion(
      'virgen_dolorosa',
      'Virgen dolorosísima',
      'Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo.',
    ),
    _oracion(
      'oracion_dolores',
      'Oración de Nuestra Señora de los Dolores',
      'Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la '
          'Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por '
          'Jesucristo nuestro Señor. Amén.',
    ),
    _oracion(
      'descanso_eterno',
      'Dales, Señor, el descanso eterno',
      'Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén.',
    ),
    _oracion(
      'descansen_en_paz',
      'Que las almas de los fieles difuntos',
      'Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén.',
    ),
  ])
    o.id: o,
});

/// Los rosarios que la app agrega una sola vez a los del usuario. Son propios: se editan, se duplican y se borran.
/// Cada llamada usa identificadores nuevos de [nuevoId].
List<Rosario> rosariosIncluidos(String Function() nuevoId) {
  ElementoParte e(String tipo, [int veces = 1]) => ElementoParte(id: nuevoId(), oracionId: idDeApp(tipo), veces: veces);
  ParteLibre parte(String nombre, List<ElementoParte> elementos, [int vueltas = 1]) =>
      ParteLibre(id: nuevoId(), nombre: nombre, elementos: elementos, misterios: SinMisterios(vueltas: vueltas));
  // Las oraciones de una parte del tradicional, con identificadores nuevos.
  List<ElementoParte> delTradicional(String id) => [
        for (final x in (rosarioTradicional.partes.firstWhere((p) => p.id == id) as ParteLibre).elementos)
          ElementoParte(id: nuevoId(), oracionId: x.oracionId, veces: x.veces),
      ];
  Rosario rosario(String nombre, List<ParteRosario> partes) =>
      Rosario(id: nuevoId(), nombre: nombre, tipo: TipoRosario.propio, partes: List.unmodifiable(partes));

  return List.unmodifiable([
    rosario('Divina Misericordia', [
      parte('Oraciones iniciales', [e('inicio'), e('padrenuestro'), e('avemaria'), e('credo')]),
      parte('Decenas', [e('padre_eterno'), e('dolorosa_pasion', 10)], 5),
      parte('Oración final', [e('santo_dios', 3)]),
    ]),
    rosario('Siete Dolores de María', [
      parte('Oraciones iniciales', [e('inicio'), e('contricion')]),
      BloqueMisterios(
        id: nuevoId(),
        anuncio: AnuncioMeditaciones(const [
          'La profecía de Simeón',
          'La huida a Egipto',
          'El Niño perdido en el templo',
          'María encuentra a Jesús camino del Calvario',
          'La crucifixión y muerte de Jesús',
          'María recibe en sus brazos el cuerpo de Jesús',
          'La sepultura de Jesús',
        ]),
        avesMarias: 7,
        nombrePropio: 'Los siete dolores',
      ),
      parte('Oraciones finales', [e('avemaria', 3), e('virgen_dolorosa'), e('oracion_dolores')]),
    ]),
    rosario('Por los difuntos', [
      parte('Oraciones iniciales', delTradicional('tradicional:iniciales')),
      BloqueMisterios(id: nuevoId(), anuncio: const AnuncioDelDia(), jaculatorias: [idDeApp('descanso_eterno')]),
      parte('Oraciones finales', [...delTradicional('tradicional:finales'), e('descansen_en_paz')]),
    ]),
  ]);
}
```

Borrar `lib/data/plantillas_rosario.dart` con `git rm lib/data/plantillas_rosario.dart`.

- [ ] **Step 6: Solo el tradicional es protegido**

En `lib/models/rosario.dart`:

1. Cambiar `enum TipoRosario { tradicional, plantilla, propio }` por:

```dart
enum TipoRosario { tradicional, propio }
```

2. En `Rosario.fromJson`, cambiar `tipo: TipoRosario.values.byName(json['tipo'] as String),` por:

```dart
        // Las plantillas ya no existen: un rosario guardado con ese tipo es del usuario.
        tipo: json['tipo'] == 'plantilla' ? TipoRosario.propio : TipoRosario.values.byName(json['tipo'] as String),
```

3. Cambiar `bool get esProtegido => tipo != TipoRosario.propio;` por `bool get esProtegido => tipo == TipoRosario.tradicional;`.
4. Cambiar el comentario de `ParteLibre.misterios` por `/// Lo que crea el usuario es siempre `SinMisterios`. Las partes de archivos viejos pueden anunciar misterios.`

En `lib/logic/edicion_rosario.dart`, cambiar en el comentario de `cambiarVueltas` el texto `(de una plantilla)` por `(de un archivo viejo)`. En `lib/screens/editor_parte_libre_screen.dart`, cambiar el comentario de `_descripcionMisterios` para que diga `/// Qué anuncia en cada vuelta una parte de un archivo viejo. Las que crea el usuario no anuncian nada.` (respetando cómo termina hoy esa línea).

- [ ] **Step 7: La biblioteca agrega los incluidos y olvida las plantillas**

En `lib/services/biblioteca_service.dart`:

1. Cambiar `import '../data/plantillas_rosario.dart';` por `import '../data/rosarios_incluidos.dart';`.
2. Cambiar el constructor por:

```dart
  BibliotecaService({required this._almacen, String Function()? nuevoId}) : _generarId = nuevoId;
```

y borrar el campo `final bool _mostrarSinValidar;`.
3. Borrar el getter `_oracionesDePlantillasVisibles` completo (con su comentario) y el getter `plantillas` completo.
4. En `oracionesApp`, cambiar `for (final o in [...oracionesDeLaApp.values, ..._oracionesDePlantillasVisibles])` por `for (final o in [...oracionesDeLaApp.values, ...oracionesIncluidas.values])`.
5. En `mapaOraciones`, cambiar `...oracionesDePlantillas,` por `...oracionesIncluidas,`.
6. Cambiar `_esProtegida` por:

```dart
  bool _esProtegida(String id) => oracionesDeLaApp.containsKey(id) || oracionesIncluidas.containsKey(id);
```

7. En `rosarioPorId`, cambiar `[rosarioTradicional, ...plantillas, ..._rosarios]` por `[rosarioTradicional, ..._rosarios]`.
8. Reemplazar `cargar` completo por:

```dart
  /// Nunca lanza: si no se puede leer, la app sigue con lo protegido. La primera vez agrega los rosarios incluidos
  /// (una sola vez: si el usuario borra uno, no vuelve). Si no hay datos en los que confiar, no agrega nada.
  Future<void> cargar() async {
    try {
      final datos = await _almacen.leer();
      _oraciones = datos.oraciones;
      _rosarios = datos.rosarios;
      _incluidos = datos.incluidos;
      _datosRecuperados = datos.recuperado;
      if (datos.legible && _incluidos < versionRosariosIncluidos) {
        _rosarios = [..._rosarios, ...rosariosIncluidos(nuevoId)];
        _incluidos = versionRosariosIncluidos;
        await _persistir();
      }
    } catch (error) {
      debugPrint('No se pudo cargar la biblioteca: $error');
      _datosRecuperados = true;
    }
    notifyListeners();
  }
```

9. Cambiar el comentario de clase si menciona plantillas; buscar con `git grep -n -i "plantilla" lib/services/biblioteca_service.dart` y que no quede ninguna.

- [ ] **Step 8: Mis rosarios sin plantillas y "A partir de un rosario existente"**

En `lib/screens/mis_rosarios_screen.dart`:

1. Cambiar el comentario de clase `/// El tradicional, las plantillas y los rosarios propios.` por `/// El tradicional y los rosarios propios.`
2. En la hoja de `_flujoCrear`, cambiar `title: const Text('Partir de una plantilla o del tradicional'),` por `title: const Text('A partir de un rosario existente'),` (el subtítulo `'Haz tu versión de un rosario que ya existe'` no cambia).
3. En el diálogo, cambiar `title: const Text('Partir de'),` por `title: const Text('A partir de'),` y `for (final r in [rosarioTradicional, ...biblioteca.plantillas])` por `for (final r in [rosarioTradicional, ...biblioteca.rosariosPropios])`.
4. En `build`, borrar la línea `final plantillas = biblioteca.plantillas;` y el bloque completo `if (plantillas.isNotEmpty) ...[ … ],` (el `SizedBox`, el `TituloSeccion('Plantillas')` y `...tarjetas(plantillas)`).

- [ ] **Step 9: Documento de fuentes**

Borrar `docs/plantillas-para-validar.md` con `git rm docs/plantillas-para-validar.md` y crear `docs/fuentes-oraciones.md`:

```markdown
# Fuentes de las oraciones incluidas

Oraciones que traen los rosarios incluidos (Divina Misericordia, Siete Dolores de María y Por los difuntos) y que no
reza el Rosario tradicional. Se consultaron el 20 de noviembre de 2026. El texto de la app está en
`lib/data/rosarios_incluidos.dart` y la prueba `test/data/rosarios_incluidos_test.dart` lo fija: si un texto cambia,
se actualiza aquí su fuente.

Las demás oraciones (Señal de la Cruz, Padre Nuestro, Ave María, Gloria, Acto de contrición y las oraciones iniciales y
finales del tradicional) son las del Rosario tradicional de la app y no cambian.

| Oración | Fuente | Ajustes de forma |
|---|---|---|
| Credo | Compendio del Catecismo de la Iglesia Católica, "Símbolo de los Apóstoles": https://www.vatican.va/archive/compendium_ccc/documents/archive_2005_compendium-ccc_sp.html | Mismas palabras, comas y mayúsculas ("Padre Todopoderoso", "Santa María Virgen"). Los saltos de línea de la página son de maquetación: aquí va en dos párrafos, el segundo desde "Creo en el Espíritu Santo". |
| Padre Eterno | Congregación de las Hermanas de la Madre de Dios de la Misericordia (Santa Faustina), Diario 476: https://www.santafaustina.es/coronilla-a-la-divina-misericordia/ | Ninguno. |
| Por su dolorosa Pasión | La misma página, cita del Diario 476 | Ninguno ("su" en minúscula, como en la cita del Diario). |
| Santo Dios | La misma página, Diario 476 | Ninguno. |
| Virgen dolorosísima | EWTN, "Siete Dolores de la Virgen": https://www.ewtn.com/es/catolicismo/devociones/siete-dolores-de-la-virgen-15177 | Partida en dos líneas después de "dolorosísima,". |
| Oración de Nuestra Señora de los Dolores | Diócesis de Teruel y Albarracín, Delegación Diocesana de Liturgia, "Ejercicio de los Dolores de la Santísima Virgen María": https://www.diocesisdeteruel.org/wp-content/uploads/2026/01/21doloresb.pdf | Ninguno. Es la oración colecta de la memoria de Nuestra Señora de los Dolores (15 de septiembre). |
| Dales, Señor, el descanso eterno | Compendio del Catecismo, apéndice "El eterno reposo" (en singular: "Dale Señor el descanso eterno. Brille para él la luz perpetua. Descanse en paz. Amén"), y EWTN News, oración por los difuntos en el cementerio ("Dales, Señor, el descanso eterno / Y brille para ellos la luz perpetua"): https://www.aciprensa.com/noticias/96440/oracion-por-los-difuntos-para-rezar-en-el-cementerio | En plural, en tres líneas. |
| Que las almas de los fieles difuntos | EWTN News, oración por los difuntos en el cementerio (enlace anterior) | Comas agregadas alrededor de "por la misericordia de Dios". |

## Estructura de los rosarios

- **Divina Misericordia** (62 pasos): Señal de la Cruz, Padre Nuestro, Ave María y Credo; 5 decenas de "Padre Eterno"
  y 10 "Por su dolorosa Pasión"; "Santo Dios" 3 veces. Fuentes: la página de Santa Faustina citada arriba, EWTN
  (https://www.ewtn.com/es/catolicismo/devociones/coronilla-de-la-divina-misericordia-15270) y Catholic.net
  (https://es.catholic.net/op/articulos/69038/como-se-reza-la-coronilla-de-la-divina-misericordia).
- **Siete Dolores de María** (77 pasos): Señal de la Cruz y Acto de contrición; 7 dolores, cada uno con su anuncio,
  Padre Nuestro, 7 Ave Marías y Gloria; al final 3 Ave Marías por las lágrimas de la Virgen, "Virgen dolorosísima" y
  la Oración de Nuestra Señora de los Dolores. Fuentes: EWTN (enlace anterior), EWTN News
  (https://www.ewtnnews.com/es/mundo/la-virgen-maria-pidio-hace-mas-de-40-anos-rezar-el-rosario-de-los-siete-dolores)
  y Wikipedia (https://en.wikipedia.org/wiki/Chaplet_of_the_Seven_Sorrows). Las fuentes difieren en detalles menores;
  el Gloria en cada dolor es una de las formas aceptadas.
- **Por los difuntos** (84 pasos): las oraciones iniciales del tradicional; los 5 misterios del día con Padre
  Nuestro, 10 Ave Marías, Gloria y "Dales, Señor, el descanso eterno"; las oraciones finales del tradicional y "Que
  las almas de los fieles difuntos". No hay un texto oficial único; es la forma más común en México. La página del
  Vaticano sobre el rosario admite añadir una invocación a cada decena.
```

- [ ] **Step 10: No quedan plantillas de rosarios**

Run: `git grep -n -i "plantilla" -- lib test`
Expected: solo líneas de las plantillas de recordatorios (`lib/models/reminder_model.dart`, `lib/screens/recordatorio_form_screen.dart` y `test/models/reminder_model_test.dart`). Si aparece otra, quitarla o cambiar su texto como en el Step 2.

- [ ] **Step 11: Ver que pasan**

Run: `flutter test test/data/ test/services/ test/models/ test/screens/mis_rosarios_screen_test.dart test/screens/constructor_rosario_screen_test.dart test/logic/`
Expected: `All tests passed!`

- [ ] **Step 12: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`. Si una prueba de recorridos o de la app completa cuenta rosarios propios o espera la sección "Plantillas", ajustar solo esa expectativa al comportamiento nuevo y anotarlo en el reporte.

```bash
git add lib/data/rosarios_incluidos.dart lib/models/rosario.dart lib/services/biblioteca_service.dart lib/screens/mis_rosarios_screen.dart lib/logic/edicion_rosario.dart lib/screens/editor_parte_libre_screen.dart docs/fuentes-oraciones.md test/data/rosarios_incluidos_test.dart test/support/almacen_en_memoria.dart test/models/rosario_test.dart test/services/biblioteca_service_test.dart test/screens/mis_rosarios_screen_test.dart test/screens/constructor_rosario_screen_test.dart test/logic/edicion_rosario_test.dart test/screens/editor_parte_libre_screen_test.dart
git commit -m "feat: Divina Misericordia, Siete Dolores y Por los difuntos como rosarios propios con oraciones verificadas" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

(Los tres `git rm` del Step 2, el Step 5 y el Step 9 ya dejaron esos borrados preparados para este commit.)
