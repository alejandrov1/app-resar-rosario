# Voces naturales — Parte 2: el motor (N1, N2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Antes de empezar, leer el índice `docs/superpowers/plans/2026-11-21-voces-naturales.md` (Global Constraints, Reglas aprendidas y Ajustes respecto al spec) y el spec `docs/superpowers/specs/2026-11-21-voces-naturales-design.md`, sección 4. La N0 (compuerta) ya agregó `sherpa_onnx`, `audioplayers` y `crypto`; si la bitácora tiene un `Ruling:` de la N0 sobre su API, manda sobre el código de esta parte.

Ninguna prueba de esta parte carga `sherpa_onnx`, toca la red ni reproduce audio.

---

## Task N1: Las voces naturales y su descarga (`DescargaVoces`)

**Files:**
- Modify: `lib/models/voz.dart` (`VozDisponible.natural`)
- Create: `lib/logic/voces_naturales.dart`
- Create: `lib/services/descarga_voces.dart`
- Create: `test/support/voz_natural_falsa.dart`
- Test: `test/logic/voces_naturales_test.dart`, `test/services/descarga_voces_test.dart`

**Interfaces:**
- Consumes: `VozDisponible`, `TipoVoz` (`lib/models/voz.dart`).
- Produces:
  - `VozDisponible({required String nombre, required String idioma, TipoVoz tipo, bool natural = false})`; `natural` entra en `==` y `hashCode`.
  - En `lib/logic/voces_naturales.dart`: `class ArchivoModelo(String nombre, int bytes, String sha256)`, `const List<ArchivoModelo> archivosDelModelo`, `const int bytesDelModelo = 145295768`, `int megabytes(int bytes)`, `const String carpetaDelModelo = 'voces/supertonic-3-int8'`, `const String urlDeLaRelease`, `String get urlBaseVoces`, `String urlBaseSegun({required bool depuracion, required String prueba})`, `final List<VozDisponible> vocesNaturales` (10), `VozDisponible get vozNaturalPorOmision`, `int numeroEnElModelo(VozDisponible)`, `String nombreDeVozNatural(VozDisponible)`, `bool esVozNatural(({String nombre, String idioma})?)`, `enum EstadoDescarga { noDescargadas, descargando, listas, error }`, `enum ErrorDescarga { sinConexion, sinEspacio, danada, otro }`, `String mensajeDeErrorDeDescarga(ErrorDescarga)`.
  - En `lib/services/descarga_voces.dart`: `abstract interface class ClienteDescarga { Stream<List<int>> bajar(Uri direccion); void cerrar(); }`, `class ClienteDescargaHttp implements ClienteDescarga`, `class DescargaVoces extends ChangeNotifier` con `DescargaVoces({required Future<Directory> Function() carpetaDeDatos, ClienteDescarga Function()? cliente, List<ArchivoModelo> archivos = archivosDelModelo, String? urlBase, void Function()? alTerminar})`, `EstadoDescarga get estado`, `ErrorDescarga? get error`, `int get bytesListos`, `int get bytesTotales`, `bool get listas`, `Stream<void> get terminadas`, `Future<Directory> carpeta()`, `Future<void> revisar()`, `Future<void> descargar()`, `void cancelar()`, `Future<void> borrar()`.
  - En `test/support/voz_natural_falsa.dart`: `ClienteDescargaFalso` y `DescargaVocesFalsa`.

- [ ] **Step 1: Escribir las pruebas que fallan**

Crear `test/logic/voces_naturales_test.dart`:

```dart
import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el modelo son 7 archivos que suman 145295768 bytes: 145 MB', () {
    expect(archivosDelModelo, hasLength(7));
    expect(archivosDelModelo.fold<int>(0, (suma, a) => suma + a.bytes), bytesDelModelo);
    expect(megabytes(bytesDelModelo), 145);
    expect(archivosDelModelo.map((a) => a.nombre), [
      'duration_predictor.int8.onnx',
      'text_encoder.int8.onnx',
      'vector_estimator.int8.onnx',
      'vocoder.int8.onnx',
      'tts.json',
      'unicode_indexer.bin',
      'voice.bin',
    ]);
    expect(archivosDelModelo.every((a) => RegExp(r'^[0-9a-f]{64}$').hasMatch(a.sha256)), isTrue);
  });

  test('las 10 voces: Mujer 1 a 5 son las voces 0 a 4 del modelo y Hombre 1 a 5, las 5 a 9', () {
    expect(vocesNaturales, hasLength(10));
    expect(vocesNaturales.map(nombreDeVozNatural), [
      'Mujer 1', 'Mujer 2', 'Mujer 3', 'Mujer 4', 'Mujer 5', //
      'Hombre 1', 'Hombre 2', 'Hombre 3', 'Hombre 4', 'Hombre 5',
    ]);
    expect(vocesNaturales.map(numeroEnElModelo), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(vocesNaturales.every((v) => v.natural && v.idioma == 'es'), isTrue);
    expect(vocesNaturales.first.clave, (nombre: 'natural-mujer-1', idioma: 'es'));
    expect(vocesNaturales.last.clave, (nombre: 'natural-hombre-5', idioma: 'es'));
    expect(vozNaturalPorOmision, vocesNaturales.first);
  });

  test('una voz del teléfono no es natural, aunque se llame igual', () {
    const delTelefono = VozDisponible(nombre: 'natural-mujer-1', idioma: 'es', tipo: TipoVoz.femenina);
    expect(delTelefono == vocesNaturales.first, isFalse);
    expect(numeroEnElModelo(delTelefono), -1);
    expect(esVozNatural((nombre: 'natural-hombre-2', idioma: 'es')), isTrue);
    expect(esVozNatural((nombre: 'es-mx-x-voz1-local', idioma: 'es-MX')), isFalse);
    expect(esVozNatural(null), isFalse);
  });

  test('la descarga viene de la Release; solo en depuración se puede cambiar', () {
    expect(urlDeLaRelease, 'https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/');
    expect(urlBaseSegun(depuracion: false, prueba: 'http://127.0.0.1:8000/'), urlDeLaRelease);
    expect(urlBaseSegun(depuracion: true, prueba: ''), urlDeLaRelease);
    expect(urlBaseSegun(depuracion: true, prueba: 'http://127.0.0.1:8000'), 'http://127.0.0.1:8000/');
  });

  test('los avisos de error dicen qué hacer', () {
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.sinConexion),
        'No hay conexión a internet. Vuelve a intentarlo cuando tengas conexión.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.sinEspacio),
        'No hay espacio suficiente en el teléfono. Se necesitan 145 MB.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.danada), 'La descarga llegó dañada. Vuelve a intentarlo.');
    expect(mensajeDeErrorDeDescarga(ErrorDescarga.otro), 'No se pudo descargar. Vuelve a intentarlo más tarde.');
  });
}
```

Crear `test/support/voz_natural_falsa.dart`:

```dart
import 'dart:async';
import 'dart:io';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:flutter/foundation.dart';

/// Un cliente que no usa la red: entrega [contenidos] en dos trozos por archivo.
class ClienteDescargaFalso implements ClienteDescarga {
  ClienteDescargaFalso(this.contenidos);

  /// Lo que entrega cada archivo, por nombre.
  final Map<String, List<int>> contenidos;
  final List<Uri> pedidos = [];

  /// Si un archivo tiene un error aquí, bajarlo lo lanza.
  final Map<String, Object> errores = {};

  /// El archivo que se queda a la mitad hasta que la prueba llama a [seguir] o la descarga se cancela.
  String? detenerEn;

  /// Se completa cuando la descarga llega a la mitad de [detenerEn].
  final Completer<void> enPausa = Completer<void>();
  Completer<void>? _seguir;
  bool _cerrado = false;

  @override
  Stream<List<int>> bajar(Uri direccion) async* {
    _cerrado = false;
    pedidos.add(direccion);
    final nombre = direccion.pathSegments.last;
    final error = errores[nombre];
    if (error != null) throw error;
    final datos = contenidos[nombre];
    if (datos == null) throw HttpException('No existe', uri: direccion);
    final mitad = datos.length ~/ 2;
    yield datos.sublist(0, mitad);
    if (nombre == detenerEn) {
      final seguir = _seguir = Completer<void>();
      if (!enPausa.isCompleted) enPausa.complete();
      await seguir.future;
      if (_cerrado) throw const SocketException('La conexión se cerró');
    }
    yield datos.sublist(mitad);
  }

  /// La descarga detenida en [detenerEn] sigue.
  void seguir() => _seguir?.complete();

  @override
  void cerrar() {
    _cerrado = true;
    final seguir = _seguir;
    if (seguir != null && !seguir.isCompleted) seguir.complete();
  }
}

/// Una descarga de voces que la prueba maneja a mano. Cuenta lo que se le pide.
class DescargaVocesFalsa extends ChangeNotifier implements DescargaVoces {
  DescargaVocesFalsa({EstadoDescarga estado = EstadoDescarga.noDescargadas, this.error, this.bytesListos = 0})
      : _estado = estado;

  EstadoDescarga _estado;
  final StreamController<void> _terminadas = StreamController<void>.broadcast();
  int descargas = 0;
  int cancelaciones = 0;
  int borrados = 0;
  int revisiones = 0;

  @override
  EstadoDescarga get estado => _estado;

  set estado(EstadoDescarga nuevo) {
    _estado = nuevo;
    notifyListeners();
  }

  @override
  ErrorDescarga? error;

  @override
  int bytesListos;

  @override
  int get bytesTotales => bytesDelModelo;

  @override
  bool get listas => _estado == EstadoDescarga.listas;

  @override
  Stream<void> get terminadas => _terminadas.stream;

  @override
  Future<Directory> carpeta() async => Directory('${Directory.systemTemp.path}/$carpetaDelModelo');

  @override
  Future<void> revisar() async => revisiones++;

  @override
  Future<void> descargar() async {
    descargas++;
    error = null;
    estado = EstadoDescarga.descargando;
  }

  @override
  void cancelar() {
    cancelaciones++;
    estado = EstadoDescarga.noDescargadas;
  }

  @override
  Future<void> borrar() async {
    borrados++;
    estado = EstadoDescarga.noDescargadas;
  }

  /// La descarga termina bien: queda lista y avisa.
  void terminar() {
    estado = EstadoDescarga.listas;
    _terminadas.add(null);
  }

  /// La descarga falla con [motivo].
  void fallar(ErrorDescarga motivo) {
    error = motivo;
    estado = EstadoDescarga.error;
  }
}
```

Crear `test/services/descarga_voces_test.dart`:

```dart
import 'dart:io';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/voz_natural_falsa.dart';

void main() {
  final datosA = List<int>.generate(10, (i) => i);
  final datosB = List<int>.generate(6, (i) => 100 + i);
  final archivos = [
    ArchivoModelo('a.onnx', datosA.length, sha256.convert(datosA).toString()),
    ArchivoModelo('b.bin', datosB.length, sha256.convert(datosB).toString()),
  ];
  late Directory datos;
  late ClienteDescargaFalso cliente;
  late int terminadas;
  late DescargaVoces descarga;

  setUp(() {
    datos = Directory.systemTemp.createTempSync('voces-');
    cliente = ClienteDescargaFalso({'a.onnx': datosA, 'b.bin': datosB});
    terminadas = 0;
    descarga = DescargaVoces(
      carpetaDeDatos: () async => datos,
      cliente: () => cliente,
      archivos: archivos,
      urlBase: 'https://ejemplo.test/voces/',
      alTerminar: () => terminadas++,
    );
  });

  tearDown(() {
    descarga.dispose();
    if (datos.existsSync()) datos.deleteSync(recursive: true);
  });

  File enLaCarpeta(String nombre) => File('${datos.path}/$carpetaDelModelo/$nombre');

  test('sin archivos, revisar dice que no están descargadas', () async {
    await descarga.revisar();
    expect(descarga.estado, EstadoDescarga.noDescargadas);
    expect(descarga.listas, isFalse);
  });

  test('descarga los archivos, los comprueba, queda lista y avisa una vez', () async {
    final avisos = <void>[];
    final suscripcion = descarga.terminadas.listen(avisos.add);
    await descarga.descargar();
    await suscripcion.cancel();
    expect(descarga.estado, EstadoDescarga.listas);
    expect(enLaCarpeta('a.onnx').readAsBytesSync(), datosA);
    expect(enLaCarpeta('b.bin').readAsBytesSync(), datosB);
    expect(enLaCarpeta('a.onnx.parte').existsSync(), isFalse);
    expect(descarga.bytesListos, 16);
    expect(descarga.bytesTotales, 16);
    expect(cliente.pedidos.map((u) => '$u'), ['https://ejemplo.test/voces/a.onnx', 'https://ejemplo.test/voces/b.bin']);
    expect(terminadas, 1);
    expect(avisos, hasLength(1));
    await descarga.revisar();
    expect(descarga.estado, EstadoDescarga.listas);
  });

  test('mientras baja dice cuánto lleva', () async {
    cliente.detenerEn = 'b.bin';
    final descargando = descarga.descargar();
    await cliente.enPausa.future;
    expect(descarga.estado, EstadoDescarga.descargando);
    expect(descarga.bytesListos, 10 + 3);
    cliente.seguir();
    await descargando;
    expect(descarga.estado, EstadoDescarga.listas);
  });

  test('dos toques en Descargar bajan una sola vez', () async {
    await Future.wait([descarga.descargar(), descarga.descargar()]);
    expect(cliente.pedidos, hasLength(2));
  });

  test('una huella que no coincide borra el archivo y avisa que llegó dañada', () async {
    cliente.contenidos['b.bin'] = List<int>.filled(6, 7);
    await descarga.descargar();
    expect(descarga.estado, EstadoDescarga.error);
    expect(descarga.error, ErrorDescarga.danada);
    expect(enLaCarpeta('b.bin').existsSync(), isFalse);
    expect(enLaCarpeta('b.bin.parte').existsSync(), isFalse);
    expect(terminadas, 0);
  });

  test('un tamaño distinto también llega dañado', () async {
    cliente.contenidos['a.onnx'] = datosA.sublist(0, 9);
    await descarga.descargar();
    expect(descarga.error, ErrorDescarga.danada);
  });

  test('sin conexión lo dice', () async {
    cliente.errores['a.onnx'] = const SocketException('Sin red');
    await descarga.descargar();
    expect(descarga.estado, EstadoDescarga.error);
    expect(descarga.error, ErrorDescarga.sinConexion);
  });

  test('sin espacio lo dice', () async {
    cliente.errores['a.onnx'] = const FileSystemException('Sin espacio', 'a.onnx', OSError('No space left on device', 28));
    await descarga.descargar();
    expect(descarga.error, ErrorDescarga.sinEspacio);
  });

  test('cualquier otro error', () async {
    cliente.errores['a.onnx'] = const HttpException('El servidor respondió 500');
    await descarga.descargar();
    expect(descarga.error, ErrorDescarga.otro);
  });

  test('reintentar solo baja lo que faltaba', () async {
    cliente.errores['b.bin'] = const SocketException('Sin red');
    await descarga.descargar();
    expect(enLaCarpeta('a.onnx').existsSync(), isTrue);
    cliente.errores.clear();
    cliente.pedidos.clear();
    await descarga.descargar();
    expect(descarga.estado, EstadoDescarga.listas);
    expect(descarga.error, isNull);
    expect(cliente.pedidos.map((u) => u.pathSegments.last), ['b.bin']);
    expect(descarga.bytesListos, 16);
  });

  test('cancelar conserva lo ya comprobado, borra el archivo a medias y vuelve a no descargadas', () async {
    cliente.detenerEn = 'b.bin';
    final descargando = descarga.descargar();
    await cliente.enPausa.future;
    descarga.cancelar();
    await descargando;
    expect(descarga.estado, EstadoDescarga.noDescargadas);
    expect(descarga.error, isNull);
    expect(enLaCarpeta('a.onnx').existsSync(), isTrue);
    expect(enLaCarpeta('b.bin.parte').existsSync(), isFalse);
    expect(enLaCarpeta('b.bin').existsSync(), isFalse);
    expect(terminadas, 0);
  });

  test('borrar quita la carpeta del modelo', () async {
    await descarga.descargar();
    await descarga.borrar();
    expect(descarga.estado, EstadoDescarga.noDescargadas);
    expect(Directory('${datos.path}/$carpetaDelModelo').existsSync(), isFalse);
  });

  test('revisar con un archivo de otro tamaño dice que no están', () async {
    await descarga.descargar();
    enLaCarpeta('b.bin').writeAsBytesSync([1, 2]);
    await descarga.revisar();
    expect(descarga.estado, EstadoDescarga.noDescargadas);
  });
}
```

- [ ] **Step 2: Correr las pruebas y ver que fallan**

Run: `flutter test test/logic/voces_naturales_test.dart test/services/descarga_voces_test.dart`
Expected: FAIL: `voces_naturales.dart` y `descarga_voces.dart` no existen.

- [ ] **Step 3: `VozDisponible.natural`**

En `lib/models/voz.dart`, reemplazar la clase `VozDisponible` por:

```dart
/// Una voz para rezar: una de las instaladas en el teléfono o una de las voces naturales que se descargan.
@immutable
class VozDisponible {
  const VozDisponible({required this.nombre, required this.idioma, this.tipo = TipoVoz.desconocida, this.natural = false});

  /// Identificador que usa el motor de voz. No se muestra.
  final String nombre;

  /// Idioma y región, como `es-MX`.
  final String idioma;
  final TipoVoz tipo;

  /// Una de las voces naturales (Supertonic) que se descargan desde Configuración.
  final bool natural;

  /// Lo que se guarda en las preferencias para reconocerla después.
  ({String nombre, String idioma}) get clave => (nombre: nombre, idioma: idioma);

  @override
  bool operator ==(Object other) =>
      other is VozDisponible &&
      other.nombre == nombre &&
      other.idioma == idioma &&
      other.tipo == tipo &&
      other.natural == natural;

  @override
  int get hashCode => Object.hash(nombre, idioma, tipo, natural);

  @override
  String toString() => 'VozDisponible($nombre, $idioma, ${tipo.name}${natural ? ', natural' : ''})';
}
```

- [ ] **Step 4: La lista de voces y de archivos**

Crear `lib/logic/voces_naturales.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../models/voz.dart';

/// Un archivo del modelo de voces naturales: su nombre, lo que pesa y su huella SHA-256.
@immutable
class ArchivoModelo {
  const ArchivoModelo(this.nombre, this.bytes, this.sha256);

  final String nombre;
  final int bytes;

  /// En hexadecimal y en minúsculas.
  final String sha256;
}

/// Los 7 archivos de Supertonic 3 (la versión int8 de sherpa-onnx), en el orden en que se descargan.
const List<ArchivoModelo> archivosDelModelo = [
  ArchivoModelo('duration_predictor.int8.onnx', 3700147, 'c3eb91414d5ff8a7a239b7fe9e34e7e2bf8a8140d8375ffb14718b1c639325db'),
  ArchivoModelo('text_encoder.int8.onnx', 36416150, 'c7befd5ea8c3119769e8a6c1486c4edc6a3bc8365c67621c881bbb774b9902ff'),
  ArchivoModelo('vector_estimator.int8.onnx', 78400833, '20cd86fa5c6effedfda0e7cffe5b0569ca401c440a0c3a1d72bf39286c0db3fd'),
  ArchivoModelo('vocoder.int8.onnx', 25991073, 'e923d60f53f95eb1ce235f1dc33ec56d9c057823c96fa6f8acf98f32b0da6152'),
  ArchivoModelo('tts.json', 8253, '42078d3aef1cd43ab43021f3c54f47d2d75ceb4e75f627f118890128b06a0d09'),
  ArchivoModelo('unicode_indexer.bin', 262144, '8402ca48e5189a8950138580b0fff64db6f072f24ac07cd54ba8b2fbb9883b30'),
  ArchivoModelo('voice.bin', 517168, '67d5209b0ee8ce6c74105ffbe12fe6a7628aea3b4ba2fcb308a4a67938a93ce8'),
];

/// Lo que pesan juntos los 7 archivos.
const int bytesDelModelo = 145295768;

/// Megabytes enteros, como se muestran: 145295768 bytes son 145.
int megabytes(int bytes) => bytes ~/ 1000000;

/// La carpeta del modelo dentro de la carpeta privada de la app.
const String carpetaDelModelo = 'voces/supertonic-3-int8';

/// La Release del repositorio de la app con los 7 archivos.
const String urlDeLaRelease = 'https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/';

/// De dónde se descargan las voces. Solo la versión de depuración acepta otra dirección, con
/// `--dart-define=VOCES_URL=...` (un servidor en la PC para las pruebas).
String get urlBaseVoces => urlBaseSegun(depuracion: kDebugMode, prueba: const String.fromEnvironment('VOCES_URL'));

@visibleForTesting
String urlBaseSegun({required bool depuracion, required String prueba}) {
  if (!depuracion || prueba.isEmpty) return urlDeLaRelease;
  return prueba.endsWith('/') ? prueba : '$prueba/';
}

/// Las 10 voces naturales en el orden en que se muestran: Mujer 1 a Mujer 5 (las voces 0 a 4 del modelo) y Hombre 1
/// a Hombre 5 (las 5 a 9).
final List<VozDisponible> vocesNaturales = List.unmodifiable([
  for (var i = 1; i <= 5; i++)
    VozDisponible(nombre: 'natural-mujer-$i', idioma: 'es', tipo: TipoVoz.femenina, natural: true),
  for (var i = 1; i <= 5; i++)
    VozDisponible(nombre: 'natural-hombre-$i', idioma: 'es', tipo: TipoVoz.masculina, natural: true),
]);

/// La que se elige sola al terminar la descarga: Mujer 1.
VozDisponible get vozNaturalPorOmision => vocesNaturales.first;

/// El número de [voz] dentro del modelo (0 a 9); -1 si no es una voz natural.
int numeroEnElModelo(VozDisponible voz) => vocesNaturales.indexOf(voz);

/// "Mujer 1" … "Hombre 5". Solo para voces naturales.
String nombreDeVozNatural(VozDisponible voz) {
  final numero = numeroEnElModelo(voz);
  return numero < 5 ? 'Mujer ${numero + 1}' : 'Hombre ${numero - 4}';
}

/// Si la voz guardada en las preferencias es una de las naturales.
bool esVozNatural(({String nombre, String idioma})? clave) => clave != null && vocesNaturales.any((v) => v.clave == clave);

/// En qué va la descarga de las voces naturales.
enum EstadoDescarga { noDescargadas, descargando, listas, error }

/// Por qué falló la descarga.
enum ErrorDescarga { sinConexion, sinEspacio, danada, otro }

/// Lo que se le dice a la persona cuando la descarga falla.
String mensajeDeErrorDeDescarga(ErrorDescarga error) => switch (error) {
      ErrorDescarga.sinConexion => 'No hay conexión a internet. Vuelve a intentarlo cuando tengas conexión.',
      ErrorDescarga.sinEspacio =>
        'No hay espacio suficiente en el teléfono. Se necesitan ${megabytes(bytesDelModelo)} MB.',
      ErrorDescarga.danada => 'La descarga llegó dañada. Vuelve a intentarlo.',
      ErrorDescarga.otro => 'No se pudo descargar. Vuelve a intentarlo más tarde.',
    };
```

- [ ] **Step 5: `DescargaVoces`**

Crear `lib/services/descarga_voces.dart`:

```dart
import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../logic/voces_naturales.dart';

/// Baja un archivo por internet.
abstract interface class ClienteDescarga {
  /// Los bytes de [direccion]. Lanza [SocketException] sin conexión y [HttpException] si el servidor no lo entrega.
  Stream<List<int>> bajar(Uri direccion);

  /// Corta lo que se esté bajando.
  void cerrar();
}

/// [ClienteDescarga] con el `HttpClient` de `dart:io`, que sigue las redirecciones de GitHub.
class ClienteDescargaHttp implements ClienteDescarga {
  HttpClient? _cliente;

  @override
  Stream<List<int>> bajar(Uri direccion) async* {
    final cliente = _cliente ??= HttpClient();
    final pedido = await cliente.getUrl(direccion);
    final respuesta = await pedido.close();
    if (respuesta.statusCode != HttpStatus.ok) {
      throw HttpException('El servidor respondió ${respuesta.statusCode}', uri: direccion);
    }
    yield* respuesta;
  }

  @override
  void cerrar() {
    _cliente?.close(force: true);
    _cliente = null;
  }
}

/// Un archivo llegó con otro tamaño u otra huella.
class _Danada implements Exception {
  const _Danada();
}

/// Las voces naturales en el teléfono: si ya están, bajarlas y comprobarlas, cancelar y borrarlas.
///
/// Cada archivo se guarda como `<nombre>.parte`; se comprueba su tamaño y su SHA-256 y solo entonces se renombra. Si
/// la descarga se corta, los archivos ya comprobados se conservan y el que iba a medias se borra.
class DescargaVoces extends ChangeNotifier {
  DescargaVoces({
    required Future<Directory> Function() carpetaDeDatos,
    ClienteDescarga Function()? cliente,
    List<ArchivoModelo> archivos = archivosDelModelo,
    String? urlBase,
    void Function()? alTerminar,
  })  : _carpetaDeDatos = carpetaDeDatos,
        _crearCliente = cliente ?? ClienteDescargaHttp.new,
        _archivos = archivos,
        _urlBase = urlBase ?? urlBaseVoces,
        _alTerminar = alTerminar;

  final Future<Directory> Function() _carpetaDeDatos;
  final ClienteDescarga Function() _crearCliente;
  final List<ArchivoModelo> _archivos;
  final String _urlBase;
  final void Function()? _alTerminar;
  final StreamController<void> _terminadas = StreamController<void>.broadcast();

  EstadoDescarga _estado = EstadoDescarga.noDescargadas;
  ErrorDescarga? _error;
  int _bytesListos = 0;
  bool _cancelada = false;
  bool _desechada = false;
  ClienteDescarga? _cliente;

  EstadoDescarga get estado => _estado;
  ErrorDescarga? get error => _error;
  int get bytesListos => _bytesListos;
  int get bytesTotales => _archivos.fold(0, (suma, archivo) => suma + archivo.bytes);
  bool get listas => _estado == EstadoDescarga.listas;

  /// Avisa cada vez que termina una descarga completa.
  Stream<void> get terminadas => _terminadas.stream;

  /// La carpeta del modelo, aunque todavía no exista.
  Future<Directory> carpeta() async => Directory('${(await _carpetaDeDatos()).path}/$carpetaDelModelo');

  /// Mira si están todos los archivos con su tamaño, sin leerlos. Mientras descarga no hace nada.
  Future<void> revisar() async {
    if (_estado == EstadoDescarga.descargando) return;
    final completas = await _completas();
    if (_estado == EstadoDescarga.descargando) return;
    _cambiar(completas ? EstadoDescarga.listas : EstadoDescarga.noDescargadas);
  }

  Future<bool> _completas() async {
    try {
      final dir = await carpeta();
      for (final archivo in _archivos) {
        final f = File('${dir.path}/${archivo.nombre}');
        if (!await f.exists() || await f.length() != archivo.bytes) return false;
      }
      return true;
    } catch (error) {
      debugPrint('No se pudieron revisar las voces: $error');
      return false;
    }
  }

  /// Baja lo que falta. Desde [EstadoDescarga.error] es "Reintentar".
  Future<void> descargar() async {
    if (_estado == EstadoDescarga.descargando || _estado == EstadoDescarga.listas) return;
    _cancelada = false;
    _error = null;
    _bytesListos = 0;
    _cambiar(EstadoDescarga.descargando);
    final cliente = _cliente = _crearCliente();
    try {
      final dir = await carpeta();
      await dir.create(recursive: true);
      for (final archivo in _archivos) {
        if (_cancelada) break;
        final destino = File('${dir.path}/${archivo.nombre}');
        if (await destino.exists() && await destino.length() == archivo.bytes) {
          _sumar(archivo.bytes);
          continue;
        }
        await _bajar(cliente, archivo, destino);
      }
      if (_cancelada) {
        _cambiar(EstadoDescarga.noDescargadas);
        return;
      }
      _cambiar(EstadoDescarga.listas);
      _alTerminar?.call();
      if (!_desechada) _terminadas.add(null);
    } catch (error) {
      if (_cancelada) {
        _cambiar(EstadoDescarga.noDescargadas);
        return;
      }
      debugPrint('No se pudieron descargar las voces: $error');
      _error = _tipo(error);
      _cambiar(EstadoDescarga.error);
    } finally {
      cliente.cerrar();
      if (identical(_cliente, cliente)) _cliente = null;
    }
  }

  Future<void> _bajar(ClienteDescarga cliente, ArchivoModelo archivo, File destino) async {
    final parte = File('${destino.path}.parte');
    var recibidos = 0;
    try {
      final salida = parte.openWrite();
      try {
        await for (final trozo in cliente.bajar(Uri.parse('$_urlBase${archivo.nombre}'))) {
          if (_cancelada) break;
          salida.add(trozo);
          recibidos += trozo.length;
          _sumar(trozo.length);
        }
      } finally {
        await salida.close();
      }
      if (_cancelada) throw StateError('Descarga cancelada');
      if (recibidos != archivo.bytes || await _huella(parte) != archivo.sha256) throw const _Danada();
      await parte.rename(destino.path);
    } catch (_) {
      _bytesListos -= recibidos;
      try {
        if (await parte.exists()) await parte.delete();
      } catch (error) {
        debugPrint('No se pudo borrar el archivo a medias: $error');
      }
      rethrow;
    }
  }

  static Future<String> _huella(File archivo) async => (await sha256.bind(archivo.openRead()).first).toString();

  /// 28 es "sin espacio" en Android e iOS; 112, en Windows (solo para las pruebas en la PC).
  static ErrorDescarga _tipo(Object error) => switch (error) {
        SocketException() => ErrorDescarga.sinConexion,
        _Danada() => ErrorDescarga.danada,
        FileSystemException(osError: OSError(errorCode: 28 || 112)) => ErrorDescarga.sinEspacio,
        _ => ErrorDescarga.otro,
      };

  /// Corta la descarga. Lo ya comprobado se conserva; el archivo a medias se borra.
  void cancelar() {
    if (_estado != EstadoDescarga.descargando) return;
    _cancelada = true;
    _cliente?.cerrar();
  }

  /// Borra la carpeta del modelo. Mientras descarga no hace nada.
  Future<void> borrar() async {
    if (_estado == EstadoDescarga.descargando) return;
    try {
      final dir = await carpeta();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (error) {
      debugPrint('No se pudieron borrar las voces: $error');
    }
    _error = null;
    _cambiar(EstadoDescarga.noDescargadas);
  }

  /// Avisa solo cuando cambia el megabyte, para no redibujar la pantalla con cada trozo.
  void _sumar(int bytes) {
    final antes = megabytes(_bytesListos);
    _bytesListos += bytes;
    if (megabytes(_bytesListos) != antes) _avisar();
  }

  void _cambiar(EstadoDescarga nuevo) {
    _estado = nuevo;
    _avisar();
  }

  void _avisar() {
    if (!_desechada) notifyListeners();
  }

  @override
  void dispose() {
    _desechada = true;
    _cancelada = true;
    _cliente?.cerrar();
    unawaited(_terminadas.close());
    super.dispose();
  }
}
```

- [ ] **Step 6: Correr las pruebas**

Run: `flutter test test/logic/voces_naturales_test.dart test/services/descarga_voces_test.dart test/logic/voces_telefono_test.dart`
Expected: PASS. Si el patrón `OSError(errorCode: 28 || 112)` no compila en esta versión de Dart, cambiarlo por `FileSystemException(:final osError?) when osError.errorCode == 28 || osError.errorCode == 112` y anotarlo en la bitácora.

- [ ] **Step 7: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run (Git Bash): `for f in lib/models/voz.dart lib/logic/voces_naturales.dart lib/services/descarga_voces.dart test/support/voz_natural_falsa.dart test/logic/voces_naturales_test.dart test/services/descarga_voces_test.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 8: Commit**

```bash
git add lib/models/voz.dart lib/logic/voces_naturales.dart lib/services/descarga_voces.dart test/support/voz_natural_falsa.dart test/logic/voces_naturales_test.dart test/services/descarga_voces_test.dart
git commit -m "feat: las voces naturales y su descarga comprobada" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task N2: El motor natural, la caché y el selector de motores

**Files:**
- Modify: `lib/services/motor_voz.dart` (interfaz: `preparar`, `soltar`, `avisos`)
- Create: `lib/logic/wav.dart`
- Create: `lib/services/cache_voz.dart`
- Create: `lib/services/generador_voz.dart`
- Create: `lib/services/reproductor_voz.dart`
- Create: `lib/services/motor_voz_natural.dart`
- Create: `lib/services/motor_voz_elegido.dart`
- Modify: `lib/services/escuchar_en_voz.dart` (prepara la frase siguiente y suelta el modelo)
- Modify: `lib/services/servicios_dispositivo.dart`, `lib/app.dart`, `lib/main.dart`
- Modify: `test/support/servicios_falsos.dart`, `test/support/voz_natural_falsa.dart`, `test/support/app_harness.dart`, `test/app_test.dart`
- Test: `test/logic/wav_test.dart`, `test/services/cache_voz_test.dart`, `test/services/motor_voz_natural_test.dart`, `test/services/motor_voz_elegido_test.dart`, `test/services/escuchar_en_voz_test.dart`

**Interfaces:**
- Consumes: N1 (`DescargaVoces`, `vocesNaturales`, `numeroEnElModelo`, `vozNaturalPorOmision`, `DescargaVocesFalsa`); A2 (`MotorVoz.hablar(..., alEmpezar)`, `EscucharEnVoz`).
- Produces:
  - `MotorVoz` gana `Future<void> preparar(String texto)`, `Future<void> soltar()` y `Stream<String> get avisos`.
  - `Uint8List wavDesdeMuestras(Float32List muestras, int frecuencia)` y `Duration duracionDeWav(Uint8List wav)` en `lib/logic/wav.dart`.
  - `typedef ClaveVoz = ({String texto, int voz, double velocidad})` y `class CacheVoz({int tope = 40 * 1024 * 1024})` con `Uint8List? leer(ClaveVoz)`, `void guardar(ClaveVoz, Uint8List)`, `void vaciar()`, `int get bytes`.
  - `abstract interface class GeneradorVoz { Future<void> cargar(Directory carpeta); Future<Uint8List> generar(String texto, {required int voz, required double velocidad}); Future<void> soltar(); }` y `GeneradorSupertonic`.
  - `abstract interface class ReproductorVoz { Future<ResultadoVoz> tocar(Uint8List wav, {void Function()? alEmpezar}); Future<void> detener(); Future<void> soltar(); }` y `ReproductorAudioplayers`.
  - `class NoArrancoLaVozNatural implements Exception` y `class MotorVozNatural implements MotorVoz` con `MotorVozNatural({required GeneradorVoz generador, required ReproductorVoz reproductor, required DescargaVoces descarga, CacheVoz? cache, Duration Function(String texto)? limiteParaGenerar, Duration margenAlSonar = const Duration(seconds: 5)})`.
  - `class MotorVozElegido implements MotorVoz` con `MotorVozElegido({required MotorVoz telefono, required MotorVoz natural})` y `static const String avisoNoArranco = 'La voz natural no pudo arrancar. Se usa la voz del teléfono.'`.
  - `ServiciosDispositivo` gana `final DescargaVoces descargaVoces`; `ServiciosDispositivo.reales({required PreferencesService preferencias})`.
  - `SantoRosarioApp` pide `required ServiciosDispositivo servicios` y ofrece `ChangeNotifierProvider<DescargaVoces>`.
  - `MotorVozFalso` gana `List<String> preparados`, `int soltadas`, `StreamController<String> avisosDePrueba`. `serviciosDePrueba` gana `DescargaVoces? descargaVoces` (por omisión, `DescargaVocesFalsa()`).
  - `GeneradorVozFalso` y `ReproductorVozFalso` en `test/support/voz_natural_falsa.dart`.

- [ ] **Step 1: La interfaz crece y los dobles la cumplen**

En `lib/services/motor_voz.dart`, en la interfaz `MotorVoz`, después de `detener()`, agregar:

```dart
  /// Genera de antemano la voz de [texto], sin decirla, para que suene sin espera. El motor del teléfono no hace nada.
  Future<void> preparar(String texto);

  /// Suelta lo que el motor tenga cargado (el modelo de las voces naturales). Se vuelve a cargar solo al usarse.
  Future<void> soltar();

  /// Avisos para la persona, como "La voz natural no pudo arrancar. Se usa la voz del teléfono.".
  Stream<String> get avisos;
```

y en `MotorVozDelTelefono`, al final de la clase:

```dart
  @override
  Future<void> preparar(String texto) async {}

  @override
  Future<void> soltar() async {}

  @override
  Stream<String> get avisos => const Stream.empty();
```

En `test/support/servicios_falsos.dart`, dentro de `MotorVozFalso`, agregar después de `int detenciones = 0;`:

```dart
  final List<String> preparados = [];
  int soltadas = 0;

  /// Lo que la prueba publica como aviso del motor.
  final StreamController<String> avisosDePrueba = StreamController<String>.broadcast();
```

y al final de la clase:

```dart
  @override
  Future<void> preparar(String texto) async => preparados.add(texto);

  @override
  Future<void> soltar() async => soltadas++;

  @override
  Stream<String> get avisos => avisosDePrueba.stream;
```

En el mismo archivo, agregar `import 'package:app_resar_rosario/services/descarga_voces.dart';` y `import 'voz_natural_falsa.dart';`, y reemplazar `serviciosDePrueba` por:

```dart
ServiciosDispositivo serviciosDePrueba({
  CompartirFalso? compartir,
  LectorFalso? lector,
  SelectorFalso? selector,
  TextoRecibidoFalso? textoRecibido,
  MotorVozFalso? voz,
  PantallaFalsa? pantalla,
  DescargaVoces? descargaVoces,
}) =>
    ServiciosDispositivo(
      compartir: compartir ?? CompartirFalso(),
      lector: lector ?? LectorFalso(),
      selectorImagen: selector ?? SelectorFalso(),
      textoRecibido: textoRecibido ?? TextoRecibidoFalso(),
      voz: voz ?? MotorVozFalso(),
      pantalla: pantalla ?? PantallaFalsa(),
      descargaVoces: descargaVoces ?? DescargaVocesFalsa(),
    );
```

Al final de `test/support/voz_natural_falsa.dart`, agregar (con `import 'dart:typed_data';`, `import 'package:app_resar_rosario/logic/wav.dart';`, `import 'package:app_resar_rosario/services/generador_voz.dart';`, `import 'package:app_resar_rosario/services/motor_voz.dart';` y `import 'package:app_resar_rosario/services/reproductor_voz.dart';` arriba):

```dart
/// Un generador que no carga ningún modelo: entrega 0.1 s de silencio y anota lo que se le pide.
class GeneradorVozFalso implements GeneradorVoz {
  /// Cada petición como `texto|voz|velocidad`.
  final List<String> generados = [];
  int cargas = 0;
  int sueltas = 0;
  Object? errorAlCargar;
  Object? errorAlGenerar;

  /// Si no es null, cada generación espera a que la prueba lo complete.
  Completer<void>? espera;

  @override
  Future<void> cargar(Directory carpeta) async {
    cargas++;
    final error = errorAlCargar;
    if (error != null) throw error;
  }

  @override
  Future<Uint8List> generar(String texto, {required int voz, required double velocidad}) async {
    generados.add('$texto|$voz|$velocidad');
    final pausa = espera;
    if (pausa != null) await pausa.future;
    final error = errorAlGenerar;
    if (error != null) throw error;
    return wavDesdeMuestras(Float32List(4410), 44100);
  }

  @override
  Future<void> soltar() async => sueltas++;
}

/// Un reproductor que no suena: cada audio queda "sonando" hasta que la prueba llama a [terminar] o [fallar], o
/// hasta [detener].
class ReproductorVozFalso implements ReproductorVoz {
  final List<Uint8List> tocados = [];
  int detenciones = 0;
  int sueltas = 0;
  Completer<ResultadoVoz>? _actual;

  bool get tocando => _actual != null;

  @override
  Future<ResultadoVoz> tocar(Uint8List wav, {void Function()? alEmpezar}) {
    _cerrar(ResultadoVoz.detenida);
    tocados.add(wav);
    final frase = _actual = Completer<ResultadoVoz>();
    alEmpezar?.call();
    return frase.future;
  }

  @override
  Future<void> detener() async {
    detenciones++;
    _cerrar(ResultadoVoz.detenida);
  }

  @override
  Future<void> soltar() async {
    sueltas++;
    _cerrar(ResultadoVoz.detenida);
  }

  void terminar() => _cerrar(ResultadoVoz.termino);

  void fallar() => _cerrar(ResultadoVoz.fallo);

  void _cerrar(ResultadoVoz resultado) {
    final frase = _actual;
    _actual = null;
    if (frase != null && !frase.isCompleted) frase.complete(resultado);
  }
}
```

- [ ] **Step 2: Escribir las pruebas que fallan**

Crear `test/logic/wav_test.dart`:

```dart
import 'dart:typed_data';

import 'package:app_resar_rosario/logic/wav.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('arma un WAV mono de 16 bits con su encabezado', () {
    final wav = wavDesdeMuestras(Float32List.fromList([0, 1, -1, 2]), 44100);
    final datos = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(datos.getUint16(22, Endian.little), 1, reason: 'mono');
    expect(datos.getUint32(24, Endian.little), 44100);
    expect(datos.getUint16(34, Endian.little), 16);
    expect(datos.getUint32(40, Endian.little), 8);
    expect(wav.length, 44 + 8);
    expect([for (var i = 0; i < 4; i++) datos.getInt16(44 + i * 2, Endian.little)], [0, 32767, -32767, 32767]);
  });

  test('sabe cuánto dura', () {
    expect(duracionDeWav(wavDesdeMuestras(Float32List(44100), 44100)), const Duration(seconds: 1));
    expect(duracionDeWav(wavDesdeMuestras(Float32List(4410), 44100)), const Duration(milliseconds: 100));
  });
}
```

Crear `test/services/cache_voz_test.dart`:

```dart
import 'dart:typed_data';

import 'package:app_resar_rosario/services/cache_voz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Uint8List bytes(int n) => Uint8List(n);
  const ave = (texto: 'Dios te salve, María', voz: 0, velocidad: 1.0);
  const padre = (texto: 'Padre nuestro', voz: 0, velocidad: 1.0);
  const gloria = (texto: 'Gloria al Padre', voz: 0, velocidad: 1.0);

  test('guarda y lee por texto, voz y velocidad', () {
    final cache = CacheVoz(tope: 100);
    cache.guardar(ave, bytes(10));
    expect(cache.leer(ave), hasLength(10));
    expect(cache.leer((texto: 'Dios te salve, María', voz: 1, velocidad: 1.0)), isNull);
    expect(cache.leer((texto: 'Dios te salve, María', voz: 0, velocidad: 0.7)), isNull);
    expect(cache.bytes, 10);
  });

  test('al pasar el tope borra lo usado hace más tiempo', () {
    final cache = CacheVoz(tope: 25)
      ..guardar(ave, bytes(10))
      ..guardar(padre, bytes(10));
    cache.leer(ave); // el Ave María se usó hace poco
    cache.guardar(gloria, bytes(10));
    expect(cache.leer(padre), isNull);
    expect(cache.leer(ave), isNotNull);
    expect(cache.leer(gloria), isNotNull);
    expect(cache.bytes, 20);
  });

  test('guardar lo mismo lo reemplaza sin contar dos veces', () {
    final cache = CacheVoz(tope: 100)
      ..guardar(ave, bytes(10))
      ..guardar(ave, bytes(30));
    expect(cache.bytes, 30);
  });

  test('lo que no cabe ni solo no se guarda; vaciar borra todo', () {
    final cache = CacheVoz(tope: 10)..guardar(ave, bytes(11));
    expect(cache.leer(ave), isNull);
    cache
      ..guardar(padre, bytes(5))
      ..vaciar();
    expect(cache.leer(padre), isNull);
    expect(cache.bytes, 0);
  });

  test('el tope por omisión es de 40 MB', () {
    expect(CacheVoz().tope, 40 * 1024 * 1024);
  });
}
```

Crear `test/services/motor_voz_natural_test.dart`:

```dart
import 'dart:async';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/motor_voz_natural.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/voz_natural_falsa.dart';

void main() {
  late GeneradorVozFalso generador;
  late ReproductorVozFalso reproductor;
  late DescargaVocesFalsa descarga;
  late MotorVozNatural motor;

  MotorVozNatural crear({Duration Function(String texto)? limiteParaGenerar, Duration? margenAlSonar}) => MotorVozNatural(
        generador: generador,
        reproductor: reproductor,
        descarga: descarga,
        limiteParaGenerar: limiteParaGenerar,
        margenAlSonar: margenAlSonar ?? const Duration(seconds: 5),
      );

  setUp(() {
    generador = GeneradorVozFalso();
    reproductor = ReproductorVozFalso();
    descarga = DescargaVocesFalsa(estado: EstadoDescarga.listas);
    motor = crear();
  });

  test('sin las voces descargadas no ofrece ninguna; con ellas, las 10', () async {
    expect(await motor.vocesEnEspanol(), vocesNaturales);
    descarga.estado = EstadoDescarga.noDescargadas;
    expect(await motor.vocesEnEspanol(), isEmpty);
  });

  test('dice una frase: la genera con la voz y la velocidad elegidas, la toca y termina', () async {
    await motor.usarVoz(vocesNaturales[6]); // Hombre 2
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    var empezo = false;
    final frase = motor.hablar('Amén.', alEmpezar: () => empezo = true);
    await pumpEventQueue();
    expect(generador.cargas, 1);
    expect(generador.generados, ['Amén.|6|0.7']);
    expect(reproductor.tocados, hasLength(1));
    expect(empezo, isTrue);
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
  });

  test('lo ya generado no se vuelve a generar, y el modelo se carga una vez', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    final segunda = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await segunda;
    expect(generador.generados, hasLength(1));
    expect(generador.cargas, 1);
    expect(reproductor.tocados, hasLength(2));
  });

  test('preparar genera sin decir; después, hablar usa lo preparado', () async {
    await motor.preparar('Amén.');
    expect(generador.generados, ['Amén.|0|1.0']);
    expect(reproductor.tocados, isEmpty);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.generados, hasLength(1));
    expect(reproductor.tocados, hasLength(1));
  });

  test('si hablar llega mientras se prepara lo mismo, espera esa generación sin repetirla', () async {
    generador.espera = Completer<void>();
    unawaited(motor.preparar('Amén.'));
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    expect(reproductor.tocados, isEmpty);
    generador.espera!.complete();
    await pumpEventQueue();
    expect(generador.generados, hasLength(1));
    expect(reproductor.tocados, hasLength(1));
    reproductor.terminar();
    expect(await frase, ResultadoVoz.termino);
  });

  test('otra voz u otra velocidad se generan de nuevo', () async {
    await motor.preparar('Amén.');
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.preparar('Amén.');
    await motor.usarVoz(vocesNaturales[1]);
    await motor.preparar('Amén.');
    expect(generador.generados, ['Amén.|0|1.0', 'Amén.|0|1.2', 'Amén.|1|1.2']);
  });

  test('detener mientras se genera: no suena y la frase da detenida', () async {
    generador.espera = Completer<void>();
    final frase = motor.hablar('Amén.');
    await pumpEventQueue();
    await motor.detener();
    generador.espera!.complete();
    expect(await frase, ResultadoVoz.detenida);
    expect(reproductor.tocados, isEmpty);
  });

  test('si el modelo no carga, hablar lanza NoArrancoLaVozNatural y revisa la descarga', () async {
    generador.errorAlCargar = StateError('sin memoria');
    await expectLater(motor.hablar('Amén.'), throwsA(isA<NoArrancoLaVozNatural>()));
    expect(descarga.revisiones, 1);
    await motor.preparar('Amén.'); // preparar no lanza
  });

  test('si falla al generar, la frase da fallo', () async {
    generador.errorAlGenerar = StateError('se cayó');
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('si la generación tarda más que su límite, la frase da fallo', () async {
    motor = crear(limiteParaGenerar: (_) => const Duration(milliseconds: 10));
    generador.espera = Completer<void>();
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo);
  });

  test('si el audio no avisa que terminó a tiempo, la frase da fallo', () async {
    motor = crear(margenAlSonar: Duration.zero);
    expect(await motor.hablar('Amén.'), ResultadoVoz.fallo); // 0.1 s de audio y ningún aviso de fin
    expect(reproductor.tocando, isFalse);
  });

  test('soltar suelta el modelo y lo generado; al volver a hablar se carga otra vez', () async {
    final primera = motor.hablar('Amén.');
    await pumpEventQueue();
    reproductor.terminar();
    await primera;
    await motor.soltar();
    expect(generador.sueltas, 1);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(generador.cargas, 2);
    expect(generador.generados, hasLength(2));
  });

  test('no tiene avisos propios', () async {
    expect(await motor.avisos.isEmpty, isTrue);
  });
}
```

Crear `test/services/motor_voz_elegido_test.dart`:

```dart
import 'dart:async';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/motor_voz_elegido.dart';
import 'package:app_resar_rosario/services/motor_voz_natural.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/servicios_falsos.dart';

/// Un motor natural cuyo modelo nunca carga.
class _NaturalQueNoArranca extends MotorVozFalso {
  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) =>
      Future.error(const NoArrancoLaVozNatural('sin memoria'));
}

void main() {
  late MotorVozFalso telefono;
  late MotorVozFalso natural;
  late MotorVozElegido motor;

  setUp(() {
    telefono = MotorVozFalso();
    natural = MotorVozFalso()..voces = vocesNaturales;
    motor = MotorVozElegido(telefono: telefono, natural: natural);
  });

  test('ofrece primero las voces naturales y después las del teléfono', () async {
    expect(await motor.vocesEnEspanol(), [...vocesNaturales, ...telefono.voces]);
  });

  test('una voz natural va al motor natural; una del teléfono o la del teléfono, al del teléfono', () async {
    await motor.usarVoz(vocesNaturales[2]);
    unawaited(motor.hablar('Amén.'));
    expect(natural.usadas.last, vocesNaturales[2]);
    expect(natural.dichos, ['Amén.']);
    await motor.usarVoz(telefono.voces[0]);
    unawaited(motor.hablar('Gloria.'));
    expect(telefono.usadas.last, telefono.voces[0]);
    expect(telefono.dichos, ['Gloria.']);
    await motor.usarVoz(null);
    expect(telefono.usadas.last, isNull);
  });

  test('la velocidad va a los dos motores', () async {
    await motor.fijarVelocidad(VelocidadVoz.lenta);
    expect(natural.velocidades.last, VelocidadVoz.lenta);
    expect(telefono.velocidades.last, VelocidadVoz.lenta);
  });

  test('preparar va al motor de la voz elegida', () async {
    await motor.usarVoz(vocesNaturales[0]);
    await motor.preparar('Amén.');
    expect(natural.preparados, ['Amén.']);
    expect(telefono.preparados, isEmpty);
  });

  test('detener calla los dos; soltar suelta el natural', () async {
    await motor.detener();
    expect(natural.detenciones, 1);
    expect(telefono.detenciones, 1);
    await motor.soltar();
    expect(natural.soltadas, 1);
  });

  test('si la voz natural no arranca, dice la frase con la del teléfono y avisa', () async {
    final noArranca = _NaturalQueNoArranca()..voces = vocesNaturales;
    motor = MotorVozElegido(telefono: telefono, natural: noArranca);
    final avisos = <String>[];
    final suscripcion = motor.avisos.listen(avisos.add);
    await motor.fijarVelocidad(VelocidadVoz.rapida);
    await motor.usarVoz(vocesNaturales[0]);
    unawaited(motor.hablar('Amén.'));
    await pumpEventQueue();
    expect(telefono.usadas.last, isNull, reason: '"La del teléfono"');
    expect(telefono.velocidades.last, VelocidadVoz.rapida);
    expect(telefono.dichos, ['Amén.']);
    expect(avisos, [MotorVozElegido.avisoNoArranco]);
    unawaited(motor.hablar('Gloria.'));
    await pumpEventQueue();
    expect(telefono.dichos, ['Amén.', 'Gloria.'], reason: 'sigue con el teléfono el resto del rezo');
    await suscripcion.cancel();
  });
}
```

En `test/services/escuchar_en_voz_test.dart`, al final de `main()`, agregar:

```dart
  test('prepara la frase siguiente mientras dice la actual', () async {
    await escucha.escucharCon(null, 'Primera.\nSegunda.\nTercera.', clave: 'a');
    await pumpEventQueue();
    expect(motor.preparados, ['Segunda.']);
    motor.terminar();
    await pumpEventQueue();
    expect(motor.preparados, ['Segunda.', 'Tercera.']);
  });

  test('al desecharse suelta el modelo', () async {
    final otra = EscucharEnVoz(motor: motor, preferencias: preferencias);
    otra.dispose();
    await pumpEventQueue();
    expect(motor.soltadas, 1);
  });
```

- [ ] **Step 3: Correr las pruebas y ver que fallan**

Run: `flutter test test/logic/wav_test.dart test/services/cache_voz_test.dart test/services/motor_voz_natural_test.dart test/services/motor_voz_elegido_test.dart test/services/escuchar_en_voz_test.dart`
Expected: FAIL: los archivos nuevos no existen y `EscucharEnVoz` no prepara ni suelta.

- [ ] **Step 4: El WAV y la caché**

Crear `lib/logic/wav.dart`:

```dart
import 'dart:typed_data';

/// Muestras entre -1 y 1 como un WAV mono de 16 bits (encabezado de 44 bytes).
Uint8List wavDesdeMuestras(Float32List muestras, int frecuencia) {
  final bytesDeDatos = muestras.length * 2;
  final wav = ByteData(44 + bytesDeDatos);
  void texto(int desde, String letras) {
    for (var i = 0; i < 4; i++) {
      wav.setUint8(desde + i, letras.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  wav.setUint32(4, 36 + bytesDeDatos, Endian.little);
  texto(8, 'WAVE');
  texto(12, 'fmt ');
  wav.setUint32(16, 16, Endian.little);
  wav.setUint16(20, 1, Endian.little); // PCM
  wav.setUint16(22, 1, Endian.little); // mono
  wav.setUint32(24, frecuencia, Endian.little);
  wav.setUint32(28, frecuencia * 2, Endian.little);
  wav.setUint16(32, 2, Endian.little);
  wav.setUint16(34, 16, Endian.little);
  texto(36, 'data');
  wav.setUint32(40, bytesDeDatos, Endian.little);
  for (var i = 0; i < muestras.length; i++) {
    wav.setInt16(44 + i * 2, (muestras[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return wav.buffer.asUint8List();
}

/// Cuánto dura un WAV hecho con [wavDesdeMuestras].
Duration duracionDeWav(Uint8List wav) {
  final bytesPorSegundo = ByteData.sublistView(wav).getUint32(28, Endian.little);
  return Duration(microseconds: ((wav.length - 44) * 1000000 / bytesPorSegundo).round());
}
```

Crear `lib/services/cache_voz.dart`:

```dart
import 'dart:typed_data';

/// Lo que identifica una voz generada.
typedef ClaveVoz = ({String texto, int voz, double velocidad});

/// La voz ya generada, en memoria, con un tope de bytes. Al pasarlo borra lo usado hace más tiempo.
class CacheVoz {
  CacheVoz({this.tope = 40 * 1024 * 1024});

  final int tope;

  /// El orden de inserción es el de uso: lo primero es lo usado hace más tiempo.
  final Map<ClaveVoz, Uint8List> _datos = {};
  int _bytes = 0;

  int get bytes => _bytes;

  Uint8List? leer(ClaveVoz clave) {
    final wav = _datos.remove(clave);
    if (wav != null) _datos[clave] = wav;
    return wav;
  }

  void guardar(ClaveVoz clave, Uint8List wav) {
    final anterior = _datos.remove(clave);
    if (anterior != null) _bytes -= anterior.length;
    if (wav.length > tope) return;
    _datos[clave] = wav;
    _bytes += wav.length;
    while (_bytes > tope) {
      final masViejo = _datos.keys.first;
      _bytes -= _datos.remove(masViejo)!.length;
    }
  }

  void vaciar() {
    _datos.clear();
    _bytes = 0;
  }
}
```

- [ ] **Step 5: El reproductor**

Crear `lib/services/reproductor_voz.dart`:

```dart
import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'motor_voz.dart';

/// Toca la voz natural ya generada.
abstract interface class ReproductorVoz {
  /// Toca [wav]. Termina cuando acaba de sonar ([ResultadoVoz.termino]), cuando se llama a [detener] (`detenida`) o
  /// si falla (`fallo`). Llama a [alEmpezar] cuando empieza a sonar.
  Future<ResultadoVoz> tocar(Uint8List wav, {void Function()? alEmpezar});

  Future<void> detener();

  /// Suelta el reproductor del sistema. Se vuelve a crear al tocar.
  Future<void> soltar();
}

/// [ReproductorVoz] con `audioplayers`.
class ReproductorAudioplayers implements ReproductorVoz {
  AudioPlayer? _reproductor;
  StreamSubscription<void>? _fin;
  Completer<ResultadoVoz>? _pendiente;

  AudioPlayer _crear() {
    final reproductor = AudioPlayer();
    _fin = reproductor.onPlayerComplete.listen((_) => _completar(_pendiente, ResultadoVoz.termino));
    return reproductor;
  }

  @override
  Future<ResultadoVoz> tocar(Uint8List wav, {void Function()? alEmpezar}) async {
    _completar(_pendiente, ResultadoVoz.detenida);
    final frase = _pendiente = Completer<ResultadoVoz>();
    try {
      final reproductor = _reproductor ??= _crear();
      await reproductor.setReleaseMode(ReleaseMode.stop);
      await reproductor.play(BytesSource(wav));
      if (identical(frase, _pendiente)) {
        alEmpezar?.call();
      } else {
        // Se detuvo mientras arrancaba: que no suene.
        await reproductor.stop();
      }
    } catch (error) {
      debugPrint('No se pudo tocar la voz: $error');
      _completar(frase, ResultadoVoz.fallo);
    }
    return frase.future;
  }

  @override
  Future<void> detener() async {
    _completar(_pendiente, ResultadoVoz.detenida);
    try {
      await _reproductor?.stop();
    } catch (error) {
      debugPrint('No se pudo detener la voz: $error');
    }
  }

  @override
  Future<void> soltar() async {
    await detener();
    await _fin?.cancel();
    _fin = null;
    final reproductor = _reproductor;
    _reproductor = null;
    await reproductor?.dispose();
  }

  void _completar(Completer<ResultadoVoz>? frase, ResultadoVoz resultado) {
    if (frase == null || frase.isCompleted) return;
    if (identical(frase, _pendiente)) _pendiente = null;
    frase.complete(resultado);
  }
}
```

- [ ] **Step 6: El generador en su hilo aparte**

Crear `lib/services/generador_voz.dart`:

```dart
import 'dart:async';
import 'dart:ffi' show nullptr;
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../logic/wav.dart';

/// Genera la voz natural.
abstract interface class GeneradorVoz {
  /// Carga el modelo de [carpeta]. Lanza si no puede.
  Future<void> cargar(Directory carpeta);

  /// La voz de [texto] como WAV mono de 16 bits, con la voz [voz] (0 a 9) y la velocidad [velocidad] (1.0 es normal).
  Future<Uint8List> generar(String texto, {required int voz, required double velocidad});

  /// Suelta el modelo y su memoria.
  Future<void> soltar();
}

/// Supertonic 3 con `sherpa_onnx`, en un `Isolate` propio para que la pantalla nunca se congele. Las peticiones se
/// atienden una por una, en orden.
class GeneradorSupertonic implements GeneradorVoz {
  /// Los 4 núcleos rápidos del teléfono: con los 8 tarda más (medido en el teléfono del usuario).
  static const int hilos = 4;

  /// La calidad que eligió el usuario.
  static const int pasos = 8;

  Future<void>? _cargando;
  SendPort? _envio;
  ReceivePort? _respuestas;
  final Map<int, Completer<Uint8List>> _pendientes = {};
  int _ultimoPedido = 0;

  @override
  Future<void> cargar(Directory carpeta) => _cargando ??= _arrancar(carpeta);

  Future<void> _arrancar(Directory carpeta) async {
    final respuestas = _respuestas = ReceivePort();
    final listo = Completer<SendPort>();
    respuestas.listen((mensaje) {
      switch (mensaje) {
        case SendPort envio:
          if (!listo.isCompleted) listo.complete(envio);
        case _Respuesta(:final id, :final wav, :final error):
          final pendiente = _pendientes.remove(id);
          if (pendiente == null) return;
          if (wav != null) {
            pendiente.complete(wav.materialize().asUint8List());
          } else {
            pendiente.completeError(StateError(error ?? 'La voz no se generó.'));
          }
        case _ErrorDelHilo(:final mensaje):
          if (!listo.isCompleted) listo.completeError(StateError(mensaje));
          _perder(mensaje);
        case [final Object? error, _]: // un error sin atrapar dentro del hilo
          if (!listo.isCompleted) listo.completeError(StateError('$error'));
          _perder('$error');
        case null: // el hilo terminó
          if (!listo.isCompleted) listo.completeError(StateError('El hilo de la voz terminó.'));
          _perder('El hilo de la voz terminó.');
      }
    });
    try {
      await Isolate.spawn(
        _principal,
        _Arranque(respuestas.sendPort, carpeta.path, hilos),
        onError: respuestas.sendPort,
        onExit: respuestas.sendPort,
      );
      _envio = await listo.future;
    } catch (_) {
      _cerrar();
      rethrow;
    }
  }

  @override
  Future<Uint8List> generar(String texto, {required int voz, required double velocidad}) {
    final envio = _envio;
    if (envio == null) return Future.error(StateError('El modelo no está cargado.'));
    final id = ++_ultimoPedido;
    final pendiente = _pendientes[id] = Completer<Uint8List>();
    envio.send(_Pedido(id, texto, voz, velocidad));
    return pendiente.future;
  }

  @override
  Future<void> soltar() async {
    _envio?.send(const _Soltar());
    _cerrar();
  }

  /// El hilo ya no responde: lo pendiente falla y la próxima vez se vuelve a cargar.
  void _perder(String motivo) {
    _envio = null;
    _cargando = null;
    final pendientes = _pendientes.values.toList();
    _pendientes.clear();
    for (final pendiente in pendientes) {
      pendiente.completeError(StateError(motivo));
    }
  }

  void _cerrar() {
    _perder('Se soltó el modelo.');
    _respuestas?.close();
    _respuestas = null;
  }
}

class _Arranque {
  const _Arranque(this.respuestas, this.carpeta, this.hilos);

  final SendPort respuestas;
  final String carpeta;
  final int hilos;
}

class _Pedido {
  const _Pedido(this.id, this.texto, this.voz, this.velocidad);

  final int id;
  final String texto;
  final int voz;
  final double velocidad;
}

class _Respuesta {
  const _Respuesta(this.id, this.wav, this.error);

  final int id;
  final TransferableTypedData? wav;
  final String? error;
}

class _ErrorDelHilo {
  const _ErrorDelHilo(this.mensaje);

  final String mensaje;
}

class _Soltar {
  const _Soltar();
}

sherpa.OfflineTts _crearModelo(_Arranque arranque) {
  sherpa.initBindings();
  final ruta = arranque.carpeta;
  final tts = sherpa.OfflineTts(sherpa.OfflineTtsConfig(
    model: sherpa.OfflineTtsModelConfig(
      supertonic: sherpa.OfflineTtsSupertonicModelConfig(
        durationPredictor: '$ruta/duration_predictor.int8.onnx',
        textEncoder: '$ruta/text_encoder.int8.onnx',
        vectorEstimator: '$ruta/vector_estimator.int8.onnx',
        vocoder: '$ruta/vocoder.int8.onnx',
        ttsJson: '$ruta/tts.json',
        unicodeIndexer: '$ruta/unicode_indexer.bin',
        voiceStyle: '$ruta/voice.bin',
      ),
      numThreads: arranque.hilos,
      provider: 'cpu',
    ),
  ));
  if (tts.ptr == nullptr) throw StateError('El modelo de voz no cargó.');
  return tts;
}

/// El hilo aparte: carga el modelo y genera, una petición a la vez, hasta que le piden soltarlo.
void _principal(_Arranque arranque) {
  final respuestas = arranque.respuestas;
  final sherpa.OfflineTts tts;
  try {
    tts = _crearModelo(arranque);
  } catch (error) {
    respuestas.send(_ErrorDelHilo('$error'));
    return;
  }
  final entrada = ReceivePort();
  respuestas.send(entrada.sendPort);
  entrada.listen((mensaje) {
    switch (mensaje) {
      case _Pedido(:final id, :final texto, :final voz, :final velocidad):
        try {
          final audio = tts.generateWithConfig(
            text: texto,
            config: sherpa.OfflineTtsGenerationConfig(
              sid: voz,
              speed: velocidad,
              numSteps: GeneradorSupertonic.pasos,
              extra: const {'lang': 'es'},
            ),
          );
          if (audio.samples.isEmpty) throw StateError('El modelo no generó voz.');
          final wav = wavDesdeMuestras(audio.samples, audio.sampleRate);
          respuestas.send(_Respuesta(id, TransferableTypedData.fromList([wav]), null));
        } catch (error) {
          respuestas.send(_Respuesta(id, null, '$error'));
        }
      case _Soltar():
        tts.free();
        entrada.close();
    }
  });
}
```

Si `flutter analyze` dice que `tts` puede no estar asignado en `_principal`, cambiar a `sherpa.OfflineTts? creado;` dentro del `try` y `final tts = creado!;` después, y anotarlo en la bitácora.

- [ ] **Step 7: El motor natural y el selector**

Crear `lib/services/motor_voz_natural.dart`:

```dart
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../logic/voces_naturales.dart';
import '../logic/wav.dart';
import '../models/voz.dart';
import 'cache_voz.dart';
import 'descarga_voces.dart';
import 'generador_voz.dart';
import 'motor_voz.dart';
import 'reproductor_voz.dart';

/// El modelo de las voces naturales no se pudo cargar. [MotorVozElegido] la atrapa y sigue con la voz del teléfono.
class NoArrancoLaVozNatural implements Exception {
  const NoArrancoLaVozNatural(this.motivo);

  final String motivo;

  @override
  String toString() => 'NoArrancoLaVozNatural: $motivo';
}

/// Las 10 voces naturales: genera con [GeneradorVoz] (en su hilo aparte), guarda lo generado en [CacheVoz] y lo toca
/// con [ReproductorVoz].
class MotorVozNatural implements MotorVoz {
  MotorVozNatural({
    required GeneradorVoz generador,
    required ReproductorVoz reproductor,
    required DescargaVoces descarga,
    CacheVoz? cache,
    Duration Function(String texto)? limiteParaGenerar,
    this.margenAlSonar = const Duration(seconds: 5),
  })  : _generador = generador,
        _reproductor = reproductor,
        _descarga = descarga,
        _cache = cache ?? CacheVoz(),
        _limiteParaGenerar = limiteParaGenerar ?? _limitePorOmision;

  /// Lo más que se espera a que se genere una frase: 30 s más 150 ms por letra.
  static Duration _limitePorOmision(String texto) => Duration(milliseconds: 30000 + 150 * texto.length);

  /// Lo que se espera, además de lo que dura el audio, el aviso de que terminó de sonar.
  final Duration margenAlSonar;

  final GeneradorVoz _generador;
  final ReproductorVoz _reproductor;
  final DescargaVoces _descarga;
  final CacheVoz _cache;
  final Duration Function(String texto) _limiteParaGenerar;

  /// Lo que se está generando, para que hablar y preparar no generen dos veces lo mismo.
  final Map<ClaveVoz, Future<Uint8List>> _enCurso = {};

  int _voz = 0;
  double _velocidad = VelocidadVoz.normal.factor;
  bool _cargado = false;

  /// Sube con cada frase y al detener: una frase vieja que termina de generarse ya no suena.
  int _turno = 0;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async => _descarga.listas ? vocesNaturales : const [];

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    final numero = voz == null ? -1 : numeroEnElModelo(voz);
    _voz = numero < 0 ? 0 : numero;
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async => _velocidad = velocidad.factor;

  @override
  Future<void> preparar(String texto) async {
    try {
      await _audio(texto);
    } catch (error) {
      // hablar lo vuelve a intentar y avisa si no se puede.
      debugPrint('No se pudo preparar la voz: $error');
    }
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    final turno = ++_turno;
    await _reproductor.detener();
    final Uint8List wav;
    try {
      wav = await _audio(texto).timeout(_limiteParaGenerar(texto));
    } on NoArrancoLaVozNatural {
      rethrow;
    } catch (error) {
      debugPrint('No se pudo generar la voz: $error');
      return turno == _turno ? ResultadoVoz.fallo : ResultadoVoz.detenida;
    }
    if (turno != _turno) return ResultadoVoz.detenida;
    return _reproductor.tocar(wav, alEmpezar: alEmpezar).timeout(duracionDeWav(wav) + margenAlSonar, onTimeout: () {
      debugPrint('La voz no avisó que terminó de sonar.');
      unawaited(_reproductor.detener());
      return ResultadoVoz.fallo;
    });
  }

  @override
  Future<void> detener() async {
    _turno++;
    await _reproductor.detener();
  }

  @override
  Future<void> soltar() async {
    _turno++;
    _cache.vaciar();
    _enCurso.clear();
    await _reproductor.soltar();
    if (!_cargado) return;
    _cargado = false;
    await _generador.soltar();
  }

  @override
  Stream<String> get avisos => const Stream.empty();

  Future<Uint8List> _audio(String texto) {
    final clave = (texto: texto, voz: _voz, velocidad: _velocidad);
    final guardado = _cache.leer(clave);
    if (guardado != null) return Future.value(guardado);
    return _enCurso[clave] ??= _generar(clave).whenComplete(() => _enCurso.remove(clave));
  }

  Future<Uint8List> _generar(ClaveVoz clave) async {
    await _cargar();
    final wav = await _generador.generar(clave.texto, voz: clave.voz, velocidad: clave.velocidad);
    _cache.guardar(clave, wav);
    return wav;
  }

  Future<void> _cargar() async {
    if (_cargado) return;
    try {
      await _generador.cargar(await _descarga.carpeta());
      _cargado = true;
    } catch (error) {
      debugPrint('La voz natural no arrancó: $error');
      // Si faltan archivos, vuelve el bloque de descarga.
      unawaited(_descarga.revisar());
      throw NoArrancoLaVozNatural('$error');
    }
  }
}
```

Crear `lib/services/motor_voz_elegido.dart`:

```dart
import 'dart:async';

import '../models/voz.dart';
import 'motor_voz.dart';
import 'motor_voz_natural.dart';

/// Junta el motor del teléfono y el de las voces naturales: ofrece primero las naturales y manda cada frase al motor de
/// la voz elegida. Si la voz natural no arranca, sigue con "La del teléfono" y lo avisa.
class MotorVozElegido implements MotorVoz {
  MotorVozElegido({required MotorVoz telefono, required MotorVoz natural})
      : _telefono = telefono,
        _natural = natural;

  static const String avisoNoArranco = 'La voz natural no pudo arrancar. Se usa la voz del teléfono.';

  final MotorVoz _telefono;
  final MotorVoz _natural;
  final StreamController<String> _avisos = StreamController<String>.broadcast();
  late MotorVoz _activo = _telefono;
  VelocidadVoz _velocidad = VelocidadVoz.normal;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async =>
      [...await _natural.vocesEnEspanol(), ...await _telefono.vocesEnEspanol()];

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    _activo = (voz?.natural ?? false) ? _natural : _telefono;
    await _activo.usarVoz(voz);
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    _velocidad = velocidad;
    await _natural.fijarVelocidad(velocidad);
    await _telefono.fijarVelocidad(velocidad);
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    if (!identical(_activo, _natural)) return _telefono.hablar(texto, alEmpezar: alEmpezar);
    try {
      return await _natural.hablar(texto, alEmpezar: alEmpezar);
    } on NoArrancoLaVozNatural {
      _activo = _telefono;
      await _telefono.usarVoz(null);
      await _telefono.fijarVelocidad(_velocidad);
      _avisos.add(avisoNoArranco);
      return _telefono.hablar(texto, alEmpezar: alEmpezar);
    }
  }

  @override
  Future<void> preparar(String texto) => _activo.preparar(texto);

  @override
  Future<void> detener() async {
    await _natural.detener();
    await _telefono.detener();
  }

  @override
  Future<void> soltar() => _natural.soltar();

  @override
  Stream<String> get avisos => _avisos.stream;
}
```

- [ ] **Step 8: `EscucharEnVoz` prepara y suelta**

En `lib/services/escuchar_en_voz.dart`:

1. En `_decir`, dentro del `for` y justo antes de `final resultado = await _motor.hablar(...)`, agregar:

```dart
      if (i + 1 < fragmentos.length) unawaited(_motor.preparar(fragmentos[i + 1]));
```

2. En `dispose`, después de `unawaited(_motor.detener());`, agregar:

```dart
    // El modelo de las voces naturales ocupa memoria: se suelta al salir de la pantalla.
    unawaited(_motor.soltar());
```

- [ ] **Step 9: Conectar los servicios**

Reemplazar `lib/services/servicios_dispositivo.dart` por:

```dart
import 'package:path_provider/path_provider.dart';

import '../logic/voces_naturales.dart';
import 'compartir_texto.dart';
import 'descarga_voces.dart';
import 'generador_voz.dart';
import 'lector_texto.dart';
import 'motor_voz.dart';
import 'motor_voz_elegido.dart';
import 'motor_voz_natural.dart';
import 'pantalla_encendida.dart';
import 'preferences_service.dart';
import 'reproductor_voz.dart';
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
    required this.descargaVoces,
  });

  /// Al terminar de descargar las voces naturales se elige Mujer 1.
  factory ServiciosDispositivo.reales({required PreferencesService preferencias}) {
    final descarga = DescargaVoces(
      carpetaDeDatos: getApplicationSupportDirectory,
      alTerminar: () => preferencias.elegirVoz(vozNaturalPorOmision),
    );
    return ServiciosDispositivo(
      compartir: CompartirTextoSistema(),
      lector: LectorTextoMlKit(),
      selectorImagen: SelectorImagenSistema(),
      textoRecibido: TextoRecibidoSistema(),
      voz: MotorVozElegido(
        telefono: MotorVozDelTelefono(),
        natural: MotorVozNatural(
          generador: GeneradorSupertonic(),
          reproductor: ReproductorAudioplayers(),
          descarga: descarga,
        ),
      ),
      pantalla: PantallaEncendidaDelTelefono(),
      descargaVoces: descarga,
    );
  }

  final CompartirTexto compartir;
  final LectorTexto lector;
  final SelectorImagen selectorImagen;
  final TextoRecibido textoRecibido;

  /// La voz para rezar: las voces naturales y las del teléfono.
  final MotorVoz voz;

  /// Mantiene la pantalla encendida mientras la voz reza.
  final PantallaEncendida pantalla;

  /// Las voces naturales: si están en el teléfono, bajarlas y borrarlas.
  final DescargaVoces descargaVoces;
}
```

En `lib/app.dart`:

1. Agregar `import 'services/descarga_voces.dart';`.
2. Cambiar el constructor a `const SantoRosarioApp({super.key, required this.preferencias, required this.notificaciones, required this.biblioteca, required this.servicios, this.reloj});` y el campo a:

```dart
  /// Lo que la app pide al teléfono; en pruebas, dobles.
  final ServiciosDispositivo servicios;
```

3. Reemplazar `Provider<ServiciosDispositivo>.value(value: servicios ?? ServiciosDispositivo.reales()),` por:

```dart
        Provider<ServiciosDispositivo>.value(value: servicios),
        ChangeNotifierProvider<DescargaVoces>.value(value: servicios.descargaVoces),
```

En `lib/main.dart`, agregar `import 'services/servicios_dispositivo.dart';` y reemplazar la línea de `runApp(...)` por:

```dart
  final servicios = ServiciosDispositivo.reales(preferencias: preferencias);
  await servicios.descargaVoces.revisar(); // nunca lanza: si falta algo, quedan "no descargadas"

  runApp(SantoRosarioApp(
    preferencias: preferencias,
    notificaciones: notificaciones,
    biblioteca: biblioteca,
    servicios: servicios,
  ));
```

En `test/support/app_harness.dart`, agregar `import 'package:app_resar_rosario/services/descarga_voces.dart';` y, en `envolver`, después de `Provider<ServiciosDispositivo>.value(value: dispositivo),`:

```dart
      ChangeNotifierProvider<DescargaVoces>.value(value: dispositivo.descargaVoces),
```

En `test/app_test.dart`, en la llamada `SantoRosarioApp(` (línea 26), agregar el argumento `servicios: serviciosDePrueba(),` y, si falta, `import 'support/servicios_falsos.dart';`. Si alguna otra prueba crea `SantoRosarioApp` sin `servicios`, hacer lo mismo (`grep -rn "SantoRosarioApp(" test`). Si algún archivo crea `ServiciosDispositivo(` directamente (`grep -rn "ServiciosDispositivo(" lib test`), agregarle `descargaVoces:`.

- [ ] **Step 10: Correr las pruebas**

Run: `flutter test test/logic/wav_test.dart test/services/cache_voz_test.dart test/services/motor_voz_natural_test.dart test/services/motor_voz_elegido_test.dart test/services/escuchar_en_voz_test.dart test/services/motor_voz_test.dart test/app_test.dart`
Expected: PASS.

- [ ] **Step 11: Análisis, pruebas completas, compilación y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run: `flutter build apk --release`
Expected: compila (el código nuevo usa `sherpa_onnx` y `audioplayers` de verdad; esta es la primera vez que se enlazan). Si falla, detenerse y reportar el error completo.

Run (Git Bash): `for f in lib/services/motor_voz.dart lib/logic/wav.dart lib/services/cache_voz.dart lib/services/generador_voz.dart lib/services/reproductor_voz.dart lib/services/motor_voz_natural.dart lib/services/motor_voz_elegido.dart lib/services/escuchar_en_voz.dart lib/services/servicios_dispositivo.dart lib/app.dart lib/main.dart test/support/voz_natural_falsa.dart test/support/servicios_falsos.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 12: Commit**

```bash
git add lib/services/motor_voz.dart lib/logic/wav.dart lib/services/cache_voz.dart lib/services/generador_voz.dart lib/services/reproductor_voz.dart lib/services/motor_voz_natural.dart lib/services/motor_voz_elegido.dart lib/services/escuchar_en_voz.dart lib/services/servicios_dispositivo.dart lib/app.dart lib/main.dart test/support/servicios_falsos.dart test/support/voz_natural_falsa.dart test/support/app_harness.dart test/app_test.dart test/logic/wav_test.dart test/services/cache_voz_test.dart test/services/motor_voz_natural_test.dart test/services/motor_voz_elegido_test.dart test/services/escuchar_en_voz_test.dart
git commit -m "feat: motor de voces naturales en un hilo aparte, con caché y respaldo del teléfono" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
