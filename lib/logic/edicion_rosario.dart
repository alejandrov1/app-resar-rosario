import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

List<T> _mover<T>(List<T> lista, int desde, int hasta) {
  final copia = [...lista];
  final elemento = copia.removeAt(desde);
  copia.insert(hasta.clamp(0, copia.length), elemento);
  return copia;
}

Rosario moverParte(Rosario r, int desde, int hasta) => r.copyWith(partes: _mover(r.partes, desde, hasta));

Rosario agregarParte(Rosario r, ParteRosario parte) => r.copyWith(partes: [...r.partes, parte]);

Rosario reemplazarParte(Rosario r, ParteRosario parte) =>
    r.copyWith(partes: [for (final p in r.partes) p.id == parte.id ? parte : p]);

Rosario quitarParte(Rosario r, String id) => r.copyWith(partes: [
      for (final p in r.partes)
        if (p.id != id) p,
    ]);

ParteRosario moverElemento(ParteRosario p, int desde, int hasta) => p.copyWith(elementos: _mover(p.elementos, desde, hasta));

ParteRosario agregarElemento(ParteRosario p, ElementoParte e) => p.copyWith(elementos: [...p.elementos, e]);

ParteRosario quitarElemento(ParteRosario p, String id) => p.copyWith(elementos: [
      for (final e in p.elementos)
        if (e.id != id) e,
    ]);

ParteRosario cambiarVeces(ParteRosario p, String id, int veces) => p.copyWith(elementos: [
      for (final e in p.elementos) e.id == id ? e.copyWith(veces: veces.clamp(1, LimitesBiblioteca.veces)) : e,
    ]);

/// Por qué no se puede rezar este rosario, o `null` si está listo.
String? motivoParaNoRezar(Rosario r, Map<String, Oracion> oraciones) {
  final pasos = construirPasos(rosario: r, oraciones: oraciones).length;
  if (pasos == 0) return 'Agrega al menos una oración para poder rezar.';
  if (pasos > LimitesBiblioteca.pasos) return 'Este rosario es muy largo: el máximo es de ${LimitesBiblioteca.pasos} pasos.';
  return null;
}
