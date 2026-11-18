import 'package:flutter/material.dart';

import '../models/oracion.dart';
import '../models/prayer_models.dart';
import '../models/rosario.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirmar_descarte.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/selector_numero.dart';

enum _Opcion { ninguno, delDia, grupo, propias }

/// Nombre, vueltas y misterios de una parte. Devuelve la parte editada o `null`.
class EditorParteScreen extends StatefulWidget {
  const EditorParteScreen({super.key, required this.parte});

  final ParteRosario parte;

  static Future<ParteRosario?> abrir(BuildContext context, ParteRosario parte) {
    return Navigator.of(context).push<ParteRosario>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => EditorParteScreen(parte: parte)),
    );
  }

  @override
  State<EditorParteScreen> createState() => _EditorParteScreenState();
}

class _EditorParteScreenState extends State<EditorParteScreen> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre = TextEditingController(text: widget.parte.nombre);
  late final TextEditingController _meditaciones = TextEditingController(
    text: switch (widget.parte.misterios) {
      MeditacionesPropias(textos: final textos) => textos.join('\n'),
      _ => '',
    },
  );
  late _Opcion _opcion = switch (widget.parte.misterios) {
    SinMisterios() => _Opcion.ninguno,
    MisteriosDelDia() => _Opcion.delDia,
    GrupoMisterios() => _Opcion.grupo,
    MeditacionesPropias() => _Opcion.propias,
  };
  late int _vueltas = widget.parte.misterios is SinMisterios ? widget.parte.misterios.vueltas : 1;
  late TipoMisterio _grupo = switch (widget.parte.misterios) {
    GrupoMisterios(tipo: final tipo) => tipo,
    _ => TipoMisterio.gozosos,
  };
  bool _hayCambios = false;
  bool _cerrando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _meditaciones.dispose();
    super.dispose();
  }

  void _cambiar(VoidCallback cambio) => setState(() {
        cambio();
        _hayCambios = true;
      });

  List<String> get _lineas => [
        for (final linea in _meditaciones.text.split('\n'))
          if (linea.trim().isNotEmpty) linea.trim(),
      ];

  void _guardar() {
    if (_cerrando) return;
    if (!_formulario.currentState!.validate()) return;
    final FuenteMisterios fuente = switch (_opcion) {
      _Opcion.ninguno => SinMisterios(vueltas: _vueltas),
      _Opcion.delDia => const MisteriosDelDia(),
      _Opcion.grupo => GrupoMisterios(_grupo),
      _Opcion.propias => MeditacionesPropias(_lineas),
    };
    _cerrando = true;
    Navigator.of(context).pop(widget.parte.copyWith(nombre: _nombre.text.trim(), misterios: fuente));
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return PopScope<ParteRosario>(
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
            maxScaleFactor: 1.3,
            child: const FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text('Editar parte')),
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
                        onChanged: (_) => _cambiar(() {}),
                        decoration: const InputDecoration(labelText: 'Nombre de la parte', border: OutlineInputBorder(), counterText: ''),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe un nombre' : null,
                      ),
                      const SizedBox(height: AppTokens.espacioL),
                      Text('Meditar en cada vuelta', style: textos.titleSmall?.copyWith(color: esquema.primary)),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: RadioGroup<_Opcion>(
                          groupValue: _opcion,
                          onChanged: (valor) => _cambiar(() => _opcion = valor!),
                          child: const Column(
                            children: [
                              RadioListTile<_Opcion>(value: _Opcion.ninguno, title: Text('Ninguno')),
                              RadioListTile<_Opcion>(value: _Opcion.delDia, title: Text('Misterios del día')),
                              RadioListTile<_Opcion>(value: _Opcion.grupo, title: Text('Un grupo fijo')),
                              RadioListTile<_Opcion>(value: _Opcion.propias, title: Text('Mis meditaciones')),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.espacioM),
                      ..._detalle(textos, esquema),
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

  List<Widget> _detalle(TextTheme textos, ColorScheme esquema) {
    final ayuda = textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant);
    return switch (_opcion) {
        _Opcion.ninguno => [
            Text('Vueltas', style: textos.titleSmall?.copyWith(color: esquema.primary)),
            const SizedBox(height: AppTokens.espacioS),
            SelectorNumero(
              valor: _vueltas,
              minimo: 1,
              maximo: LimitesBiblioteca.vueltas,
              etiqueta: 'Vueltas',
              onCambio: (valor) => _cambiar(() => _vueltas = valor),
            ),
          ],
        _Opcion.delDia => [Text('5 vueltas, una por cada misterio.', style: ayuda)],
        _Opcion.grupo => [
            DropdownButtonFormField<TipoMisterio>(
              initialValue: _grupo,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Misterios', border: OutlineInputBorder()),
              items: [
                for (final tipo in TipoMisterio.values) DropdownMenuItem(value: tipo, child: Text(tipo.nombre)),
              ],
              onChanged: (valor) => _cambiar(() => _grupo = valor!),
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('5 vueltas, una por cada misterio.', style: ayuda),
          ],
        _Opcion.propias => [
            TextFormField(
              controller: _meditaciones,
              minLines: 5,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _cambiar(() {}),
              decoration: const InputDecoration(
                labelText: 'Escribe una meditación por renglón',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (_) {
                if (_lineas.isEmpty) return 'Escribe al menos una meditación';
                if (_lineas.length > LimitesBiblioteca.vueltas) return 'El máximo es de ${LimitesBiblioteca.vueltas} meditaciones';
                return null;
              },
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('Cada meditación es una vuelta.', style: ayuda),
          ],
      };
  }
}
