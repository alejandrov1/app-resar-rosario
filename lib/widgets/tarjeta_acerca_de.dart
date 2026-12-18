import 'package:flutter/material.dart';

import '../data/version_app.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// "Acerca de": la versión, el resumen de privacidad y la página de licencias.
class TarjetaAcercaDe extends StatefulWidget {
  const TarjetaAcercaDe({super.key});

  @override
  State<TarjetaAcercaDe> createState() => _TarjetaAcercaDeState();
}

class _TarjetaAcercaDeState extends State<TarjetaAcercaDe> {
  /// Ya se abrió la página de licencias: un segundo toque no abre otra.
  bool _abriendo = false;

  Future<void> _verLicencias() async {
    if (_abriendo) return;
    _abriendo = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => const LicensePage(applicationName: 'Santo Rosario', applicationVersion: versionDeLaApp),
        ),
      );
    } finally {
      _abriendo = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Santo Rosario'),
            subtitle: Text('Versión $versionDeLaApp'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.dentroDeTarjeta,
              0,
              AppTokens.dentroDeTarjeta,
              AppTokens.espacioS,
            ),
            child: Text(
              'Tus oraciones, rosarios, recordatorios y preferencias se guardan en este teléfono, y también en '
              'la copia de seguridad del teléfono si la tienes activada. La app no pide cuentas ni muestra anuncios. '
              'Usa internet para descargar las voces naturales, solo cuando tú lo pides. La lectura con la cámara '
              'envía a Google datos técnicos de diagnóstico y estadísticas de uso, nunca tus fotos ni tus textos.',
              style: AppTheme.resumen(context),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Licencias'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _verLicencias,
          ),
        ],
      ),
    );
  }
}
