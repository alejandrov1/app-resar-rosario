# Etapa 3b — Parte 1: modelo, archivo, edición y tema (R1–R4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. En la R4 aplicar también **frontend-design:frontend-design**: pulir el estilo actual, sin colores nuevos.

**Goal:** Que el modelo y el motor entiendan bloques de 5 misterios sin cambiar el Rosario tradicional, que el archivo del usuario pase a la versión 2 sin perder nada y que el tema tenga la letra y los espacios nuevos.

**Architecture:** `ParteRosario` es sellada (`ParteLibre` y `BloqueMisterios`). `construirPasos` expande cada bloque con `expandirBloque` y el resto del motor no cambia. `AlmacenArchivo` escribe la versión 2 y lee la 1. Las operaciones de edición siguen siendo funciones puras en `lib/logic/edicion_rosario.dart`.

**Tech Stack:** Flutter 3.47.9, Dart 3.13.7, provider.

**Spec:** `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` · **Índice:** `docs/superpowers/plans/2026-11-19-rediseno-constructor.md`

## Global Constraints

Se aplican todas las del índice, incluida la sección "Reglas aprendidas en este proyecto".

---

### Task R1: Bloques de misterios en el modelo y el motor, con el tradicional intacto

**Files:**
- Create: `test/fixtures/datos_version_1.json`, `test/services/archivo_version_1_test.dart`
- Modify: `lib/models/rosario.dart`, `lib/logic/rosario_session.dart`, `lib/data/rosario_tradicional.dart`, `lib/data/plantillas_rosario.dart`, `lib/logic/edicion_rosario.dart`, `lib/services/biblioteca_service.dart`, `lib/screens/constructor_rosario_screen.dart`, `lib/screens/editor_parte_screen.dart`
- Modify (pruebas): `test/models/rosario_test.dart`, `test/logic/motor_rosario_test.dart`, `test/logic/edicion_rosario_test.dart`, `test/services/biblioteca_service_test.dart`, `test/data/plantillas_rosario_test.dart`, `test/screens/constructor_rosario_screen_test.dart`, `test/screens/editor_parte_screen_test.dart`, `test/screens/mis_oraciones_screen_test.dart`, `test/screens/oracion_form_screen_test.dart`
- Sin tocar: `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`, `test/support/resumen_pasos.dart`, `lib/data/oraciones.dart`

**Interfaces:**
- Consumes: `FuenteMisterios` y sus cuatro variantes, `ElementoParte`, `Rosario`, `TipoMisterio`, `idDeApp`, `oracionesDeLaApp`, `construirPasos`, `AlmacenArchivo`.
- Produces:
  - `sealed class ParteRosario { String get id; String get nombre; Iterable<String> get oracionesElegidas; Map<String, dynamic> toJson(); factory ParteRosario.fromJson(Map<String, dynamic>); }` — sin `tipo` se lee como `ParteLibre`.
  - `class ParteLibre extends ParteRosario { const ParteLibre({required String id, required String nombre, required List<ElementoParte> elementos, required FuenteMisterios misterios}); factory ParteLibre.fromJson(Map<String, dynamic>); ParteLibre copyWith({String? nombre, List<ElementoParte>? elementos, FuenteMisterios? misterios}); }`
  - `sealed class AnuncioMisterios { String get nombre; FuenteMisterios get fuente; Map<String, dynamic> toJson(); factory AnuncioMisterios.fromJson(Map<String, dynamic>); }` con `const SinAnuncio()`, `const AnuncioDelDia()`, `const AnuncioGrupo(TipoMisterio tipo)`, `AnuncioMeditaciones(List<String> textos)` (exactamente 5).
  - `class BloqueMisterios extends ParteRosario { BloqueMisterios({required String id, AnuncioMisterios anuncio = const SinAnuncio(), int avesMarias = 10, List<String> jaculatorias = const []}); static const int avesMariasPorOmision = 10; BloqueMisterios copyWith({AnuncioMisterios? anuncio, int? avesMarias, List<String>? jaculatorias}); }`
  - `ParteLibre expandirBloque(BloqueMisterios)` en `lib/logic/rosario_session.dart`.
  - `final List<String> jaculatoriasTradicionales` en `lib/data/rosario_tradicional.dart`.
  - `ParteRosario BibliotecaService.copiarParte(ParteRosario)` (copia con identificadores nuevos).
  - Las funciones de elementos de `edicion_rosario.dart` (`moverElemento`, `agregarElemento`, `quitarElemento`, `cambiarVeces`) reciben y devuelven `ParteLibre`.

- [ ] **Step 1: Guardar la referencia de un archivo de la versión 1, antes de tocar el modelo**

Este archivo es exactamente lo que escribe hoy `AlmacenArchivo.guardar` con `toJson` (commit `5f6a71f`): las mismas claves, en los mismos objetos. La prueba del Step 2 lo demuestra con el código actual.

`test/fixtures/datos_version_1.json`:

```json
{
  "version": 1,
  "oraciones": [
    {
      "id": "mi9k2a8f-0",
      "titulo": "Por mi familia",
      "texto": "Señor, cuida a mi familia\ny dales tu paz.",
      "formato": "normal"
    },
    {
      "id": "mi9k2a8f-1",
      "titulo": "Letanías de la Santísima Virgen (mi versión)",
      "texto": "Señor, ten piedad\nCristo, ten piedad",
      "formato": "letanias"
    }
  ],
  "rosarios": [
    {
      "id": "mi9k2b10-2",
      "nombre": "De mi familia",
      "tipo": "propio",
      "partes": [
        {
          "id": "mi9k2b10-3",
          "nombre": "Oraciones iniciales",
          "elementos": [
            {"id": "mi9k2b10-4", "oracionId": "app:inicio", "veces": 1},
            {"id": "mi9k2b10-5", "oracionId": "mi9k2a8f-0", "veces": 3}
          ],
          "misterios": {"fuente": "ninguna", "vueltas": 1}
        },
        {
          "id": "mi9k2b10-6",
          "nombre": "Misterios del día",
          "elementos": [
            {"id": "mi9k2b10-7", "oracionId": "app:padrenuestro", "veces": 1},
            {"id": "mi9k2b10-8", "oracionId": "app:avemaria", "veces": 10},
            {"id": "mi9k2b10-9", "oracionId": "app:gloria", "veces": 1},
            {"id": "mi9k2b10-10", "oracionId": "app:oh_jesus", "veces": 1}
          ],
          "misterios": {"fuente": "del_dia"}
        },
        {
          "id": "mi9k2b10-11",
          "nombre": "Dolorosos",
          "elementos": [
            {"id": "mi9k2b10-12", "oracionId": "app:padrenuestro", "veces": 1},
            {"id": "mi9k2b10-13", "oracionId": "app:avemaria", "veces": 10}
          ],
          "misterios": {"fuente": "grupo", "grupo": "dolorosos"}
        },
        {
          "id": "mi9k2b10-14",
          "nombre": "Mis intenciones",
          "elementos": [
            {"id": "mi9k2b10-15", "oracionId": "mi9k2a8f-1", "veces": 1}
          ],
          "misterios": {"fuente": "propias", "textos": ["Por la paz", "Por los enfermos"]}
        },
        {
          "id": "mi9k2b10-16",
          "nombre": "Para terminar",
          "elementos": [
            {"id": "mi9k2b10-17", "oracionId": "app:salve", "veces": 1}
          ],
          "misterios": {"fuente": "ninguna", "vueltas": 3}
        }
      ]
    },
    {
      "id": "mi9k2c3x-18",
      "nombre": "Vacío",
      "tipo": "propio",
      "partes": []
    }
  ]
}
```

`test/services/archivo_version_1_test.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un archivo real de la versión 1, tal como lo escribía `toJson` en el commit 5f6a71f. Nunca se modifica.
final File _referencia = File('test/fixtures/datos_version_1.json');

Map<String, dynamic> _sinTipo(Map<String, dynamic> parte) => {...parte}..remove('tipo');

/// Lo que guardó el usuario, sin lo que agrega la versión 2: el número de versión y el tipo de cada parte.
Map<String, dynamic> _contenido(Map<String, dynamic> archivo) => {
      'oraciones': archivo['oraciones'],
      'rosarios': [
        for (final r in (archivo['rosarios'] as List).cast<Map<String, dynamic>>())
          {
            ...r,
            'partes': [for (final p in (r['partes'] as List).cast<Map<String, dynamic>>()) _sinTipo(p)],
          },
      ],
    };

void main() {
  late Directory carpeta;
  File principal() => File('${carpeta.path}/rosarios_usuario.json');

  setUp(() {
    carpeta = Directory.systemTemp.createTempSync('version_1_');
    principal().writeAsStringSync(_referencia.readAsStringSync());
  });
  tearDown(() => carpeta.deleteSync(recursive: true));

  test('un archivo de la versión 1 se abre sin perder rosarios ni oraciones', () async {
    final datos = await AlmacenArchivo(carpeta).leer();
    expect(datos.recuperado, isFalse);
    expect(datos.oraciones.map((o) => o.titulo), ['Por mi familia', 'Letanías de la Santísima Virgen (mi versión)']);
    expect(datos.rosarios.map((r) => r.nombre), ['De mi familia', 'Vacío']);
    expect(
      datos.rosarios.first.partes.map((p) => p.nombre),
      ['Oraciones iniciales', 'Misterios del día', 'Dolorosos', 'Mis intenciones', 'Para terminar'],
    );
  });

  test('guardarlo de nuevo conserva todo lo que tenía', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final antes = jsonDecode(_referencia.readAsStringSync()) as Map<String, dynamic>;
    final despues = jsonDecode(principal().readAsStringSync()) as Map<String, dynamic>;
    expect(_contenido(despues), _contenido(antes));
  });
}
```

- [ ] **Step 2: Ver que pasa con el código actual**

Run: `flutter test test/services/archivo_version_1_test.dart`
Expected: `All tests passed!` (2 pruebas). Si falla, la referencia no es la salida real de la versión 1: corregir el JSON, nunca la prueba, hasta que pase sin tocar `lib/`.

- [ ] **Step 3: Guardar la referencia**

```bash
git add test/fixtures/datos_version_1.json test/services/archivo_version_1_test.dart
git commit -m "test: referencia de un archivo de datos de la versión 1" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 4: Escribir las pruebas del modelo**

En `test/models/rosario_test.dart`, agregar al final de `main()`:

```dart
  test('un bloque de misterios guarda y recupera cada anuncio', () {
    final bloques = [
      BloqueMisterios(id: 'b1'),
      BloqueMisterios(id: 'b2', anuncio: const AnuncioDelDia(), avesMarias: 7, jaculatorias: const ['app:oh_jesus', 'mia']),
      BloqueMisterios(id: 'b3', anuncio: const AnuncioGrupo(TipoMisterio.luminosos)),
      BloqueMisterios(id: 'b4', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco'])),
    ];
    for (final b in bloques) {
      final copia = ParteRosario.fromJson(b.toJson());
      expect(copia, isA<BloqueMisterios>());
      expect(copia.toJson(), b.toJson());
    }
    final dia = ParteRosario.fromJson(bloques[1].toJson()) as BloqueMisterios;
    expect(dia.anuncio, isA<AnuncioDelDia>());
    expect(dia.avesMarias, 7);
    expect(dia.jaculatorias, ['app:oh_jesus', 'mia']);
    final grupo = ParteRosario.fromJson(bloques[2].toJson()) as BloqueMisterios;
    expect((grupo.anuncio as AnuncioGrupo).tipo, TipoMisterio.luminosos);
    final propias = ParteRosario.fromJson(bloques[3].toJson()) as BloqueMisterios;
    expect((propias.anuncio as AnuncioMeditaciones).textos, ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco']);
  });

  test('un bloque nuevo trae 10 Ave Marías, sin anuncio ni jaculatorias', () {
    final b = BloqueMisterios(id: 'b');
    expect(b.avesMarias, 10);
    expect(BloqueMisterios.avesMariasPorOmision, 10);
    expect(b.anuncio, isA<SinAnuncio>());
    expect(b.jaculatorias, isEmpty);
    expect(b.oracionesElegidas, isEmpty);
  });

  test('el nombre de un bloque sale de su anuncio', () {
    expect(BloqueMisterios(id: 'b').nombre, 'Misterios');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioDelDia()).nombre, 'Misterios del día');
    expect(BloqueMisterios(id: 'b', anuncio: const AnuncioGrupo(TipoMisterio.gozosos)).nombre, 'Misterios gozosos');
    expect(BloqueMisterios(id: 'b', anuncio: AnuncioMeditaciones(const ['1', '2', '3', '4', '5'])).nombre, 'Mis meditaciones');
  });

  test('cada anuncio dice qué medita el motor en las 5 vueltas', () {
    expect(const SinAnuncio().fuente.vueltas, 5);
    expect(const SinAnuncio().fuente.anuncia, isFalse);
    expect(const AnuncioDelDia().fuente, isA<MisteriosDelDia>());
    expect((const AnuncioGrupo(TipoMisterio.dolorosos).fuente as GrupoMisterios).tipo, TipoMisterio.dolorosos);
    expect((AnuncioMeditaciones(const ['1', '2', '3', '4', '5']).fuente as MeditacionesPropias).textos, hasLength(5));
  });

  test('una parte sin tipo, como en la versión 1, se lee como parte libre', () {
    final json = const ParteLibre(id: 'p', nombre: 'Inicio', elementos: [], misterios: SinMisterios(vueltas: 2)).toJson()
      ..remove('tipo');
    final parte = ParteRosario.fromJson(json);
    expect(parte, isA<ParteLibre>());
    expect(((parte as ParteLibre).misterios as SinMisterios).vueltas, 2);
  });

  test('un tipo de parte o un anuncio desconocido es un error de formato', () {
    expect(() => ParteRosario.fromJson({'tipo': 'otro', 'id': 'x'}), throwsFormatException);
    expect(() => AnuncioMisterios.fromJson({'anuncio': 'otro'}), throwsFormatException);
  });

  test('las meditaciones de un bloque son exactamente 5', () {
    expect(
      () => AnuncioMisterios.fromJson({'anuncio': 'meditaciones', 'textos': ['Una', 'Dos']}),
      throwsFormatException,
    );
  });

  test('las jaculatorias y las meditaciones no se pueden modificar', () {
    final lista = ['app:oh_jesus'];
    final b = BloqueMisterios(id: 'b', jaculatorias: lista);
    lista.add('otra');
    expect(b.jaculatorias, ['app:oh_jesus']);
    expect(() => b.jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => b.copyWith().jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => (ParteRosario.fromJson(b.toJson()) as BloqueMisterios).jaculatorias.add('x'), throwsUnsupportedError);
    expect(() => AnuncioMeditaciones(['1', '2', '3', '4', '5']).textos.add('6'), throwsUnsupportedError);
  });
```

- [ ] **Step 5: Escribir las pruebas del motor y del tradicional**

En `test/logic/motor_rosario_test.dart`, agregar dentro de `main()`, después de `conParte`:

```dart
  Rosario conPartes(List<ParteRosario> partes) =>
      Rosario(id: 'r', nombre: 'Prueba', tipo: TipoRosario.propio, partes: partes);

  ParteLibre libre(String id) => ParteLibre(
        id: id,
        nombre: id,
        elementos: [ElementoParte(id: 'e-$id', oracionId: propia.id)],
        misterios: const SinMisterios(),
      );
```

Y al final de `main()`:

```dart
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
      expect(avanceSeccion(pasos.first), '1 de 5');
      expect(avanceSeccion(pasos.last), '5 de 5');
    });

    test('las Ave Marías elegidas valen para los 5 misterios', () {
      final pasos = construirPasos(rosario: conPartes([BloqueMisterios(id: 'b', avesMarias: 3)]), oraciones: oraciones);
      expect(pasos, hasLength(25));
      expect(pasos.where((p) => p.oracion.type == 'avemaria'), hasLength(15));
      expect(tituloOracion(pasos[3]), 'Ave María · 3 de 3');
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
```

- [ ] **Step 6: Escribir las pruebas de la biblioteca con bloques**

En `test/services/biblioteca_service_test.dart`, agregar el import `import 'package:app_resar_rosario/logic/rosario_session.dart';` y al final de `main()`:

```dart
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
```

En `test/data/plantillas_rosario_test.dart`, agregar al final de `main()`:

```dart
  test('las plantillas conservan su forma: solo partes libres', () {
    for (final p in plantillasRosario) {
      expect(p.rosario.partes.every((parte) => parte is ParteLibre), isTrue, reason: p.rosario.nombre);
    }
  });
```

- [ ] **Step 7: Ver que fallan**

Run: `flutter test test/models/rosario_test.dart test/logic/motor_rosario_test.dart test/services/biblioteca_service_test.dart`
Expected: FAIL al compilar: `BloqueMisterios`, `ParteLibre`, `AnuncioDelDia` y `jaculatoriasTradicionales` no existen.

- [ ] **Step 8: Implementar el modelo**

Reemplazar `lib/models/rosario.dart` completo:

```dart
import 'package:flutter/foundation.dart';

import 'prayer_models.dart';

/// Misterios que tiene cada grupo y cada bloque.
const int misteriosPorGrupo = 5;

/// Qué se medita en cada vuelta de una parte libre.
@immutable
sealed class FuenteMisterios {
  const FuenteMisterios();

  factory FuenteMisterios.fromJson(Map<String, dynamic> json) => switch (json['fuente'] as String) {
        'ninguna' => SinMisterios(vueltas: json['vueltas'] as int),
        'del_dia' => const MisteriosDelDia(),
        'grupo' => GrupoMisterios(TipoMisterio.values.byName(json['grupo'] as String)),
        'propias' => MeditacionesPropias(List<String>.unmodifiable(json['textos'] as List)),
        final otra => throw FormatException('Fuente de misterios desconocida: $otra'),
      };

  int get vueltas;

  /// Si cada vuelta empieza anunciando un misterio o una meditación.
  bool get anuncia => true;

  Map<String, dynamic> toJson();
}

class SinMisterios extends FuenteMisterios {
  const SinMisterios({this.vueltas = 1});

  @override
  final int vueltas;

  @override
  bool get anuncia => false;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'ninguna', 'vueltas': vueltas};
}

class MisteriosDelDia extends FuenteMisterios {
  const MisteriosDelDia();

  @override
  int get vueltas => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'del_dia'};
}

class GrupoMisterios extends FuenteMisterios {
  const GrupoMisterios(this.tipo);

  final TipoMisterio tipo;

  @override
  int get vueltas => misteriosPorGrupo;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'grupo', 'grupo': tipo.name};
}

class MeditacionesPropias extends FuenteMisterios {
  const MeditacionesPropias(this.textos);

  final List<String> textos;

  @override
  int get vueltas => textos.length;

  @override
  Map<String, dynamic> toJson() => {'fuente': 'propias', 'textos': textos};
}

/// Una oración dentro de una parte libre, con las veces seguidas que se reza.
@immutable
class ElementoParte {
  const ElementoParte({required this.id, required this.oracionId, this.veces = 1});

  factory ElementoParte.fromJson(Map<String, dynamic> json) => ElementoParte(
        id: json['id'] as String,
        oracionId: json['oracionId'] as String,
        veces: json['veces'] as int,
      );

  final String id;
  final String oracionId;
  final int veces;

  ElementoParte copyWith({int? veces}) => ElementoParte(id: id, oracionId: oracionId, veces: veces ?? this.veces);

  Map<String, dynamic> toJson() => {'id': id, 'oracionId': oracionId, 'veces': veces};
}

/// Un tramo del rosario: una parte libre o un bloque de 5 misterios.
@immutable
sealed class ParteRosario {
  const ParteRosario();

  /// En la versión 1 del archivo las partes no tenían tipo: todas eran partes libres.
  factory ParteRosario.fromJson(Map<String, dynamic> json) => switch (json['tipo'] as String? ?? 'libre') {
        'libre' => ParteLibre.fromJson(json),
        'misterios' => BloqueMisterios.fromJson(json),
        final otro => throw FormatException('Tipo de parte desconocido: $otro'),
      };

  String get id;

  /// Lo que ve el usuario. El de un bloque sale de su anuncio.
  String get nombre;

  /// Las oraciones que eligió el usuario. El Padre Nuestro, el Ave María y el Gloria de un bloque son fijos.
  Iterable<String> get oracionesElegidas;

  Map<String, dynamic> toJson();
}

/// Una parte con nombre y sus oraciones, que se repite una o varias vueltas.
class ParteLibre extends ParteRosario {
  const ParteLibre({required this.id, required this.nombre, required this.elementos, required this.misterios});

  factory ParteLibre.fromJson(Map<String, dynamic> json) => ParteLibre(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        elementos: List<ElementoParte>.unmodifiable([
          for (final e in json['elementos'] as List) ElementoParte.fromJson(e as Map<String, dynamic>),
        ]),
        misterios: FuenteMisterios.fromJson(json['misterios'] as Map<String, dynamic>),
      );

  @override
  final String id;

  @override
  final String nombre;

  final List<ElementoParte> elementos;

  /// Lo que crea el usuario es siempre `SinMisterios`. Las plantillas y sus copias pueden anunciar misterios.
  final FuenteMisterios misterios;

  @override
  Iterable<String> get oracionesElegidas => elementos.map((e) => e.oracionId);

  ParteLibre copyWith({String? nombre, List<ElementoParte>? elementos, FuenteMisterios? misterios}) => ParteLibre(
        id: id,
        nombre: nombre ?? this.nombre,
        elementos: List<ElementoParte>.unmodifiable(elementos ?? this.elementos),
        misterios: misterios ?? this.misterios,
      );

  @override
  Map<String, dynamic> toJson() => {
        'tipo': 'libre',
        'id': id,
        'nombre': nombre,
        'elementos': [for (final e in elementos) e.toJson()],
        'misterios': misterios.toJson(),
      };
}

/// Qué se anuncia al empezar cada misterio de un bloque.
@immutable
sealed class AnuncioMisterios {
  const AnuncioMisterios();

  factory AnuncioMisterios.fromJson(Map<String, dynamic> json) => switch (json['anuncio'] as String) {
        'ninguno' => const SinAnuncio(),
        'del_dia' => const AnuncioDelDia(),
        'grupo' => AnuncioGrupo(TipoMisterio.values.byName(json['grupo'] as String)),
        'meditaciones' => AnuncioMeditaciones.fromJson(json),
        final otro => throw FormatException('Anuncio de misterios desconocido: $otro'),
      };

  /// Nombre visible del bloque.
  String get nombre;

  /// Lo que el motor medita en cada una de las 5 vueltas del bloque.
  FuenteMisterios get fuente;

  Map<String, dynamic> toJson();
}

class SinAnuncio extends AnuncioMisterios {
  const SinAnuncio();

  @override
  String get nombre => 'Misterios';

  @override
  FuenteMisterios get fuente => const SinMisterios(vueltas: misteriosPorGrupo);

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'ninguno'};
}

class AnuncioDelDia extends AnuncioMisterios {
  const AnuncioDelDia();

  @override
  String get nombre => 'Misterios del día';

  @override
  FuenteMisterios get fuente => const MisteriosDelDia();

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'del_dia'};
}

class AnuncioGrupo extends AnuncioMisterios {
  const AnuncioGrupo(this.tipo);

  final TipoMisterio tipo;

  @override
  String get nombre => 'Misterios ${tipo.nombre.toLowerCase()}';

  @override
  FuenteMisterios get fuente => GrupoMisterios(tipo);

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'grupo', 'grupo': tipo.name};
}

/// Una meditación escrita por el usuario para cada uno de los 5 misterios.
class AnuncioMeditaciones extends AnuncioMisterios {
  AnuncioMeditaciones(List<String> textos)
      : assert(textos.length == misteriosPorGrupo, 'Un bloque tiene $misteriosPorGrupo meditaciones'),
        textos = List<String>.unmodifiable(textos);

  factory AnuncioMeditaciones.fromJson(Map<String, dynamic> json) {
    final textos = [for (final t in json['textos'] as List) t as String];
    if (textos.length != misteriosPorGrupo) {
      throw FormatException('Un bloque necesita $misteriosPorGrupo meditaciones y tiene ${textos.length}');
    }
    return AnuncioMeditaciones(textos);
  }

  final List<String> textos;

  @override
  String get nombre => 'Mis meditaciones';

  @override
  FuenteMisterios get fuente => MeditacionesPropias(textos);

  @override
  Map<String, dynamic> toJson() => {'anuncio': 'meditaciones', 'textos': textos};
}

/// Cinco misterios. Cada uno se reza así: el anuncio (si hay), un Padre Nuestro, las Ave Marías, el Gloria y las
/// jaculatorias. Las Ave Marías y las jaculatorias son las mismas en los 5.
class BloqueMisterios extends ParteRosario {
  BloqueMisterios({
    required this.id,
    this.anuncio = const SinAnuncio(),
    this.avesMarias = avesMariasPorOmision,
    List<String> jaculatorias = const [],
  }) : jaculatorias = List<String>.unmodifiable(jaculatorias);

  factory BloqueMisterios.fromJson(Map<String, dynamic> json) => BloqueMisterios(
        id: json['id'] as String,
        anuncio: AnuncioMisterios.fromJson(json['anuncio'] as Map<String, dynamic>),
        avesMarias: json['avesMarias'] as int,
        jaculatorias: [for (final j in json['jaculatorias'] as List) j as String],
      );

  static const int avesMariasPorOmision = 10;

  @override
  final String id;

  final AnuncioMisterios anuncio;

  /// De 1 a 99.
  final int avesMarias;

  /// Identificadores de oraciones, en el orden en que se rezan después del Gloria.
  final List<String> jaculatorias;

  @override
  String get nombre => anuncio.nombre;

  @override
  Iterable<String> get oracionesElegidas => jaculatorias;

  BloqueMisterios copyWith({AnuncioMisterios? anuncio, int? avesMarias, List<String>? jaculatorias}) => BloqueMisterios(
        id: id,
        anuncio: anuncio ?? this.anuncio,
        avesMarias: avesMarias ?? this.avesMarias,
        jaculatorias: jaculatorias ?? this.jaculatorias,
      );

  @override
  Map<String, dynamic> toJson() => {
        'tipo': 'misterios',
        'id': id,
        'anuncio': anuncio.toJson(),
        'avesMarias': avesMarias,
        'jaculatorias': jaculatorias,
      };
}

enum TipoRosario { tradicional, plantilla, propio }

/// Un rosario: su nombre y sus partes en orden.
@immutable
class Rosario {
  const Rosario({required this.id, required this.nombre, required this.tipo, required this.partes});

  factory Rosario.fromJson(Map<String, dynamic> json) => Rosario(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        tipo: TipoRosario.values.byName(json['tipo'] as String),
        partes: List<ParteRosario>.unmodifiable([
          for (final p in json['partes'] as List) ParteRosario.fromJson(p as Map<String, dynamic>),
        ]),
      );

  final String id;
  final String nombre;
  final TipoRosario tipo;
  final List<ParteRosario> partes;

  bool get esProtegido => tipo != TipoRosario.propio;

  Rosario copyWith({String? nombre, List<ParteRosario>? partes}) => Rosario(
        id: id,
        nombre: nombre ?? this.nombre,
        tipo: tipo,
        partes: List<ParteRosario>.unmodifiable(partes ?? this.partes),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'tipo': tipo.name,
        'partes': [for (final p in partes) p.toJson()],
      };
}
```

- [ ] **Step 9: Expandir los bloques en el motor y expresar el tradicional con un bloque**

En `lib/logic/rosario_session.dart`, agregar antes de `construirPasos`:

```dart
/// Un bloque se reza como una parte libre de 5 vueltas: Padre Nuestro, las Ave Marías, el Gloria y las jaculatorias.
ParteLibre expandirBloque(BloqueMisterios bloque) => ParteLibre(
      id: bloque.id,
      nombre: bloque.nombre,
      elementos: List<ElementoParte>.unmodifiable([
        ElementoParte(id: '${bloque.id}:padrenuestro', oracionId: idDeApp('padrenuestro')),
        ElementoParte(id: '${bloque.id}:avemaria', oracionId: idDeApp('avemaria'), veces: bloque.avesMarias),
        ElementoParte(id: '${bloque.id}:gloria', oracionId: idDeApp('gloria')),
        for (var i = 0; i < bloque.jaculatorias.length; i++)
          ElementoParte(id: '${bloque.id}:jaculatoria:$i', oracionId: bloque.jaculatorias[i]),
      ]),
      misterios: bloque.anuncio.fuente,
    );
```

Y dentro de `construirPasos`, reemplazar la línea

```dart
  final partes = (rosario ?? rosarioTradicional).partes;
```

por

```dart
  // Cada bloque se reza como la parte libre que lo expresa; el resto del motor no cambia.
  final partes = [
    for (final parte in (rosario ?? rosarioTradicional).partes)
      switch (parte) {
        ParteLibre() => parte,
        BloqueMisterios() => expandirBloque(parte),
      },
  ];
```

En `lib/data/rosario_tradicional.dart`, reemplazar desde `List<ElementoParte> _elementos(` hasta el final del archivo por:

```dart
/// Las jaculatorias que reza el Rosario tradicional al final de cada misterio, en orden.
final List<String> jaculatoriasTradicionales = List<String>.unmodifiable([
  idDeApp('maria_madre'),
  idDeApp('sagrado_corazon'),
  idDeApp('oh_jesus'),
]);

List<ElementoParte> _elementos(String parte, List<Prayer> oraciones) => List<ElementoParte>.unmodifiable([
      for (final p in oraciones)
        ElementoParte(id: 'tradicional:$parte:${p.type}', oracionId: idDeApp(p.type), veces: p.count ?? 1),
    ]);

/// El rosario de siempre. Es fijo: nunca se guarda ni se edita.
final Rosario rosarioTradicional = Rosario(
  id: 'app:tradicional',
  nombre: 'Rosario tradicional',
  tipo: TipoRosario.tradicional,
  partes: List<ParteRosario>.unmodifiable([
    ParteLibre(
      id: 'tradicional:iniciales',
      nombre: 'Oraciones iniciales',
      elementos: _elementos('iniciales', oracionesIniciales),
      misterios: const SinMisterios(),
    ),
    BloqueMisterios(
      id: 'tradicional:misterios',
      anuncio: const AnuncioDelDia(),
      avesMarias: 10,
      jaculatorias: jaculatoriasTradicionales,
    ),
    ParteLibre(
      id: 'tradicional:finales',
      nombre: 'Oraciones finales',
      elementos: _elementos('finales', oracionesFinales),
      misterios: const SinMisterios(),
    ),
  ]),
);
```

`_delMisterio` se queda: sigue formando `oracionesDeLaApp`.

- [ ] **Step 10: Ajustar el resto de `lib/` a la clase sellada**

`lib/data/plantillas_rosario.dart`: en la función `_parte`, cambiar el tipo de retorno `ParteRosario _parte(` por `ParteLibre _parte(` y el constructor `=> ParteRosario(id: 'plantilla:$id', ...` por `=> ParteLibre(id: 'plantilla:$id', ...`. No tocar nada más (en particular, ningún `textosValidados`).

`lib/logic/edicion_rosario.dart`, reemplazar completo:

```dart
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

List<T> _mover<T>(List<T> lista, int desde, int hasta) {
  final copia = [...lista];
  final elemento = copia.removeAt(desde);
  copia.insert(hasta.clamp(0, copia.length), elemento);
  return copia;
}

Rosario moverParte(Rosario r, int desde, int hasta) => r.copyWith(partes: _mover(r.partes, desde, hasta));

Rosario agregarParte(Rosario r, ParteRosario parte) => r.copyWith(partes: [...r.partes, parte]);

Rosario reemplazarParte(Rosario r, ParteRosario parte) =>
    r.copyWith(partes: [for (final p in r.partes) p.id == parte.id ? parte : p]);

Rosario quitarParte(Rosario r, String id) => r.copyWith(partes: [
      for (final p in r.partes)
        if (p.id != id) p,
    ]);

ParteLibre moverElemento(ParteLibre p, int desde, int hasta) => p.copyWith(elementos: _mover(p.elementos, desde, hasta));

ParteLibre agregarElemento(ParteLibre p, ElementoParte e) => p.copyWith(elementos: [...p.elementos, e]);

ParteLibre quitarElemento(ParteLibre p, String id) => p.copyWith(elementos: [
      for (final e in p.elementos)
        if (e.id != id) e,
    ]);

ParteLibre cambiarVeces(ParteLibre p, String id, int veces) => p.copyWith(elementos: [
      for (final e in p.elementos) e.id == id ? e.copyWith(veces: veces.clamp(1, LimitesBiblioteca.veces)) : e,
    ]);

/// Por qué no se puede rezar este rosario, o `null` si está listo.
String? motivoParaNoRezar(Rosario r, Map<String, Oracion> oraciones) {
  final pasos = construirPasos(rosario: r, oraciones: oraciones).length;
  if (pasos == 0) return 'Agrega al menos una oración para poder rezar.';
  if (pasos > LimitesBiblioteca.pasos) return 'Este rosario es muy largo: el máximo es de ${LimitesBiblioteca.pasos} pasos.';
  return null;
}
```

`lib/services/biblioteca_service.dart`, reemplazar completo:

```dart
import 'package:flutter/foundation.dart';

import '../data/plantillas_rosario.dart';
import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'almacen_rosarios.dart';

/// Oraciones y rosarios del usuario, junto con lo protegido que trae la app.
class BibliotecaService extends ChangeNotifier {
  BibliotecaService({required this._almacen, String Function()? nuevoId, this._mostrarSinValidar = kDebugMode})
      : _generarId = nuevoId;

  final AlmacenRosarios _almacen;
  final String Function()? _generarId;
  final bool _mostrarSinValidar;

  List<Oracion> _oraciones = const [];
  List<Rosario> _rosarios = const [];
  bool _datosRecuperados = false;
  bool _errorAlGuardar = false;
  int _contador = 0;
  Future<void>? _escritura;

  bool get datosRecuperados => _datosRecuperados;
  bool get errorAlGuardar => _errorAlGuardar;
  List<Oracion> get oracionesPropias => List.unmodifiable(_oraciones);
  List<Rosario> get rosariosPropios => List.unmodifiable(_rosarios);

  /// Oraciones de las plantillas que el usuario puede ver.
  Iterable<Oracion> get _oracionesDePlantillasVisibles {
    final ids = {
      for (final r in plantillas)
        for (final p in r.partes) ...p.oracionesElegidas,
    };
    return oracionesDePlantillas.values.where((o) => ids.contains(o.id));
  }

  /// Oraciones de la app sin repetir: varias partes del rosario rezan la misma oración.
  List<Oracion> get oracionesApp {
    final vistas = <String>{};
    return [
      for (final o in [...oracionesDeLaApp.values, ..._oracionesDePlantillasVisibles])
        if (vistas.add('${o.titulo}\n${o.texto}')) o,
    ];
  }

  Map<String, Oracion> get mapaOraciones => {
        for (final o in _oraciones) o.id: o,
        // Lo protegido va al final: una oración guardada con un id de la app nunca la sustituye.
        ...oracionesDeLaApp,
        ...oracionesDePlantillas,
      };

  bool _esProtegida(String id) => oracionesDeLaApp.containsKey(id) || oracionesDePlantillas.containsKey(id);

  List<Rosario> get plantillas => [
        for (final p in plantillasRosario)
          if (p.textosValidados || _mostrarSinValidar) p.rosario,
      ];

  Rosario? rosarioPorId(String id) {
    for (final r in [rosarioTradicional, ...plantillas, ..._rosarios]) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Rosarios propios que rezan [oracionId], también como jaculatoria de un bloque.
  List<Rosario> rosariosQueUsan(String oracionId) => [
        for (final r in _rosarios)
          if (r.partes.any((p) => p.oracionesElegidas.contains(oracionId))) r,
      ];

  String nuevoId() => _generarId?.call() ?? '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_contador++}';

  /// Nunca lanza: si no se puede leer, la app sigue con lo protegido.
  Future<void> cargar() async {
    try {
      final datos = await _almacen.leer();
      _oraciones = datos.oraciones;
      _rosarios = datos.rosarios;
      _datosRecuperados = datos.recuperado;
    } catch (error) {
      debugPrint('No se pudo cargar la biblioteca: $error');
      _datosRecuperados = true;
    }
    notifyListeners();
  }

  /// Las escrituras van en fila para que un guardado lento no pise a uno más nuevo.
  Future<void> _persistir() {
    notifyListeners();
    final datos = DatosUsuario(oraciones: _oraciones, rosarios: _rosarios);
    Future<void> escribir() async {
      try {
        await _almacen.guardar(datos);
        _errorAlGuardar = false;
      } catch (error) {
        debugPrint('No se pudo guardar la biblioteca: $error');
        _errorAlGuardar = true;
      }
      notifyListeners();
    }

    return _escritura = _escritura?.then((_) => escribir()) ?? escribir();
  }

  Future<Oracion> guardarOracion({
    String? id,
    required String titulo,
    required String texto,
    FormatoOracion? formato,
  }) async {
    final idFinal = id ?? nuevoId();
    if (_esProtegida(idFinal)) throw StateError('Una oración de la app no se puede modificar.');
    final anterior = _oraciones.where((o) => o.id == idFinal).firstOrNull;
    final oracion = Oracion(
      id: idFinal,
      titulo: titulo.trim(),
      texto: texto.trim(),
      formato: formato ?? anterior?.formato ?? FormatoOracion.normal,
    );
    final existe = anterior != null;
    _oraciones = existe ? [for (final o in _oraciones) o.id == oracion.id ? oracion : o] : [..._oraciones, oracion];
    await _persistir();
    return oracion;
  }

  Future<Oracion> crearMiVersion(Oracion base) {
    const sufijo = ' (mi versión)';
    final limite = LimitesBiblioteca.tituloOracion - sufijo.length;
    final titulo = base.titulo.length > limite ? base.titulo.substring(0, limite) : base.titulo;
    return guardarOracion(titulo: '$titulo$sufijo', texto: base.texto, formato: base.formato);
  }

  /// [parte] sin la oración [id]: se quita de los elementos de una parte libre y de las jaculatorias de un bloque.
  static ParteRosario _sinOracion(ParteRosario parte, String id) => switch (parte) {
        ParteLibre() => parte.copyWith(elementos: [
            for (final e in parte.elementos)
              if (e.oracionId != id) e,
          ]),
        BloqueMisterios() => parte.copyWith(jaculatorias: [
            for (final j in parte.jaculatorias)
              if (j != id) j,
          ]),
      };

  Future<void> eliminarOracion(String id) {
    if (_esProtegida(id)) throw StateError('Una oración de la app no se puede eliminar.');
    _oraciones = [
      for (final o in _oraciones)
        if (o.id != id) o,
    ];
    _rosarios = [
      for (final r in _rosarios) r.copyWith(partes: [for (final p in r.partes) _sinOracion(p, id)]),
    ];
    return _persistir();
  }

  /// Una copia de [parte] con identificadores nuevos.
  ParteRosario copiarParte(ParteRosario parte) => switch (parte) {
        ParteLibre() => ParteLibre(
            id: nuevoId(),
            nombre: parte.nombre,
            misterios: parte.misterios,
            elementos: List<ElementoParte>.unmodifiable([
              for (final e in parte.elementos) ElementoParte(id: nuevoId(), oracionId: e.oracionId, veces: e.veces),
            ]),
          ),
        BloqueMisterios() => BloqueMisterios(
            id: nuevoId(),
            anuncio: parte.anuncio,
            avesMarias: parte.avesMarias,
            jaculatorias: parte.jaculatorias,
          ),
      };

  Future<Rosario> crearRosario(String nombre, {Rosario? base}) async {
    final rosario = Rosario(
      id: nuevoId(),
      nombre: nombre.trim(),
      tipo: TipoRosario.propio,
      partes: base == null ? const [] : List<ParteRosario>.unmodifiable([for (final p in base.partes) copiarParte(p)]),
    );
    _rosarios = [..._rosarios, rosario];
    await _persistir();
    return rosario;
  }

  Future<void> guardarRosario(Rosario rosario) {
    if (rosario.esProtegido) throw StateError('Un rosario protegido no se puede modificar.');
    final existe = _rosarios.any((r) => r.id == rosario.id);
    _rosarios = existe ? [for (final r in _rosarios) r.id == rosario.id ? rosario : r] : [..._rosarios, rosario];
    return _persistir();
  }

  Future<void> eliminarRosario(String id) {
    if (rosarioPorId(id)?.esProtegido ?? false) throw StateError('Un rosario protegido no se puede eliminar.');
    _rosarios = [
      for (final r in _rosarios)
        if (r.id != id) r,
    ];
    return _persistir();
  }

  Future<Rosario> duplicarRosario(String id) {
    final base = rosarioPorId(id);
    if (base == null) throw StateError('El rosario no existe.');
    const sufijo = ' (copia)';
    final limite = LimitesBiblioteca.nombre - sufijo.length;
    final nombre = base.nombre.length > limite ? base.nombre.substring(0, limite) : base.nombre;
    return crearRosario('$nombre$sufijo', base: base);
  }
}
```

`lib/screens/constructor_rosario_screen.dart` (puente temporal hasta la R7; un bloque se muestra como la parte libre que reza, sin poder editarse):

1. En `_agregarParte`, cambiar `final parte = ParteRosario(` por `final parte = ParteLibre(`.
2. Cambiar la firma `Future<void> _agregarOracion(Rosario r, ParteRosario parte) async {` por `Future<void> _agregarOracion(Rosario r, ParteLibre parte) async {`.
3. En `_duplicarParte`, reemplazar las líneas

```dart
    final biblioteca = context.read<BibliotecaService>();
    final copia = ParteRosario(
      id: biblioteca.nuevoId(),
      nombre: parte.nombre,
      misterios: parte.misterios,
      elementos: [
        for (final e in parte.elementos)
          ElementoParte(id: biblioteca.nuevoId(), oracionId: e.oracionId, veces: e.veces),
      ],
    );
```

por

```dart
    final copia = context.read<BibliotecaService>().copiarParte(parte);
```

4. Cambiar la firma `Future<void> _cambiarVeces(Rosario r, ParteRosario parte, ElementoParte elemento, String titulo) async {` por `Future<void> _cambiarVeces(Rosario r, ParteLibre parte, ElementoParte elemento, String titulo) async {`.
5. Reemplazar el `itemBuilder` completo del `ReorderableListView.builder` de `build` por:

```dart
        itemBuilder: (context, i) {
          final parte = partes[i];
          // Puente hasta el constructor de tarjetas: un bloque se ve como la parte libre que reza y no se edita.
          final libre = switch (parte) {
            ParteLibre() => parte,
            BloqueMisterios() => expandirBloque(parte),
          };
          return TramoCamino(
            key: ValueKey(parte.id),
            primero: i == 0,
            ultimo: !editable && i == partes.length - 1,
            repite: libre.misterios.vueltas > 1,
            child: _TarjetaParte(
              parte: libre,
              indice: i,
              total: partes.length,
              editable: editable && parte is ParteLibre,
              abierta: _abiertas.contains(parte.id),
              oraciones: oraciones,
              onAlternar: () => setState(
                () => _abiertas.contains(parte.id) ? _abiertas.remove(parte.id) : _abiertas.add(parte.id),
              ),
              onCambiarParte: (nueva, {aviso}) => _aplicar(rosario, reemplazarParte(rosario, nueva), aviso: aviso),
              onMover: (destino) => _aplicar(rosario, moverParte(rosario, i, destino)),
              onDuplicar: () => _duplicarParte(rosario, parte),
              onEliminar: () => _aplicar(rosario, quitarParte(rosario, parte.id), aviso: 'Se eliminó "${parte.nombre}"'),
              onAgregarOracion: () => _agregarOracion(rosario, libre),
              onEditar: () async {
                final editada = await EditorParteScreen.abrir(context, libre);
                if (editada != null && mounted) await _aplicar(rosario, reemplazarParte(rosario, editada));
              },
              onCambiarVeces: (elemento, titulo) => _cambiarVeces(rosario, libre, elemento, titulo),
            ),
          );
        },
```

6. En `_TarjetaParte`, cambiar `final ParteRosario parte;` por `final ParteLibre parte;` y `final void Function(ParteRosario nueva, {String? aviso}) onCambiarParte;` por `final void Function(ParteLibre nueva, {String? aviso}) onCambiarParte;`.

`lib/screens/editor_parte_screen.dart`:

1. `final ParteRosario parte;` → `final ParteLibre parte;`
2. `static Future<ParteRosario?> abrir(BuildContext context, ParteRosario parte) {` → `static Future<ParteLibre?> abrir(BuildContext context, ParteLibre parte) {`
3. `return Navigator.of(context).push<ParteRosario>(` → `return Navigator.of(context).push<ParteLibre>(`
4. `return PopScope<ParteRosario>(` → `return PopScope<ParteLibre>(`

- [ ] **Step 11: Ajustar las pruebas existentes a la clase sellada**

Solo cambian nombres y conversiones; lo que verifican queda igual.

- `test/models/rosario_test.dart`: en 'un rosario completo se guarda y se recupera', `ParteRosario(` → `ParteLibre(` y las dos líneas finales pasan a `expect((copia.partes.first as ParteLibre).elementos.first.oracionId, 'app:avemaria');` y `expect((copia.partes.first as ParteLibre).elementos.first.veces, 10);`. En 'las listas de partes y elementos no se pueden modificar', `ParteRosario(id: 'p1'` → `ParteLibre(id: 'p1'` y `ParteRosario.fromJson(partes.first.toJson())` → `ParteLibre.fromJson(partes.first.toJson())`.
- `test/logic/motor_rosario_test.dart`: en `conParte`, `ParteRosario(` → `ParteLibre(`.
- `test/logic/edicion_rosario_test.dart`: `ParteRosario parte(String id, [List<String> elementos = const []]) => ParteRosario(` → `ParteLibre parte(String id, [List<String> elementos = const []]) => ParteLibre(`.
- `test/services/biblioteca_service_test.dart`: `ParteRosario parteCon(String oracionId) => ParteRosario(` → `ParteLibre parteCon(String oracionId) => ParteLibre(`; las dos líneas `biblioteca.rosarioPorId(r.id)!.partes.single.elementos` → `(biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos`.
- `test/data/plantillas_rosario_test.dart`:
  - en 'todas sus oraciones existen', el bucle interior pasa a `for (final id in parte.oracionesElegidas) { expect(oraciones[id], isNotNull, reason: '${p.rosario.nombre}: $id'); }`;
  - en `idsDe`, la línea `for (final e in parte.elementos) e.oracionId,` pasa a `...parte.oracionesElegidas,`;
  - en 'las plantillas sin validar…', `x.elementos.any((e) => e.oracionId == idDeApp('credo'))` pasa a `x.oracionesElegidas.contains(idDeApp('credo'))`.
- `test/screens/constructor_rosario_screen_test.dart`: cada `ParteRosario(` → `ParteLibre(` (incluida la firma `ParteRosario parte(String id, String nombre) => ParteRosario(` → `ParteLibre parte(String id, String nombre) => ParteLibre(`); cada `biblioteca.rosarioPorId(r.id)!.partes.single.elementos` → `(biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).elementos`; `partes[1].elementos.single.id` → `(partes[1] as ParteLibre).elementos.single.id`; `biblioteca.rosarioPorId(r.id)!.partes.single.misterios.vueltas` → `(biblioteca.rosarioPorId(r.id)!.partes.single as ParteLibre).misterios.vueltas`.
- `test/screens/editor_parte_screen_test.dart`: `late List<ParteRosario?> resultados;` → `late List<ParteLibre?> resultados;`; `const base = ParteRosario(` → `const base = ParteLibre(`; `{ParteRosario parte = base}` → `{ParteLibre parte = base}`.
- `test/screens/mis_oraciones_screen_test.dart` y `test/screens/oracion_form_screen_test.dart`: `ParteRosario(id: 'p'` → `ParteLibre(id: 'p'`.

- [ ] **Step 12: Ver que pasan y que lo protegido no se tocó**

Run: `flutter test test/logic/pasos_tradicional_test.dart`
Expected: `All tests passed!` — el tradicional expresado con `BloqueMisterios` produce los mismos 93 pasos.

Run: `flutter test test/models/rosario_test.dart test/logic/ test/services/ test/data/`
Expected: `All tests passed!`.

Run: `git diff --exit-code 5f6a71f -- test/logic/pasos_tradicional_test.dart test/fixtures/pasos_tradicional.json test/support/resumen_pasos.dart lib/data/oraciones.dart`
Expected: sin salida (código 0).

Run: `git diff -- lib/data/plantillas_rosario.dart`
Expected: solo cambia `ParteRosario` por `ParteLibre` en `_parte`.

- [ ] **Step 13: Suite completa y guardar**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

```bash
git add lib/models/rosario.dart lib/logic/rosario_session.dart lib/data/rosario_tradicional.dart lib/data/plantillas_rosario.dart lib/logic/edicion_rosario.dart lib/services/biblioteca_service.dart lib/screens/constructor_rosario_screen.dart lib/screens/editor_parte_screen.dart
git add test/models/rosario_test.dart test/logic/motor_rosario_test.dart test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart test/data/plantillas_rosario_test.dart test/screens/constructor_rosario_screen_test.dart test/screens/editor_parte_screen_test.dart test/screens/mis_oraciones_screen_test.dart test/screens/oracion_form_screen_test.dart
git commit -m "feat: bloques de 5 misterios en el modelo y el motor, con el tradicional intacto" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R2: Archivo versión 2 que abre la versión 1 sin pérdida

**Files:**
- Modify: `lib/services/almacen_rosarios.dart`
- Test: `test/services/almacen_rosarios_test.dart`, `test/services/archivo_version_1_test.dart`

**Interfaces:**
- Consumes: `ParteRosario.fromJson` (sin `tipo` → `ParteLibre`), `Rosario.toJson`, `test/fixtures/datos_version_1.json` (R1).
- Produces: `AlmacenArchivo` escribe `{"version": 2, ...}`, lee las versiones 1 y 2 y trata cualquier otra como archivo dañado. Sin cambios en `DatosUsuario` ni en `AlmacenRosarios`.

- [ ] **Step 1: Escribir las pruebas**

En `test/services/almacen_rosarios_test.dart`, cambiar en 'el archivo guarda su versión' la línea `expect(json['version'], 1);` por `expect(json['version'], 2);`, y agregar al final de `main()`:

```dart
  test('un rosario con bloques de misterios se guarda y se vuelve a leer', () async {
    final conBloques = Rosario(id: 'r2', nombre: 'Con bloques', tipo: TipoRosario.propio, partes: [
      BloqueMisterios(id: 'b1', anuncio: const AnuncioDelDia(), avesMarias: 7, jaculatorias: const ['app:oh_jesus']),
      const ParteLibre(
        id: 'p1',
        nombre: 'Final',
        elementos: [ElementoParte(id: 'e1', oracionId: 'app:salve')],
        misterios: SinMisterios(vueltas: 2),
      ),
      BloqueMisterios(id: 'b2', anuncio: AnuncioMeditaciones(const ['Uno', 'Dos', 'Tres', 'Cuatro', 'Cinco'])),
    ]);
    await almacen.guardar(DatosUsuario(rosarios: [conBloques]));
    final leido = (await AlmacenArchivo(carpeta).leer()).rosarios.single;
    expect(leido.toJson(), conBloques.toJson());
    expect(leido.partes.map((p) => p.runtimeType), [BloqueMisterios, ParteLibre, BloqueMisterios]);
  });

  test('una versión que no conoce sigue el camino del archivo dañado', () async {
    await almacen.guardar(const DatosUsuario(oraciones: [oracion]));
    await almacen.guardar(const DatosUsuario(oraciones: [oracion], rosarios: [rosario]));
    archivo('rosarios_usuario.json').writeAsStringSync(jsonEncode({'version': 3, 'oraciones': [], 'rosarios': []}));

    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.oraciones.single.id, 'o1');
    expect(archivo('rosarios_usuario.danado').existsSync(), isTrue);
  });

  test('una versión que no conoce y sin respaldo empieza vacía y lo avisa', () async {
    archivo('rosarios_usuario.json').writeAsStringSync(jsonEncode({'version': 3, 'oraciones': [], 'rosarios': []}));
    final datos = await almacen.leer();
    expect(datos.recuperado, isTrue);
    expect(datos.rosarios, isEmpty);
  });
```

En `test/services/archivo_version_1_test.dart`, agregar los imports

```dart
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
```

y al final de `main()`:

```dart
  test('cada parte de la versión 1 se lee como parte libre con su fuente de misterios', () async {
    final partes = (await AlmacenArchivo(carpeta).leer()).rosarios.first.partes;
    expect(partes.every((p) => p is ParteLibre), isTrue);
    final libres = partes.cast<ParteLibre>();
    expect((libres[0].misterios as SinMisterios).vueltas, 1);
    expect(libres[0].elementos.map((e) => (e.oracionId, e.veces)), [('app:inicio', 1), ('mi9k2a8f-0', 3)]);
    expect(libres[1].misterios, isA<MisteriosDelDia>());
    expect((libres[2].misterios as GrupoMisterios).tipo, TipoMisterio.dolorosos);
    expect((libres[3].misterios as MeditacionesPropias).textos, ['Por la paz', 'Por los enfermos']);
    expect((libres[4].misterios as SinMisterios).vueltas, 3);
  });

  test('el siguiente guardado escribe la versión 2 con el tipo de cada parte', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final json = jsonDecode(principal().readAsStringSync()) as Map<String, dynamic>;
    expect(json['version'], 2);
    final partes = [
      for (final r in (json['rosarios'] as List).cast<Map<String, dynamic>>())
        ...(r['partes'] as List).cast<Map<String, dynamic>>(),
    ];
    expect(partes, hasLength(5));
    expect(partes.map((p) => p['tipo']).toSet(), {'libre'});
  });

  test('el primer guardado deja el archivo de la versión 1 como respaldo', () async {
    final almacen = AlmacenArchivo(carpeta);
    await almacen.guardar(await almacen.leer());
    final respaldo = File('${carpeta.path}/rosarios_usuario.bak').readAsStringSync();
    expect(jsonDecode(respaldo), jsonDecode(_referencia.readAsStringSync()));
  });
```

- [ ] **Step 2: Ver que fallan**

Run: `flutter test test/services/almacen_rosarios_test.dart test/services/archivo_version_1_test.dart`
Expected: FAIL en 'el archivo guarda su versión' y en 'el siguiente guardado escribe la versión 2…' (todavía escribe la 1). Las pruebas de bloques, de la versión 3 y del respaldo ya pasan: fijan lo que no debe cambiar.

- [ ] **Step 3: Implementar**

En `lib/services/almacen_rosarios.dart`, reemplazar

```dart
  static const int _version = 1;
```

por

```dart
  /// Versión que se escribe. En la 2 cada parte dice si es libre o un bloque de misterios.
  static const int _version = 2;

  /// La versión 1 se sigue leyendo sin pérdida: sus partes no tenían tipo y todas eran libres.
  static const Set<int> _versionesQueSeLeen = {1, _version};
```

y en `_interpretar`, reemplazar

```dart
    if (json['version'] != _version) throw const FormatException('Versión desconocida');
```

por

```dart
    if (!_versionesQueSeLeen.contains(json['version'])) throw const FormatException('Versión desconocida');
```

- [ ] **Step 4: Ver que pasan**

Run: `flutter test test/services/`
Expected: `All tests passed!`

Run: `git diff --exit-code -- test/fixtures/datos_version_1.json`
Expected: sin salida.

- [ ] **Step 5: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!`

```bash
git add lib/services/almacen_rosarios.dart test/services/almacen_rosarios_test.dart test/services/archivo_version_1_test.dart
git commit -m "feat: archivo de datos versión 2 que abre la versión 1 sin pérdida" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R3: Edición de bloques, rosario en blanco y resúmenes en palabras

**Files:**
- Modify: `lib/models/oracion.dart`, `lib/logic/edicion_rosario.dart`, `lib/services/biblioteca_service.dart`
- Test: `test/logic/edicion_rosario_test.dart`, `test/services/biblioteca_service_test.dart`

**Interfaces:**
- Consumes: `ParteLibre`, `BloqueMisterios`, `AnuncioDelDia`, `SinAnuncio`, `FuenteMisterios`, `construirPasos` (R1).
- Produces:
  - `LimitesBiblioteca.avesMarias = 99`, `LimitesBiblioteca.jaculatorias = 50`.
  - En `lib/logic/edicion_rosario.dart`: `Rosario insertarDespues(Rosario r, String id, ParteRosario copia)`; `ParteLibre cambiarVueltas(ParteLibre p, int vueltas)` (1 a 20, solo con `SinMisterios`); `BloqueMisterios cambiarAvesMarias(BloqueMisterios b, int avesMarias)` (1 a 99); `BloqueMisterios agregarJaculatoria(BloqueMisterios b, String oracionId)` (hasta 50); `BloqueMisterios quitarJaculatoria(BloqueMisterios b, int indice)`; `BloqueMisterios moverJaculatoria(BloqueMisterios b, int desde, int hasta)`; `String resumenParte(ParteRosario parte, Map<String, Oracion> oraciones)`.
  - `motivoParaNoRezar` con el mensaje largo: `'Este rosario es muy largo: tiene N pasos y el máximo es de 1000. Quita alguna parte o reduce las veces para poder rezarlo.'` (empieza igual que antes: `'Este rosario es muy largo'`).
  - `Future<Rosario> BibliotecaService.crearRosarioEnBlanco(String nombre, {required bool anunciarMisteriosDelDia})`.

- [ ] **Step 1: Escribir las pruebas de edición**

En `test/logic/edicion_rosario_test.dart`, agregar los imports

```dart
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
```

cambiar en 'explica por qué no se puede rezar' la última línea por

```dart
    expect(
      motivoParaNoRezar(largo, oracionesDeLaApp),
      'Este rosario es muy largo: tiene 1980 pasos y el máximo es de 1000. '
      'Quita alguna parte o reduce las veces para poder rezarlo.',
    );
```

y agregar al final de `main()`:

```dart
  BloqueMisterios bloque([List<String> jaculatorias = const []]) => BloqueMisterios(id: 'b', jaculatorias: jaculatorias);

  test('las Ave Marías de un bloque van de 1 a 99', () {
    expect(cambiarAvesMarias(bloque(), 150).avesMarias, 99);
    expect(cambiarAvesMarias(bloque(), 0).avesMarias, 1);
    expect(cambiarAvesMarias(bloque(), 7).avesMarias, 7);
  });

  test('agregar, mover y quitar jaculatorias', () {
    var b = agregarJaculatoria(bloque(), idDeApp('maria_madre'));
    b = agregarJaculatoria(b, idDeApp('oh_jesus'));
    expect(b.jaculatorias, [idDeApp('maria_madre'), idDeApp('oh_jesus')]);
    b = moverJaculatoria(b, 1, 0);
    expect(b.jaculatorias, [idDeApp('oh_jesus'), idDeApp('maria_madre')]);
    expect(quitarJaculatoria(b, 0).jaculatorias, [idDeApp('maria_madre')]);
  });

  test('un bloque admite hasta 50 jaculatorias', () {
    final lleno = bloque(List.filled(LimitesBiblioteca.jaculatorias, idDeApp('gloria')));
    expect(agregarJaculatoria(lleno, idDeApp('oh_jesus')).jaculatorias, hasLength(50));
  });

  test('una parte libre se repite de 1 a 20 veces y una de plantilla conserva sus misterios', () {
    expect((cambiarVueltas(parte('a'), 25).misterios as SinMisterios).vueltas, 20);
    expect((cambiarVueltas(parte('a'), 0).misterios as SinMisterios).vueltas, 1);
    final conMeditaciones = parte('a').copyWith(misterios: const MeditacionesPropias(['Una', 'Dos']));
    expect(cambiarVueltas(conMeditaciones, 5).misterios, same(conMeditaciones.misterios));
  });

  test('la copia de una parte queda justo después del original', () {
    final r = insertarDespues(rosario([parte('a'), parte('b')]), 'a', parte('copia'));
    expect(r.partes.map((p) => p.id), ['a', 'copia', 'b']);
    expect(insertarDespues(rosario([parte('a')]), 'no-existe', parte('z')).partes.map((p) => p.id), ['a', 'z']);
  });

  group('resumen en palabras', () {
    final oraciones = {...oracionesDeLaApp, 'mia': const Oracion(id: 'mia', titulo: 'Por mi familia', texto: 'Señor')};

    test('un bloque dice sus misterios, sus Ave Marías y sus jaculatorias', () {
      expect(
        resumenParte(BloqueMisterios(id: 'b', jaculatorias: [idDeApp('oh_jesus')]), oraciones),
        '5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: Oh, Jesús mío',
      );
      expect(resumenParte(BloqueMisterios(id: 'b', avesMarias: 1), oraciones), '5 misterios · Padre Nuestro, 1 Ave María y Gloria');
    });

    test('una parte libre dice sus oraciones, sus veces y cuántas veces se repite', () {
      final p = ParteLibre(
        id: 'p',
        nombre: 'P',
        elementos: [ElementoParte(id: '1', oracionId: idDeApp('inicio')), const ElementoParte(id: '2', oracionId: 'mia', veces: 3)],
        misterios: const SinMisterios(vueltas: 2),
      );
      expect(resumenParte(p, oraciones), 'Señal de la Cruz, Por mi familia (3 veces) · Se repite 2 veces');
    });

    test('con más de tres oraciones dice cuántas faltan', () {
      final p = parte('a', ['1', '2', '3', '4']);
      expect(resumenParte(p, oraciones), 'Gloria, Gloria, Gloria y 1 más');
    });

    test('una parte vacía lo dice', () {
      expect(resumenParte(parte('a'), oraciones), 'Sin oraciones todavía');
    });

    test('una parte de una plantilla dice lo que anuncia', () {
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const GrupoMisterios(TipoMisterio.dolorosos)), oraciones),
        'Gloria · Anuncia los misterios dolorosos',
      );
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const MisteriosDelDia()), oraciones),
        'Gloria · Anuncia los misterios del día',
      );
      expect(
        resumenParte(parte('a', ['1']).copyWith(misterios: const MeditacionesPropias(['1', '2', '3', '4', '5', '6', '7'])), oraciones),
        'Gloria · 7 meditaciones',
      );
    });
  });
```

- [ ] **Step 2: Escribir la prueba del rosario en blanco**

En `test/services/biblioteca_service_test.dart`, agregar al final de `main()`:

```dart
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
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart`
Expected: FAIL al compilar: `cambiarAvesMarias`, `resumenParte`, `crearRosarioEnBlanco` y `LimitesBiblioteca.jaculatorias` no existen.

- [ ] **Step 4: Implementar**

En `lib/models/oracion.dart`, dentro de `LimitesBiblioteca`, agregar después de `static const int vueltas = 20;`:

```dart
  static const int avesMarias = 99;
  static const int jaculatorias = 50;
```

Reemplazar `lib/logic/edicion_rosario.dart` completo:

```dart
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

List<T> _mover<T>(List<T> lista, int desde, int hasta) {
  final copia = [...lista];
  final elemento = copia.removeAt(desde);
  copia.insert(hasta.clamp(0, copia.length), elemento);
  return copia;
}

Rosario moverParte(Rosario r, int desde, int hasta) => r.copyWith(partes: _mover(r.partes, desde, hasta));

Rosario agregarParte(Rosario r, ParteRosario parte) => r.copyWith(partes: [...r.partes, parte]);

Rosario reemplazarParte(Rosario r, ParteRosario parte) =>
    r.copyWith(partes: [for (final p in r.partes) p.id == parte.id ? parte : p]);

Rosario quitarParte(Rosario r, String id) => r.copyWith(partes: [
      for (final p in r.partes)
        if (p.id != id) p,
    ]);

/// Pone [copia] justo después de la parte [id]; si no la encuentra, al final.
Rosario insertarDespues(Rosario r, String id, ParteRosario copia) {
  final partes = [...r.partes];
  final i = partes.indexWhere((p) => p.id == id);
  partes.insert(i < 0 ? partes.length : i + 1, copia);
  return r.copyWith(partes: partes);
}

ParteLibre moverElemento(ParteLibre p, int desde, int hasta) => p.copyWith(elementos: _mover(p.elementos, desde, hasta));

ParteLibre agregarElemento(ParteLibre p, ElementoParte e) => p.copyWith(elementos: [...p.elementos, e]);

ParteLibre quitarElemento(ParteLibre p, String id) => p.copyWith(elementos: [
      for (final e in p.elementos)
        if (e.id != id) e,
    ]);

ParteLibre cambiarVeces(ParteLibre p, String id, int veces) => p.copyWith(elementos: [
      for (final e in p.elementos) e.id == id ? e.copyWith(veces: veces.clamp(1, LimitesBiblioteca.veces)) : e,
    ]);

/// Cuántas veces se repite una parte libre, de 1 a 20. Una parte que anuncia misterios (de una plantilla)
/// conserva los suyos.
ParteLibre cambiarVueltas(ParteLibre p, int vueltas) => switch (p.misterios) {
      SinMisterios() => p.copyWith(misterios: SinMisterios(vueltas: vueltas.clamp(1, LimitesBiblioteca.vueltas))),
      _ => p,
    };

BloqueMisterios cambiarAvesMarias(BloqueMisterios b, int avesMarias) =>
    b.copyWith(avesMarias: avesMarias.clamp(1, LimitesBiblioteca.avesMarias));

BloqueMisterios agregarJaculatoria(BloqueMisterios b, String oracionId) => b.jaculatorias.length >= LimitesBiblioteca.jaculatorias
    ? b
    : b.copyWith(jaculatorias: [...b.jaculatorias, oracionId]);

BloqueMisterios quitarJaculatoria(BloqueMisterios b, int indice) =>
    b.copyWith(jaculatorias: [...b.jaculatorias]..removeAt(indice));

BloqueMisterios moverJaculatoria(BloqueMisterios b, int desde, int hasta) =>
    b.copyWith(jaculatorias: _mover(b.jaculatorias, desde, hasta));

/// Lo que reza una parte, en palabras: "5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: …".
String resumenParte(ParteRosario parte, Map<String, Oracion> oraciones) => switch (parte) {
      BloqueMisterios() => _resumenBloque(parte, oraciones),
      ParteLibre() => _resumenLibre(parte, oraciones),
    };

String _resumenBloque(BloqueMisterios b, Map<String, Oracion> oraciones) {
  final aves = b.avesMarias == 1 ? '1 Ave María' : '${b.avesMarias} Ave Marías';
  final jaculatorias = [
    for (final id in b.jaculatorias)
      if (oraciones[id] case final o?) o.titulo,
  ];
  return [
    '$misteriosPorGrupo misterios',
    'Padre Nuestro, $aves y Gloria',
    if (jaculatorias.isNotEmpty) 'Jaculatorias: ${jaculatorias.join(', ')}',
  ].join(' · ');
}

String _resumenLibre(ParteLibre p, Map<String, Oracion> oraciones) {
  final titulos = [
    for (final e in p.elementos)
      if (oraciones[e.oracionId] case final o?) e.veces == 1 ? o.titulo : '${o.titulo} (${e.veces} veces)',
  ];
  final lista = switch (titulos.length) {
    0 => 'Sin oraciones todavía',
    <= 3 => titulos.join(', '),
    final n => '${titulos.take(3).join(', ')} y ${n - 3} más',
  };
  final repeticion = switch (p.misterios) {
    SinMisterios(vueltas: 1) => null,
    SinMisterios(:final vueltas) => 'Se repite $vueltas veces',
    MisteriosDelDia() => 'Anuncia los misterios del día',
    GrupoMisterios(:final tipo) => 'Anuncia los misterios ${tipo.nombre.toLowerCase()}',
    MeditacionesPropias(:final textos) => textos.length == 1 ? '1 meditación' : '${textos.length} meditaciones',
  };
  return [lista, if (repeticion != null) repeticion].join(' · ');
}

/// Por qué no se puede rezar este rosario, o `null` si está listo. Siempre dice qué hacer.
String? motivoParaNoRezar(Rosario r, Map<String, Oracion> oraciones) {
  final pasos = construirPasos(rosario: r, oraciones: oraciones).length;
  if (pasos == 0) return 'Agrega al menos una oración para poder rezar.';
  if (pasos > LimitesBiblioteca.pasos) {
    return 'Este rosario es muy largo: tiene $pasos pasos y el máximo es de ${LimitesBiblioteca.pasos}. '
        'Quita alguna parte o reduce las veces para poder rezarlo.';
  }
  return null;
}
```

En `lib/services/biblioteca_service.dart`, agregar después del método `crearRosario`:

```dart
  /// Un rosario nuevo con un bloque de 5 misterios: Padre Nuestro, 10 Ave Marías y Gloria, sin jaculatorias.
  /// Con [anunciarMisteriosDelDia], cada misterio empieza anunciando el que toca ese día.
  Future<Rosario> crearRosarioEnBlanco(String nombre, {required bool anunciarMisteriosDelDia}) async {
    final rosario = Rosario(
      id: nuevoId(),
      nombre: nombre.trim(),
      tipo: TipoRosario.propio,
      partes: List<ParteRosario>.unmodifiable([
        BloqueMisterios(
          id: nuevoId(),
          anuncio: anunciarMisteriosDelDia ? const AnuncioDelDia() : const SinAnuncio(),
        ),
      ]),
    );
    _rosarios = [..._rosarios, rosario];
    await _persistir();
    return rosario;
  }
```

- [ ] **Step 5: Ver que pasan**

Run: `flutter test test/logic/ test/services/`
Expected: `All tests passed!`

- [ ] **Step 6: Suite completa y guardar**

Run: `flutter analyze` y `flutter test`
Expected: `No issues found!` y `All tests passed!` (las pruebas del constructor anterior buscan `textContaining('Este rosario es muy largo')`, que sigue valiendo).

```bash
git add lib/models/oracion.dart lib/logic/edicion_rosario.dart lib/services/biblioteca_service.dart test/logic/edicion_rosario_test.dart test/services/biblioteca_service_test.dart
git commit -m "feat: edición de bloques, rosario en blanco con 5 misterios y resúmenes en palabras" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task R4: Letra, espacios y encabezados en el tema

**Files:**
- Modify: `lib/theme/app_tokens.dart`, `lib/theme/app_theme.dart`
- Create: `lib/widgets/titulo_seccion.dart`
- Test: `test/theme/app_theme_test.dart`, `test/app_test.dart`, `test/widgets/titulo_seccion_test.dart`

**Interfaces:**
- Consumes: `AppTokens`, `AppTheme`.
- Produces:
  - `AppTokens.textoNormal = 17`, `AppTokens.interlineado = 1.4`, `AppTokens.tituloTarjeta = 20`, `AppTokens.entreTarjetas = 24`, `AppTokens.dentroDeTarjeta = 16`, `AppTokens.elevacionTarjeta = 1`.
  - `AppTheme.letraOraciones = 'Lora'`; `TextStyle AppTheme.tituloTarjeta(BuildContext)`, `AppTheme.resumen(BuildContext)`, `AppTheme.encabezado(BuildContext)`, `AppTheme.nombreApp(BuildContext)`.
  - `TituloSeccion(String texto)` en `lib/widgets/titulo_seccion.dart`: encabezado para el lector de pantalla.
  - En todos los temas, `textTheme.bodyLarge` mide 17 con interlineado 1.4 y `cardTheme.elevation` es `AppTokens.elevacionTarjeta`.

- [ ] **Step 1: Invocar Frontend Design**

Invocar `frontend-design:frontend-design` con la sección 6 del diseño. La dirección es pulir el estilo actual: sin colores nuevos, con la escala de esta tarea. Usarlo para revisar que la escala (17/1.4, 20 en seminegrita, 24 y 16) sea coherente; los valores de esta tarea son los que se implementan.

- [ ] **Step 2: Escribir las pruebas**

En `test/theme/app_theme_test.dart`, agregar el import `import 'package:app_resar_rosario/theme/app_tokens.dart';`, cambiar la prueba E4 por

```dart
  test('el tema no escala el texto: el tamaño se aplica una sola vez en la app (E4)', () {
    expect(AppTheme.claro().textTheme.bodyLarge!.fontSize, AppTokens.textoNormal);
  });
```

y agregar al final de `main()`:

```dart
  test('el texto normal mide 17 con interlineado de 1.4 en todos los temas', () {
    for (final tema in [AppTheme.claro(), AppTheme.oscuro(), AppTheme.claro(altoContraste: true), AppTheme.oscuro(altoContraste: true)]) {
      expect(tema.textTheme.bodyLarge!.fontSize, 17);
      expect(tema.textTheme.bodyLarge!.height, 1.4);
    }
  });

  testWidgets('títulos de tarjeta de 20 en seminegrita, resúmenes en tono suave y Lora en el nombre', (tester) async {
    late TextStyle titulo;
    late TextStyle resumen;
    late TextStyle encabezado;
    late TextStyle nombre;
    late ColorScheme esquema;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Builder(builder: (context) {
        titulo = AppTheme.tituloTarjeta(context);
        resumen = AppTheme.resumen(context);
        encabezado = AppTheme.encabezado(context);
        nombre = AppTheme.nombreApp(context);
        esquema = Theme.of(context).colorScheme;
        return const SizedBox.shrink();
      }),
    ));
    expect(titulo.fontSize, 20);
    expect(titulo.fontWeight, FontWeight.w600);
    expect(resumen.fontSize, 17);
    expect(resumen.color, esquema.onSurfaceVariant);
    expect(encabezado.color, esquema.primary);
    expect(nombre.fontFamily, 'Lora');
  });

  test('todas las tarjetas comparten borde y sombra', () {
    for (final tema in [AppTheme.claro(), AppTheme.oscuro(), AppTheme.claro(altoContraste: true)]) {
      expect(tema.cardTheme.elevation, AppTokens.elevacionTarjeta);
      expect((tema.cardTheme.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(AppTokens.radioL));
    }
  });
```

En `test/app_test.dart`, agregar el import `import 'package:app_resar_rosario/theme/app_tokens.dart';` y en 'el tamaño de texto se aplica una sola vez (E4)' cambiar `expect(Theme.of(contexto).textTheme.bodyLarge!.fontSize, 16);` por `expect(Theme.of(contexto).textTheme.bodyLarge!.fontSize, AppTokens.textoNormal);`.

`test/widgets/titulo_seccion_test.dart`:

```dart
import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/titulo_seccion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('un título de sección se anuncia como encabezado', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.claro(), home: const Scaffold(body: TituloSeccion('Jaculatorias'))));
      expect(tester.getSemantics(find.text('Jaculatorias')), containsSemantics(label: 'Jaculatorias', isHeader: true));
    } finally {
      semantica.dispose();
    }
  });
}
```

- [ ] **Step 3: Ver que fallan**

Run: `flutter test test/theme/app_theme_test.dart test/app_test.dart test/widgets/titulo_seccion_test.dart`
Expected: FAIL al compilar (`AppTokens.textoNormal`, `AppTheme.tituloTarjeta` y `TituloSeccion` no existen).

- [ ] **Step 4: Implementar los tokens**

En `lib/theme/app_tokens.dart`, agregar después de `static double margenLateral(...)`:

```dart
  /// Letra normal de la interfaz y su interlineado.
  static const double textoNormal = 17;
  static const double interlineado = 1.4;

  /// Título de una tarjeta, en seminegrita.
  static const double tituloTarjeta = 20;

  /// Espacio entre dos tarjetas y relleno dentro de cada una.
  static const double entreTarjetas = espacioL;
  static const double dentroDeTarjeta = espacioM;

  /// Sombra de todas las tarjetas.
  static const double elevacionTarjeta = 1;
```

- [ ] **Step 5: Implementar el tema**

Reemplazar `lib/theme/app_theme.dart` completo:

```dart
import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'seccion_colores.dart';

/// Temas de la app. El tamaño de letra NO se escala aquí: lo hace `MaterialApp.builder`.
abstract final class AppTheme {
  static const Color semilla = Color(0xFF1E3A8A);

  /// Letra de las oraciones y del nombre "Santo Rosario".
  static const String letraOraciones = 'Lora';

  static ThemeData claro({bool altoContraste = false, bool botonesGrandes = false}) =>
      _crear(Brightness.light, altoContraste: altoContraste, botonesGrandes: botonesGrandes);

  static ThemeData oscuro({bool altoContraste = false, bool botonesGrandes = false}) =>
      _crear(Brightness.dark, altoContraste: altoContraste, botonesGrandes: botonesGrandes);

  /// Estilo del texto de las oraciones.
  static TextStyle oracion(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!.copyWith(fontFamily: letraOraciones, fontSize: 18, height: 1.6);

  /// El nombre "Santo Rosario", con la letra de las oraciones.
  static TextStyle nombreApp(BuildContext context) =>
      Theme.of(context).textTheme.displaySmall!.copyWith(fontFamily: letraOraciones, fontWeight: FontWeight.w500);

  /// Título de una tarjeta: 20 puntos en seminegrita.
  static TextStyle tituloTarjeta(BuildContext context) => Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: AppTokens.tituloTarjeta,
        fontWeight: FontWeight.w600,
        height: 1.3,
      );

  /// Resumen o texto de apoyo: la letra normal en un tono más suave.
  static TextStyle resumen(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

  /// Encabezado de una sección dentro de una pantalla.
  static TextStyle encabezado(BuildContext context) => Theme.of(context).textTheme.titleMedium!.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w600,
      );

  static ThemeData _crear(Brightness brillo, {required bool altoContraste, required bool botonesGrandes}) {
    final esquema = ColorScheme.fromSeed(
      seedColor: semilla,
      brightness: brillo,
      contrastLevel: altoContraste ? 1.0 : 0.0,
    );
    final alto = botonesGrandes ? AppTokens.botonGrande : AppTokens.botonNormal;
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radioM));
    const textoBoton = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
    final base = ThemeData(colorScheme: esquema);
    // Tamaños de la escala M3 con los colores del tema, en el mismo orden que ThemeData.localize.
    // Al revés (base.merge(englishLike)) se pierde el color: esos estilos tienen inherit: false.
    final textos = Typography.englishLike2021.merge(base.textTheme);

    return base.copyWith(
      // El texto normal de la interfaz: 17 puntos con interlineado de 1.4.
      textTheme: textos.copyWith(
        bodyLarge: textos.bodyLarge!.copyWith(fontSize: AppTokens.textoNormal, height: AppTokens.interlineado),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: Size(64, alto), shape: forma, textStyle: textoBoton),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: Size(64, alto), shape: forma, textStyle: textoBoton),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: Size(64, alto), shape: forma),
      ),
      // Todas las tarjetas comparten el mismo borde y la misma sombra.
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: AppTokens.elevacionTarjeta,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radioL),
          side: altoContraste ? BorderSide(color: esquema.onSurface, width: 2) : BorderSide.none,
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[SeccionesTema.para(brillo: brillo, altoContraste: altoContraste)],
    );
  }
}
```

`lib/widgets/titulo_seccion.dart`:

```dart
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Encabezado de una sección de la pantalla. El lector de pantalla lo anuncia como encabezado.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.espacioS),
        child: Text(texto, style: AppTheme.encabezado(context)),
      ),
    );
  }
}
```

- [ ] **Step 6: Ver que pasan**

Run: `flutter test test/theme/app_theme_test.dart test/app_test.dart test/widgets/titulo_seccion_test.dart`
Expected: `All tests passed!`

- [ ] **Step 7: Suite completa, con la matriz y la auditoría**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`. La letra de 17 hace crecer listas y formularios: si la matriz responsiva (`test/responsivo_test.dart`) o `test/pulido_test.dart` marcan un desborde, se corrige la causa en el código (texto dentro de `Expanded` o `Flexible`, etiqueta con `EtiquetaBoton`), nunca la prueba. Recordar la regla 13 del índice.

- [ ] **Step 8: Guardar**

Run: `graphify update .`

```bash
git add lib/theme/app_tokens.dart lib/theme/app_theme.dart lib/widgets/titulo_seccion.dart test/theme/app_theme_test.dart test/app_test.dart test/widgets/titulo_seccion_test.dart
git commit -m "feat: letra de 17 puntos, títulos de tarjeta y espacios del acabado en el tema" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Si en el Step 7 hubo que corregir pantallas, agregarlas también con su ruta explícita en el mismo `git add`.
