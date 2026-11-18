import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/oracion.dart';
import '../services/biblioteca_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';

/// Crear o editar una oración propia a pantalla completa. Devuelve la oración guardada o `null`.
class OracionFormScreen extends StatefulWidget {
  const OracionFormScreen({super.key, this.oracion, this.tituloInicial = '', this.textoInicial = ''});

  final Oracion? oracion;
  final String tituloInicial;
  final String textoInicial;

  static Future<Oracion?> abrir(
    BuildContext context, {
    Oracion? oracion,
    String tituloInicial = '',
    String textoInicial = '',
  }) {
    return Navigator.of(context).push<Oracion>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => OracionFormScreen(oracion: oracion, tituloInicial: tituloInicial, textoInicial: textoInicial),
    ));
  }

  @override
  State<OracionFormScreen> createState() => _OracionFormScreenState();
}

class _OracionFormScreenState extends State<OracionFormScreen> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _titulo = TextEditingController(text: widget.oracion?.titulo ?? widget.tituloInicial);
  late final TextEditingController _texto = TextEditingController(text: widget.oracion?.texto ?? widget.textoInicial);
  bool _cerrando = false;

  @override
  void initState() {
    super.initState();
    _titulo.addListener(_redibujar);
    _texto.addListener(_redibujar);
  }

  @override
  void dispose() {
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  void _redibujar() => setState(() {});

  bool get _hayCambios => _titulo.text != (widget.oracion?.titulo ?? '') || _texto.text != (widget.oracion?.texto ?? '');

  Future<void> _pegar() async {
    final mensajero = ScaffoldMessenger.of(context);
    final pegado = (await context.read<ServiciosDispositivo>().compartir.pegar())?.trim() ?? '';
    if (pegado.isEmpty) {
      mensajero.showSnackBar(const SnackBar(content: Text('No hay texto para pegar')));
      return;
    }
    final actual = _texto.text.trim();
    final unido = actual.isEmpty ? pegado : '$actual\n\n$pegado';
    _texto.text = unido.length > LimitesBiblioteca.textoOracion ? unido.substring(0, LimitesBiblioteca.textoOracion) : unido;
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    final navegador = Navigator.of(context);
    final guardada = await context
        .read<BibliotecaService>()
        .guardarOracion(id: widget.oracion?.id, titulo: _titulo.text, texto: _texto.text);
    _cerrando = true;
    navegador.pop(guardada);
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    final oracion = widget.oracion;
    final enUso = oracion == null ? 0 : context.watch<BibliotecaService>().rosariosQueUsan(oracion.id).length;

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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(oracion == null ? 'Nueva oración' : 'Editar oración'),
            ),
          ),
          actions: [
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
          child: Form(
            key: _formulario,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTokens.espacioM),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppTokens.anchoMaximo),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (enUso > 0) ...[
                        Text(
                          enUso == 1 ? 'Se actualizará en 1 rosario.' : 'Se actualizará en $enUso rosarios.',
                          style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppTokens.espacioM),
                      ],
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
                      const SizedBox(height: AppTokens.espacioS),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: _pegar,
                          icon: const Icon(Icons.content_paste),
                          label: const EtiquetaBoton('Pegar'),
                        ),
                      ),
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
