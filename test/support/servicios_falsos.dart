import 'package:app_resar_rosario/services/compartir_texto.dart';
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';

class CompartirFalso implements CompartirTexto {
  final List<String> compartidos = [];
  final List<String> copiados = [];
  String? portapapeles;

  @override
  Future<void> compartir({required String titulo, required String texto}) async => compartidos.add(titulo);

  @override
  Future<void> copiar({required String titulo, required String texto}) async => copiados.add(titulo);

  @override
  Future<String?> pegar() async => portapapeles;
}

ServiciosDispositivo serviciosDePrueba({CompartirFalso? compartir}) =>
    ServiciosDispositivo(compartir: compartir ?? CompartirFalso());
