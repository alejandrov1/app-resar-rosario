import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Mantiene la pantalla encendida mientras hay un rosario en curso.
abstract interface class PantallaEncendida {
  Future<void> mantener();

  /// La pantalla vuelve a apagarse como siempre.
  Future<void> soltar();
}

class PantallaEncendidaDelTelefono implements PantallaEncendida {
  @override
  Future<void> mantener() async {
    try {
      await WakelockPlus.enable();
    } catch (error) {
      debugPrint('No se pudo mantener la pantalla encendida: $error');
    }
  }

  @override
  Future<void> soltar() async {
    try {
      await WakelockPlus.disable();
    } catch (error) {
      debugPrint('No se pudo soltar la pantalla: $error');
    }
  }
}
