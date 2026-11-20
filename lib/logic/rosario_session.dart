import 'package:flutter/foundation.dart';

import '../data/oraciones.dart';
import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';

/// Misterios que se rezan en cada rosario.
const int misteriosPorRosario = misteriosPorGrupo;

/// Un paso del recorrido del rosario.
@immutable
class PasoRosario {
  const PasoRosario({
    required this.seccion,
    required this.oracion,
    required this.indiceEnSeccion,
    required this.totalEnSeccion,
    this.misterio,
    this.repeticion,
    this.nombreParte = '',
    this.vuelta = 0,
    this.totalVueltas = 1,
    this.meditacion,
    this.fuente = const SinMisterios(),
  });

  /// Define el color del paso.
  final SeccionRosario seccion;
  final Prayer oracion;

  /// Posición de la oración en su parte.
  final int indiceEnSeccion;
  final int totalEnSeccion;

  /// Misterio o meditación actual (desde 0). Solo en las partes que anuncian algo.
  final int? misterio;

  /// Repetición actual (desde 0). Solo en las oraciones que se rezan varias veces seguidas.
  final int? repeticion;

  final String nombreParte;

  /// Vuelta actual de la parte (desde 0) y total de vueltas.
  final int vuelta;
  final int totalVueltas;

  /// Lo que se medita en esta vuelta.
  final String? meditacion;
  final FuenteMisterios fuente;

  bool get esAnuncioDeMisterio => oracion.type == 'misterio';
}

const Prayer _anuncio = Prayer(type: 'misterio', title: 'Misterio', text: '');

String _tipoDe(Oracion o) {
  if (o.formato == FormatoOracion.letanias) return 'letanias';
  return o.id.startsWith(prefijoApp) ? o.id.substring(prefijoApp.length) : o.id;
}

String? _meditacion(FuenteMisterios fuente, int vuelta, TipoMisterio tipoDelDia) => switch (fuente) {
      SinMisterios() => null,
      MisteriosDelDia() => misteriosPorTipo[tipoDelDia]![vuelta],
      GrupoMisterios(tipo: final grupo) => misteriosPorTipo[grupo]![vuelta],
      MeditacionesPropias(textos: final textos) => textos[vuelta],
    };

/// Un conjunto se reza como una parte libre con una vuelta por misterio: Padre Nuestro, las Ave Marías, el Gloria y
/// las jaculatorias.
ParteLibre expandirBloque(BloqueMisterios bloque) => ParteLibre(
      id: bloque.id,
      nombre: bloque.nombre,
      elementos: List<ElementoParte>.unmodifiable([
        ElementoParte(id: '${bloque.id}:padrenuestro', oracionId: idDeApp('padrenuestro')),
        ElementoParte(id: '${bloque.id}:avemaria', oracionId: idDeApp('avemaria'), veces: bloque.avesMarias),
        ElementoParte(id: '${bloque.id}:gloria', oracionId: idDeApp('gloria')),
        for (var i = 0; i < bloque.jaculatorias.length; i++)
          ElementoParte(id: '${bloque.id}:jaculatoria:$i', oracionId: bloque.jaculatorias[i]),
      ]),
      misterios: bloque.anuncio.fuente(bloque.cantidad),
    );

/// Arma la lista completa de pasos de un rosario. Sin argumentos, la del Rosario tradicional.
List<PasoRosario> construirPasos({
  Rosario? rosario,
  Map<String, Oracion>? oraciones,
  TipoMisterio tipoDelDia = TipoMisterio.gozosos,
}) {
  // Cada conjunto se reza como la parte libre que lo expresa; el resto del motor no cambia.
  final originales = (rosario ?? rosarioTradicional).partes;
  final partes = [
    for (final parte in originales)
      switch (parte) {
        ParteLibre() => parte,
        BloqueMisterios() => expandirBloque(parte),
      },
  ];
  final mapa = oraciones ?? oracionesDeLaApp;
  // Un conjunto es de misterios aunque tenga uno solo; una parte libre, si se repite.
  var primera = -1;
  var ultima = -1;
  for (var i = 0; i < partes.length; i++) {
    if (originales[i] is BloqueMisterios || partes[i].misterios.vueltas > 1) {
      if (primera < 0) primera = i;
      ultima = i;
    }
  }
  SeccionRosario seccionDe(int i) {
    if (primera < 0 || i < primera) return SeccionRosario.iniciales;
    return i > ultima ? SeccionRosario.finales : SeccionRosario.misterio;
  }

  final pasos = <PasoRosario>[];
  for (var p = 0; p < partes.length; p++) {
    final parte = partes[p];
    final fuente = parte.misterios;
    final elementos = [
      for (final e in parte.elementos)
        if (mapa[e.oracionId] case final oracion?) (elemento: e, oracion: oracion),
    ];
    if (elementos.isEmpty && !fuente.anuncia) continue;
    final desfase = fuente.anuncia ? 1 : 0;
    for (var vuelta = 0; vuelta < fuente.vueltas; vuelta++) {
      PasoRosario paso(Prayer oracion, int indice, int? repeticion) => PasoRosario(
            seccion: seccionDe(p),
            oracion: oracion,
            indiceEnSeccion: indice,
            totalEnSeccion: elementos.length + desfase,
            misterio: fuente.anuncia ? vuelta : null,
            repeticion: repeticion,
            nombreParte: parte.nombre,
            vuelta: vuelta,
            totalVueltas: fuente.vueltas,
            meditacion: _meditacion(fuente, vuelta, tipoDelDia),
            fuente: fuente,
          );
      if (fuente.anuncia) pasos.add(paso(_anuncio, 0, null));
      for (var i = 0; i < elementos.length; i++) {
        final (:elemento, :oracion) = elementos[i];
        final veces = elemento.veces;
        final prayer = Prayer(type: _tipoDe(oracion), title: oracion.titulo, text: oracion.texto, count: veces > 1 ? veces : null);
        for (var r = 0; r < veces; r++) {
          pasos.add(paso(prayer, i + desfase, veces > 1 ? r : null));
        }
      }
    }
  }
  return List.unmodifiable(pasos);
}

TipoMisterio misterioDelDia(DateTime fecha) => misterioPorDia[fecha.weekday]!;

String nombreDelDia(DateTime fecha) => nombresDias[fecha.weekday - 1];

/// Estado del rezo: en qué paso va la persona.
class RosarioSession extends ChangeNotifier {
  RosarioSession({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now;

  final DateTime Function() _reloj;
  List<PasoRosario> _pasos = const [];

  /// Los pasos del rosario que se está rezando.
  List<PasoRosario> get pasos => _pasos;

  int _indice = -1;
  TipoMisterio? _tipoFijado;

  DateTime get hoy => _reloj();
  bool get enInicio => _indice < 0;
  int get indice => _indice;
  bool get esUltimo => !enInicio && _indice == _pasos.length - 1;
  double get progreso => enInicio ? 0 : (_indice + 1) / _pasos.length;

  /// El misterio de hoy. Mientras se reza no cambia, aunque pase la medianoche.
  TipoMisterio get tipoMisterio => _tipoFijado ?? misterioDelDia(_reloj());

  PasoRosario get pasoActual {
    if (enInicio) throw StateError('El rosario no ha comenzado.');
    return _pasos[_indice];
  }

  String get tituloMisterioActual {
    final meditacion = pasoActual.meditacion;
    if (meditacion == null) throw StateError('El paso actual no es de un misterio.');
    return meditacion;
  }

  /// Empieza un rosario; sin argumentos, el tradicional. Los pasos quedan fijos mientras se reza.
  void comenzar({Rosario? rosario, Map<String, Oracion>? oraciones}) {
    final tipo = misterioDelDia(_reloj());
    final pasos = construirPasos(rosario: rosario, oraciones: oraciones, tipoDelDia: tipo);
    if (pasos.isEmpty) return;
    _pasos = pasos;
    _tipoFijado = tipo;
    _indice = 0;
    notifyListeners();
  }

  void siguiente() {
    if (enInicio) {
      comenzar();
      return;
    }
    if (esUltimo) {
      reiniciar();
      return;
    }
    _indice++;
    notifyListeners();
  }

  void anterior() {
    if (enInicio) return;
    if (_indice == 0) {
      reiniciar();
      return;
    }
    _indice--;
    notifyListeners();
  }

  void reiniciar() {
    _indice = -1;
    _tipoFijado = null;
    notifyListeners();
  }
}
