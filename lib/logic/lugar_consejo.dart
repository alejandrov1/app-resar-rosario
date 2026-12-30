import 'dart:ui';

/// Aire entre un consejo y el control que explica.
const double separacionConsejo = 4;

/// Dónde cabe un consejo dentro de [area] sin tapar el control que explica ([objetivo]): arriba o abajo, donde haya más
/// alto. Si no hay lugar, su alto es 0.
({Rect hueco, bool abajo}) huecoParaConsejo({required Rect area, required Rect objetivo}) {
  final fin = (objetivo.top - separacionConsejo).clamp(area.top, area.bottom);
  final inicio = (objetivo.bottom + separacionConsejo).clamp(area.top, area.bottom);
  return area.bottom - inicio > fin - area.top
      ? (hueco: Rect.fromLTRB(area.left, inicio, area.right, area.bottom), abajo: true)
      : (hueco: Rect.fromLTRB(area.left, area.top, area.right, fin), abajo: false);
}
