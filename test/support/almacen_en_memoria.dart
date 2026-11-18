import 'package:app_resar_rosario/services/almacen_rosarios.dart';

/// Doble del almacén: guarda en memoria.
class AlmacenEnMemoria implements AlmacenRosarios {
  AlmacenEnMemoria({DatosUsuario? inicial}) : datos = inicial ?? const DatosUsuario();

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
