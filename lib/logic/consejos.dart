/// Los consejos que salen en pantalla mientras se usa la app, cada uno junto al control que explica.
///
/// El [id] es lo que se guarda en el teléfono: no se cambia aunque cambie el texto.
enum Consejo {
  inicioComenzar(
    'inicio_comenzar',
    control: 'Comenzar a Rezar',
    texto: 'Toca aquí para empezar. La app te lleva oración por oración.',
  ),
  inicioMisterios(
    'inicio_misterios',
    control: 'Misterios de hoy',
    texto: 'Estos son los misterios de hoy. Toca la tarjeta para verlos.',
  ),
  inicioCambiar(
    'inicio_cambiar',
    control: 'Cambiar',
    texto: 'Toca aquí si quieres empezar con otro rosario.',
  ),
  inicioMenu(
    'inicio_menu',
    control: 'Menú',
    texto: 'Aquí están tus oraciones, los recordatorios y la configuración.',
  ),
  rezoContinuar(
    'rezo_continuar',
    control: 'Continuar',
    texto: 'Cuando termines esta oración, toca «Continuar».',
  ),
  rezoAnterior(
    'rezo_anterior',
    control: 'Paso anterior',
    texto: '¿Quieres repetir una oración? Esta flecha te regresa.',
  ),
  rezoVoz(
    'rezo_voz',
    control: 'Rezar con voz',
    texto: '¿Prefieres escuchar? Toca la bocina y la app reza contigo.',
  ),
  rezoAvance(
    'rezo_avance',
    control: 'Barra de avance',
    texto: 'Esta barra muestra cuánto llevas del rosario.',
  ),
  vozControles(
    'voz_controles',
    control: 'Velocidad y Detener voz',
    texto: 'Aquí cambias la velocidad o detienes la voz.',
  ),
  rosariosCrear(
    'rosarios_crear',
    control: 'Crear rosario',
    texto: 'Aquí armas tu propio rosario con las oraciones que elijas.',
  ),
  constructorOrden(
    'constructor_orden',
    control: 'Mover una parte',
    texto: 'Arrastra desde aquí para cambiar el orden.',
    paraLector: 'Para cambiar el orden, abre las opciones de una parte y elige Mover arriba o Mover abajo.',
  ),
  oracionesCrear(
    'oraciones_crear',
    control: 'Crear oración',
    texto: 'Escribe una oración, pégala o léela de una hoja con la cámara.',
  ),
  recordatoriosNuevo(
    'recordatorios_nuevo',
    control: 'Nuevo',
    texto: 'Programa un aviso o una alarma para rezar a tu hora.',
  ),
  configuracionLetra(
    'configuracion_letra',
    control: 'Tamaño del texto',
    texto: 'Mueve este control para agrandar la letra de toda la app.',
  );

  const Consejo(this.id, {required this.control, required this.texto, this.paraLector});

  final String id;

  /// El nombre del control que explica, para cuando el consejo no cabe a su lado y no lo puede señalar.
  final String control;
  final String texto;

  /// Lo que dice el lector de pantalla cuando el [texto] pide un gesto que con él no se puede hacer.
  final String? paraLector;

  /// El consejo de [id]; `null` si no existe (lo guardó otra versión de la app).
  static Consejo? deId(String id) {
    for (final consejo in values) {
      if (consejo.id == id) return consejo;
    }
    return null;
  }
}

/// El consejo que toca mostrar: el primero de [candidatos] que no se ha visto y cuyo control está a la vista. Mientras
/// no se haya visto la bienvenida ([guiaVista]), ninguno.
Consejo? consejoQueToca({
  required List<Consejo> candidatos,
  required Set<Consejo> vistos,
  required bool guiaVista,
  required bool Function(Consejo consejo) aLaVista,
}) {
  if (!guiaVista) return null;
  for (final consejo in candidatos) {
    if (!vistos.contains(consejo) && aLaVista(consejo)) return consejo;
  }
  return null;
}

/// El consejo del paso [indice] del rezo (desde 0), en cualquier rosario. Si el primer paso también es el último, el
/// botón dice "Terminar Rosario" y el consejo de «Continuar» no aplica.
Consejo? consejoDelPaso(int indice, {required bool esUltimo}) => switch (indice) {
      0 => esUltimo ? null : Consejo.rezoContinuar,
      1 => Consejo.rezoAnterior,
      2 => Consejo.rezoVoz,
      3 => Consejo.rezoAvance,
      _ => null,
    };
