import '../models/oracion.dart';
import '../models/rosario.dart';
import 'rosario_session.dart';

List<T> _mover<T>(List<T> lista, int desde, int hasta) {
  final copia = [...lista];
  final elemento = copia.removeAt(desde);
  copia.insert(hasta.clamp(0, copia.length), elemento);
  return copia;
}

Rosario moverParte(Rosario r, int desde, int hasta) => r.copyWith(partes: _mover(r.partes, desde, hasta));

Rosario agregarParte(Rosario r, ParteRosario parte) => r.copyWith(partes: [...r.partes, parte]);

Rosario reemplazarParte(Rosario r, ParteRosario parte) =>
    r.copyWith(partes: [for (final p in r.partes) p.id == parte.id ? parte : p]);

Rosario quitarParte(Rosario r, String id) => r.copyWith(partes: [
      for (final p in r.partes)
        if (p.id != id) p,
    ]);

/// Pone [copia] justo después de la parte [id]; si no la encuentra, al final.
Rosario insertarDespues(Rosario r, String id, ParteRosario copia) {
  final partes = [...r.partes];
  final i = partes.indexWhere((p) => p.id == id);
  partes.insert(i < 0 ? partes.length : i + 1, copia);
  return r.copyWith(partes: partes);
}

ParteLibre moverElemento(ParteLibre p, int desde, int hasta) => p.copyWith(elementos: _mover(p.elementos, desde, hasta));

ParteLibre agregarElemento(ParteLibre p, ElementoParte e) => p.copyWith(elementos: [...p.elementos, e]);

ParteLibre quitarElemento(ParteLibre p, String id) => p.copyWith(elementos: [
      for (final e in p.elementos)
        if (e.id != id) e,
    ]);

ParteLibre cambiarVeces(ParteLibre p, String id, int veces) => p.copyWith(elementos: [
      for (final e in p.elementos) e.id == id ? e.copyWith(veces: veces.clamp(1, LimitesBiblioteca.veces)) : e,
    ]);

/// Cuántas veces se repite una parte libre, de 1 a 20. Una parte que anuncia misterios (de una plantilla)
/// conserva los suyos.
ParteLibre cambiarVueltas(ParteLibre p, int vueltas) => switch (p.misterios) {
      SinMisterios() => p.copyWith(misterios: SinMisterios(vueltas: vueltas.clamp(1, LimitesBiblioteca.vueltas))),
      _ => p,
    };

BloqueMisterios cambiarAvesMarias(BloqueMisterios b, int avesMarias) =>
    b.copyWith(avesMarias: avesMarias.clamp(1, LimitesBiblioteca.avesMarias));

BloqueMisterios agregarJaculatoria(BloqueMisterios b, String oracionId) => b.jaculatorias.length >= LimitesBiblioteca.jaculatorias
    ? b
    : b.copyWith(jaculatorias: [...b.jaculatorias, oracionId]);

BloqueMisterios quitarJaculatoria(BloqueMisterios b, int indice) =>
    b.copyWith(jaculatorias: [...b.jaculatorias]..removeAt(indice));

BloqueMisterios moverJaculatoria(BloqueMisterios b, int desde, int hasta) =>
    b.copyWith(jaculatorias: _mover(b.jaculatorias, desde, hasta));

/// Lo que reza una parte, en palabras: "5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: …".
String resumenParte(ParteRosario parte, Map<String, Oracion> oraciones) => switch (parte) {
      BloqueMisterios() => _resumenBloque(parte, oraciones),
      ParteLibre() => _resumenLibre(parte, oraciones),
    };

String _resumenBloque(BloqueMisterios b, Map<String, Oracion> oraciones) {
  final aves = b.avesMarias == 1 ? '1 Ave María' : '${b.avesMarias} Ave Marías';
  final jaculatorias = [
    for (final id in b.jaculatorias)
      if (oraciones[id] case final o?) o.titulo,
  ];
  return [
    '$misteriosPorGrupo misterios',
    'Padre Nuestro, $aves y Gloria',
    if (jaculatorias.isNotEmpty) 'Jaculatorias: ${jaculatorias.join(', ')}',
  ].join(' · ');
}

String _resumenLibre(ParteLibre p, Map<String, Oracion> oraciones) {
  final titulos = [
    for (final e in p.elementos)
      if (oraciones[e.oracionId] case final o?) e.veces == 1 ? o.titulo : '${o.titulo} (${e.veces} veces)',
  ];
  final lista = switch (titulos.length) {
    0 => 'Sin oraciones todavía',
    <= 3 => titulos.join(', '),
    final n => '${titulos.take(3).join(', ')} y ${n - 3} más',
  };
  final repeticion = switch (p.misterios) {
    SinMisterios(vueltas: 1) => null,
    SinMisterios(:final vueltas) => 'Se repite $vueltas veces',
    MisteriosDelDia() => 'Anuncia los misterios del día',
    GrupoMisterios(:final tipo) => 'Anuncia los misterios ${tipo.nombre.toLowerCase()}',
    MeditacionesPropias(:final textos) => textos.length == 1 ? '1 meditación' : '${textos.length} meditaciones',
  };
  return [lista, ?repeticion].join(' · ');
}

/// Por qué no se puede rezar este rosario, o `null` si está listo. Siempre dice qué hacer.
String? motivoParaNoRezar(Rosario r, Map<String, Oracion> oraciones) {
  final pasos = construirPasos(rosario: r, oraciones: oraciones).length;
  if (pasos == 0) return 'Agrega al menos una oración para poder rezar.';
  if (pasos > LimitesBiblioteca.pasos) {
    return 'Este rosario es muy largo: tiene $pasos pasos y el máximo es de ${LimitesBiblioteca.pasos}. '
        'Quita alguna parte o reduce las veces para poder rezarlo.';
  }
  return null;
}
