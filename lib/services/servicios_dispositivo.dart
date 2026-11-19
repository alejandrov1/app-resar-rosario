import 'compartir_texto.dart';
import 'lector_texto.dart';
import 'selector_imagen.dart';
import 'texto_recibido.dart';

/// Lo que la app le pide al teléfono. En pruebas se reemplaza por dobles.
class ServiciosDispositivo {
  const ServiciosDispositivo({
    required this.compartir,
    required this.lector,
    required this.selectorImagen,
    required this.textoRecibido,
  });

  factory ServiciosDispositivo.reales() => ServiciosDispositivo(
        compartir: CompartirTextoSistema(),
        lector: LectorTextoMlKit(),
        selectorImagen: SelectorImagenSistema(),
        textoRecibido: TextoRecibidoSistema(),
      );

  final CompartirTexto compartir;
  final LectorTexto lector;
  final SelectorImagen selectorImagen;
  final TextoRecibido textoRecibido;
}
