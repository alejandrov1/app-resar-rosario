import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/limpieza_texto.dart';
import '../models/oracion.dart';
import '../services/biblioteca_service.dart';
import '../services/selector_imagen.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import 'oracion_form_screen.dart';

enum _Estado { eligiendo, leyendo, revisando }

/// Lee una oración impresa con la cámara. Nada se guarda hasta que el usuario lo confirma.
class LeerOracionScreen extends StatefulWidget {
  const LeerOracionScreen({super.key});

  static Future<Oracion?> abrir(BuildContext context) {
    return Navigator.of(context).push<Oracion>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const LeerOracionScreen()),
    );
  }

  @override
  State<LeerOracionScreen> createState() => _LeerOracionScreenState();
}

class _LeerOracionScreenState extends State<LeerOracionScreen> {
  final _formulario = GlobalKey<FormState>();
  final TextEditingController _titulo = TextEditingController();
  final TextEditingController _texto = TextEditingController();
  late final ServiciosDispositivo _servicios = context.read<ServiciosDispositivo>();
  _Estado _estado = _Estado.eligiendo;
  String? _mensaje;
  bool _cerrando = false;

  /// Hay una foto en curso (cámara, galería, recuperación o lectura): un segundo toque no debe repetirla.
  bool _ocupado = false;

  /// Hay un guardado en curso: un segundo toque en "Guardar" no debe repetirlo.
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recuperar());
  }

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  bool get _hayCambios => _texto.text.trim().isNotEmpty || _titulo.text.trim().isNotEmpty;

  /// Si Android cerró la app con la cámara abierta, la foto quedó en la caché: se lee como cualquier otra.
  Future<void> _recuperar() async {
    if (!mounted || _ocupado) return;
    _ocupado = true;
    try {
      String? ruta;
      try {
        ruta = await _servicios.selectorImagen.recuperarPerdida();
      } catch (error) {
        debugPrint('No se pudo recuperar la foto perdida: $error');
      }
      if (ruta == null) return;
      if (!mounted) {
        await _servicios.selectorImagen.descartar(ruta);
        return;
      }
      await _leer(ruta);
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _capturar(OrigenFoto origen) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      String? ruta;
      try {
        ruta = await _servicios.selectorImagen.elegir(origen);
      } catch (error) {
        debugPrint('No se pudo abrir la cámara o la galería: $error');
        if (mounted) setState(() => _mensaje = 'No se pudo abrir la cámara. Revisa los permisos e inténtalo de nuevo.');
        return;
      }
      if (ruta == null) return;
      if (!mounted) {
        await _servicios.selectorImagen.descartar(ruta);
        return;
      }
      await _leer(ruta);
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _leer(String ruta) async {
    final anterior = _texto.text.trim();
    setState(() {
      _estado = _Estado.leyendo;
      _mensaje = null;
    });
    var leido = '';
    var sugerido = '';
    String? mensaje;
    try {
      final bloques = await _servicios.lector.leer(ruta);
      leido = limpiarTextoLeido(bloques);
      sugerido = tituloSugerido(bloques);
      if (leido.isEmpty) mensaje = 'No se encontró texto. Prueba con más luz y con la hoja bien derecha.';
    } catch (error) {
      debugPrint('No se pudo leer la foto: $error');
      mensaje = 'No se pudo leer la foto. Inténtalo de nuevo.';
    } finally {
      await _servicios.selectorImagen.descartar(ruta);
    }
    if (!mounted) return;
    setState(() {
      _mensaje = mensaje;
      if (leido.isNotEmpty) {
        final unido = anterior.isEmpty ? leido : '$anterior\n\n$leido';
        _texto.text = unido.length > LimitesBiblioteca.textoOracion
            ? unido.substring(0, LimitesBiblioteca.textoOracion)
            : unido;
        if (_titulo.text.trim().isEmpty) {
          _titulo.text = sugerido.length > LimitesBiblioteca.tituloOracion
              ? sugerido.substring(0, LimitesBiblioteca.tituloOracion)
              : sugerido;
        }
      }
      _estado = _texto.text.trim().isEmpty || mensaje != null ? _Estado.eligiendo : _Estado.revisando;
    });
  }

  void _volverATomar() => setState(() {
        _titulo.clear();
        _texto.clear();
        _mensaje = null;
        _estado = _Estado.eligiendo;
      });

  /// Abre el formulario sobre esta pantalla, sin perder el texto ya leído. Si se guarda, la oración sale por aquí;
  /// si se cancela, la persona vuelve a esta pantalla.
  Future<void> _escribirAMano() async {
    final navegador = Navigator.of(context);
    final guardada = await OracionFormScreen.abrir(context, tituloInicial: _titulo.text, textoInicial: _texto.text);
    if (guardada == null || !mounted) return;
    _cerrando = true;
    navegador.pop(guardada);
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    _guardando = true;
    try {
      if (!_formulario.currentState!.validate()) return;
      final navegador = Navigator.of(context);
      final guardada = await context.read<BibliotecaService>().guardarOracion(titulo: _titulo.text, texto: _texto.text);
      _cerrando = true;
      navegador.pop(guardada);
    } finally {
      _guardando = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final revisando = _estado == _Estado.revisando;
    return PopScope<Oracion>(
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
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Cerrar',
            onPressed: () => Navigator.maybePop(context),
          ),
          title: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text('Leer oración'),
            ),
          ),
          actions: [
            if (revisando)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppTokens.espacioS),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: FilledButton(onPressed: _guardar, child: const EtiquetaBoton('Guardar')),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.margenFormulario,
              vertical: AppTokens.espacioM,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                child: switch (_estado) {
                  _Estado.eligiendo => _elegir(context),
                  _Estado.leyendo => const _Leyendo(),
                  _Estado.revisando => _revisar(context),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _elegir(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final agregando = _texto.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppTokens.espacioS),
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: esquema.primaryContainer, shape: BoxShape.circle),
              child: Icon(Icons.document_scanner_outlined, size: 48, color: esquema.onPrimaryContainer),
            ),
          ),
        ),
        const SizedBox(height: AppTokens.espacioL),
        Text('Usa buena luz y mantén la hoja derecha.', textAlign: TextAlign.center, style: textos.titleMedium),
        const SizedBox(height: AppTokens.espacioS),
        Text(
          'El texto impreso se lee mejor que la letra a mano. Podrás corregirlo antes de guardar.',
          textAlign: TextAlign.center,
          style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
        ),
        if (_mensaje != null) ...[
          const SizedBox(height: AppTokens.espacioM),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(AppTokens.espacioM),
              decoration: BoxDecoration(
                color: esquema.errorContainer,
                borderRadius: BorderRadius.circular(AppTokens.radioS),
              ),
              child: Text(
                _mensaje!,
                textAlign: TextAlign.center,
                style: textos.bodyLarge?.copyWith(color: esquema.onErrorContainer),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppTokens.espacioL),
        FilledButton.icon(
          onPressed: () => _capturar(OrigenFoto.camara),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const EtiquetaBoton('Tomar foto'),
        ),
        const SizedBox(height: AppTokens.espacioS),
        OutlinedButton.icon(
          onPressed: () => _capturar(OrigenFoto.galeria),
          icon: const Icon(Icons.photo_library_outlined),
          label: const EtiquetaBoton('Elegir de la galería'),
        ),
        if (_mensaje != null) ...[
          const SizedBox(height: AppTokens.espacioS),
          TextButton(onPressed: _escribirAMano, child: const EtiquetaBoton('Escribir a mano')),
        ],
        if (agregando) ...[
          const SizedBox(height: AppTokens.espacioS),
          TextButton(
            onPressed: () => setState(() => _estado = _Estado.revisando),
            child: const EtiquetaBoton('Volver al texto'),
          ),
        ],
      ],
    );
  }

  Widget _revisar(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Revisa el texto y corrige lo que haga falta.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
          ),
          const SizedBox(height: AppTokens.espacioM),
          TextFormField(
            controller: _titulo,
            maxLength: LimitesBiblioteca.tituloOracion,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder(), counterText: ''),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe un título' : null,
          ),
          const SizedBox(height: AppTokens.espacioM),
          TextFormField(
            controller: _texto,
            minLines: 8,
            maxLines: null,
            maxLength: LimitesBiblioteca.textoOracion,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Texto de la oración',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
              counterText: '',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe el texto de la oración' : null,
          ),
          const SizedBox(height: AppTokens.espacioM),
          Wrap(
            spacing: AppTokens.espacioS,
            runSpacing: AppTokens.espacioS,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() => _estado = _Estado.eligiendo),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const EtiquetaBoton('Agregar otra foto'),
              ),
              TextButton(onPressed: _volverATomar, child: const EtiquetaBoton('Volver a tomar')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Leyendo extends StatelessWidget {
  const _Leyendo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioXL),
      child: Semantics(
        liveRegion: true,
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppTokens.espacioM),
            Text('Leyendo la oración…', style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
