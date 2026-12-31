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
