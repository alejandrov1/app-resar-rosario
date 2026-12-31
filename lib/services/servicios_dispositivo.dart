import 'package:path_provider/path_provider.dart';

import '../logic/voces_naturales.dart';
import 'compartir_texto.dart';
import 'descarga_voces.dart';
import 'generador_voz.dart';
import 'lector_texto.dart';
import 'motor_voz.dart';
import 'motor_voz_elegido.dart';
import 'motor_voz_natural.dart';
import 'muestras_voz.dart';
import 'pantalla_encendida.dart';
import 'preferences_service.dart';
import 'reproductor_voz.dart';
import 'respaldo.dart';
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
    required this.descargaVoces,
  });

  /// Al terminar de descargar las voces naturales se elige Mujer 1.
  factory ServiciosDispositivo.reales({required PreferencesService preferencias}) {
    final descarga = DescargaVoces(
      carpetaDeDatos: getApplicationSupportDirectory,
      alTerminar: () => preferencias.elegirVoz(vozNaturalPorOmision),
      excluirDelRespaldo: RespaldoDelSistema().excluir,
    );
    return ServiciosDispositivo(
      compartir: CompartirTextoSistema(),
      lector: LectorTextoMlKit(),
      selectorImagen: SelectorImagenSistema(),
      textoRecibido: TextoRecibidoSistema(),
      voz: MotorVozElegido(
        telefono: MotorVozDelTelefono(),
        natural: MotorVozNatural(
          generador: GeneradorSupertonic(),
          reproductor: ReproductorAudioplayers(),
          descarga: descarga,
          muestras: MuestrasDeLaApp(),
        ),
      ),
      pantalla: PantallaEncendidaDelTelefono(),
      descargaVoces: descarga,
    );
  }

  final CompartirTexto compartir;
  final LectorTexto lector;
  final SelectorImagen selectorImagen;
  final TextoRecibido textoRecibido;

  /// La voz para rezar: las voces naturales y las del teléfono.
  final MotorVoz voz;

  /// Mantiene la pantalla encendida mientras hay un rosario en curso.
  final PantallaEncendida pantalla;

  /// Las voces naturales: si están en el teléfono, bajarlas y borrarlas.
  final DescargaVoces descargaVoces;
}
