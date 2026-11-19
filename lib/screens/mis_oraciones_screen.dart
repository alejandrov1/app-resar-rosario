import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/rosario_tradicional.dart';
import '../models/oracion.dart';
import '../services/biblioteca_service.dart';
import '../services/servicios_dispositivo.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../theme/seccion_colores.dart';
import '../widgets/etiqueta_boton.dart';
import '../widgets/letanias_widget.dart';
import '../widgets/titulo_seccion.dart';
import 'leer_oracion_screen.dart';
import 'oracion_form_screen.dart';

enum _Filtro { todas, app, mias }

/// Para buscar sin importar acentos ni mayúsculas.
String _normalizar(String texto) {
  const conAcento = 'áéíóúüñ';
  const sinAcento = 'aeiouun';
  final minusculas = texto.toLowerCase();
  return String.fromCharCodes(minusculas.runes.map((c) {
    final i = conAcento.runes.toList().indexOf(c);
    return i < 0 ? c : sinAcento.runes.elementAt(i);
  }));
}

/// La biblioteca de oraciones. Con [elegir], tocar una oración la devuelve.
class MisOracionesScreen extends StatefulWidget {
  const MisOracionesScreen({super.key, this.elegir = false, this.jaculatoria = false});

  final bool elegir;

  /// Al elegir una jaculatoria, arriba se ofrecen las del Rosario tradicional.
  final bool jaculatoria;

  static Future<Oracion?> elegirOracion(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true)));

  /// Para un bloque de misterios: arriba las tres jaculatorias del Rosario tradicional y debajo toda la biblioteca.
  static Future<Oracion?> elegirJaculatoria(BuildContext context) => Navigator.of(context)
      .push<Oracion>(MaterialPageRoute(builder: (_) => const MisOracionesScreen(elegir: true, jaculatoria: true)));

  @override
  State<MisOracionesScreen> createState() => _MisOracionesScreenState();
}

class _MisOracionesScreenState extends State<MisOracionesScreen> {
  String _busqueda = '';
  _Filtro _filtro = _Filtro.todas;

  Future<void> _nuevaOracion() async {
    final servicios = context.read<ServiciosDispositivo>();
    final navegador = Navigator.of(context);
    final opcion = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Escribir'),
                onTap: () => Navigator.pop(hoja, 'escribir'),
              ),
              ListTile(
                leading: const Icon(Icons.content_paste),
                title: const Text('Pegar'),
                onTap: () => Navigator.pop(hoja, 'pegar'),
              ),
              ListTile(
                leading: const Icon(Icons.document_scanner_outlined),
                title: const Text('Con la cámara'),
                onTap: () => Navigator.pop(hoja, 'camara'),
              ),
            ],
          ),
        ),
      ),
    );
    if (opcion == null || !mounted) return;
    if (opcion == 'camara') {
      final leida = await LeerOracionScreen.abrir(context);
      if (leida != null && widget.elegir) navegador.pop(leida);
      return;
    }
    final texto = opcion == 'pegar' ? (await servicios.compartir.pegar())?.trim() ?? '' : '';
    if (!mounted) return;
    final guardada = await OracionFormScreen.abrir(context, textoInicial: texto);
    if (guardada != null && widget.elegir) navegador.pop(guardada);
  }

  @override
  Widget build(BuildContext context) {
    final biblioteca = context.watch<BibliotecaService>();
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);
    final consulta = _normalizar(_busqueda.trim());
    final oraciones = [
      if (_filtro != _Filtro.app) ...biblioteca.oracionesPropias,
      if (_filtro != _Filtro.mias) ...biblioteca.oracionesApp,
    ].where((o) => consulta.isEmpty || _normalizar('${o.titulo} ${o.texto}').contains(consulta)).toList();
    final destacadas = [
      if (widget.jaculatoria)
        for (final id in jaculatoriasTradicionales)
          ?biblioteca.mapaOraciones[id],
    ];

    void alTocar(Oracion o) {
      if (widget.elegir) {
        Navigator.pop(context, o);
      } else {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OracionDetalleScreen(oracionId: o.id)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.jaculatoria ? 'Elegir jaculatoria' : widget.elegir ? 'Elegir oración' : 'Mis oraciones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevaOracion,
        icon: const Icon(Icons.add),
        label: const EtiquetaBoton('Nueva'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioM + margen,
          AppTokens.espacioS,
          AppTokens.espacioM + margen,
          MediaQuery.textScalerOf(context).scale(56) + AppTokens.espacioXL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (destacadas.isNotEmpty) ...[
            const TituloSeccion('Del Rosario tradicional'),
            for (final o in destacadas) _TarjetaOracion(oracion: o, onTap: () => alTocar(o)),
            const SizedBox(height: AppTokens.espacioM),
            const TituloSeccion('Todas las oraciones'),
          ],
          TextField(
            onChanged: (valor) => setState(() => _busqueda = valor),
            decoration: const InputDecoration(
              labelText: 'Buscar oración',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppTokens.espacioM),
          SegmentedButton<_Filtro>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _Filtro.todas, label: EtiquetaBoton('Todas')),
              ButtonSegment(value: _Filtro.app, label: EtiquetaBoton('De la app')),
              ButtonSegment(value: _Filtro.mias, label: EtiquetaBoton('Mías')),
            ],
            selected: {_filtro},
            onSelectionChanged: (seleccion) => setState(() => _filtro = seleccion.first),
          ),
          const SizedBox(height: AppTokens.espacioM),
          if (oraciones.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.espacioXL),
              child: Text(
                _filtro == _Filtro.mias && consulta.isEmpty
                    ? 'Todavía no tienes oraciones propias.'
                    : 'No se encontraron oraciones.',
                textAlign: TextAlign.center,
                style: textos.bodyLarge?.copyWith(color: esquema.onSurfaceVariant),
              ),
            ),
          for (final o in oraciones) _TarjetaOracion(oracion: o, onTap: () => alTocar(o)),
        ],
      ),
    );
  }
}

/// Una oración con sus acciones.
class OracionDetalleScreen extends StatefulWidget {
  const OracionDetalleScreen({super.key, required this.oracionId});

  final String oracionId;

  @override
  State<OracionDetalleScreen> createState() => _OracionDetalleScreenState();
}

class _OracionDetalleScreenState extends State<OracionDetalleScreen> {
  late String _id = widget.oracionId;

  Future<void> _copiar(Oracion o) async {
    final mensajero = ScaffoldMessenger.of(context);
    await context.read<ServiciosDispositivo>().compartir.copiar(titulo: o.titulo, texto: o.texto);
    mensajero.showSnackBar(const SnackBar(content: Text('Oración copiada')));
  }

  Future<void> _crearMiVersion(Oracion o) async {
    final copia = await context.read<BibliotecaService>().crearMiVersion(o);
    if (mounted) setState(() => _id = copia.id);
  }

  Future<void> _eliminar(Oracion o) async {
    final biblioteca = context.read<BibliotecaService>();
    final navegador = Navigator.of(context);
    final enUso = biblioteca.rosariosQueUsan(o.id).map((r) => r.nombre).toList();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('Eliminar oración'),
        content: Text(enUso.isEmpty
            ? '¿Quieres eliminar "${o.titulo}"?'
            : 'También se quitará de estos rosarios: ${enUso.join(', ')}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Eliminar')),
        ],
      ),
    );
    if (confirmado ?? false) {
      await biblioteca.eliminarOracion(o.id);
      navegador.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final oracion = context.watch<BibliotecaService>().mapaOraciones[_id];
    if (oracion == null) return const Scaffold();
    final compartir = context.read<ServiciosDispositivo>().compartir;
    final margen = AppTokens.margenLateral(MediaQuery.sizeOf(context).width);

    return Scaffold(
      appBar: AppBar(title: Text(oracion.titulo)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppTokens.espacioL + margen,
          AppTokens.espacioM,
          AppTokens.espacioL + margen,
          AppTokens.espacioL + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (oracion.formato == FormatoOracion.letanias)
            LetaniasWidget(texto: oracion.texto, colores: context.secciones.iniciales)
          else
            Text(oracion.texto, style: AppTheme.oracion(context)),
          const SizedBox(height: AppTokens.espacioL),
          Wrap(
            spacing: AppTokens.espacioS,
            runSpacing: AppTokens.espacioS,
            children: [
              FilledButton.icon(
                onPressed: () => compartir.compartir(titulo: oracion.titulo, texto: oracion.texto),
                icon: const Icon(Icons.share_outlined),
                label: const EtiquetaBoton('Compartir'),
              ),
              OutlinedButton.icon(
                onPressed: () => _copiar(oracion),
                icon: const Icon(Icons.copy_outlined),
                label: const EtiquetaBoton('Copiar'),
              ),
              if (oracion.esDeLaApp)
                OutlinedButton.icon(
                  onPressed: () => _crearMiVersion(oracion),
                  icon: const Icon(Icons.edit_note),
                  label: const EtiquetaBoton('Crear mi versión'),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: () => OracionFormScreen.abrir(context, oracion: oracion),
                  icon: const Icon(Icons.edit_outlined),
                  label: const EtiquetaBoton('Editar'),
                ),
                TextButton.icon(
                  onPressed: () => _eliminar(oracion),
                  icon: const Icon(Icons.delete_outline),
                  label: const EtiquetaBoton('Eliminar'),
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Una oración de la lista.
class _TarjetaOracion extends StatelessWidget {
  const _TarjetaOracion({required this.oracion, required this.onTap});

  final Oracion oracion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.espacioS),
      child: ListTile(
        leading: Icon(
          oracion.esDeLaApp ? Icons.lock_outline : Icons.person_outline,
          color: esquema.primary,
          semanticLabel: oracion.esDeLaApp ? 'Oración de la app' : 'Oración propia',
        ),
        title: Text(oracion.titulo, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(oracion.texto, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      ),
    );
  }
}
