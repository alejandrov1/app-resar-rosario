import 'dart:async';
import 'dart:io';

import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/logic/wav.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:app_resar_rosario/services/generador_voz.dart';
import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/muestras_voz.dart';
import 'package:app_resar_rosario/services/reproductor_voz.dart';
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
      // Como un cliente real cerrado: la lectura que ya nadie escucha termina sin error (nadie lo recibiría).
      if (_cerrado) return;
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

  /// Si no es null, cargar espera a que la prueba lo complete.
  Completer<void>? esperaAlCargar;

  @override
  Future<void> cargar(Directory carpeta) async {
    cargas++;
    final carga = esperaAlCargar;
    if (carga != null) await carga.future;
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

/// Muestras grabadas de mentira: entrega [bytes] para toda voz natural, salvo las de [sinMuestra]. Anota lo que se le
/// pide.
class MuestrasVozFalsas implements MuestrasVoz {
  MuestrasVozFalsas({Uint8List? bytes}) : bytes = bytes ?? Uint8List.fromList(List.filled(6000, 1));

  final Uint8List bytes;

  /// Si es true, ninguna voz tiene muestra.
  bool sinMuestra = false;

  /// El nombre de la voz de cada petición.
  final List<String> pedidas = [];

  @override
  Future<Uint8List?> leer(VozDisponible voz) async {
    pedidas.add(voz.nombre);
    return sinMuestra ? null : bytes;
  }
}

/// Un reproductor que no suena: cada audio queda "sonando" hasta que la prueba llama a [terminar] o [fallar], o
/// hasta [detener].
class ReproductorVozFalso implements ReproductorVoz {
  final List<Uint8List> tocados = [];

  /// El tipo de cada audio de [tocados], en el mismo orden.
  final List<String> tipos = [];

  /// Cada factor de velocidad que se le pidió, en orden.
  final List<double> velocidades = [];
  int detenciones = 0;
  int sueltas = 0;
  Completer<ResultadoVoz>? _actual;

  bool get tocando => _actual != null;

  @override
  Future<ResultadoVoz> tocar(Uint8List audio, {String tipo = 'audio/wav', void Function()? alEmpezar}) {
    _cerrar(ResultadoVoz.detenida);
    tocados.add(audio);
    tipos.add(tipo);
    final frase = _actual = Completer<ResultadoVoz>();
    alEmpezar?.call();
    return frase.future;
  }

  @override
  Future<void> fijarVelocidad(double factor) async => velocidades.add(factor);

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
