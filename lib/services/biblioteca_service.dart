import 'package:flutter/foundation.dart';

import '../data/plantillas_rosario.dart';
import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import 'almacen_rosarios.dart';

/// Oraciones y rosarios del usuario, junto con lo protegido que trae la app.
class BibliotecaService extends ChangeNotifier {
  BibliotecaService({required this._almacen, String Function()? nuevoId, this._mostrarSinValidar = kDebugMode})
      : _generarId = nuevoId;

  final AlmacenRosarios _almacen;
  final String Function()? _generarId;
  final bool _mostrarSinValidar;

  List<Oracion> _oraciones = const [];
  List<Rosario> _rosarios = const [];
  bool _datosRecuperados = false;
  bool _errorAlGuardar = false;
  int _contador = 0;

  /// Hasta qué versión de los rosarios incluidos ya se agregaron.
  int _incluidos = 0;
  Future<void>? _escritura;

  bool get datosRecuperados => _datosRecuperados;
  bool get errorAlGuardar => _errorAlGuardar;
  List<Oracion> get oracionesPropias => List.unmodifiable(_oraciones);
  List<Rosario> get rosariosPropios => List.unmodifiable(_rosarios);

  /// Oraciones de las plantillas que el usuario puede ver.
  Iterable<Oracion> get _oracionesDePlantillasVisibles {
    final ids = {
      for (final r in plantillas)
        for (final p in r.partes) ...p.oracionesElegidas,
    };
    return oracionesDePlantillas.values.where((o) => ids.contains(o.id));
  }

  /// Oraciones de la app sin repetir: varias partes del rosario rezan la misma oración.
  List<Oracion> get oracionesApp {
    final vistas = <String>{};
    return [
      for (final o in [...oracionesDeLaApp.values, ..._oracionesDePlantillasVisibles])
        if (vistas.add('${o.titulo}\n${o.texto}')) o,
    ];
  }

  Map<String, Oracion> get mapaOraciones => {
        for (final o in _oraciones) o.id: o,
        // Lo protegido va al final: una oración guardada con un id de la app nunca la sustituye.
        ...oracionesDeLaApp,
        ...oracionesDePlantillas,
      };

  bool _esProtegida(String id) => oracionesDeLaApp.containsKey(id) || oracionesDePlantillas.containsKey(id);

  List<Rosario> get plantillas => [
        for (final p in plantillasRosario)
          if (p.textosValidados || _mostrarSinValidar) p.rosario,
      ];

  Rosario? rosarioPorId(String id) {
    for (final r in [rosarioTradicional, ...plantillas, ..._rosarios]) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Rosarios propios que rezan [oracionId], también como jaculatoria de un bloque.
  List<Rosario> rosariosQueUsan(String oracionId) => [
        for (final r in _rosarios)
          if (r.partes.any((p) => p.oracionesElegidas.contains(oracionId))) r,
      ];

  String nuevoId() => _generarId?.call() ?? '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_contador++}';

  /// Nunca lanza: si no se puede leer, la app sigue con lo protegido.
  Future<void> cargar() async {
    try {
      final datos = await _almacen.leer();
      _oraciones = datos.oraciones;
      _rosarios = datos.rosarios;
      _incluidos = datos.incluidos;
      _datosRecuperados = datos.recuperado;
    } catch (error) {
      debugPrint('No se pudo cargar la biblioteca: $error');
      _datosRecuperados = true;
    }
    notifyListeners();
  }

  /// Las escrituras van en fila para que un guardado lento no pise a uno más nuevo.
  Future<void> _persistir() {
    notifyListeners();
    final datos = DatosUsuario(oraciones: _oraciones, rosarios: _rosarios, incluidos: _incluidos);
    Future<void> escribir() async {
      try {
        await _almacen.guardar(datos);
        _errorAlGuardar = false;
      } catch (error) {
        debugPrint('No se pudo guardar la biblioteca: $error');
        _errorAlGuardar = true;
      }
      notifyListeners();
    }

    return _escritura = _escritura?.then((_) => escribir()) ?? escribir();
  }

  Future<Oracion> guardarOracion({
    String? id,
    required String titulo,
    required String texto,
    FormatoOracion? formato,
  }) async {
    final idFinal = id ?? nuevoId();
    if (_esProtegida(idFinal)) throw StateError('Una oración de la app no se puede modificar.');
    final anterior = _oraciones.where((o) => o.id == idFinal).firstOrNull;
    final oracion = Oracion(
      id: idFinal,
      titulo: titulo.trim(),
      texto: texto.trim(),
      formato: formato ?? anterior?.formato ?? FormatoOracion.normal,
    );
    final existe = anterior != null;
    _oraciones = existe ? [for (final o in _oraciones) o.id == oracion.id ? oracion : o] : [..._oraciones, oracion];
    await _persistir();
    return oracion;
  }

  Future<Oracion> crearMiVersion(Oracion base) {
    const sufijo = ' (mi versión)';
    final limite = LimitesBiblioteca.tituloOracion - sufijo.length;
    final titulo = base.titulo.length > limite ? base.titulo.substring(0, limite) : base.titulo;
    return guardarOracion(titulo: '$titulo$sufijo', texto: base.texto, formato: base.formato);
  }

  /// [parte] sin la oración [id]: se quita de los elementos de una parte libre y de las jaculatorias de un bloque.
  static ParteRosario _sinOracion(ParteRosario parte, String id) => switch (parte) {
        ParteLibre() => parte.copyWith(elementos: [
            for (final e in parte.elementos)
              if (e.oracionId != id) e,
          ]),
        BloqueMisterios() => parte.copyWith(jaculatorias: [
            for (final j in parte.jaculatorias)
              if (j != id) j,
          ]),
      };

  Future<void> eliminarOracion(String id) {
    if (_esProtegida(id)) throw StateError('Una oración de la app no se puede eliminar.');
    _oraciones = [
      for (final o in _oraciones)
        if (o.id != id) o,
    ];
    _rosarios = [
      for (final r in _rosarios) r.copyWith(partes: [for (final p in r.partes) _sinOracion(p, id)]),
    ];
    return _persistir();
  }

  /// Una copia de [parte] con identificadores nuevos.
  ParteRosario copiarParte(ParteRosario parte) => switch (parte) {
        ParteLibre() => ParteLibre(
            id: nuevoId(),
            nombre: parte.nombre,
            misterios: parte.misterios,
            elementos: List<ElementoParte>.unmodifiable([
              for (final e in parte.elementos) ElementoParte(id: nuevoId(), oracionId: e.oracionId, veces: e.veces),
            ]),
          ),
        BloqueMisterios() => BloqueMisterios(
            id: nuevoId(),
            anuncio: parte.anuncio,
            cantidad: parte.cantidad,
            avesMarias: parte.avesMarias,
            jaculatorias: parte.jaculatorias,
            nombrePropio: parte.nombrePropio,
          ),
      };

  Future<Rosario> crearRosario(String nombre, {Rosario? base}) async {
    final rosario = Rosario(
      id: nuevoId(),
      nombre: nombre.trim(),
      tipo: TipoRosario.propio,
      partes: base == null ? const [] : List<ParteRosario>.unmodifiable([for (final p in base.partes) copiarParte(p)]),
    );
    _rosarios = [..._rosarios, rosario];
    await _persistir();
    return rosario;
  }

  /// Un rosario nuevo con un bloque de 5 misterios: Padre Nuestro, 10 Ave Marías y Gloria, sin jaculatorias.
  /// Con [anunciarMisteriosDelDia], cada misterio empieza anunciando el que toca ese día.
  Future<Rosario> crearRosarioEnBlanco(String nombre, {required bool anunciarMisteriosDelDia}) async {
    final rosario = Rosario(
      id: nuevoId(),
      nombre: nombre.trim(),
      tipo: TipoRosario.propio,
      partes: List<ParteRosario>.unmodifiable([
        BloqueMisterios(
          id: nuevoId(),
          anuncio: anunciarMisteriosDelDia ? const AnuncioDelDia() : const SinAnuncio(),
        ),
      ]),
    );
    _rosarios = [..._rosarios, rosario];
    await _persistir();
    return rosario;
  }

  Future<void> guardarRosario(Rosario rosario) {
    if (rosario.esProtegido) throw StateError('Un rosario protegido no se puede modificar.');
    final existe = _rosarios.any((r) => r.id == rosario.id);
    _rosarios = existe ? [for (final r in _rosarios) r.id == rosario.id ? rosario : r] : [..._rosarios, rosario];
    return _persistir();
  }

  Future<void> eliminarRosario(String id) {
    if (rosarioPorId(id)?.esProtegido ?? false) throw StateError('Un rosario protegido no se puede eliminar.');
    _rosarios = [
      for (final r in _rosarios)
        if (r.id != id) r,
    ];
    return _persistir();
  }

  Future<Rosario> duplicarRosario(String id) {
    final base = rosarioPorId(id);
    if (base == null) throw StateError('El rosario no existe.');
    const sufijo = ' (copia)';
    final limite = LimitesBiblioteca.nombre - sufijo.length;
    final nombre = base.nombre.length > limite ? base.nombre.substring(0, limite) : base.nombre;
    return crearRosario('$nombre$sufijo', base: base);
  }
}
