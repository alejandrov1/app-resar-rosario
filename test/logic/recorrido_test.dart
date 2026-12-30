import 'package:app_resar_rosario/logic/recorrido.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('son 13 pasos numerados entre el saludo y el final', () {
    expect(PasoRecorrido.values, hasLength(15));
    expect(PasoRecorrido.values.first.id, 'saludo');
    expect(PasoRecorrido.values.last.id, 'final');
    expect([for (final p in PasoRecorrido.values) ?p.numero], [for (var i = 1; i <= totalPasosRecorrido; i++) i]);
  });

  test('se tocan comenzar, continuar, la flecha, la casita y el menú', () {
    expect(
      [for (final p in PasoRecorrido.values) if (p.seToca) p.id],
      ['inicio_comenzar', 'rezo_continuar', 'rezo_anterior', 'rezo_casa', 'inicio_menu'],
    );
  });

  test('solo la flecha ocurre en la segunda oración: en la primera no existe', () {
    expect([for (final p in PasoRecorrido.values) if (p.indiceRezo != 0) p], [PasoRecorrido.rezoAnterior]);
  });

  test('el saludo promete los pasos que hay', () {
    expect(PasoRecorrido.saludo.texto, contains('$totalPasosRecorrido pasos'));
  });
}
