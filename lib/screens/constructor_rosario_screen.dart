import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/camino_cuentas.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import 'editor_bloque_screen.dart';
import 'editor_parte_libre_screen.dart';

/// Empieza a rezar [rosario] y regresa a la pantalla principal, que muestra el rezo.
void rezarRosario(BuildContext context, Rosario rosario) {
  final oraciones = context.read<BibliotecaService>().mapaOraciones;
  context.read<RosarioSession>().comenzar(rosario: rosario, oraciones: oraciones);
  Navigator.of(context).popUntil((ruta) => ruta.isFirst);
}

enum _AccionParte { subir, bajar, duplicar, eliminar }

/// Un rosario como tarjetas en orden, unidas por un camino de cuentas. Los protegidos se ven sin poder editarse.
class ConstructorRosarioScreen extends StatefulWidget {
  const ConstructorRosarioScreen({super.key, required this.rosarioId});

  final String rosarioId;

  @override
  State<ConstructorRosarioScreen> createState() => _ConstructorRosarioScreenState();
}

class _ConstructorRosarioScreenState extends State<ConstructorRosarioScreen> {
  /// Hay un editor, un diálogo o un guardado en curso: un segundo toque no lo repite.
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

  /// El rosario tal como está guardado ahora: mientras un editor estuvo abierto pudo cambiar (por ejemplo, con
  /// "Deshacer").
  Rosario? _actual() => context.read<BibliotecaService>().rosarioPorId(widget.rosarioId);

  /// Guarda el cambio.
  Future<void> _aplicar(Rosario nuevo) => context.read<BibliotecaService>().guardarRosario(nuevo);

  /// Quita la parte y ofrece devolverla. "Deshacer" repone solo esa parte: lo que se haya cambiado después se queda.
  Future<void> _eliminar(Rosario r, ParteRosario parte) async {
    final biblioteca = context.read<BibliotecaService>();
    final mensajero = ScaffoldMessenger.of(context);
    final indice = r.partes.indexWhere((p) => p.id == parte.id);
    await biblioteca.guardarRosario(quitarParte(r, parte.id));
    if (!mounted) return;
    // Con lector de pantalla, más tiempo para llegar al botón.
    final duracion = Duration(seconds: MediaQuery.accessibleNavigationOf(context) ? 20 : 10);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        // Debe expirar: así "Deshacer" nunca repone datos viejos más adelante.
        persist: false,
        duration: duracion,
        content: Row(
          children: [
            Expanded(child: Text('Se eliminó "${parte.nombre}"')),
            // Con letra muy grande comparte el ancho con el aviso: la etiqueta se reduce en lugar de desbordar.
            Flexible(
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.inversePrimary),
                onPressed: () {
                  mensajero.hideCurrentSnackBar();
                  final actual = biblioteca.rosarioPorId(widget.rosarioId);
                  if (actual == null || actual.partes.any((p) => p.id == parte.id)) return;
                  final partes = [...actual.partes]..insert(indice.clamp(0, actual.partes.length), parte);
                  biblioteca.guardarRosario(actual.copyWith(partes: partes));
                },
                child: const EtiquetaBoton('Deshacer'),
              ),
            ),
          ],
        ),
      ));
  }

  Future<void> _renombrar() => _unaVez(() async {
        final inicial = _actual()?.nombre ?? '';
        final nombre = await pedirNombre(context, titulo: 'Nombre del rosario', inicial: inicial);
        if (nombre == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(actual.copyWith(nombre: nombre));
      });

  /// Abre el editor de una parte nueva; la parte se agrega solo si se guarda.
  Future<void> _agregar(Future<ParteRosario?> Function(BibliotecaService biblioteca) abrirEditor) => _unaVez(() async {
        final parte = await abrirEditor(context.read<BibliotecaService>());
        if (parte == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(agregarParte(actual, parte));
      });

  Future<void> _agregarMisterios() => _agregar(
        (biblioteca) => EditorBloqueScreen.abrir(context, BloqueMisterios(id: biblioteca.nuevoId()), nuevo: true),
      );

  Future<void> _agregarOraciones() => _agregar(
        (biblioteca) => EditorParteLibreScreen.abrir(
          context,
          ParteLibre(id: biblioteca.nuevoId(), nombre: '', elementos: const [], misterios: const SinMisterios()),
          nueva: true,
        ),
      );

  Future<void> _editar(ParteRosario parte) => _unaVez(() async {
        final Future<ParteRosario?> abierto = switch (parte) {
          BloqueMisterios() => EditorBloqueScreen.abrir(context, parte),
          ParteLibre() => EditorParteLibreScreen.abrir(context, parte),
        };
        final editada = await abierto;
        if (editada == null || !mounted) return;
        final actual = _actual();
        if (actual == null) return;
        await _aplicar(reemplazarParte(actual, editada));
      });

  Future<void> _alElegir(Rosario r, int i, _AccionParte accion) => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final parte = r.partes[i];
        switch (accion) {
          case _AccionParte.subir:
            await _aplicar(moverParte(r, i, i - 1));
          case _AccionParte.bajar:
            await _aplicar(moverParte(r, i, i + 1));
          case _AccionParte.duplicar:
            await _aplicar(insertarDespues(r, parte.id, biblioteca.copiarParte(parte)));
          case _AccionParte.eliminar:
            await _eliminar(r, parte);
        }
      });

  Future<void> _crearMiVersion(Rosario r) => _unaVez(() async {
        final biblioteca = context.read<BibliotecaService>();
        final navegador = Navigator.of(context);
        final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: r.nombre, accion: 'Crear');
        if (nombre == null || !mounted) return;
        final copia = await biblioteca.crearRosario(nombre, base: r);
        if (!mounted) return;
        navegador.pushReplacement(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: copia.id)));
      });

  /// Con [motivo], el botón está desactivado y al tocarlo un tooltip dice por qué (aunque el aviso de la lista
  /// haya quedado fuera de la pantalla).
  Widget _botonRezar(BuildContext context, Rosario rosario, String? motivo) {
    final boton = FilledButton(
      onPressed: motivo == null ? () => rezarRosario(context, rosario) : null,
      child: const EtiquetaBoton('Rezar'),
    );
    if (motivo == null) return boton;
    return Tooltip(message: motivo, triggerMode: TooltipTriggerMode.tap, child: boton);
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final rosario = biblioteca.rosarioPorId(widget.rosarioId);
    if (rosario == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.espacioL),
            child: Text(
              'Este rosario ya no existe.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      );
    }
    final editable = !rosario.esProtegido;
    final oraciones = biblioteca.mapaOraciones;
    final motivo = motivoParaNoRezar(rosario, oraciones);
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final partes = rosario.partes;
    final lleno = partes.length >= LimitesBiblioteca.partes;
    final relleno = EdgeInsets.fromLTRB(
      AppTokens.espacioM + margen,
      AppTokens.espacioM,
      AppTokens.espacioM + margen,
      AppTokens.entreTarjetas + MediaQuery.paddingOf(context).bottom,
    );

    // Cada tarjeta, menos la primera, cuelga de la anterior por un tramo del camino.
    Widget tarjeta(int i) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (i > 0) const EnlaceCuentas(),
            _TarjetaParte(
              parte: partes[i],
              indice: i,
              total: partes.length,
              resumen: resumenParte(partes[i], oraciones),
              editable: editable,
              puedeDuplicar: !lleno,
              onEditar: () => _editar(partes[i]),
              onAccion: (accion) => _alElegir(rosario, i, accion),
            ),
          ],
        );

    final aviso = motivo == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.espacioM),
            child: Text(motivo, textAlign: TextAlign.center, style: AppTheme.resumen(context)),
          );

    return Scaffold(
      appBar: AppBar(
        title: editable ? _TituloEditable(nombre: rosario.nombre, onTap: _renombrar) : Text(rosario.nombre),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.espacioM + margen,
            AppTokens.espacioS,
            AppTokens.espacioM + margen,
            AppTokens.espacioS,
          ),
          // Una sola fila: con letra grande y poca altura, dos filas dejarían sin lugar a la lista.
          child: Row(
            children: [
              if (!editable) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _crearMiVersion(rosario),
                    child: const EtiquetaBoton('Crear mi versión'),
                  ),
                ),
                const SizedBox(width: AppTokens.espacioS),
              ],
              Expanded(child: _botonRezar(context, rosario, motivo)),
            ],
          ),
        ),
      ),
      body: editable
          ? ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: relleno,
              header: aviso,
              footer: _Agregar(lleno: lleno, onMisterios: _agregarMisterios, onOraciones: _agregarOraciones),
              itemCount: partes.length,
              onReorderItem: (desde, hasta) => _aplicar(moverParte(rosario, desde, hasta)),
              // Mantener presionada la tarjeta la arrastra; el asa y el menú son las otras dos formas.
              itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                key: ValueKey(partes[i].id),
                index: i,
                child: tarjeta(i),
              ),
            )
          : ListView(
              padding: relleno,
              children: [
                ?aviso,
                for (var i = 0; i < partes.length; i++) tarjeta(i),
              ],
            ),
    );
  }
}

/// El nombre del rosario en la barra: tocarlo permite cambiarlo.
class _TituloEditable extends StatelessWidget {
  const _TituloEditable({required this.nombre, required this.onTap});

  final String nombre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: '$nombre. Cambiar nombre',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radioS),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.botonNormal),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: AppTokens.espacioS),
              const Icon(Icons.edit_outlined, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una parte del rosario: su nombre, lo que reza en palabras y, si se puede editar, sus acciones.
class _TarjetaParte extends StatelessWidget {
  const _TarjetaParte({
    required this.parte,
    required this.indice,
    required this.total,
    required this.resumen,
    required this.editable,
    required this.puedeDuplicar,
    required this.onEditar,
    required this.onAccion,
  });

  final ParteRosario parte;
  final int indice;
  final int total;
  final String resumen;
  final bool editable;
  final bool puedeDuplicar;
  final VoidCallback onEditar;
  final ValueChanged<_AccionParte> onAccion;

  @override
  Widget build(BuildContext context) {
    final posicion = 'Parte ${indice + 1}\u00A0de\u00A0$total';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.dentroDeTarjeta),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (editable)
                  ReorderableDragStartListener(
                    index: indice,
                    child: const ExcludeSemantics(
                      child: SizedBox.square(dimension: AppTokens.botonNormal, child: Icon(Icons.drag_indicator)),
                    ),
                  ),
                Expanded(
                  child: Text(parte.nombre, style: AppTheme.tituloTarjeta(context), semanticsLabel: '$posicion: ${parte.nombre}'),
                ),
                if (editable)
                  PopupMenuButton<_AccionParte>(
                    tooltip: 'Opciones de ${parte.nombre}',
                    onSelected: onAccion,
                    itemBuilder: (_) => [
                      if (indice > 0) const PopupMenuItem(value: _AccionParte.subir, child: Text('Mover arriba')),
                      if (indice < total - 1) const PopupMenuItem(value: _AccionParte.bajar, child: Text('Mover abajo')),
                      if (puedeDuplicar) const PopupMenuItem(value: _AccionParte.duplicar, child: Text('Duplicar')),
                      const PopupMenuItem(value: _AccionParte.eliminar, child: Text('Eliminar')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text(resumen, style: AppTheme.resumen(context)),
            if (editable) ...[
              const SizedBox(height: AppTokens.espacioS),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  container: true,
                  button: true,
                  label: 'Editar ${parte.nombre}',
                  onTap: onEditar,
                  excludeSemantics: true,
                  child: TextButton.icon(
                    onPressed: onEditar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const EtiquetaBoton('Editar'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Al final de la lista: agregar un bloque de misterios o una parte de oraciones.
class _Agregar extends StatelessWidget {
  const _Agregar({required this.lleno, required this.onMisterios, required this.onOraciones});

  final bool lleno;
  final VoidCallback onMisterios;
  final VoidCallback onOraciones;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.entreTarjetas),
      child: lleno
          ? Text(
              'Llegaste al máximo de ${LimitesBiblioteca.partes} partes. Para agregar otra, elimina alguna.',
              style: AppTheme.resumen(context),
            )
          : Wrap(
              spacing: AppTokens.espacioS,
              runSpacing: AppTokens.espacioS,
              children: [
                OutlinedButton.icon(onPressed: onMisterios, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar misterios')),
                OutlinedButton.icon(onPressed: onOraciones, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar oraciones')),
              ],
            ),
    );
  }
}
