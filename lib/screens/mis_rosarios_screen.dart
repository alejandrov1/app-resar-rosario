import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import 'constructor_rosario_screen.dart';

/// El tradicional, las plantillas y los rosarios propios.
class MisRosariosScreen extends StatefulWidget {
  const MisRosariosScreen({super.key});

  @override
  State<MisRosariosScreen> createState() => _MisRosariosScreenState();
}

class _MisRosariosScreenState extends State<MisRosariosScreen> {
  // Evita crear dos rosarios con un doble toque.
  bool _creando = false;

  Future<void> _crear() async {
    if (_creando) return;
    _creando = true;
    try {
      await _flujoCrear();
    } finally {
      _creando = false;
    }
  }

  Future<void> _flujoCrear() async {
    final biblioteca = context.read<BibliotecaService>();
    final navegador = Navigator.of(context);
    final desdeOtro = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('Empezar en blanco'),
                onTap: () => Navigator.pop(hoja, false),
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Partir de una plantilla o del tradicional'),
                onTap: () => Navigator.pop(hoja, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (desdeOtro == null || !mounted) return;

    Rosario? base;
    if (desdeOtro) {
      base = await showDialog<Rosario>(
        context: context,
        builder: (dialogo) => SimpleDialog(
          title: const Text('Partir de'),
          children: [
            for (final r in [rosarioTradicional, ...biblioteca.plantillas])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogo, r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioS),
                  child: Text(r.nombre),
                ),
              ),
          ],
        ),
      );
      if (base == null || !mounted) return;
    }

    final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: base?.nombre ?? '', accion: 'Crear');
    if (nombre == null || !mounted) return;
    final creado = await biblioteca.crearRosario(nombre, base: base);
    if (!mounted) return;
    navegador.push(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: creado.id)));
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final plantillas = biblioteca.plantillas;
    final propios = biblioteca.rosariosPropios;

    Widget titulo(String texto) => Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.only(top: AppTokens.espacioL, bottom: AppTokens.espacioS),
            child: Text(texto, style: textos.titleSmall?.copyWith(color: esquema.primary)),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Mis rosarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crear,
        icon: const Icon(Icons.add),
        label: const EtiquetaBoton('Crear rosario'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioS,
          AppTokens.espacioM + margen,
          MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (biblioteca.datosRecuperados) const _Aviso('Tus datos estaban dañados. Se recuperó lo que fue posible.'),
          if (biblioteca.errorAlGuardar)
            const _Aviso('No se pudieron guardar tus últimos cambios. Revisa el espacio libre de tu teléfono.'),
          _TarjetaRosario(rosario: rosarioTradicional),
          if (plantillas.isNotEmpty) ...[
            titulo('Plantillas'),
            for (final r in plantillas) _TarjetaRosario(rosario: r),
          ],
          titulo('Mis rosarios'),
          if (propios.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioM),
              child: Text(
                'Toca «Crear rosario» para armar el tuyo.',
                style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
              ),
            ),
          for (final r in propios) _TarjetaRosario(rosario: r),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      color: esquema.secondaryContainer,
      margin: const EdgeInsets.only(bottom: AppTokens.espacioS),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.espacioM),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: esquema.onSecondaryContainer),
            const SizedBox(width: AppTokens.espacioS),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: esquema.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRosario extends StatefulWidget {
  const _TarjetaRosario({required this.rosario});

  final Rosario rosario;

  @override
  State<_TarjetaRosario> createState() => _TarjetaRosarioState();
}

class _TarjetaRosarioState extends State<_TarjetaRosario> {
  // Evita abrir dos veces el constructor con un doble toque.
  bool _abriendo = false;

  Future<void> _abrir() async {
    if (_abriendo) return;
    _abriendo = true;
    try {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: widget.rosario.id)),
      );
    } finally {
      _abriendo = false;
    }
  }

  Future<void> _eliminar() async {
    final biblioteca = context.read<BibliotecaService>();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('Eliminar rosario'),
        content: Text('¿Quieres eliminar "${widget.rosario.nombre}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Eliminar')),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmado ?? false) await biblioteca.eliminarRosario(widget.rosario.id);
  }

  @override
  Widget build(BuildContext context) {
    final rosario = widget.rosario;
    final biblioteca = context.watch<BibliotecaService>();
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final pasos = construirPasos(rosario: rosario, oraciones: biblioteca.mapaOraciones).length;
    final partes = rosario.partes.length;
    final resumen = '${partes == 1 ? '1 parte' : '$partes partes'}, ${pasos == 1 ? '1 paso' : '$pasos pasos'}';
    final sePuedeRezar = motivoParaNoRezar(rosario, biblioteca.mapaOraciones) == null;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.espacioS),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _abrir,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.espacioM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // El icono va en un círculo: distingue de un vistazo lo protegido de lo propio.
                  DecoratedBox(
                    decoration: BoxDecoration(color: esquema.primaryContainer, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.espacioS),
                      child: Icon(
                        rosario.esProtegido ? Icons.lock_outline : Icons.favorite_border,
                        color: esquema.onPrimaryContainer,
                        semanticLabel: rosario.esProtegido ? 'Protegido' : 'Propio',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.espacioM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rosario.nombre, style: textos.titleMedium),
                        Text(resumen, style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.espacioS),
              Wrap(
                spacing: AppTokens.espacioXS,
                runSpacing: AppTokens.espacioXS,
                children: [
                  FilledButton(
                    onPressed: sePuedeRezar ? () => rezarRosario(context, rosario) : null,
                    child: const EtiquetaBoton('Rezar'),
                  ),
                  if (!rosario.esProtegido) ...[
                    TextButton(
                      onPressed: () => biblioteca.duplicarRosario(rosario.id),
                      child: const EtiquetaBoton('Duplicar'),
                    ),
                    TextButton(
                      onPressed: _eliminar,
                      style: TextButton.styleFrom(foregroundColor: esquema.error),
                      child: const EtiquetaBoton('Eliminar'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
