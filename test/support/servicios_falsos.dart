import 'dart:async';

import 'package:app_resar_rosario/services/compartir_texto.dart';
import 'package:app_resar_rosario/services/lector_texto.dart';
import 'package:app_resar_rosario/services/selector_imagen.dart';
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';
import 'package:app_resar_rosario/services/texto_recibido.dart';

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

class TextoRecibidoFalso implements TextoRecibido {
  String? textoInicial;
  final StreamController<String> controlador = StreamController<String>.broadcast();
  int limpiezas = 0;

  @override
  Future<String?> inicial() async => textoInicial;

  @override
  Stream<String> get nuevos => controlador.stream;

  @override
  Future<void> limpiar() async => limpiezas++;
}

ServiciosDispositivo serviciosDePrueba({
  CompartirFalso? compartir,
  LectorFalso? lector,
  SelectorFalso? selector,
  TextoRecibidoFalso? textoRecibido,
}) =>
    ServiciosDispositivo(
      compartir: compartir ?? CompartirFalso(),
      lector: lector ?? LectorFalso(),
      selectorImagen: selector ?? SelectorFalso(),
      textoRecibido: textoRecibido ?? TextoRecibidoFalso(),
    );
