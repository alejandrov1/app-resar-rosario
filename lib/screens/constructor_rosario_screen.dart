import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/edicion_rosario.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../models/rosario.dart';
import '../services/biblioteca_service.dart';
import '../theme/app_tokens.dart';
import '../widgets/camino_cuentas.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/pedir_nombre.dart';
import '../widgets/selector_numero.dart';
import 'editor_parte_screen.dart';
import 'mis_oraciones_screen.dart';
import 'oracion_form_screen.dart';

/// Empieza a rezar [rosario] y regresa a la pantalla principal, que muestra el rezo.
void rezarRosario(BuildContext context, Rosario rosario) {
  final oraciones = context.read<BibliotecaService>().mapaOraciones;
  context.read<RosarioSession>().comenzar(rosario: rosario, oraciones: oraciones);
  Navigator.of(context).popUntil((ruta) => ruta.isFirst);
}

/// Un rosario como camino de cuentas. Los protegidos se ven sin poder editarse.
class ConstructorRosarioScreen extends StatefulWidget {
  const ConstructorRosarioScreen({super.key, required this.rosarioId});

  final String rosarioId;

  @override
  State<ConstructorRosarioScreen> createState() => _ConstructorRosarioScreenState();
}

class _ConstructorRosarioScreenState extends State<ConstructorRosarioScreen> {
  final Set<String> _abiertas = {};

  /// Guarda el cambio. Con [aviso], ofrece deshacerlo.
  Future<void> _aplicar(Rosario anterior, Rosario nuevo, {String? aviso}) async {
    final biblioteca = context.read<BibliotecaService>();
    final mensajero = ScaffoldMessenger.of(context);
    await biblioteca.guardarRosario(nuevo);
    if (aviso == null) return;
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: Text(aviso),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => biblioteca.guardarRosario(anterior)),
      ));
  }

  Future<void> _renombrar(Rosario r) async {
    final nombre = await pedirNombre(context, titulo: 'Nombre del rosario', inicial: r.nombre);
    if (nombre == null || !mounted) return;
    await _aplicar(r, r.copyWith(nombre: nombre));
  }

  Future<void> _agregarParte(Rosario r) async {
    final biblioteca = context.read<BibliotecaService>();
    final nombre = await pedirNombre(context, titulo: 'Nueva parte', accion: 'Agregar');
    if (nombre == null || !mounted) return;
    final parte = ParteRosario(
      id: biblioteca.nuevoId(),
      nombre: nombre,
      elementos: const [],
      misterios: const SinMisterios(),
    );
    setState(() => _abiertas.add(parte.id));
    await _aplicar(r, agregarParte(r, parte));
  }

  Future<void> _agregarOracion(Rosario r, ParteRosario parte) async {
    final biblioteca = context.read<BibliotecaService>();
    final oracion = await MisOracionesScreen.elegirOracion(context);
    if (oracion == null || !mounted) return;
    final elemento = ElementoParte(id: biblioteca.nuevoId(), oracionId: oracion.id);
    await _aplicar(r, reemplazarParte(r, agregarElemento(parte, elemento)));
  }

  Future<void> _duplicarParte(Rosario r, ParteRosario parte) async {
    final biblioteca = context.read<BibliotecaService>();
    final copia = ParteRosario(
      id: biblioteca.nuevoId(),
      nombre: parte.nombre,
      misterios: parte.misterios,
      elementos: [
        for (final e in parte.elementos)
          ElementoParte(id: biblioteca.nuevoId(), oracionId: e.oracionId, veces: e.veces),
      ],
    );
    final indice = r.partes.indexWhere((p) => p.id == parte.id);
    await _aplicar(r, moverParte(agregarParte(r, copia), r.partes.length, indice + 1));
  }

  Future<void> _cambiarVeces(Rosario r, ParteRosario parte, ElementoParte elemento, String titulo) async {
    var veces = elemento.veces;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => StatefulBuilder(
        builder: (dialogo, actualizar) => AlertDialog(
          scrollable: true,
          title: Text(titulo),
          content: SelectorNumero(
            valor: veces,
            minimo: 1,
            maximo: LimitesBiblioteca.veces,
            etiqueta: 'Veces seguidas',
            onCambio: (valor) => actualizar(() => veces = valor),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Guardar')),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (confirmado ?? false) await _aplicar(r, reemplazarParte(r, cambiarVeces(parte, elemento.id, veces)));
  }

  Future<void> _crearMiVersion(Rosario r) async {
    final biblioteca = context.read<BibliotecaService>();
    final navegador = Navigator.of(context);
    final nombre = await pedirNombre(context, titulo: 'Nombre de tu rosario', inicial: r.nombre, accion: 'Crear');
    if (nombre == null) return;
    final copia = await biblioteca.crearRosario(nombre, base: r);
    if (!mounted) return;
    navegador.pushReplacement(MaterialPageRoute<void>(builder: (_) => ConstructorRosarioScreen(rosarioId: copia.id)));
  }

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
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(rosario.nombre),
        actions: [
          if (editable)
            IconButton(
              onPressed: () => _renombrar(rosario),
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Cambiar nombre',
            ),
        ],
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
      body: ReorderableListView.builder(
        buildDefaultDragHandles: false,
        header: motivo == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.espacioM),
                child: Text(
                  motivo,
                  textAlign: TextAlign.center,
                  style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
                ),
              ),
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioM,
          AppTokens.espacioM + margen,
          AppTokens.espacioM + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: partes.length,
        onReorderItem: (desde, hasta) {
          if (editable) _aplicar(rosario, moverParte(rosario, desde, hasta));
        },
        footer: editable && partes.length < LimitesBiblioteca.partes
            ? TramoCamino(
                primero: partes.isEmpty,
                ultimo: true,
                hueco: true,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppTokens.espacioM),
                    child: OutlinedButton.icon(
                      onPressed: () => _agregarParte(rosario),
                      icon: const Icon(Icons.add),
                      label: const EtiquetaBoton('Agregar parte'),
                    ),
                  ),
                ),
              )
            : null,
        itemBuilder: (context, i) {
          final parte = partes[i];
          return TramoCamino(
            key: ValueKey(parte.id),
            primero: i == 0,
            ultimo: !editable && i == partes.length - 1,
            repite: parte.misterios.vueltas > 1,
            child: _TarjetaParte(
              parte: parte,
              indice: i,
              total: partes.length,
              editable: editable,
              abierta: _abiertas.contains(parte.id),
              oraciones: oraciones,
              onAlternar: () => setState(
                () => _abiertas.contains(parte.id) ? _abiertas.remove(parte.id) : _abiertas.add(parte.id),
              ),
              onCambiarParte: (nueva, {aviso}) => _aplicar(rosario, reemplazarParte(rosario, nueva), aviso: aviso),
              onMover: (destino) => _aplicar(rosario, moverParte(rosario, i, destino)),
              onDuplicar: () => _duplicarParte(rosario, parte),
              onEliminar: () => _aplicar(rosario, quitarParte(rosario, parte.id), aviso: 'Se eliminó "${parte.nombre}"'),
              onAgregarOracion: () => _agregarOracion(rosario, parte),
              onEditar: () async {
                final editada = await EditorParteScreen.abrir(context, parte);
                if (editada != null && mounted) await _aplicar(rosario, reemplazarParte(rosario, editada));
              },
              onCambiarVeces: (elemento, titulo) => _cambiarVeces(rosario, parte, elemento, titulo),
            ),
          );
        },
      ),
    );
  }
}

enum _AccionElemento { ver, editar, subir, bajar, veces, quitar }

class _TarjetaParte extends StatelessWidget {
  const _TarjetaParte({
    required this.parte,
    required this.indice,
    required this.total,
    required this.editable,
    required this.abierta,
    required this.oraciones,
    required this.onAlternar,
    required this.onCambiarParte,
    required this.onMover,
    required this.onDuplicar,
    required this.onEliminar,
    required this.onAgregarOracion,
    required this.onEditar,
    required this.onCambiarVeces,
  });

  final ParteRosario parte;
  final int indice;
  final int total;
  final bool editable;
  final bool abierta;
  final Map<String, Oracion> oraciones;
  final VoidCallback onAlternar;
  final void Function(ParteRosario nueva, {String? aviso}) onCambiarParte;
  final ValueChanged<int> onMover;
  final VoidCallback onDuplicar;
  final VoidCallback onEliminar;
  final VoidCallback onAgregarOracion;
  final VoidCallback onEditar;
  final void Function(ElementoParte elemento, String titulo) onCambiarVeces;

  String get _resumen {
    final n = parte.elementos.length;
    final oracionesTexto = n == 1 ? '1 oración' : '$n oraciones';
    final vueltas = parte.misterios.vueltas;
    return vueltas > 1 ? '$oracionesTexto, $vueltas vueltas' : oracionesTexto;
  }

  Widget _asa(int index) => ReorderableDragStartListener(
        index: index,
        child: const ExcludeSemantics(
          child: SizedBox.square(dimension: AppTokens.botonNormal, child: Icon(Icons.drag_handle)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final elementos = parte.elementos;
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: editable ? _asa(indice) : null,
            title: Text(
              parte.nombre,
              style: textos.titleMedium,
              semanticsLabel: 'Parte ${indice + 1} de $total: ${parte.nombre}',
            ),
            subtitle: Text(_resumen, style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant)),
            trailing: IconButton(
              onPressed: onAlternar,
              icon: Icon(abierta ? Icons.expand_less : Icons.expand_more),
              tooltip: '${abierta ? 'Cerrar' : 'Abrir'} ${parte.nombre}',
            ),
          ),
          if (abierta) ...[
            Divider(height: 1, color: esquema.outlineVariant),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: elementos.length,
              onReorderItem: (desde, hasta) {
                if (editable) onCambiarParte(moverElemento(parte, desde, hasta));
              },
              itemBuilder: (context, i) {
                final elemento = elementos[i];
                final oracion = oraciones[elemento.oracionId];
                final titulo = oracion?.titulo ?? 'Oración no disponible';
                return ListTile(
                  key: ValueKey(elemento.id),
                  leading: editable ? _asa(i) : null,
                  title: Text(titulo),
                  subtitle: Text(elemento.veces == 1 ? '1 vez' : '${elemento.veces} veces'),
                  trailing: editable
                      ? PopupMenuButton<_AccionElemento>(
                          tooltip: 'Opciones de $titulo',
                          onSelected: (accion) {
                            switch (accion) {
                              case _AccionElemento.ver:
                                Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => OracionDetalleScreen(oracionId: elemento.oracionId),
                                ));
                              case _AccionElemento.editar:
                                OracionFormScreen.abrir(context, oracion: oracion);
                              case _AccionElemento.subir:
                                onCambiarParte(moverElemento(parte, i, i - 1));
                              case _AccionElemento.bajar:
                                onCambiarParte(moverElemento(parte, i, i + 1));
                              case _AccionElemento.veces:
                                onCambiarVeces(elemento, titulo);
                              case _AccionElemento.quitar:
                                onCambiarParte(quitarElemento(parte, elemento.id), aviso: 'Se quitó "$titulo"');
                            }
                          },
                          itemBuilder: (_) => [
                            if (oracion != null) const PopupMenuItem(value: _AccionElemento.ver, child: Text('Ver')),
                            if (oracion != null && !oracion.esDeLaApp)
                              const PopupMenuItem(value: _AccionElemento.editar, child: Text('Editar')),
                            if (i > 0) const PopupMenuItem(value: _AccionElemento.subir, child: Text('Mover arriba')),
                            if (i < elementos.length - 1)
                              const PopupMenuItem(value: _AccionElemento.bajar, child: Text('Mover abajo')),
                            const PopupMenuItem(value: _AccionElemento.veces, child: Text('Cambiar veces')),
                            const PopupMenuItem(value: _AccionElemento.quitar, child: Text('Quitar')),
                          ],
                        )
                      : null,
                );
              },
            ),
            if (editable)
              Padding(
                padding: const EdgeInsets.all(AppTokens.espacioS),
                child: Wrap(
                  spacing: AppTokens.espacioXS,
                  runSpacing: AppTokens.espacioXS,
                  children: [
                    if (elementos.length < LimitesBiblioteca.elementos)
                      FilledButton.tonalIcon(
                        onPressed: onAgregarOracion,
                        icon: const Icon(Icons.add),
                        label: const EtiquetaBoton('Agregar oración'),
                      ),
                    TextButton(onPressed: onEditar, child: const EtiquetaBoton('Editar parte')),
                    if (indice > 0)
                      TextButton(onPressed: () => onMover(indice - 1), child: const EtiquetaBoton('Mover arriba')),
                    if (indice < total - 1)
                      TextButton(onPressed: () => onMover(indice + 1), child: const EtiquetaBoton('Mover abajo')),
                    if (total < LimitesBiblioteca.partes)
                      TextButton(onPressed: onDuplicar, child: const EtiquetaBoton('Duplicar parte')),
                    TextButton(
                      onPressed: onEliminar,
                      style: TextButton.styleFrom(foregroundColor: esquema.error),
                      child: const EtiquetaBoton('Eliminar parte'),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
