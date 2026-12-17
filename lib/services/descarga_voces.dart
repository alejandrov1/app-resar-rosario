import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../logic/voces_naturales.dart';

/// Baja un archivo por internet.
abstract interface class ClienteDescarga {
  /// Los bytes de [direccion]. Lanza [SocketException] o [HttpException] si la conexión falla o se corta, y otro error
  /// si el servidor responde con un código que no es 200.
  Stream<List<int>> bajar(Uri direccion);

  /// Corta lo que se esté bajando.
  void cerrar();
}

/// [ClienteDescarga] con el `HttpClient` de `dart:io`, que sigue las redirecciones de GitHub.
class ClienteDescargaHttp implements ClienteDescarga {
  HttpClient? _cliente;

  @override
  Stream<List<int>> bajar(Uri direccion) async* {
    // Sin esto, una red que no contesta deja la descarga esperando para siempre.
    final cliente = _cliente ??= HttpClient()..connectionTimeout = const Duration(seconds: 20);
    final pedido = await cliente.getUrl(direccion);
    final respuesta = await pedido.close();
    if (respuesta.statusCode != HttpStatus.ok) {
      throw _RespuestaInesperada(respuesta.statusCode);
    }
    yield* respuesta;
  }

  @override
  void cerrar() {
    _cliente?.close(force: true);
    _cliente = null;
  }
}

/// El servidor respondió con un código que no es 200: no es un problema de conexión.
class _RespuestaInesperada implements Exception {
  const _RespuestaInesperada(this.codigo);

  final int codigo;

  @override
  String toString() => 'El servidor respondió $codigo';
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
    required this._carpetaDeDatos,
    ClienteDescarga Function()? cliente,
    this._archivos = archivosDelModelo,
    String? urlBase,
    this._alTerminar,
    this._excluirDelRespaldo,
    this._sinDatos = const Duration(seconds: 30),
  })  : _crearCliente = cliente ?? ClienteDescargaHttp.new,
        _urlBase = urlBase ?? urlBaseVoces;

  final Future<Directory> Function() _carpetaDeDatos;
  final ClienteDescarga Function() _crearCliente;
  final List<ArchivoModelo> _archivos;
  final String _urlBase;
  final void Function()? _alTerminar;
  final Future<void> Function(Directory carpeta)? _excluirDelRespaldo;

  /// Lo más que se espera, sin que llegue nada, a que la red entregue más bytes.
  final Duration _sinDatos;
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
    await _marcarSiExiste();
    if (_estado == EstadoDescarga.descargando) return;
    _cambiar(completas ? EstadoDescarga.listas : EstadoDescarga.noDescargadas);
  }

  /// Marca la carpeta en cada arranque si existe, completa o no. En una instalación nueva no hace nada.
  Future<void> _marcarSiExiste() async {
    try {
      final dir = await carpeta();
      if (await dir.exists()) await _marcar(dir);
    } catch (error) {
      debugPrint('No se pudo revisar la carpeta de las voces: $error');
    }
  }

  /// Pide que la carpeta no entre al respaldo de la nube. Si no se puede, la descarga sigue igual.
  Future<void> _marcar(Directory dir) async {
    final excluir = _excluirDelRespaldo;
    if (excluir == null) return;
    try {
      await excluir(dir);
    } catch (error) {
      debugPrint('No se pudo excluir la carpeta del respaldo: $error');
    }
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
      await _marcar(dir);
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
        // Sin await for: si la red se queda muda, cancelar la suscripción no debe esperar a que el cliente responda.
        final fin = Completer<void>();
        Timer? vigilante;
        void vigilar() {
          vigilante?.cancel();
          vigilante = Timer(_sinDatos, () {
            if (!fin.isCompleted) fin.completeError(TimeoutException('La red dejó de entregar datos.', _sinDatos));
          });
        }

        vigilar();
        late final StreamSubscription<List<int>> suscripcion;
        suscripcion = cliente.bajar(Uri.parse('$_urlBase${archivo.nombre}')).listen(
          (trozo) {
            vigilar();
            if (_cancelada) {
              if (!fin.isCompleted) fin.complete();
              return;
            }
            salida.add(trozo);
            recibidos += trozo.length;
            _sumar(trozo.length);
          },
          onError: (Object error, StackTrace pila) {
            if (!fin.isCompleted) fin.completeError(error, pila);
          },
          onDone: () {
            if (!fin.isCompleted) fin.complete();
          },
          cancelOnError: true,
        );
        try {
          await fin.future;
        } finally {
          vigilante?.cancel();
          suscripcion.cancel().ignore();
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
        // Una conexión que se corta a medias llega como HttpException ("Connection closed while receiving data").
        SocketException() || HttpException() || TimeoutException() => ErrorDescarga.sinConexion,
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
