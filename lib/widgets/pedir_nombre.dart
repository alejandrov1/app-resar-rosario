import 'package:flutter/material.dart';

import '../models/oracion.dart';
import 'etiqueta_boton.dart';

/// Pide un nombre en un diálogo. Devuelve el nombre sin espacios sobrantes, o `null` si se cancela.
Future<String?> pedirNombre(
  BuildContext context, {
  required String titulo,
  String inicial = '',
  String accion = 'Guardar',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogoNombre(titulo: titulo, inicial: inicial, accion: accion),
  );
}

class _DialogoNombre extends StatefulWidget {
  const _DialogoNombre({required this.titulo, required this.inicial, required this.accion});

  final String titulo;
  final String inicial;
  final String accion;

  @override
  State<_DialogoNombre> createState() => _DialogoNombreState();
}

class _DialogoNombreState extends State<_DialogoNombre> {
  late final TextEditingController _nombre = TextEditingController(text: widget.inicial);
  bool _faltaNombre = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) {
      setState(() => _faltaNombre = true);
      return;
    }
    Navigator.pop(context, nombre);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.titulo),
      content: TextField(
        controller: _nombre,
        autofocus: true,
        maxLength: LimitesBiblioteca.nombre,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _aceptar(),
        decoration: InputDecoration(
          labelText: 'Nombre',
          border: const OutlineInputBorder(),
          counterText: '',
          errorText: _faltaNombre ? 'Escribe un nombre' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const EtiquetaBoton('Cancelar')),
        FilledButton(onPressed: _aceptar, child: EtiquetaBoton(widget.accion)),
      ],
    );
  }
}
