import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../logic/consejos.dart';
import '../logic/edicion_rosario.dart';
import '../logic/rosario_de_inicio.dart';
import '../logic/rosario_session.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/boton_destructivo.dart';
import '../widgets/consejos_pantalla.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import '../widgets/preguntar_anuncio.dart';
import '../widgets/titulo_seccion.dart';
import '../widgets/titulo_tarjeta.dart';
import 'constructor_rosario_screen.dart';

enum _AccionRosario { usarEnInicio, duplicar, eliminar }

/// El tradicional y los rosarios propios.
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

  /// Cancelar en cualquier paso no crea nada.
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
                subtitle: const Text('Con 5 misterios listos para rezar'),
                onTap: () => Navigator.pop(hoja, false),
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('A partir de un rosario existente'),
                subtitle: const Text('Haz tu versión de un rosario que ya existe'),
                onTap: () => Navigator.pop(hoja, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (desdeOtro == null || !mounted) return;

    final Rosario creado;
    if (desdeOtro) {
      final base = await showDialog<Rosario>(
        context: context,
        builder: (dialogo) => SimpleDialog(
          title: const Text('A partir de'),
          children: [
            for (final r in [rosarioTradicional, ...biblioteca.rosariosPropios])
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
      final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: base.nombre, accion: 'Crear');
      if (nombre == null || !mounted) return;
      creado = await biblioteca.crearRosario(nombre, base: base);
    } else {
      final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', accion: 'Siguiente');
      if (nombre == null || !mounted) return;
      final anunciar = await preguntarAnuncioDelDia(context);
      if (anunciar == null || !mounted) return;
      creado = await biblioteca.crearRosarioEnBlanco(nombre, anunciarMisteriosDelDia: anunciar);
    }
    if (!mounted) return;
    navegador.push(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: creado.id)));
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final propios = biblioteca.rosariosPropios;
    final deInicio = rosarioDeInicio(
      id: context.watch<PreferencesService>().rosarioDeInicio,
      propios: propios,
      oraciones: biblioteca.mapaOraciones,
    ).id;

    List<Widget> tarjetas(List<Rosario> rosarios) => [
          for (var i = 0; i < rosarios.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.entreTarjetas),
            _TarjetaRosario(key: ValueKey(rosarios[i].id), rosario: rosarios[i], deInicio: rosarios[i].id == deInicio),
          ],
        ];

    final pantalla = Scaffold(
      appBar: AppBar(title: const Text('Mis rosarios')),
      floatingActionButton: AnclaConsejo(
        consejo: Consejo.rosariosCrear,
        builder: (_, usar) => FloatingActionButton.extended(
          onPressed: () {
            usar();
            _crear();
          },
          icon: const Icon(Icons.add),
          label: const EtiquetaBoton('Crear rosario'),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (biblioteca.datosRecuperados)
            const _Aviso(
              'Tus datos estaban dañados. Se recuperó lo que fue posible. Revisa tus rosarios y tus oraciones.',
            ),
          if (biblioteca.errorAlGuardar)
            const _Aviso('No se pudieron guardar tus últimos cambios. Revisa el espacio libre de tu teléfono.'),
          _TarjetaRosario(rosario: rosarioTradicional, deInicio: deInicio == rosarioTradicional.id),
          const SizedBox(height: AppTokens.entreTarjetas),
          const TituloSeccion('Mis rosarios'),
          if (propios.isEmpty)
            Text('Toca «Crear rosario» para armar el tuyo.', style: AppTheme.resumen(context))
          else
            ...tarjetas(propios),
        ],
      ),
    );
    return ConsejosPantalla(consejos: const [Consejo.rosariosCrear], child: pantalla);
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
      margin: const EdgeInsets.only(bottom: AppTokens.espacioM),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: esquema.onSecondaryContainer),
            const SizedBox(width: AppTokens.espacioS),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: esquema.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRosario extends StatefulWidget {
  const _TarjetaRosario({super.key, required this.rosario, required this.deInicio});

  final Rosario rosario;

  /// Si es el que empieza con «Comenzar a Rezar».
  final bool deInicio;

  @override
  State<_TarjetaRosario> createState() => _TarjetaRosarioState();
}

class _TarjetaRosarioState extends State<_TarjetaRosario> {
  /// Evita abrir dos veces el constructor, duplicar dos veces o pedir dos veces el borrado con un doble toque.
  bool _ocupado = false;

  Future<void> _unaVez(Future<void> Function() accion) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      await accion();
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _abrir() => _unaVez(() => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: widget.rosario.id)),
      ));

  Future<void> _eliminar() => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final confirmado = await showDialog<bool>(
          context: context,
          builder: (dialogo) => AlertDialog(
            scrollable: true,
            title: const Text('Eliminar rosario'),
            content: Text('¿Quieres eliminar "${widget.rosario.nombre}"?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
              BotonDestructivo(texto: 'Eliminar', onPressed: () => Navigator.pop(dialogo, true)),
            ],
          ),
        );
        if (!mounted || !(confirmado ?? false)) return;
        await biblioteca.eliminarRosario(widget.rosario.id);
      });

  void _alElegir(_AccionRosario accion) {
    switch (accion) {
      case _AccionRosario.usarEnInicio:
        context.read<PreferencesService>().elegirRosarioDeInicio(widget.rosario.id);
      case _AccionRosario.duplicar:
        _unaVez(() => context.read<BibliotecaService>().duplicarRosario(widget.rosario.id));
      case _AccionRosario.eliminar:
        _eliminar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rosario = widget.rosario;
    final biblioteca = context.watch<BibliotecaService>();
    final esquema = Theme.of(context).colorScheme;
    final oraciones = biblioteca.mapaOraciones;
    final pasos = construirPasos(rosario: rosario, oraciones: oraciones).length;
    final partes = rosario.partes.length;
    final resumen = '${partes == 1 ? '1 parte' : '$partes partes'}, ${pasos == 1 ? '1 paso' : '$pasos pasos'}';
    final sePuedeRezar = motivoParaNoRezar(rosario, oraciones) == null;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _abrir,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                        TituloTarjeta(rosario.nombre),
                        const SizedBox(height: AppTokens.espacioXS),
                        Text(resumen, style: AppTheme.resumen(context)),
                        if (widget.deInicio) ...[
                          const SizedBox(height: AppTokens.espacioXS),
                          const _MarcaDeInicio(),
                        ],
                      ],
                    ),
                  ),
                  if (!rosario.esProtegido)
                    PopupMenuButton<_AccionRosario>(
                      tooltip: 'Opciones de ${rosario.nombre}',
                      onSelected: _alElegir,
                      itemBuilder: (_) => [
                        if (sePuedeRezar && !widget.deInicio)
                          const PopupMenuItem(
                            value: _AccionRosario.usarEnInicio,
                            child: Text('Usar en Comenzar a Rezar'),
                          ),
                        const PopupMenuItem(value: _AccionRosario.duplicar, child: Text('Duplicar')),
                        const PopupMenuItem(value: _AccionRosario.eliminar, child: Text('Eliminar')),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.espacioM),
              Wrap(
                spacing: AppTokens.espacioS,
                runSpacing: AppTokens.espacioS,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: sePuedeRezar ? () => rezarRosario(context, rosario) : null,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const EtiquetaBoton('Rezar'),
                  ),
                  // La tarjeta del tradicional no tiene menú: aquí se vuelve a elegir.
                  if (rosario.esProtegido && !widget.deInicio)
                    TextButton(
                      onPressed: () => context.read<PreferencesService>().elegirRosarioDeInicio(null),
                      child: const EtiquetaBoton('Usar en Comenzar a Rezar'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marca de la tarjeta del rosario que empieza con «Comenzar a Rezar».
class _MarcaDeInicio extends StatelessWidget {
  const _MarcaDeInicio();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(Icons.play_circle_outline, size: 18, color: color),
        const SizedBox(width: AppTokens.espacioXS),
        Flexible(
          child: Text(
            'Empieza con «Comenzar a Rezar»',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
