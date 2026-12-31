import 'dart:async';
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
  late List<String> marcadas;

  setUp(() {
    datos = Directory.systemTemp.createTempSync('voces-');
    marcadas = <String>[];
    cliente = ClienteDescargaFalso({'a.onnx': datosA, 'b.bin': datosB});
    terminadas = 0;
    descarga = DescargaVoces(
      carpetaDeDatos: () async => datos,
      cliente: () => cliente,
      archivos: archivos,
      urlBase: 'https://ejemplo.test/voces/',
      alTerminar: () => terminadas++,
      excluirDelRespaldo: (dir) async => marcadas.add(dir.path),
    );
  });

  tearDown(() {
    descarga.dispose();
    if (datos.existsSync()) datos.deleteSync(recursive: true);
  });

  File enLaCarpeta(String nombre) => File('${datos.path}/$carpetaDelModelo/$nombre');

  test('al descargar marca la carpeta del modelo para que no entre al respaldo', () async {
    await descarga.descargar();
    expect(marcadas, contains('${datos.path}/$carpetaDelModelo'));
  });

  test('al revisar unas voces ya descargadas vuelve a marcar la carpeta', () async {
    await descarga.descargar();
    marcadas.clear();
    await descarga.revisar();
    expect(marcadas, ['${datos.path}/$carpetaDelModelo']);
  });

  test('si marcar la carpeta falla, la descarga igual queda lista', () async {
    descarga.dispose();
    descarga = DescargaVoces(
      carpetaDeDatos: () async => datos,
      cliente: () => cliente,
      archivos: archivos,
      urlBase: 'https://ejemplo.test/voces/',
      excluirDelRespaldo: (_) async => throw Exception('sin canal'),
    );
    await descarga.descargar();
    expect(descarga.estado, EstadoDescarga.listas);
  });

  test('al revisar una carpeta incompleta también la marca y no queda lista', () async {
    enLaCarpeta('a.onnx').createSync(recursive: true);
    await descarga.revisar();
    expect(marcadas, ['${datos.path}/$carpetaDelModelo']);
    expect(descarga.estado, isNot(EstadoDescarga.listas));
  });

  test('en una instalación nueva revisar no marca nada', () async {
    await descarga.revisar();
    expect(marcadas, isEmpty);
    expect(descarga.estado, EstadoDescarga.noDescargadas);
  });

  test('sin archivos, revisar dice que no están descargadas', () async {
    await descarga.revisar();
    expect(descarga.estado, EstadoDescarga.noDescargadas);
    expect(descarga.listas, isFalse);
  });

  test('descarga los archivos, los comprueba, queda lista y avisa una vez', () async {
    final avisos = <void>[];
    final suscripcion = descarga.terminadas.listen(avisos.add);
    await descarga.descargar();
    await Future<void>.delayed(Duration.zero);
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

  test('una conexión cortada a medias, o que no entrega nada a tiempo, es sin conexión', () async {
    for (final error in <Object>[
      const HttpException('Connection closed while receiving data'),
      TimeoutException('La red no contesta'),
    ]) {
      cliente.errores['a.onnx'] = error;
      await descarga.descargar();
      expect(descarga.error, ErrorDescarga.sinConexion, reason: '$error');
      expect(enLaCarpeta('a.onnx.parte').existsSync(), isFalse);
    }
  });

  test('si la red se queda muda a la mitad, tras el límite sin datos es sin conexión y se limpia lo a medias', () async {
    descarga.dispose();
    descarga = DescargaVoces(
      carpetaDeDatos: () async => datos,
      cliente: () => cliente,
      archivos: archivos,
      urlBase: 'https://ejemplo.test/voces/',
      sinDatos: const Duration(milliseconds: 50),
    );
    cliente.detenerEn = 'a.onnx';
    await descarga.descargar().timeout(const Duration(seconds: 5));
    expect(descarga.estado, EstadoDescarga.error);
    expect(descarga.error, ErrorDescarga.sinConexion);
    expect(enLaCarpeta('a.onnx.parte').existsSync(), isFalse);
    expect(enLaCarpeta('a.onnx').existsSync(), isFalse);
  });

  test('cualquier otro error', () async {
    cliente.errores['a.onnx'] = StateError('El servidor respondió 500');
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
