import 'dart:async';

import '../models/voz.dart';
import 'motor_voz.dart';
import 'motor_voz_natural.dart';

/// Junta el motor del teléfono y el de las voces naturales: ofrece primero las naturales y manda cada frase al motor de
/// la voz elegida. Si la voz natural no arranca, sigue con "La del teléfono" y lo avisa.
class MotorVozElegido implements MotorVoz {
  MotorVozElegido({required this._telefono, required this._natural});

  static const String avisoNoArranco = 'La voz natural no pudo arrancar. Se usa la voz del teléfono.';

  final MotorVoz _telefono;
  final MotorVoz _natural;
  final StreamController<String> _avisos = StreamController<String>.broadcast();
  late MotorVoz _activo = _telefono;
  VelocidadVoz _velocidad = VelocidadVoz.normal;

  @override
  Future<List<VozDisponible>> vocesEnEspanol() async =>
      [...await _natural.vocesEnEspanol(), ...await _telefono.vocesEnEspanol()];

  @override
  Future<void> usarVoz(VozDisponible? voz) async {
    _activo = (voz?.natural ?? false) ? _natural : _telefono;
    await _activo.usarVoz(voz);
  }

  @override
  Future<void> fijarVelocidad(VelocidadVoz velocidad) async {
    _velocidad = velocidad;
    await _natural.fijarVelocidad(velocidad);
    await _telefono.fijarVelocidad(velocidad);
  }

  @override
  Future<ResultadoVoz> hablar(String texto, {void Function()? alEmpezar}) async {
    if (!identical(_activo, _natural)) return _telefono.hablar(texto, alEmpezar: alEmpezar);
    try {
      return await _natural.hablar(texto, alEmpezar: alEmpezar);
    } on NoArrancoLaVozNatural {
      _activo = _telefono;
      await _telefono.usarVoz(null);
      await _telefono.fijarVelocidad(_velocidad);
      _avisos.add(avisoNoArranco);
      return _telefono.hablar(texto, alEmpezar: alEmpezar);
    }
  }

  @override
  Future<void> preparar(String texto) => _activo.preparar(texto);

  @override
  Future<void> detener() async {
    await _natural.detener();
    await _telefono.detener();
  }

  @override
  Future<void> soltar() => _natural.soltar();

  @override
  Stream<String> get avisos => _avisos.stream;
}
