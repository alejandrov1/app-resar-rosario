import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/limpieza_texto.dart';
import '../logic/rosario_session.dart';
import '../models/oracion.dart';
import '../services/servicios_dispositivo.dart';
import 'inicio_screen.dart';
import 'oracion_form_screen.dart';
import 'rezo_screen.dart';

/// Muestra el inicio o el rezo según la sesión, y atiende el texto que comparten otras apps.
class PrincipalScreen extends StatefulWidget {
  const PrincipalScreen({super.key});

  @override
  State<PrincipalScreen> createState() => _PrincipalScreenState();
}

class _PrincipalScreenState extends State<PrincipalScreen> {
  StreamSubscription<String>? _suscripcion;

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
    final inicial = await recibido.inicial();
    if (inicial != null) await _abrir(inicial);
  }

  /// Abre "Nueva oración" con el texto cargado; el usuario decide si la guarda.
  Future<void> _abrir(String texto) async {
    if (!mounted) return;
    final recibido = context.read<ServiciosDispositivo>().textoRecibido;
    final limpio = texto.trim();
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
