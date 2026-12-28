import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/seccion_colores.dart';

/// Tamaño de una cuenta: chica en las Ave María, grande en los Padre Nuestro.
enum TipoCuenta { chica, grande }

/// Una cuenta ya colocada en el lienzo.
@immutable
class CuentaDibujo {
  const CuentaDibujo(this.centro, this.radio, this.tipo);

  final Offset centro;
  final double radio;
  final TipoCuenta tipo;
}

/// Dónde va cada parte de un rosario completo dentro de un lienzo: una vuelta en forma de corazón con cinco decenas,
/// la medalla en la punta y el tramo final en curva hasta la cruz. Se diseña en 290 × 200 y se ajusta al tamaño
/// disponible.
class GeometriaRosario {
  GeometriaRosario(Size lienzo) {
    escala = lienzo.width / diseno.width < lienzo.height / diseno.height
        ? lienzo.width / diseno.width
        : lienzo.height / diseno.height;
    _origen = Offset((lienzo.width - diseno.width * escala) / 2, (lienzo.height - diseno.height * escala) / 2);

    final vuelta = Path()
      ..moveTo(118, 168)
      ..cubicTo(62, 136, 16, 102, 16, 62)
      ..cubicTo(16, 30, 40, 11, 66, 11)
      ..cubicTo(96, 11, 100, 40, 118, 40)
      ..cubicTo(136, 40, 140, 11, 170, 11)
      ..cubicTo(196, 11, 220, 30, 220, 62)
      ..cubicTo(220, 102, 174, 136, 118, 168);
    final caida = Path()
      ..moveTo(_centroMedalla.dx, _centroMedalla.dy)
      ..cubicTo(168, 200, 226, 194, 250, 152);

    const decena = [
      TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, //
      TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica,
    ];
    cuentas = [
      ..._repartir(
        vuelta,
        [
          for (var i = 0; i < 5; i++) ...[if (i > 0) TipoCuenta.grande, ...decena],
        ],
        margenInicio: _altoMedalla / 2,
        margenFin: _altoMedalla / 2,
      ),
      ..._repartir(
        caida,
        const [TipoCuenta.grande, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.chica, TipoCuenta.grande],
        margenInicio: _anchoMedalla / 2,
        margenFin: 0,
      ),
    ];
    cadena = Path()
      ..addPath(_alLienzo(vuelta), Offset.zero)
      ..addPath(_alLienzo(caida), Offset.zero);
    medalla = _rectAlLienzo(Rect.fromCenter(center: _centroMedalla, width: _anchoMedalla, height: _altoMedalla));
    // La cruz sigue la dirección en que termina la cadena, con la base hacia ella.
    final fin = caida.computeMetrics().single;
    final tangente = fin.getTangentForOffset(fin.length)!;
    final giro = atan2(tangente.vector.dy, tangente.vector.dx) + pi / 2;
    cruz = _alLienzo(
      cruzLatina(const Rect.fromLTRB(-15, -44, 15, 2)).transform(
        (Matrix4.translationValues(tangente.position.dx, tangente.position.dy, 0)..rotateZ(giro)).storage,
      ),
    );
  }

  static const Size diseno = Size(290, 200);
  static const Offset _centroMedalla = Offset(118, 172);
  static const double _anchoMedalla = 22;
  static const double _altoMedalla = 28;
  static const Map<TipoCuenta, double> _radios = {TipoCuenta.chica: 4.5, TipoCuenta.grande: 6.5};

  late final double escala;
  late final Offset _origen;

  /// Las 59 cuentas, en el orden en que se rezan alrededor de la vuelta y después las del tramo final.
  late final List<CuentaDibujo> cuentas;
  late final Path cadena;
  late final Rect medalla;
  late final Path cruz;

  /// Reparte las cuentas a lo largo de [camino] dejando el mismo hueco entre todas.
  List<CuentaDibujo> _repartir(
    Path camino,
    List<TipoCuenta> tipos, {
    required double margenInicio,
    required double margenFin,
  }) {
    final medida = camino.computeMetrics().single;
    final ocupado = tipos.fold(0.0, (suma, tipo) => suma + _radios[tipo]! * 2);
    final hueco = (medida.length - margenInicio - margenFin - ocupado) / (tipos.length + 1);
    var avance = margenInicio;
    return [
      for (final tipo in tipos)
        () {
          final radio = _radios[tipo]!;
          final centro = medida.getTangentForOffset(avance + hueco + radio)!.position;
          avance += hueco + radio * 2;
          return CuentaDibujo(_origen + centro * escala, radio * escala, tipo);
        }(),
    ];
  }

  Path _alLienzo(Path camino) => camino.transform(
        (Matrix4.translationValues(_origen.dx, _origen.dy, 0)..scaleByDouble(escala, escala, 1, 1)).storage,
      );

  Rect _rectAlLienzo(Rect r) => Rect.fromPoints(_origen + r.topLeft * escala, _origen + r.bottomRight * escala);
}

/// El rosario de Inicio, dibujado por la app: sigue los colores del tema y no lleva marco.
class DibujoRosario extends StatelessWidget {
  const DibujoRosario({super.key});

  @override
  Widget build(BuildContext context) {
    final secciones = context.secciones;
    return Semantics(
      image: true,
      label: 'Imagen de un rosario',
      child: CustomPaint(
        size: Size.infinite,
        painter: PintorRosario(
          trazo: secciones.dibujo,
          brillo: secciones.brilloDibujo,
          dorado: secciones.cuenta,
          bordeDorado: secciones.bordeCuenta,
          sobreDorado: secciones.sobreCuenta,
        ),
      ),
    );
  }
}

class PintorRosario extends CustomPainter {
  const PintorRosario({
    required this.trazo,
    required this.brillo,
    required this.dorado,
    required this.bordeDorado,
    required this.sobreDorado,
  });

  final Color trazo;
  final Color brillo;
  final Color dorado;
  final Color bordeDorado;
  final Color sobreDorado;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final geometria = GeometriaRosario(size);
    final e = geometria.escala;
    final linea = Paint()
      ..color = trazo
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4 * e;
    final relleno = Paint()..color = trazo;
    final rellenoDorado = Paint()..color = dorado;
    final orillaDorada = Paint()
      ..color = bordeDorado
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, 1.2 * e);

    canvas.drawPath(geometria.cadena, linea);
    for (final cuenta in geometria.cuentas) {
      if (cuenta.tipo == TipoCuenta.chica) {
        final luz = Offset(-cuenta.radio * .3, -cuenta.radio * .32);
        canvas
          ..drawCircle(cuenta.centro, cuenta.radio, relleno)
          ..drawCircle(cuenta.centro + luz, cuenta.radio * .3, Paint()..color = brillo);
      } else {
        canvas
          ..drawCircle(cuenta.centro, cuenta.radio, rellenoDorado)
          ..drawCircle(cuenta.centro, cuenta.radio, orillaDorada);
      }
    }

    // Medalla lisa con una cruz sencilla.
    final medalla = geometria.medalla;
    canvas
      ..drawOval(medalla, rellenoDorado)
      ..drawOval(medalla, orillaDorada)
      ..drawPath(cruzLatina(medalla.deflate(medalla.width * .24)), Paint()..color = sobreDorado);

    canvas.drawPath(geometria.cruz, relleno);
  }

  @override
  bool shouldRepaint(PintorRosario anterior) =>
      anterior.trazo != trazo ||
      anterior.brillo != brillo ||
      anterior.dorado != dorado ||
      anterior.bordeDorado != bordeDorado ||
      anterior.sobreDorado != sobreDorado;
}

/// Una cruz latina que llena [caja], con los brazos que se ensanchan un poco hacia las puntas.
Path cruzLatina(Rect caja) {
  final centro = Offset(caja.center.dx, caja.top + caja.height * .34);
  final fino = caja.width * .11;
  final ancho = caja.width * .19;
  // Cada brazo va del centro a la orilla: [punta] es el medio de la orilla y [lado], la dirección de su ancho.
  void brazo(Path cruz, Offset punta, Offset lado) {
    final largo = punta - centro;
    cruz
      ..moveTo(centro.dx - lado.dx * fino, centro.dy - lado.dy * fino)
      ..lineTo(punta.dx - lado.dx * ancho, punta.dy - lado.dy * ancho)
      ..quadraticBezierTo(
        punta.dx - largo.dx * .1,
        punta.dy - largo.dy * .1,
        punta.dx + lado.dx * ancho,
        punta.dy + lado.dy * ancho,
      )
      ..lineTo(centro.dx + lado.dx * fino, centro.dy + lado.dy * fino)
      ..close();
  }

  final cruz = Path()..addOval(Rect.fromCircle(center: centro, radius: fino * 1.5));
  brazo(cruz, Offset(centro.dx, caja.top), const Offset(1, 0));
  brazo(cruz, Offset(centro.dx, caja.bottom), const Offset(-1, 0));
  brazo(cruz, Offset(caja.right, centro.dy), const Offset(0, 1));
  brazo(cruz, Offset(caja.left, centro.dy), const Offset(0, -1));
  return cruz;
}
