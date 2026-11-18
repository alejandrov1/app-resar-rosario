import 'package:app_resar_rosario/data/rosario_tradicional.dart';
import 'package:app_resar_rosario/logic/rosario_session.dart';
import 'package:app_resar_rosario/models/oracion.dart';
import 'package:app_resar_rosario/models/prayer_models.dart';
import 'package:app_resar_rosario/models/rosario.dart';
import 'package:app_resar_rosario/screens/rezo_screen.dart';
import 'package:app_resar_rosario/widgets/barra_rezo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const propia = Oracion(id: 'o1', titulo: 'Mi oración', texto: 'Señor, escúchame.');
  final oraciones = {...oracionesDeLaApp, propia.id: propia};

  Rosario conParte(FuenteMisterios fuente, {int veces = 1}) => Rosario(
        id: 'r',
        nombre: 'Prueba',
        tipo: TipoRosario.propio,
        partes: [
          ParteRosario(
            id: 'p',
            nombre: 'Mi parte',
            elementos: [ElementoParte(id: 'e', oracionId: propia.id, veces: veces)],
            misterios: fuente,
          ),
        ],
      );

  test('una parte simple da un paso por oración y usa su nombre', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios()), oraciones: oraciones);
    expect(pasos, hasLength(1));
    expect(nombreSeccion(pasos.single, TipoMisterio.gozosos), 'Mi parte');
    expect(avanceSeccion(pasos.single), '1 de 1');
  });

  test('las veces repiten la oración y se cuentan', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios(), veces: 3), oraciones: oraciones);
    expect(pasos.map((p) => p.repeticion), [0, 1, 2]);
    expect(tituloOracion(pasos[1]), 'Mi oración · 2 de 3');
  });

  test('las vueltas sin misterios repiten la parte sin anunciar nada', () {
    final pasos = construirPasos(rosario: conParte(const SinMisterios(vueltas: 2)), oraciones: oraciones);
    expect(pasos, hasLength(2));
    expect(pasos.any((p) => p.esAnuncioDeMisterio), isFalse);
    expect(avanceSeccion(pasos[1]), '2 de 2');
  });

  test('un grupo fijo anuncia sus 5 misterios aunque hoy toque otro', () {
    final pasos = construirPasos(
      rosario: conParte(const GrupoMisterios(TipoMisterio.dolorosos)),
      oraciones: oraciones,
      tipoDelDia: TipoMisterio.gozosos,
    );
    expect(pasos, hasLength(10));
    expect(pasos.first.esAnuncioDeMisterio, isTrue);
    expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), '1.º Misterio Doloroso');
    expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Misterios Dolorosos');
  });

  test('las meditaciones propias se anuncian una por vuelta', () {
    final pasos = construirPasos(rosario: conParte(const MeditacionesPropias(['Por la paz', 'Por los enfermos'])), oraciones: oraciones);
    expect(pasos.where((p) => p.esAnuncioDeMisterio).map((p) => p.meditacion), ['Por la paz', 'Por los enfermos']);
    expect(tituloAnuncio(pasos.first, TipoMisterio.gozosos), 'Meditación 1');
    expect(nombreSeccion(pasos.first, TipoMisterio.gozosos), 'Mi parte');
  });

  test('una oración que ya no existe se omite sin romper el rezo', () {
    expect(construirPasos(rosario: conParte(const SinMisterios()), oraciones: oracionesDeLaApp), isEmpty);
  });

  test('la sesión reza un rosario propio y lo fija al comenzar', () {
    final sesion = RosarioSession(reloj: () => DateTime(2026, 11, 9, 8))
      ..comenzar(rosario: conParte(const SinMisterios(vueltas: 2)), oraciones: oraciones);
    expect(sesion.pasos, hasLength(2));
    sesion.siguiente();
    expect(sesion.esUltimo, isTrue);
    sesion.siguiente();
    expect(sesion.enInicio, isTrue);
  });

  test('un rosario sin pasos no se puede comenzar', () {
    final sesion = RosarioSession(reloj: () => DateTime(2026, 11, 9, 8))
      ..comenzar(rosario: const Rosario(id: 'v', nombre: 'Vacío', tipo: TipoRosario.propio, partes: []));
    expect(sesion.enInicio, isTrue);
  });
}
