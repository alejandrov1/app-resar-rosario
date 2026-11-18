import 'package:app_resar_rosario/services/compartir_texto.dart';
import 'package:app_resar_rosario/services/lector_texto.dart';
import 'package:app_resar_rosario/services/selector_imagen.dart';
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

class LectorFalso implements LectorTexto {
  List<List<String>> bloques = [
    ['Oración de prueba'],
    ['Señor, escúchame.'],
  ];
  bool fallar = false;

  @override
  Future<List<List<String>>> leer(String rutaImagen) async {
    if (fallar) throw StateError('Fallo simulado al leer');
    return bloques;
  }
}

class SelectorFalso implements SelectorImagen {
  String? ruta = 'foto.jpg';
  String? perdida;
  final List<String> descartadas = [];

  @override
  Future<String?> elegir(OrigenFoto origen) async => ruta;

  @override
  Future<String?> recuperarPerdida() async => perdida;

  @override
  Future<void> descartar(String ruta) async => descartadas.add(ruta);
}

ServiciosDispositivo serviciosDePrueba({CompartirFalso? compartir, LectorFalso? lector, SelectorFalso? selector}) =>
    ServiciosDispositivo(
      compartir: compartir ?? CompartirFalso(),
      lector: lector ?? LectorFalso(),
      selectorImagen: selector ?? SelectorFalso(),
    );
