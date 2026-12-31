import 'dart:async';

import 'package:app_resar_rosario/models/voz.dart';
import 'package:app_resar_rosario/services/compartir_texto.dart';
import 'package:app_resar_rosario/services/descarga_voces.dart';
import 'package:app_resar_rosario/services/lector_texto.dart';
import 'package:app_resar_rosario/services/motor_voz.dart';
import 'package:app_resar_rosario/services/pantalla_encendida.dart';
import 'package:app_resar_rosario/services/selector_imagen.dart';
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';
import 'package:app_resar_rosario/services/texto_recibido.dart';

import 'voz_natural_falsa.dart';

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

  /// Si se pone, `inicial()` espera a este futuro en lugar de responder [textoInicial].
  Future<String?>? inicialPendiente;

  /// Si se pone, `inicial()` falla con este error.
  Object? errorInicial;

  @override
  Future<String?> inicial() async {
    final error = errorInicial;
    if (error != null) throw error;
    return inicialPendiente ?? textoInicial;
  }

  @override
  Stream<String> get nuevos => controlador.stream;

  @override
  Future<void> limpiar() async => limpiezas++;
}

/// Un motor de voz que no suena. Cada frase queda "hablando" hasta que la prueba llama a [terminar], [fallar] o
/// [interrumpir], o hasta [detener]; con [hablaSola], termina en cuanto empieza.
class MotorVozFalso implements MotorVoz {
  List<VozDisponible> voces = const [
    VozDisponible(nombre: 'es-mx-x-voz1-local', idioma: 'es-MX'),
    VozDisponible(nombre: 'es-es-x-voz2-local', idioma: 'es-ES', tipo: TipoVoz.femenina),
  ];

  final List<String> dichos = [];
  final List<VozDisponible?> usadas = [];
  final List<VelocidadVoz> velocidades = [];
  int detenciones = 0;
  final List<String> preparados = [];
  int soltadas = 0;

  /// Lo que la prueba publica como aviso del motor.
  final StreamController<String> avisosDePrueba = StreamController<String>.broadcast();
  bool hablaSola = false;

  /// Si es falso, la frase no "empieza a sonar" hasta que la prueba llama a [empezar] (como la voz natural mientras
  /// se genera).
  bool empiezaAlHablar = true;
  void Function()? _alEmpezar;

  /// Si no es null, detener() calla la frase al momento pero no termina hasta que la prueba complete este Completer.
  Completer<void>? esperaAlDetener;
  Completer<ResultadoVoz>? _actual;

  /// Si es verdadero, la frase que se corta (con [detener] o con otra frase) no termina: sigue pendiente hasta que la
  /// prueba llama a [liberarViejas] (así espera el motor natural a que termine de generar).
  bool sigueTrasDetener = false;
  final List<Completer<ResultadoVoz>> _viejas = [];

  /// Si hay una frase sin terminar.
  bool get hablando => _actual != null;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async => voces;

  @override
  Future<void> usarVoz(VozDisponible? voz) async => usadas.add(voz);

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async => velocidades.add(velocidad);

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) {
    _cerrar(ResultadoVoz.detenida, retener: sigueTrasDetener);
    dichos.add(texto);
    if (hablaSola) {
      alEmpezar?.call();
      return Future.value(ResultadoVoz.termino);
    }
    final frase = _actual = Completer<ResultadoVoz>();
    if (empiezaAlHablar) {
      alEmpezar?.call();
    } else {
      _alEmpezar = alEmpezar;
    }
    return frase.future;
  }

  /// La frase actual empieza a sonar (con [empiezaAlHablar] en falso).
  void empezar() {
    final aviso = _alEmpezar;
    _alEmpezar = null;
    aviso?.call();
  }

  @override
  Future<void> detener() async {
    detenciones++;
    _cerrar(ResultadoVoz.detenida, retener: sigueTrasDetener);
    final espera = esperaAlDetener;
    if (espera != null) await espera.future;
  }

  /// La frase actual termina completa.
  void terminar() => _cerrar(ResultadoVoz.termino);

  /// El motor falla en la frase actual.
  void fallar() => _cerrar(ResultadoVoz.fallo);

  /// El teléfono calla la frase sin que la app lo pida.
  void interrumpir() => _cerrar(ResultadoVoz.detenida);

  @override
  Future<void> preparar(String texto) async => preparados.add(texto);

  @override
  Future<void> soltar() async => soltadas++;

  @override
  Stream<String> get avisos => avisosDePrueba.stream;

  /// Las frases cortadas que seguían pendientes (con [sigueTrasDetener]) terminan como detenidas.
  void liberarViejas() {
    final viejas = _viejas.toList();
    _viejas.clear();
    for (final frase in viejas) {
      if (!frase.isCompleted) frase.complete(ResultadoVoz.detenida);
    }
  }

  void _cerrar(ResultadoVoz resultado, {bool retener = false}) {
    final frase = _actual;
    _actual = null;
    _alEmpezar = null;
    if (frase == null || frase.isCompleted) return;
    if (retener) {
      _viejas.add(frase);
    } else {
      frase.complete(resultado);
    }
  }
}

class PantallaFalsa implements PantallaEncendida {
  bool encendida = false;

  @override
  Future<void> mantener() async => encendida = true;

  @override
  Future<void> soltar() async => encendida = false;
}

ServiciosDispositivo serviciosDePrueba({
  CompartirFalso? compartir,
  LectorFalso? lector,
  SelectorFalso? selector,
  TextoRecibidoFalso? textoRecibido,
  MotorVozFalso? voz,
  PantallaFalsa? pantalla,
  DescargaVoces? descargaVoces,
}) =>
    ServiciosDispositivo(
      compartir: compartir ?? CompartirFalso(),
      lector: lector ?? LectorFalso(),
      selectorImagen: selector ?? SelectorFalso(),
      textoRecibido: textoRecibido ?? TextoRecibidoFalso(),
      voz: voz ?? MotorVozFalso(),
      pantalla: pantalla ?? PantallaFalsa(),
      descargaVoces: descargaVoces ?? DescargaVocesFalsa(),
    );
