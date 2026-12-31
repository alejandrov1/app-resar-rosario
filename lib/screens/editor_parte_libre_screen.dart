import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_numero.dart';
import '../widgets/titulo_seccion.dart';
import '../widgets/titulo_tarjeta.dart';
import 'mis_oraciones_screen.dart';

enum _AccionOracion { ver, subir, bajar, quitar }

/// Aumento máximo del texto en la barra superior (título y "Guardar").
const double _escalaMaximaBarra = 1.3;

/// Qué anuncia en cada vuelta una parte de un archivo viejo. Las que crea el usuario no anuncian nada.
String _descripcionMisterios(FuenteMisterios fuente) => switch (fuente) {
      SinMisterios() => '',
      MisteriosDelDia(:final vueltas) => 'En cada una de sus $vueltas vueltas se anuncia el misterio del día.',
      GrupoMisterios(:final tipo, :final vueltas) =>
        'En cada una de sus $vueltas vueltas se anuncia un misterio ${tipo.singular.toLowerCase()}.',
      MeditacionesPropias(:final textos) =>
        textos.length == 1 ? 'Tiene 1 meditación: se reza una vez.' : 'Tiene ${textos.length} meditaciones, una por vuelta.',
    };

/// Nombre, oraciones y repeticiones de una parte libre. Devuelve la parte editada o `null`; no guarda.
class EditorParteLibreScreen extends StatefulWidget {
  const EditorParteLibreScreen({super.key, required this.parte, this.nueva = false});

  final ParteLibre parte;

  /// La parte todavía no está en el rosario: se agrega solo si se guarda.
  final bool nueva;

  static Future<ParteLibre?> abrir(BuildContext context, ParteLibre parte, {bool nueva = false}) {
    return Navigator.of(context).push<ParteLibre>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EditorParteLibreScreen(parte: parte, nueva: nueva),
    ));
  }

  @override
  State<EditorParteLibreScreen> createState() => _EditorParteLibreScreenState();
}

class _EditorParteLibreScreenState extends State<EditorParteLibreScreen> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre = TextEditingController(text: widget.parte.nombre);
  late ParteLibre _parte = widget.parte;

  /// Ya se guardó o se confirmó el descarte: se puede cerrar sin preguntar.
  bool _cerrando = false;

  /// La biblioteca o el detalle están abiertos: un segundo toque no abre otra pantalla.
  bool _eligiendo = false;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(_redibujar);
  }

  @override
  void dispose() {
    _nombre
      ..removeListener(_redibujar)
      ..dispose();
    super.dispose();
  }

  void _redibujar() => setState(() {});

  ParteLibre get _resultado => _parte.copyWith(nombre: _nombre.text.trim());

  bool get _hayCambios => jsonEncode(_resultado.toJson()) != jsonEncode(widget.parte.toJson());

  void _guardar() {
    if (_cerrando) return;
    if (!_formulario.currentState!.validate()) return;
    _cerrando = true;
    Navigator.of(context).pop(_resultado);
  }

  Future<void> _unaPantalla(Future<void> Function() abrir) async {
    if (_eligiendo) return;
    _eligiendo = true;
    try {
      await abrir();
    } finally {
      _eligiendo = false;
    }
  }

  Future<void> _agregarOracion() => _unaPantalla(() async {
        final biblioteca = context.read<BibliotecaService>();
        final oracion = await MisOracionesScreen.elegirOracion(context);
        if (oracion == null || !mounted) return;
        setState(() => _parte = agregarElemento(_parte, ElementoParte(id: biblioteca.nuevoId(), oracionId: oracion.id)));
      });

  Future<void> _ver(String oracionId) => _unaPantalla(
        () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OracionDetalleScreen(oracionId: oracionId))),
      );

  void _alElegir(int i, _AccionOracion accion) {
    final elemento = _parte.elementos[i];
    switch (accion) {
      case _AccionOracion.ver:
        _ver(elemento.oracionId);
      case _AccionOracion.subir:
        setState(() => _parte = moverElemento(_parte, i, i - 1));
      case _AccionOracion.bajar:
        setState(() => _parte = moverElemento(_parte, i, i + 1));
      case _AccionOracion.quitar:
        setState(() => _parte = quitarElemento(_parte, elemento.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final oraciones = context.watch<BibliotecaService>().mapaOraciones;
    final elementos = _parte.elementos;
    final misterios = _parte.misterios;
    final apoyo = AppTheme.resumen(context);

    return PopScope<ParteLibre>(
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
              child: Text(widget.nueva ? 'Agregar oraciones' : 'Editar oraciones'),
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
                      TextFormField(
                        controller: _nombre,
                        maxLength: LimitesBiblioteca.nombre,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de la parte',
                          hintText: 'Por ejemplo: Oraciones iniciales',
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe un nombre' : null,
                      ),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Oraciones'),
                      if (elementos.isEmpty) Text('Todavía no hay oraciones en esta parte.', style: apoyo),
                      for (var i = 0; i < elementos.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppTokens.espacioM),
                        _TarjetaElemento(
                          key: ValueKey('elemento-${elementos[i].id}'),
                          titulo: oraciones[elementos[i].oracionId]?.titulo ?? 'Oración no disponible',
                          existe: oraciones.containsKey(elementos[i].oracionId),
                          veces: elementos[i].veces,
                          puedeSubir: i > 0,
                          puedeBajar: i < elementos.length - 1,
                          onVeces: (veces) => setState(() => _parte = cambiarVeces(_parte, elementos[i].id, veces)),
                          onAccion: (accion) => _alElegir(i, accion),
                        ),
                      ],
                      const SizedBox(height: AppTokens.espacioM),
                      if (elementos.length < LimitesBiblioteca.elementos)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: _agregarOracion,
                            icon: const Icon(Icons.add),
                            label: const EtiquetaBoton('Agregar oración'),
                          ),
                        )
                      else
                        Text('Llegaste al máximo de ${LimitesBiblioteca.elementos} oraciones.', style: apoyo),
                      const SizedBox(height: AppTokens.entreTarjetas),
                      const TituloSeccion('Repetir la parte'),
                      if (misterios is SinMisterios) ...[
                        Text('Cuántas veces se reza la parte completa, una tras otra.', style: apoyo),
                        const SizedBox(height: AppTokens.espacioS),
                        SelectorNumero(
                          key: const ValueKey('repetir'),
                          valor: misterios.vueltas,
                          minimo: 1,
                          maximo: LimitesBiblioteca.vueltas,
                          etiqueta: 'Veces que se repite la parte',
                          onCambio: (vueltas) => setState(() => _parte = cambiarVueltas(_parte, vueltas)),
                        ),
                      ] else
                        Text(_descripcionMisterios(misterios), style: apoyo),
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
}

/// Una oración de la parte: su nombre, cuántas veces seguidas se reza y su menú.
class _TarjetaElemento extends StatelessWidget {
  const _TarjetaElemento({
    super.key,
    required this.titulo,
    required this.existe,
    required this.veces,
    required this.puedeSubir,
    required this.puedeBajar,
    required this.onVeces,
    required this.onAccion,
  });

  final String titulo;
  final bool existe;
  final int veces;
  final bool puedeSubir;
  final bool puedeBajar;
  final ValueChanged<int> onVeces;
  final ValueChanged<_AccionOracion> onAccion;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: TituloTarjeta(titulo)),
                PopupMenuButton<_AccionOracion>(
                  tooltip: 'Opciones de $titulo',
                  onSelected: onAccion,
                  itemBuilder: (_) => [
                    if (existe) const PopupMenuItem(value: _AccionOracion.ver, child: Text('Ver')),
                    if (puedeSubir) const PopupMenuItem(value: _AccionOracion.subir, child: Text('Mover arriba')),
                    if (puedeBajar) const PopupMenuItem(value: _AccionOracion.bajar, child: Text('Mover abajo')),
                    const PopupMenuItem(value: _AccionOracion.quitar, child: Text('Quitar')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('Veces seguidas', style: AppTheme.resumen(context)),
            SelectorNumero(
              valor: veces,
              minimo: 1,
              maximo: LimitesBiblioteca.veces,
              etiqueta: 'Veces de $titulo',
              onCambio: onVeces,
            ),
          ],
        ),
      ),
    );
  }
}
