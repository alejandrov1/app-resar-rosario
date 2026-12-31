import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../models/oracion.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_numero.dart';
import '../widgets/titulo_seccion.dart';
import 'mis_oraciones_screen.dart';

enum _Anuncio { no, delDia, grupo, meditaciones }

enum _AccionJaculatoria { subir, bajar, quitar }

/// Aumento máximo del texto en la barra superior (título y "Guardar").
const double _escalaMaximaBarra = 1.3;

/// Anuncio, misterios, Ave Marías y jaculatorias de un conjunto. Devuelve el conjunto editado o `null`; no guarda.
class EditorBloqueScreen extends StatefulWidget {
  const EditorBloqueScreen({super.key, required this.bloque, this.nuevo = false});

  final BloqueMisterios bloque;

  /// El bloque todavía no está en el rosario: se agrega solo si se guarda.
  final bool nuevo;

  static Future<BloqueMisterios?> abrir(BuildContext context, BloqueMisterios bloque, {bool nuevo = false}) {
    return Navigator.of(context).push<BloqueMisterios>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditorBloqueScreen(bloque: bloque, nuevo: nuevo),
    ));
  }

  @override
  State<EditorBloqueScreen> createState() => _EditorBloqueScreenState();
}

class _EditorBloqueScreenState extends State<EditorBloqueScreen> {
  final _formulario = GlobalKey<FormState>();
  late _Anuncio _anuncio = switch (widget.bloque.anuncio) {
    SinAnuncio() => _Anuncio.no,
    AnuncioDelDia() => _Anuncio.delDia,
    AnuncioGrupo() => _Anuncio.grupo,
    AnuncioMeditaciones() => _Anuncio.meditaciones,
  };
  late TipoMisterio _grupo = switch (widget.bloque.anuncio) {
    AnuncioGrupo(:final tipo) => tipo,
    _ => TipoMisterio.gozosos,
  };
  /// Cuántos misterios hay con un anuncio que no es de meditaciones.
  late int _cantidad = widget.bloque.cantidad;

  /// Un campo por misterio con "Mis meditaciones"; con otro anuncio quedan los que había y [_ajustarCampos] los
  /// recorta o completa al volver, así que no se guarda lo que sobraba.
  late final List<TextEditingController> _meditaciones = [
    for (final texto in switch (widget.bloque.anuncio) {
      AnuncioMeditaciones(:final textos) => textos,
      _ => List.filled(widget.bloque.cantidad, ''),
    })
      _campo(texto),
  ];

  /// Una llave por campo de meditación, para llevar a la vista el primero que falte.
  final List<GlobalKey> _llavesMeditaciones = [];

  late final TextEditingController _nombre = TextEditingController(text: widget.bloque.nombrePropio ?? '')
    ..addListener(_redibujar);

  /// La cantidad bajó a 5 al elegir un grupo: se avisa hasta guardar o cambiar el número.
  bool _recortado = false;

  TextEditingController _campo(String texto) => TextEditingController(text: texto)..addListener(_redibujar);

  late BloqueMisterios _bloque = widget.bloque;

  /// Ya se guardó o se confirmó el descarte: se puede cerrar sin preguntar.
  bool _cerrando = false;

  /// El selector de jaculatorias está abierto: un segundo toque no abre otro.
  bool _eligiendo = false;

  @override
  void initState() {
    super.initState();
    // Se crean juntas con los campos: así las dos listas siempre tienen el mismo largo.
    _llavesMeditaciones.addAll([for (final _ in _meditaciones) GlobalKey()]);
  }

  @override
  void dispose() {
    for (final c in _meditaciones) {
      c.dispose();
    }
    _nombre.dispose();
    super.dispose();
  }

  void _redibujar() => setState(() {});

  int _maximoDe(_Anuncio anuncio) => switch (anuncio) {
        _Anuncio.delDia || _Anuncio.grupo => misteriosPorGrupo,
        _Anuncio.no || _Anuncio.meditaciones => LimitesBiblioteca.misterios,
      };

  /// Los misterios que hay ahora, con el anuncio elegido.
  int get _cantidadActual => _anuncio == _Anuncio.meditaciones ? _meditaciones.length : _cantidad;

  void _cambiarAnuncio(_Anuncio nuevo) => setState(() {
        final actual = _cantidadActual;
        _anuncio = nuevo;
        _recortado = false;
        if (nuevo == _Anuncio.meditaciones) {
          _ajustarCampos(actual);
        } else {
          _cantidad = actual.clamp(1, _maximoDe(nuevo));
          _recortado = actual > _maximoDe(nuevo);
        }
      });

  /// Deja [cantidad] campos de meditación: agrega vacíos al final o quita los últimos.
  void _ajustarCampos(int cantidad) {
    while (_meditaciones.length < cantidad) {
      _meditaciones.add(_campo(''));
      _llavesMeditaciones.add(GlobalKey());
    }
    while (_meditaciones.length > cantidad) {
      _quitarCampo(_meditaciones.length - 1);
    }
  }

  /// El campo sigue dibujado hasta el próximo cuadro: se libera después.
  void _quitarCampo(int i) {
    final quitado = _meditaciones.removeAt(i);
    _llavesMeditaciones.removeAt(i);
    WidgetsBinding.instance.addPostFrameCallback((_) => quitado.dispose());
  }

  void _agregarMeditacion() => setState(() {
        _meditaciones.add(_campo(''));
        _llavesMeditaciones.add(GlobalKey());
      });

  /// Tras quitar un campo, el de abajo queda bajo el dedo: se ignora otro toque hasta el próximo cuadro.
  bool _quitando = false;

  void _quitarMeditacion(int i) {
    if (_quitando) return;
    _quitando = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _quitando = false);
    setState(() => _quitarCampo(i));
  }

  AnuncioMisterios get _anuncioElegido => switch (_anuncio) {
        _Anuncio.no => const SinAnuncio(),
        _Anuncio.delDia => const AnuncioDelDia(),
        _Anuncio.grupo => AnuncioGrupo(_grupo),
        _Anuncio.meditaciones => AnuncioMeditaciones([for (final c in _meditaciones) c.text.trim()]),
      };

  BloqueMisterios get _resultado => _bloque.copyWith(
        anuncio: _anuncioElegido,
        cantidad: _cantidad,
        nombrePropio: _anuncio == _Anuncio.meditaciones ? _nombre.text : '',
      );

  bool get _hayCambios => jsonEncode(_resultado.toJson()) != jsonEncode(widget.bloque.toJson());

  void _guardar() {
    if (_cerrando) return;
    if (!_formulario.currentState!.validate()) {
      _mostrarPrimerCampoVacio();
      return;
    }
    _cerrando = true;
    Navigator.of(context).pop(_resultado);
  }

  /// El error de un campo fuera de la pantalla no se ve: se lleva a la vista el primero que falta.
  void _mostrarPrimerCampoVacio() {
    if (_anuncio != _Anuncio.meditaciones) return;
    final i = _meditaciones.indexWhere((c) => c.text.trim().isEmpty);
    final contexto = i < 0 ? null : _llavesMeditaciones[i].currentContext;
    if (contexto == null) return;
    Scrollable.ensureVisible(contexto, alignment: 0.1, duration: const Duration(milliseconds: 250));
  }

  Future<void> _agregarJaculatoria() async {
    if (_eligiendo) return;
    _eligiendo = true;
    try {
      final oracion = await MisOracionesScreen.elegirJaculatoria(context);
      if (oracion == null || !mounted) return;
      setState(() => _bloque = agregarJaculatoria(_bloque, oracion.id));
    } finally {
      _eligiendo = false;
    }
  }

  void _alElegir(int i, _AccionJaculatoria accion) => setState(() {
        _bloque = switch (accion) {
          _AccionJaculatoria.subir => moverJaculatoria(_bloque, i, i - 1),
          _AccionJaculatoria.bajar => moverJaculatoria(_bloque, i, i + 1),
          _AccionJaculatoria.quitar => quitarJaculatoria(_bloque, i),
        };
      });

  @override
  Widget build(BuildContext context) {
    final oraciones = context.watch<BibliotecaService>().mapaOraciones;
    final jaculatorias = _bloque.jaculatorias;
    final apoyo = AppTheme.resumen(context);

    return PopScope<BloqueMisterios>(
      canPop: _cerrando || !_hayCambios,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navegador = Navigator.of(context);
        final descartar = await confirmarDescarte(context);
        if (!mounted || !descartar) return;
        _cerrando = true;
        navegador.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Cerrar', onPressed: () => Navigator.maybePop(context)),
          title: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _escalaMaximaBarra,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(widget.nuevo ? 'Agregar misterios' : 'Editar misterios'),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _escalaMaximaBarra,
                  child: FilledButton(onPressed: _guardar, child: const EtiquetaBoton('Guardar')),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formulario,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.margenFormulario, vertical: AppTokens.espacioM),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Cada misterio se reza con un Padre Nuestro, las Ave Marías y el Gloria. '
                        'Lo que elijas aquí vale para todos los misterios.',
                        style: apoyo,
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('¿Se anuncian los misterios?'),
                      Card(
                        margin: EdgeInsets.zero,
                        child: RadioGroup<_Anuncio>(
                          groupValue: _anuncio,
                          onChanged: (valor) => _cambiarAnuncio(valor!),
                          child: const Column(
                            children: [
                              RadioListTile<_Anuncio>(value: _Anuncio.no, title: Text('No')),
                              RadioListTile<_Anuncio>(value: _Anuncio.delDia, title: Text('Los del día')),
                              RadioListTile<_Anuncio>(value: _Anuncio.grupo, title: Text('Un grupo fijo')),
                              RadioListTile<_Anuncio>(value: _Anuncio.meditaciones, title: Text('Mis meditaciones')),
                            ],
                          ),
                        ),
                      ),
                      ..._detalleDelAnuncio(),
                      ..._misterios(apoyo),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Ave Marías por misterio'),
                      SelectorNumero(
                        key: const ValueKey('selector-aves'),
                        valor: _bloque.avesMarias,
                        minimo: 1,
                        maximo: LimitesBiblioteca.avesMarias,
                        etiqueta: 'Ave Marías por misterio',
                        onCambio: (valor) => setState(() => _bloque = cambiarAvesMarias(_bloque, valor)),
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Jaculatorias al final de cada misterio'),
                      if (jaculatorias.isEmpty)
                        Text('Sin jaculatorias: después del Gloria empieza el siguiente misterio.', style: apoyo)
                      else
                        Card(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < jaculatorias.length; i++)
                                _FilaJaculatoria(
                                  titulo: oraciones[jaculatorias[i]]?.titulo ?? 'Oración no disponible',
                                  puedeSubir: i > 0,
                                  puedeBajar: i < jaculatorias.length - 1,
                                  onAccion: (accion) => _alElegir(i, accion),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: AppTokens.espacioM),
                      if (jaculatorias.length < LimitesBiblioteca.jaculatorias)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: _agregarJaculatoria,
                            icon: const Icon(Icons.add),
                            label: const EtiquetaBoton('Agregar jaculatoria'),
                          ),
                        )
                      else
                        Text('Llegaste al máximo de ${LimitesBiblioteca.jaculatorias} jaculatorias.', style: apoyo),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Lo que se pregunta además según el anuncio elegido.
  List<Widget> _detalleDelAnuncio() => switch (_anuncio) {
        _Anuncio.no || _Anuncio.delDia || _Anuncio.meditaciones => const [],
        _Anuncio.grupo => [
            const SizedBox(height: AppTokens.espacioM),
            const TituloSeccion('¿Qué misterios?'),
            Card(
              margin: EdgeInsets.zero,
              child: RadioGroup<TipoMisterio>(
                groupValue: _grupo,
                onChanged: (valor) => setState(() => _grupo = valor!),
                child: Column(
                  children: [
                    for (final tipo in TipoMisterio.values) RadioListTile<TipoMisterio>(value: tipo, title: Text(tipo.nombre)),
                  ],
                ),
              ),
            ),
          ],
      };

  /// Cuántos misterios hay o, con meditaciones, un campo por misterio y el nombre del conjunto.
  List<Widget> _misterios(TextStyle? apoyo) => [
        const SizedBox(height: AppTokens.entreTarjetas),
        const TituloSeccion('Misterios'),
        if (_anuncio == _Anuncio.meditaciones) ...[
          for (var i = 0; i < _meditaciones.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.espacioM),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: _llavesMeditaciones[i],
                    controller: _meditaciones[i],
                    minLines: 1,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Misterio ${i + 1}\u00A0de\u00A0${_meditaciones.length}',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe qué se medita en este misterio' : null,
                  ),
                ),
                if (_meditaciones.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Quitar el misterio ${i + 1}',
                    onPressed: () => _quitarMeditacion(i),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppTokens.espacioM),
          if (_meditaciones.length < LimitesBiblioteca.misterios)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: _agregarMeditacion,
                icon: const Icon(Icons.add),
                label: const EtiquetaBoton('Agregar otro misterio'),
              ),
            )
          else
            Text('Llegaste al máximo de ${LimitesBiblioteca.misterios} misterios.', style: apoyo),
          const SizedBox(height: AppTokens.espacioM),
          const TituloSeccion('Nombre de los misterios'),
          Semantics(
            label: 'Nombre de los misterios',
            child: TextFormField(
              controller: _nombre,
              maxLength: LimitesBiblioteca.nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Mis meditaciones',
                helperText: 'Si lo dejas vacío, se llaman «Mis meditaciones».',
                helperMaxLines: 3,
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
          ),
        ] else ...[
          SelectorNumero(
            key: const ValueKey('selector-misterios'),
            valor: _cantidad,
            minimo: 1,
            maximo: _maximoDe(_anuncio),
            etiqueta: 'Misterios',
            onCambio: (valor) => setState(() {
              _cantidad = valor;
              _recortado = false;
            }),
          ),
          if (_recortado) ...[
            const SizedBox(height: AppTokens.espacioS),
            Text('Estos misterios son 5: se rezarán 5.', style: apoyo),
          ],
        ],
      ];
}

/// Una jaculatoria elegida, con su menú para moverla o quitarla.
class _FilaJaculatoria extends StatelessWidget {
  const _FilaJaculatoria({
    required this.titulo,
    required this.puedeSubir,
    required this.puedeBajar,
    required this.onAccion,
  });

  final String titulo;
  final bool puedeSubir;
  final bool puedeBajar;
  final ValueChanged<_AccionJaculatoria> onAccion;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(titulo),
      trailing: PopupMenuButton<_AccionJaculatoria>(
        tooltip: 'Opciones de $titulo',
        onSelected: onAccion,
        itemBuilder: (_) => [
          if (puedeSubir) const PopupMenuItem(value: _AccionJaculatoria.subir, child: Text('Mover arriba')),
          if (puedeBajar) const PopupMenuItem(value: _AccionJaculatoria.bajar, child: Text('Mover abajo')),
          const PopupMenuItem(value: _AccionJaculatoria.quitar, child: Text('Quitar')),
        ],
      ),
    );
  }
}
