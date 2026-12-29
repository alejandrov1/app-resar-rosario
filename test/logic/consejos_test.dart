import 'package:app_resar_rosario/logic/consejos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los 14 consejos con los textos exactos del diseño (sección 7.2).
const _textos = {
  'inicio_comenzar': 'Toca aquí para empezar. La app te lleva oración por oración.',
  'inicio_misterios': 'Estos son los misterios de hoy. Toca la tarjeta para verlos.',
  'inicio_cambiar': 'Toca aquí si quieres empezar con otro rosario.',
  'inicio_menu': 'Aquí están tus oraciones, los recordatorios y la configuración.',
  'rezo_continuar': 'Cuando termines esta oración, toca «Continuar».',
  'rezo_anterior': '¿Quieres repetir una oración? Esta flecha te regresa.',
  'rezo_voz': '¿Prefieres escuchar? Toca la bocina y la app reza contigo.',
  'rezo_avance': 'Esta barra muestra cuánto llevas del rosario.',
  'voz_controles': 'Aquí cambias la velocidad o detienes la voz.',
  'rosarios_crear': 'Aquí armas tu propio rosario con las oraciones que elijas.',
  'constructor_orden': 'Arrastra desde aquí para cambiar el orden.',
  'oraciones_crear': 'Escribe una oración, pégala o léela de una hoja con la cámara.',
  'recordatorios_nuevo': 'Programa un aviso o una alarma para rezar a tu hora.',
  'configuracion_letra': 'Mueve este control para agrandar la letra de toda la app.',
};

void main() {
  test('son 14, con los ids y los textos del diseño', () {
    expect({for (final c in Consejo.values) c.id: c.texto}, _textos);
    expect(Consejo.values.every((c) => c.control.isNotEmpty), isTrue);
  });

  test('el lector de pantalla no puede arrastrar: ahí se le dice cómo cambiar el orden', () {
    expect(Consejo.constructorOrden.paraLector, contains('Mover arriba'));
    expect(Consejo.values.where((c) => c.paraLector != null), [Consejo.constructorOrden]);
  });

  test('un id se convierte en su consejo; uno desconocido, en nada', () {
    expect(Consejo.deId('rezo_voz'), Consejo.rezoVoz);
    expect(Consejo.deId('no_existe'), isNull);
  });

  group('qué consejo toca', () {
    const deInicio = [Consejo.inicioComenzar, Consejo.inicioMisterios, Consejo.inicioCambiar];

    Consejo? toca({Set<Consejo> vistos = const {}, bool guiaVista = true, Set<Consejo> ocultos = const {}}) =>
        consejoQueToca(
          candidatos: deInicio,
          vistos: vistos,
          guiaVista: guiaVista,
          aLaVista: (c) => !ocultos.contains(c),
        );

    test('el primero que no se ha visto', () {
      expect(toca(), Consejo.inicioComenzar);
      expect(toca(vistos: {Consejo.inicioComenzar}), Consejo.inicioMisterios);
      expect(toca(vistos: deInicio.toSet()), isNull);
    });

    test('sin la bienvenida vista, ninguno', () => expect(toca(guiaVista: false), isNull));

    test('si su control no está a la vista, el siguiente que sí lo esté', () {
      expect(toca(ocultos: {Consejo.inicioComenzar}), Consejo.inicioMisterios);
      expect(toca(ocultos: deInicio.toSet()), isNull);
    });
  });

  test('en el rezo, los pasos 1 a 4 tienen el suyo y los demás ninguno', () {
    expect(
      [for (var i = 0; i < 6; i++) consejoDelPaso(i, esUltimo: false)],
      [Consejo.rezoContinuar, Consejo.rezoAnterior, Consejo.rezoVoz, Consejo.rezoAvance, null, null],
    );
  });

  test('si el primer paso es el último, el botón no dice «Continuar» y no hay consejo', () {
    expect(consejoDelPaso(0, esUltimo: true), isNull);
    expect(consejoDelPaso(1, esUltimo: true), Consejo.rezoAnterior);
  });
}
