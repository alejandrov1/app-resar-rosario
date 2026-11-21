import 'package:flutter/material.dart';

import 'etiqueta_boton.dart';

/// Pide qué se medita en el misterio [numero]. Devuelve el texto sin espacios sobrantes, o `null` si se cancela.
Future<String?> pedirMeditacion(BuildContext context, {required int numero}) {
  return showDialog<String>(context: context, builder: (_) => _DialogoMeditacion(numero: numero));
}

class _DialogoMeditacion extends StatefulWidget {
  const _DialogoMeditacion({required this.numero});

  final int numero;

  @override
  State<_DialogoMeditacion> createState() => _DialogoMeditacionState();
}

class _DialogoMeditacionState extends State<_DialogoMeditacion> {
  final _texto = TextEditingController();
  bool _falta = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _aceptar() {
    final texto = _texto.text.trim();
    if (texto.isEmpty) {
      setState(() => _falta = true);
      return;
    }
    Navigator.pop(context, texto);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('¿Qué se medita en el misterio ${widget.numero}?'),
      content: TextField(
        controller: _texto,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Meditación',
          border: const OutlineInputBorder(),
          errorText: _falta ? 'Escribe qué se medita en este misterio' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const EtiquetaBoton('Cancelar')),
        FilledButton(onPressed: _aceptar, child: const EtiquetaBoton('Agregar')),
      ],
    );
  }
}
