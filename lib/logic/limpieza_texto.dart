const int _largoTitulo = 60;

final RegExp _espacios = RegExp(r'\s+');
final RegExp _empiezaMinuscula = RegExp(r'^\p{Ll}', unicode: true);

String _unirRenglones(List<String> renglones) {
  var parrafo = '';
  for (final crudo in renglones) {
    final renglon = crudo.trim().replaceAll(_espacios, ' ');
    if (renglon.isEmpty) continue;
    if (parrafo.isEmpty) {
      parrafo = renglon;
    } else if (parrafo.endsWith('-') && !parrafo.endsWith(' -') && _empiezaMinuscula.hasMatch(renglon)) {
      parrafo = parrafo.substring(0, parrafo.length - 1) + renglon;
    } else {
      parrafo = '$parrafo $renglon';
    }
  }
  return parrafo;
}

/// Convierte los bloques que entrega el lector en párrafos limpios.
String limpiarTextoLeido(List<List<String>> bloques) =>
    bloques.map(_unirRenglones).where((p) => p.isNotEmpty).join('\n\n');

/// El primer renglón no vacío de los bloques leídos como título, cortado en una palabra completa si es muy largo.
String tituloSugerido(List<List<String>> bloques) {
  for (final bloque in bloques) {
    for (final renglon in bloque) {
      final primero = renglon.trim();
      if (primero.isEmpty) continue;
      if (primero.length <= _largoTitulo) return primero;
      final corte = primero.lastIndexOf(' ', _largoTitulo);
      return primero.substring(0, corte < 0 ? _largoTitulo : corte).trim();
    }
  }
  return '';
}
