import 'dart:math' as math;

import '../models/prayer_models.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

const List<String> _ordinales = ['Primer', 'Segundo', 'Tercer', 'Cuarto', 'Quinto'];

const List<String> _numeros = [
  'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez', //
  'once', 'doce', 'trece', 'catorce', 'quince', 'dieciséis', 'diecisiete', 'dieciocho', 'diecinueve', 'veinte',
];

/// "Primer" a "Quinto"; fuera de ese rango, el número en cifras.
String ordinalEnPalabras(int numero) =>
    numero >= 1 && numero <= _ordinales.length ? _ordinales[numero - 1] : '$numero';

/// "uno" a "veinte"; fuera de ese rango, el número en cifras.
String numeroEnPalabras(int numero) => numero >= 1 && numero <= _numeros.length ? _numeros[numero - 1] : '$numero';

/// Si el paso anuncia un misterio o una meditación: después viene el silencio largo, para meditar.
bool esAnuncio(PasoRosario paso) => paso.esAnuncioDeMisterio;

/// Lo que dice la voz en un paso. En una oración, su texto sin el título. En un anuncio, el misterio en palabras y lo
/// que se medita: "Primer misterio gozoso. La Encarnación del Hijo de Dios." o "Meditación uno. La profecía de
/// Simeón.".
String textoParaVoz(PasoRosario paso, TipoMisterio delDia) {
  if (!esAnuncio(paso)) return paso.oracion.text;
  final numero = (paso.misterio ?? 0) + 1;
  final encabezado = switch (paso.fuente) {
    MisteriosDelDia() => '${ordinalEnPalabras(numero)} misterio ${delDia.singular.toLowerCase()}',
    GrupoMisterios(tipo: final grupo) => '${ordinalEnPalabras(numero)} misterio ${grupo.singular.toLowerCase()}',
    _ => 'Meditación ${numeroEnPalabras(numero)}',
  };
  final meditacion = paso.meditacion?.trim() ?? '';
  return meditacion.isEmpty ? '$encabezado.' : '$encabezado. ${_conPuntoFinal(meditacion)}';
}

final RegExp _signoFinal = RegExp(r'[.!?…]$');

String _conPuntoFinal(String texto) => _signoFinal.hasMatch(texto) ? texto : '$texto.';

/// Lo más que se le pasa al motor de voz de una vez. Android admite hasta 4000 letras; con menos, pausar responde
/// enseguida.
const int maximoFragmento = 1000;

/// Las partes que la voz dice una tras otra: cada línea con texto es una, y el corte entre líneas es la pausa natural
/// (así se leen las letanías). Una línea más larga que [maximoFragmento] se parte al final de una frase o, si no hay,
/// entre palabras.
List<String> fragmentosParaVoz(String texto) => [
      for (final linea in texto.split('\n'))
        if (linea.trim().isNotEmpty) ..._partir(_ambasFormas(linea.trim())),
    ];

final RegExp _generoSingular = RegExp(r'(\p{L}+)o/a(?!\p{L})', unicode: true);
final RegExp _generoPlural = RegExp(r'(\p{L}+)os/as(?!\p{L})', unicode: true);

/// "solo/a" se dice "solo o sola"; "hijos/as", "hijos o hijas". El texto escrito no cambia.
String _ambasFormas(String linea) => linea
    .replaceAllMapped(_generoPlural, (m) => '${m[1]}os o ${m[1]}as')
    .replaceAllMapped(_generoSingular, (m) => '${m[1]}o o ${m[1]}a');

final RegExp _finDeFrase = RegExp(r'[.!?;:…]\s');

List<String> _partir(String linea) {
  final partes = <String>[];
  var resto = linea;
  while (resto.length > maximoFragmento) {
    final tramo = resto.substring(0, maximoFragmento);
    // Después del último signo de fin de frase; si no hay, en el último espacio; si tampoco, a la medida.
    var corte = -1;
    for (final signo in _finDeFrase.allMatches(tramo)) {
      corte = signo.start + 1;
    }
    if (corte <= 0) corte = tramo.lastIndexOf(' ');
    if (corte <= 0) corte = maximoFragmento;
    partes.add(resto.substring(0, corte).trim());
    resto = resto.substring(corte).trim();
  }
  if (resto.isNotEmpty) partes.add(resto);
  return partes;
}

/// Lo más largo que la voz natural genera de una vez: con frases cortas empieza a sonar antes y pronuncia mejor.
const int maximoFraseNatural = 120;

/// Una frase más corta que esto se une a la anterior ("Amén." va con la frase que cierra).
const int minimoFraseNatural = 20;

final RegExp _corteDeFrase = RegExp(r'(?<=[.!?…])\s+');

/// Las frases en que la voz natural dice una parte de [fragmentosParaVoz]: corta después de cada signo de fin de
/// frase (`.`, `!`, `?`, `…`), no en `;` ni en `:`; una frase de más de [maximoFraseNatural] letras se corta en el
/// último `;` o `:` antes del límite (si no hay, en la última coma; si tampoco, en el último espacio; si tampoco, a la
/// medida); una frase de menos de [minimoFraseNatural] letras se une a la anterior si juntas no pasan del límite; la
/// primera, si es corta, se une a la siguiente.
List<String> frasesParaVozNatural(String fragmento) {
  final frases = <String>[];
  for (final oracion in fragmento.trim().split(_corteDeFrase)) {
    var resto = oracion.trim();
    while (resto.length > maximoFraseNatural) {
      final tramo = resto.substring(0, maximoFraseNatural);
      final puntoYComa = math.max(tramo.lastIndexOf('; '), tramo.lastIndexOf(': '));
      final coma = tramo.lastIndexOf(', ');
      var corte = puntoYComa > 0
          ? puntoYComa + 1
          : coma > 0
              ? coma + 1
              : tramo.lastIndexOf(' ');
      if (corte <= 0) corte = maximoFraseNatural;
      frases.add(resto.substring(0, corte).trim());
      resto = resto.substring(corte).trim();
    }
    if (resto.isEmpty) continue;
    final cabe = frases.isNotEmpty && frases.last.length + 1 + resto.length <= maximoFraseNatural;
    if (resto.length < minimoFraseNatural && cabe) {
      frases[frases.length - 1] = '${frases.last} $resto';
    } else {
      frases.add(resto);
    }
  }
  if (frases.length > 1 && frases.first.length < minimoFraseNatural) {
    final unida = '${frases[0]} ${frases[1]}';
    if (unida.length <= maximoFraseNatural) frases.replaceRange(0, 2, [unida]);
  }
  return frases;
}
