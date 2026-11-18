import 'compartir_texto.dart';

/// Lo que la app le pide al teléfono. En pruebas se reemplaza por dobles.
class ServiciosDispositivo {
  const ServiciosDispositivo({required this.compartir});

  factory ServiciosDispositivo.reales() => ServiciosDispositivo(compartir: CompartirTextoSistema());

  final CompartirTexto compartir;
}
