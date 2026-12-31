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
