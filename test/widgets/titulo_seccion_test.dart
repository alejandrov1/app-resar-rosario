import 'package:app_resar_rosario/theme/app_theme.dart';
import 'package:app_resar_rosario/widgets/titulo_seccion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('un título de sección se anuncia como encabezado', (tester) async {
    final semantica = tester.ensureSemantics();
    try {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.claro(), home: const Scaffold(body: TituloSeccion('Jaculatorias'))));
      expect(tester.getSemantics(find.text('Jaculatorias')), isSemantics(label: 'Jaculatorias', isHeader: true));
    } finally {
      semantica.dispose();
    }
  });
}
