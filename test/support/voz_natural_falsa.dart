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
  DescargaVocesFalsa({this._estado = EstadoDescarga.noDescargadas, this.error, this.bytesListos = 0});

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
