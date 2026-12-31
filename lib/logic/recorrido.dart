/// En qué parte de la app ocurre un paso del recorrido.
enum LugarRecorrido { inicio, rezo, misRosarios, misOraciones, agendar, configuracion }

/// Los pasos numerados del recorrido, sin contar el saludo ni la despedida.
const int totalPasosRecorrido = 13;

/// El recorrido guiado: qué se ilumina, en qué orden y qué se dice.
enum PasoRecorrido {
  saludo(
    'saludo',
    LugarRecorrido.inicio,
    titulo: '¿Te enseño la app?',
    texto: 'Son 13 pasos cortos. Lo puedes saltar cuando quieras.',
  ),
  inicioMisterios(
    'inicio_misterios',
    LugarRecorrido.inicio,
    titulo: 'Los misterios de hoy',
    texto: 'Cambian solos cada día. Toca la tarjeta cuando quieras leer los cinco.',
  ),
  inicioCambiar(
    'inicio_cambiar',
    LugarRecorrido.inicio,
    titulo: 'Tu rosario',
    texto: 'Este es el rosario que vas a rezar. Aquí eliges otro.',
  ),
  inicioComenzar(
    'inicio_comenzar',
    LugarRecorrido.inicio,
    titulo: 'Empieza a rezar',
    texto: 'Toca el botón. Vamos a probar; no se guarda nada.',
    seToca: true,
  ),
  rezoContinuar(
    'rezo_continuar',
    LugarRecorrido.rezo,
    titulo: 'Oración por oración',
    texto: 'Lee la oración y, al terminar, toca «Continuar».',
    seToca: true,
  ),
  rezoAnterior(
    'rezo_anterior',
    LugarRecorrido.rezo,
    titulo: '¿Quieres repetir?',
    texto: 'Esta flecha te regresa a la oración anterior. Tócala.',
    seToca: true,
    indiceRezo: 1,
  ),
  rezoVoz(
    'rezo_voz',
    LugarRecorrido.rezo,
    titulo: 'La app reza contigo',
    texto: 'Con la bocina escuchas las oraciones. Puedes hacer pausa y cambiar la velocidad.',
  ),
  rezoAvance(
    'rezo_avance',
    LugarRecorrido.rezo,
    titulo: 'Cuánto llevas',
    texto: 'Esta barra se llena conforme rezas.',
  ),
  rezoCasa(
    'rezo_casa',
    LugarRecorrido.rezo,
    titulo: 'Volver al inicio',
    texto: 'Con la casita sales del rosario. Tócala.',
    seToca: true,
  ),
  inicioMenu(
    'inicio_menu',
    LugarRecorrido.inicio,
    titulo: 'Todo lo demás',
    texto: 'Aquí están tus rosarios, tus oraciones, los avisos y la configuración.',
    seToca: true,
  ),
  rosariosCrear(
    'rosarios_crear',
    LugarRecorrido.misRosarios,
    titulo: 'Arma tu rosario',
    texto: 'Crea uno con las oraciones y los misterios que elijas.',
  ),
  oracionesCrear(
    'oraciones_crear',
    LugarRecorrido.misOraciones,
    titulo: 'Guarda tus oraciones',
    texto: 'Escríbelas, pégalas o léelas de una hoja con la cámara.',
  ),
  recordatoriosNuevo(
    'recordatorios_nuevo',
    LugarRecorrido.agendar,
    titulo: 'Que no se te pase',
    texto: 'Programa un aviso o una alarma a tu hora.',
  ),
  configuracionLetra(
    'configuracion_letra',
    LugarRecorrido.configuracion,
    titulo: 'A tu medida',
    texto: 'Aquí agrandas la letra y cambias los colores.',
  ),
  fin(
    'final',
    LugarRecorrido.inicio,
    titulo: '¡Listo!',
    texto: 'Ya puedes rezar. Si quieres repetirlo: Menú, «Cómo usar la app».',
  );

  const PasoRecorrido(
    this.id,
    this.lugar, {
    required this.titulo,
    required this.texto,
    this.seToca = false,
    this.indiceRezo = 0,
  });

  final String id;
  final LugarRecorrido lugar;
  final String titulo;
  final String texto;

  /// Si la persona avanza tocando el control iluminado; en los demás solo se mira.
  final bool seToca;

  /// En el rezo, la oración en la que ocurre (desde 0).
  final int indiceRezo;

  /// De 1 a [totalPasosRecorrido]; `null` en el saludo y en la despedida, que no iluminan nada.
  int? get numero => this == saludo || this == fin ? null : index;
}
