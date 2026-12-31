import '../models/voz.dart';

/// Las voces en español de la lista que entrega el motor de voz: sin las que necesitan internet ni las que no están
/// instaladas (la voz se genera en el teléfono), sin repetir y primero las de México. Las demás quedan en el orden del
/// teléfono.
List<VozDisponible> vocesDesdeMotor(List<Object?> crudas) {
  final voces = <VozDisponible>[];
  final vistas = <({String nombre, String idioma})>{};
  for (final cruda in crudas) {
    if (cruda is! Map) continue;
    final nombre = '${cruda['name'] ?? ''}'.trim();
    final idioma = '${cruda['locale'] ?? ''}'.trim().replaceAll('_', '-');
    if (nombre.isEmpty || !esIdiomaEspanol(idioma)) continue;
    if ('${cruda['network_required'] ?? ''}' == '1') continue;
    if ('${cruda['features'] ?? ''}'.contains('notInstalled')) continue;
    final voz = VozDisponible(nombre: nombre, idioma: idioma, tipo: _tipo('${cruda['gender'] ?? ''}'));
    if (vistas.add(voz.clave)) voces.add(voz);
  }
  return [...voces.where(_deMexico), ...voces.where((v) => !_deMexico(v))];
}

bool esIdiomaEspanol(String idioma) {
  final minusculas = idioma.toLowerCase();
  return minusculas == 'es' || minusculas.startsWith('es-');
}

bool _deMexico(VozDisponible voz) => voz.idioma.toLowerCase() == 'es-mx';

TipoVoz _tipo(String genero) => switch (genero.toLowerCase()) {
      'female' => TipoVoz.femenina,
      'male' => TipoVoz.masculina,
      _ => TipoVoz.desconocida,
    };

/// El español de "La del teléfono" cuando su voz predeterminada no es en español: México, Estados Unidos,
/// Latinoamérica o el primero que haya.
String idiomaPreferido(List<VozDisponible> voces) {
  for (final preferido in const ['es-mx', 'es-us', 'es-419']) {
    for (final voz in voces) {
      if (voz.idioma.toLowerCase() == preferido) return voz.idioma;
    }
  }
  return voces.isEmpty ? 'es-MX' : voces.first.idioma;
}

/// Cómo se llama cada voz en la app, en el mismo orden: "Femenina" o "Masculina" si el teléfono informa el tipo
/// ("Femenina 2" si ya hubo otra); si no, "Voz 1", "Voz 2"…
List<String> nombresDeVoces(List<VozDisponible> voces) {
  final cuenta = <TipoVoz, int>{};
  return [
    for (final voz in voces) _nombre(voz.tipo, cuenta.update(voz.tipo, (n) => n + 1, ifAbsent: () => 1)),
  ];
}

String _nombre(TipoVoz tipo, int numero) => switch (tipo) {
      TipoVoz.femenina => numero == 1 ? 'Femenina' : 'Femenina $numero',
      TipoVoz.masculina => numero == 1 ? 'Masculina' : 'Masculina $numero',
      TipoVoz.desconocida => 'Voz $numero',
    };

const Map<String, String> _paises = {
  'MX': 'México',
  'US': 'Estados Unidos',
  'ES': 'España',
  '419': 'Latinoamérica',
  'AR': 'Argentina',
  'BO': 'Bolivia',
  'CL': 'Chile',
  'CO': 'Colombia',
  'CR': 'Costa Rica',
  'CU': 'Cuba',
  'EC': 'Ecuador',
  'GT': 'Guatemala',
  'HN': 'Honduras',
  'NI': 'Nicaragua',
  'PA': 'Panamá',
  'PE': 'Perú',
  'PR': 'Puerto Rico',
  'PY': 'Paraguay',
  'SV': 'El Salvador',
  'UY': 'Uruguay',
  'VE': 'Venezuela',
};

/// "Español de México"; sin una región conocida, "Español".
String regionDeVoz(String idioma) {
  final partes = idioma.split('-');
  final pais = partes.length > 1 ? _paises[partes.last.toUpperCase()] : null;
  return pais == null ? 'Español' : 'Español de $pais';
}
