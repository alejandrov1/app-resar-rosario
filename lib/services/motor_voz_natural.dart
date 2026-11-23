import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/lectura_voz.dart';
import '../logic/voces_naturales.dart';
import '../logic/wav.dart';
import '../models/voz.dart';
import 'cache_voz.dart';
import 'descarga_voces.dart';
import 'generador_voz.dart';
import 'motor_voz.dart';
import 'muestras_voz.dart';
import 'reproductor_voz.dart';

/// El modelo de las voces naturales no se pudo cargar. [MotorVozElegido] la atrapa y sigue con la voz del teléfono.
class NoArrancoLaVozNatural implements Exception {
  const NoArrancoLaVozNatural(this.motivo);

  final String motivo;

  @override
  String toString() => 'NoArrancoLaVozNatural: $motivo';
}

/// Las 10 voces naturales: genera con [GeneradorVoz] (en su hilo aparte), guarda lo generado en [CacheVoz] y lo toca
/// con [ReproductorVoz].
class MotorVozNatural implements MotorVoz {
  MotorVozNatural({
    required this._generador,
    required this._reproductor,
    required this._descarga,
    this._muestras,
    CacheVoz? cache,
    Duration Function(String texto)? limiteParaGenerar,
    this.margenAlSonar = const Duration(seconds: 5),
  }) : _cache = cache ?? CacheVoz(),
       _limiteParaGenerar = limiteParaGenerar ?? _limitePorOmision;

  /// Lo más que se espera a que se genere una frase: 30 s más 150 ms por letra.
  static Duration _limitePorOmision(String texto) => Duration(milliseconds: 30000 + 150 * texto.length);

  /// Lo que se espera, además de lo que dura el audio, el aviso de que terminó de sonar.
  final Duration margenAlSonar;

  final GeneradorVoz _generador;
  final ReproductorVoz _reproductor;
  final DescargaVoces _descarga;

  /// Las muestras grabadas de "Escuchar"; sin ellas, todo se genera.
  final MuestrasVoz? _muestras;
  final CacheVoz _cache;
  final Duration Function(String texto) _limiteParaGenerar;

  /// Lo que se está generando, para que hablar y preparar no generen dos veces lo mismo.
  final Map<ClaveVoz, Future<Uint8List>> _enCurso = {};

  int _voz = 0;
  VozDisponible _vozElegida = vocesNaturales.first;
  VelocidadVoz _velocidad = VelocidadVoz.normal;
  bool _cargado = false;

  /// Sube con cada frase y al detener: una frase vieja que termina de generarse ya no suena.
  int _turno = 0;

  /// El turno de la frase que ya tiene su audio y suena; -1 si no suena ninguna.
  int _turnoSonando = -1;

  /// Sube con cada [soltar]: una carga o una generación vieja que termina después ya no deja nada cargado.
  int _epoca = 0;

  Future<void>? _cargando;

  /// La frase que se prepara cuando nada suena: espera a que la que se va a decir tenga su audio. Solo la última.
  String? _pendiente;

  /// Sube al detener y al soltar: lo que se adelantaba deja de pedirse.
  int _corte = 0;

  /// Las frases que faltan del texto que suena; al cambiar la velocidad se adelantan con la nueva.
  List<String> _porDecir = const [];

  /// La persona cambió la velocidad mientras sonaba la voz: hasta que se detenga, lo ya generado con otra velocidad
  /// puede sonar mientras se genera lo de la nueva, para no dejar silencios. Con la voz callada (pausa, "Escuchar")
  /// la velocidad nueva se respeta siempre.
  bool _cambioAlSonar = false;

  /// La voz habló y nadie la ha detenido; incluye el silencio entre oraciones.
  bool _vozEnCurso = false;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async => _descarga.listas ? vocesNaturales : const [];

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    final numero = voz == null ? -1 : numeroEnElModelo(voz);
    _voz = numero < 0 ? 0 : numero;
    _vozElegida = vocesNaturales[_voz];
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    if (velocidad == _velocidad) return;
    _velocidad = velocidad;
    if (!_vozEnCurso) return;
    _cambioAlSonar = true;
    // Lo que falta del texto que suena se adelanta con la velocidad nueva; mientras no esté, suena lo ya generado.
    if (_porDecir.isNotEmpty) unawaited(_adelantar(_porDecir));
  }

  @override
  Future<void> preparar(String texto) async {
    // La muestra grabada ya está lista: no hay nada que generar.
    if (await _muestra(texto) != null) return;
    if (_turnoSonando != _turno) {
      // Nada suena todavía: lo que se va a decir se genera primero.
      _pendiente = texto;
      return;
    }
    await _adelantar(frasesParaVozNatural(texto));
  }

  Future<bool> _generarSinDecir(String texto) async {
    try {
      await _audio(texto);
      return true;
    } catch (error) {
      // hablar lo vuelve a intentar y avisa si no se puede.
      debugPrint('No se pudo preparar la voz: $error');
      return false;
    }
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    final turno = ++_turno;
    if (_pendiente == texto) _pendiente = null;
    await _reproductor.detener();
    final muestra = await _muestra(texto);
    if (turno != _turno) return ResultadoVoz.detenida;
    if (muestra != null) return _tocar(muestra, tipo: 'audio/mpeg', duracion: duracionDeMp3(muestra), alEmpezar: alEmpezar);
    final frases = frasesParaVozNatural(texto);
    try {
      for (var i = 0; i < frases.length; i++) {
        final Uint8List wav;
        try {
          wav = await _audioParaDecir(frases[i]).timeout(_limiteParaGenerar(frases[i]));
        } on NoArrancoLaVozNatural {
          // Si la persona detuvo o salió mientras cargaba el modelo, no se dice nada ni se avisa.
          if (turno != _turno) return ResultadoVoz.detenida;
          rethrow;
        } catch (error) {
          debugPrint('No se pudo generar la voz: $error');
          return turno == _turno ? ResultadoVoz.fallo : ResultadoVoz.detenida;
        }
        if (turno != _turno) return ResultadoVoz.detenida;
        _turnoSonando = turno;
        _vozEnCurso = true;
        _porDecir = frases.sublist(i + 1);
        if (i == 0) {
          // Ya se tiene lo que suena: se adelantan, en orden, las frases que faltan y luego lo preparado.
          final siguiente = _pendiente;
          _pendiente = null;
          unawaited(_adelantar([..._porDecir, if (siguiente != null) ...frasesParaVozNatural(siguiente)]));
        }
        final resultado =
            await _tocar(wav, tipo: 'audio/wav', duracion: duracionDeWav(wav), alEmpezar: i == 0 ? alEmpezar : null);
        if (resultado != ResultadoVoz.termino) return resultado;
        if (turno != _turno) return ResultadoVoz.detenida;
      }
      return ResultadoVoz.termino;
    } finally {
      if (_turnoSonando == turno) {
        _turnoSonando = -1;
        _porDecir = const [];
      }
    }
  }

  /// La muestra grabada de la voz y la velocidad de ahora, si [texto] es la de "Escuchar" y la hay.
  Future<Uint8List?> _muestra(String texto) async {
    final muestras = _muestras;
    if (muestras == null || texto != muestraDeVoz) return null;
    try {
      return await muestras.leer(_vozElegida, _velocidad);
    } catch (error) {
      debugPrint('No se pudo leer la muestra: $error');
      return null;
    }
  }

  Future<ResultadoVoz> _tocar(
    Uint8List audio, {
    required String tipo,
    required Duration duracion,
    void Function()? alEmpezar,
  }) {
    return _reproductor.tocar(audio, tipo: tipo, alEmpezar: alEmpezar).timeout(duracion + margenAlSonar, onTimeout: () {
      debugPrint('La voz no avisó que terminó de sonar.');
      unawaited(_reproductor.detener());
      return ResultadoVoz.fallo;
    });
  }

  @override
  Future<void> detener() async {
    _turno++;
    _corte++;
    _pendiente = null;
    _porDecir = const [];
    _cambioAlSonar = false;
    _vozEnCurso = false;
    await _reproductor.detener();
  }

  @override
  Future<void> soltar() async {
    _turno++;
    _epoca++;
    _corte++;
    _pendiente = null;
    _porDecir = const [];
    _cambioAlSonar = false;
    _vozEnCurso = false;
    _cache.vaciar();
    _enCurso.clear();
    // Todo se deja listo antes del primer await: una frase que llegue ahora empieza una carga nueva, no se une a la
    // vieja ni le manda su petición a un generador que se está cerrando.
    final habiaModelo = _cargado || _cargando != null;
    _cargado = false;
    _cargando = null;
    // Si el modelo todavía se está cargando, también se suelta: la carga que termine después se descarta. Se pide
    // antes de esperar al reproductor para que una carga nueva nunca se adelante a este soltar.
    final soltado = habiaModelo ? _generador.soltar() : null;
    await _reproductor.soltar();
    await soltado;
  }

  @override
  Stream<String> get avisos => const Stream.empty();

  ClaveVoz _clave(String frase, VelocidadVoz velocidad) => (texto: frase, voz: _voz, velocidad: velocidad.factor);

  /// Genera [frases] en orden, una a la vez y sin decirlas, hasta que alguien detenga la voz o una falle: el hilo del
  /// modelo no se llena de pedidos que después no se usen.
  Future<void> _adelantar(List<String> frases) async {
    final corte = _corte;
    for (final frase in frases) {
      if (corte != _corte || !await _generarSinDecir(frase)) return;
    }
  }

  /// El audio de [frase] para decirlo ya: el de la velocidad de ahora si está. Si la persona cambió la velocidad
  /// mientras sonaba la voz: el ya generado con otra velocidad, sin esperar (el de la nueva queda pedido); si ninguno
  /// está, el primero que termine entre el de ahora y el que se estaba generando con otra velocidad.
  Future<Uint8List> _audioParaDecir(String frase) {
    final ahora = _cache.leer(_clave(frase, _velocidad));
    if (ahora != null) return Future.value(ahora);
    if (!_cambioAlSonar) return _audio(frase);
    final otras = [for (final v in VelocidadVoz.values) if (v != _velocidad) _clave(frase, v)];
    for (final clave in otras) {
      final lista = _cache.leer(clave);
      if (lista != null) {
        unawaited(_generarSinDecir(frase));
        return Future.value(lista);
      }
    }
    final enCurso = [for (final clave in otras) ?_enCurso[clave]];
    final nueva = _audio(frase);
    return enCurso.isEmpty ? nueva : _elPrimeroListo([nueva, ...enCurso]);
  }

  /// El primero de [audios] que llegue bien; si todos fallan, el error del último.
  static Future<Uint8List> _elPrimeroListo(List<Future<Uint8List>> audios) {
    final listo = Completer<Uint8List>();
    var faltan = audios.length;
    for (final audio in audios) {
      audio.then(
        (wav) {
          if (!listo.isCompleted) listo.complete(wav);
        },
        onError: (Object error, StackTrace pila) {
          if (--faltan == 0 && !listo.isCompleted) listo.completeError(error, pila);
        },
      );
    }
    return listo.future;
  }

  Future<Uint8List> _audio(String texto) {
    final clave = _clave(texto, _velocidad);
    final guardado = _cache.leer(clave);
    if (guardado != null) return Future.value(guardado);
    return _enCurso[clave] ??= _generar(clave).whenComplete(() {
      // Con llaves: whenComplete espera el Future que devuelva el callback, y remove devolvería este mismo.
      _enCurso.remove(clave);
    });
  }

  Future<Uint8List> _generar(ClaveVoz clave) async {
    final epoca = _epoca;
    await _cargar();
    final wav = await _generador.generar(clave.texto, voz: clave.voz, velocidad: clave.velocidad);
    if (epoca == _epoca) _cache.guardar(clave, wav);
    return wav;
  }

  Future<void> _cargar() {
    if (_cargado) return Future.value();
    final carga = _cargando;
    if (carga != null) return carga;
    late final Future<void> nueva;
    nueva = _cargarModelo().whenComplete(() {
      // Una carga vieja (soltada) no borra la que empezó después.
      if (identical(_cargando, nueva)) _cargando = null;
    });
    return _cargando = nueva;
  }

  Future<void> _cargarModelo() async {
    final epoca = _epoca;
    try {
      await _generador.cargar(await _descarga.carpeta());
    } catch (error) {
      // Una carga que se soltó a medias falla a propósito: no es un fallo del modelo.
      if (epoca != _epoca) throw StateError('Se soltó el modelo mientras cargaba.');
      debugPrint('La voz natural no arrancó: $error');
      // Si faltan archivos, vuelve el bloque de descarga.
      unawaited(_descarga.revisar());
      throw NoArrancoLaVozNatural('$error');
    }
    if (epoca != _epoca) {
      // Se soltó mientras cargaba: el modelo recién cargado no debe quedarse en memoria.
      await _generador.soltar();
      throw StateError('Se soltó el modelo mientras cargaba.');
    }
    _cargado = true;
  }
}
