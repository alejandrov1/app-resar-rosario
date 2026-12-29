import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/consejos.dart';
import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/camino_cuentas.dart';
import '../widgets/consejos_pantalla.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_meditacion.dart';
import '../widgets/pedir_nombre.dart';
import '../widgets/titulo_tarjeta.dart';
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

  Future<void> _editar(ParteRosario parte) => _unaVez(() => _abrirEditor(parte));

  /// Abre el editor de [parte] y guarda lo que devuelva. No usa la bandera: quien lo llama ya la tiene puesta.
  Future<void> _abrirEditor(ParteRosario parte) async {
    final Future<ParteRosario?> abierto = switch (parte) {
      BloqueMisterios() => EditorBloqueScreen.abrir(context, parte),
      ParteLibre() => EditorParteLibreScreen.abrir(context, parte),
    };
    final editada = await abierto;
    if (editada == null || !mounted) return;
    final actual = _actual();
    if (actual == null) return;
    await _aplicar(reemplazarParte(actual, editada));
  }

  /// El conjunto [id] tal como está guardado ahora.
  BloqueMisterios? _conjunto(String id) => _actual()?.partes.whereType<BloqueMisterios>().where((b) => b.id == id).firstOrNull;

  /// Un misterio más al final del conjunto [id]. Con meditaciones pide qué se medita; con un grupo completo explica
  /// el límite y ofrece cambiar el anuncio.
  Future<void> _agregarMisterio(String id) => _unaVez(() async {
        final bloque = _conjunto(id);
        if (bloque == null) return;
        if (!puedeAgregarMisterio(bloque)) {
          final cambiar = await _explicarLimite(bloque);
          if (cambiar && mounted) await _abrirEditor(bloque);
          return;
        }
        var meditacion = '';
        if (bloque.anuncio is AnuncioMeditaciones) {
          final texto = await pedirMeditacion(context, numero: bloque.cantidad + 1);
          if (texto == null || !mounted) return;
          meditacion = texto;
        }
        final actual = _actual();
        final vigente = _conjunto(id);
        if (actual == null || vigente == null) return;
        await _aplicar(reemplazarParte(actual, agregarMisterio(vigente, meditacion: meditacion)));
      });

  /// Un grupo tiene 5 misterios. Devuelve `true` si la persona quiere cambiar el anuncio.
  Future<bool> _explicarLimite(BloqueMisterios bloque) async {
    final titulo = switch (bloque.anuncio) {
      AnuncioGrupo(:final tipo) => 'Los misterios ${tipo.nombre.toLowerCase()} son 5.',
      _ => 'Los misterios del día son 5.',
    };
    final cambiar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: Text(titulo),
        content: const Text('Para agregar otro misterio, cambia el anuncio a «Mis meditaciones» o a «No».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Cambiar el anuncio')),
        ],
      ),
    );
    return cambiar ?? false;
  }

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
    final hoy = context.read<RosarioSession>().hoy;
    final delDia = misterioDelDia(hoy);
    final avisoHoy = 'Hoy, ${nombreDelDia(hoy).toLowerCase()}: ${delDia.nombre.toLowerCase()}';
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
              misterios: switch (partes[i]) {
                final BloqueMisterios b => nombresMisterios(b, delDia),
                ParteLibre() => const [],
              },
              avisoHoy: switch (partes[i]) {
                BloqueMisterios(anuncio: AnuncioDelDia()) => avisoHoy,
                _ => null,
              },
              onAgregarMisterio: switch (partes[i]) {
                final BloqueMisterios b when editable => () => _agregarMisterio(b.id),
                _ => null,
              },
              maximoMisterios: switch (partes[i]) {
                final BloqueMisterios b => b.cantidad >= LimitesBiblioteca.misterios,
                ParteLibre() => false,
              },
            ),
          ],
        );

    final aviso = motivo == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.espacioM),
            child: Text(motivo, textAlign: TextAlign.center, style: AppTheme.resumen(context)),
          );

    final pantalla = Scaffold(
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
              Expanded(child: EvitarConsejo(child: _botonRezar(context, rosario, motivo))),
            ],
          ),
        ),
      ),
      body: editable
          ? ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: relleno,
              header: aviso,
              footer: _Agregar(
                lleno: lleno,
                tieneMisterios: partes.any((p) => p is BloqueMisterios),
                onMisterios: _agregarMisterios,
                onOraciones: _agregarOraciones,
              ),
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
    return ConsejosPantalla(
      consejos: [if (editable && partes.length >= 2) Consejo.constructorOrden],
      child: pantalla,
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
    this.misterios = const [],
    this.avisoHoy,
    this.onAgregarMisterio,
    this.maximoMisterios = false,
  });

  final ParteRosario parte;
  final int indice;
  final int total;
  final String resumen;
  final bool editable;
  final bool puedeDuplicar;
  final VoidCallback onEditar;
  final ValueChanged<_AccionParte> onAccion;

  /// Los misterios de un conjunto, en orden; vacía en una parte libre.
  final List<String> misterios;

  /// "Hoy, lunes: gozosos" cuando el conjunto anuncia los del día.
  final String? avisoHoy;

  /// `null` si no se puede agregar (parte libre o rosario protegido).
  final VoidCallback? onAgregarMisterio;

  /// El conjunto ya tiene 20 misterios.
  final bool maximoMisterios;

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
                    child: ExcludeSemantics(child: indice == 0 ? const _AsaConConsejo() : const _Asa()),
                  ),
                Expanded(
                  child: TituloTarjeta(parte.nombre, semanticsLabel: '$posicion: ${parte.nombre}'),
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
            if (misterios.isNotEmpty) ...[
              const SizedBox(height: AppTokens.espacioS),
              if (avisoHoy case final aviso?) Text(aviso, style: AppTheme.resumen(context)),
              for (var m = 0; m < misterios.length; m++)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.espacioXS),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${m + 1}.', style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(width: AppTokens.espacioS),
                      Expanded(child: Text(misterios[m], style: Theme.of(context).textTheme.bodyLarge)),
                    ],
                  ),
                ),
            ],
            if (onAgregarMisterio case final agregar?) ...[
              const SizedBox(height: AppTokens.espacioS),
              if (maximoMisterios)
                Text('Llegaste al máximo de ${LimitesBiblioteca.misterios} misterios.', style: AppTheme.resumen(context))
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: agregar,
                    icon: const Icon(Icons.add),
                    label: const EtiquetaBoton('Agregar otro misterio'),
                  ),
                ),
            ],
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

/// De aquí se arrastra la parte.
class _Asa extends StatelessWidget {
  const _Asa();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: AppTokens.botonNormal, child: Icon(Icons.drag_indicator));
}

/// El asa de la primera parte, que es la que explica el consejo. Se cierra al empezar a arrastrar.
class _AsaConConsejo extends StatelessWidget {
  const _AsaConConsejo();

  @override
  Widget build(BuildContext context) => AnclaConsejo(
        consejo: Consejo.constructorOrden,
        builder: (_, usar) => Listener(onPointerDown: (_) => usar(), child: const _Asa()),
      );
}

/// Al final de la lista: agregar oraciones y, si el rosario no tiene misterios, un conjunto de misterios.
class _Agregar extends StatelessWidget {
  const _Agregar({required this.lleno, required this.tieneMisterios, required this.onMisterios, required this.onOraciones});

  final bool lleno;
  final bool tieneMisterios;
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
                if (!tieneMisterios)
                  OutlinedButton.icon(onPressed: onMisterios, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar misterios')),
                OutlinedButton.icon(onPressed: onOraciones, icon: const Icon(Icons.add), label: const EtiquetaBoton('Agregar oraciones')),
              ],
            ),
    );
  }
}
