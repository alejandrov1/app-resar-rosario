import 'dart:math';
import 'dart:ui';

/// Aire entre un consejo y lo que no puede tapar.
const double separacionConsejo = 4;

/// Dónde cabe un consejo dentro de [area] sin tapar el control que explica ([objetivo]) ni lo que hay que [evitar]: el
/// hueco más alto, arriba o abajo del control (`junto`). Si ninguno llega a [minimo], el más alto de los que hay más
/// lejos: ahí ya no se puede señalar el control. Si no hay lugar, su alto es 0.
({Rect hueco, bool abajo, bool junto}) huecoParaConsejo({
  required Rect area,
  required Rect objetivo,
  required List<Rect> evitar,
  double minimo = 0,
}) {
  // Lo que comparte renglón con el control cuenta como parte de él.
  var arriba = objetivo.top;
  var abajo = objetivo.bottom;
  final otros = [...evitar];
  for (var creciendo = true; creciendo;) {
    creciendo = false;
    for (final r in [...otros]) {
      if (r.bottom <= arriba || r.top >= abajo) continue;
      arriba = min(arriba, r.top);
      abajo = max(abajo, r.bottom);
      otros.remove(r);
      creciendo = true;
    }
  }

  var techo = area.top;
  var piso = area.bottom;
  for (final r in otros) {
    if (r.bottom <= arriba) techo = max(techo, r.bottom + separacionConsejo);
    if (r.top >= abajo) piso = min(piso, r.top - separacionConsejo);
  }
  final altoArriba = arriba - separacionConsejo - techo;
  final altoAbajo = piso - (abajo + separacionConsejo);
  if (max(altoArriba, altoAbajo) < minimo) {
    final lejos = _huecoMasAlto(area, [Rect.fromLTRB(area.left, arriba, area.right, abajo), ...otros]);
    if (lejos.height >= minimo) return (hueco: lejos, abajo: lejos.top >= abajo, junto: false);
  }
  if (altoAbajo > altoArriba) {
    final inicio = min(abajo + separacionConsejo, piso);
    return (hueco: Rect.fromLTRB(area.left, inicio, area.right, piso), abajo: true, junto: true);
  }
  final fin = max(arriba - separacionConsejo, techo);
  return (hueco: Rect.fromLTRB(area.left, techo, area.right, fin), abajo: false, junto: true);
}

/// La franja más alta de [area] que no cruza ninguno de [ocupados].
Rect _huecoMasAlto(Rect area, List<Rect> ocupados) {
  var mejor = Rect.fromLTRB(area.left, area.top, area.right, area.top);
  var techo = area.top;
  void probar(double piso) {
    if (piso - techo > mejor.height) mejor = Rect.fromLTRB(area.left, techo, area.right, piso);
  }

  for (final r in [...ocupados]..sort((a, b) => a.top.compareTo(b.top))) {
    probar(min(area.bottom, r.top - separacionConsejo));
    techo = max(techo, r.bottom + separacionConsejo);
  }
  probar(area.bottom);
  return mejor;
}
