import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/limpieza_texto.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../services/notification_service.dart';
import '../services/preferences_service.dart';
import '../services/recorrido_guiado.dart';
import '../services/servicios_dispositivo.dart';
import 'inicio_screen.dart';
import 'oracion_form_screen.dart';
import 'rezo_screen.dart';

/// Muestra el inicio o el rezo según la sesión, atiende el texto que comparten otras apps y, la primera vez, empieza el
/// recorrido guiado.
class PrincipalScreen extends StatefulWidget {
  const PrincipalScreen({super.key});

  @override
  State<PrincipalScreen> createState() => _PrincipalScreenState();
}

class _PrincipalScreenState extends State<PrincipalScreen> {
  StreamSubscription<String>? _suscripcion;
  bool _abrioTextoCompartido = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  Future<void> _escuchar() async {
    if (!mounted) return;
    final recibido = context.read<ServiciosDispositivo>().textoRecibido;
    _suscripcion = recibido.nuevos.listen(_abrir);
    String? inicial;
    try {
      inicial = await recibido.inicial();
    } catch (error) {
      // Sin poder saber si hubo texto compartido, se sigue como si no lo hubiera.
      debugPrint('No se pudo leer el texto compartido al abrir: $error');
    }
    if (inicial != null) {
      // La oración compartida se abre sola: esta vez no sale el recorrido; saldrá la próxima vez que se abra la app.
      await _abrir(inicial);
      return;
    }
    _empezarRecorridoSiFalta();
  }

  /// El recorrido sale solo una vez. Tampoco sale si la app la abrió un aviso: quien lo tocó viene a rezar.
  void _empezarRecorridoSiFalta() {
    if (!mounted || context.read<PreferencesService>().recorridoVisto) return;
    // Si mientras tanto llegó un texto compartido, "Nueva oración" ya está abierta y el recorrido no la tapa.
    if (_abrioTextoCompartido) return;
    // En las pruebas de una sola pantalla no hay servicio de recordatorios.
    if (context.read<NotificationService?>()?.launchedByNotification ?? false) return;
    context.read<RecorridoGuiado?>()?.empezar();
  }

  /// Abre "Nueva oración" con el texto cargado; el usuario decide si la guarda.
  Future<void> _abrir(String texto) async {
    if (!mounted) return;
    final recibido = context.read<ServiciosDispositivo>().textoRecibido;
    // Con el recorrido a la mitad, la oración que acaba de llegar es lo primero.
    context.read<RecorridoGuiado?>()?.saltar();
    final limpio = texto.trim();
    if (limpio.isNotEmpty) _abrioTextoCompartido = true;
    await recibido.limpiar();
    if (limpio.isEmpty || !mounted) return;
    final recortado = limpio.length > LimitesBiblioteca.textoOracion ? limpio.substring(0, LimitesBiblioteca.textoOracion) : limpio;
    await OracionFormScreen.abrir(
      context,
      tituloInicial: tituloSugerido([recortado.split('\n')]),
      textoInicial: recortado,
    );
  }

  @override
  Widget build(BuildContext context) {
    final enInicio = context.select<RosarioSession, bool>((s) => s.enInicio);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: enInicio ? const InicioScreen(key: ValueKey('inicio')) : const RezoScreen(key: ValueKey('rezo')),
    );
  }
}
