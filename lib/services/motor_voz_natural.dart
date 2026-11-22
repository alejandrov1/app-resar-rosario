import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/voces_naturales.dart';
import '../logic/wav.dart';
import '../models/voz.dart';
import 'cache_voz.dart';
import 'descarga_voces.dart';
import 'generador_voz.dart';
import 'motor_voz.dart';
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
  final CacheVoz _cache;
  final Duration Function(String texto) _limiteParaGenerar;

  /// Lo que se está generando, para que hablar y preparar no generen dos veces lo mismo.
  final Map<ClaveVoz, Future<Uint8List>> _enCurso = {};

  int _voz = 0;
  double _velocidad = VelocidadVoz.normal.factor;
  bool _cargado = false;

  /// Sube con cada frase y al detener: una frase vieja que termina de generarse ya no suena.
  int _turno = 0;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async => _descarga.listas ? vocesNaturales : const [];

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    final numero = voz == null ? -1 : numeroEnElModelo(voz);
    _voz = numero < 0 ? 0 : numero;
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async => _velocidad = velocidad.factor;

  @override
  Future<void> preparar(String texto) async {
    try {
      await _audio(texto);
    } catch (error) {
      // hablar lo vuelve a intentar y avisa si no se puede.
      debugPrint('No se pudo preparar la voz: $error');
    }
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    final turno = ++_turno;
    await _reproductor.detener();
    final Uint8List wav;
    try {
      wav = await _audio(texto).timeout(_limiteParaGenerar(texto));
    } on NoArrancoLaVozNatural {
      rethrow;
    } catch (error) {
      debugPrint('No se pudo generar la voz: $error');
      return turno == _turno ? ResultadoVoz.fallo : ResultadoVoz.detenida;
    }
    if (turno != _turno) return ResultadoVoz.detenida;
    return _reproductor.tocar(wav, alEmpezar: alEmpezar).timeout(duracionDeWav(wav) + margenAlSonar, onTimeout: () {
      debugPrint('La voz no avisó que terminó de sonar.');
      unawaited(_reproductor.detener());
      return ResultadoVoz.fallo;
    });
  }

  @override
  Future<void> detener() async {
    _turno++;
    await _reproductor.detener();
  }

  @override
  Future<void> soltar() async {
    _turno++;
    _cache.vaciar();
    _enCurso.clear();
    await _reproductor.soltar();
    if (!_cargado) return;
    _cargado = false;
    await _generador.soltar();
  }

  @override
  Stream<String> get avisos => const Stream.empty();

  Future<Uint8List> _audio(String texto) {
    final clave = (texto: texto, voz: _voz, velocidad: _velocidad);
    final guardado = _cache.leer(clave);
    if (guardado != null) return Future.value(guardado);
    return _enCurso[clave] ??= _generar(clave).whenComplete(() {
      // Con llaves: whenComplete espera el Future que devuelva el callback, y remove devolvería este mismo.
      _enCurso.remove(clave);
    });
  }

  Future<Uint8List> _generar(ClaveVoz clave) async {
    await _cargar();
    final wav = await _generador.generar(clave.texto, voz: clave.voz, velocidad: clave.velocidad);
    _cache.guardar(clave, wav);
    return wav;
  }

  Future<void> _cargar() async {
    if (_cargado) return;
    try {
      await _generador.cargar(await _descarga.carpeta());
      _cargado = true;
    } catch (error) {
      debugPrint('La voz natural no arrancó: $error');
      // Si faltan archivos, vuelve el bloque de descarga.
      unawaited(_descarga.revisar());
      throw NoArrancoLaVozNatural('$error');
    }
  }
}
