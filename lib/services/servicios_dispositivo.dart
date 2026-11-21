import 'compartir_texto.dart';
import 'lector_texto.dart';
import 'motor_voz.dart';
import 'pantalla_encendida.dart';
import 'selector_imagen.dart';
import 'texto_recibido.dart';

/// Lo que la app le pide al teléfono. En pruebas se reemplaza por dobles.
class ServiciosDispositivo {
  const ServiciosDispositivo({
    required this.compartir,
    required this.lector,
    required this.selectorImagen,
    required this.textoRecibido,
    required this.voz,
    required this.pantalla,
  });

  factory ServiciosDispositivo.reales() => ServiciosDispositivo(
        compartir: CompartirTextoSistema(),
        lector: LectorTextoMlKit(),
        selectorImagen: SelectorImagenSistema(),
        textoRecibido: TextoRecibidoSistema(),
        voz: MotorVozDelTelefono(),
        pantalla: PantallaEncendidaDelTelefono(),
      );

  final CompartirTexto compartir;
  final LectorTexto lector;
  final SelectorImagen selectorImagen;
  final TextoRecibido textoRecibido;

  /// La voz para rezar.
  final MotorVoz voz;

  /// Mantiene la pantalla encendida mientras la voz reza.
  final PantallaEncendida pantalla;
}
