import 'package:app_resar_rosario/logic/voces_naturales.dart';
import 'package:app_resar_rosario/services/almacen_rosarios.dart';
import 'package:app_resar_rosario/services/biblioteca_service.dart';
import 'package:app_resar_rosario/services/notifications_gateway.dart';
import 'package:app_resar_rosario/services/servicios_dispositivo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'almacen_en_memoria.dart';
import 'fake_notifications_gateway.dart';
import 'servicios_falsos.dart';
import 'voz_natural_falsa.dart';

/// Se llama en cada pantalla que hay que revisar, con un nombre que la identifica.
typedef Revisar = Future<void> Function(String pantalla);

/// Un camino por la app, desde el inicio recién abierto, que pasa por varias pantallas.
class Recorrido {
  const Recorrido(
    this.nombre,
    this.recorrer, {
    this.gateway,
    this.biblioteca,
    this.servicios,
    this.preferencias = const {},
  });

  final String nombre;
  final Future<void> Function(WidgetTester tester, Revisar revisar) recorrer;

  /// Doble del sistema de notificaciones para este recorrido (p. ej. sin permisos).
  final FakeNotificationsGateway Function()? gateway;

  /// Biblioteca para este recorrido (p. ej. una recién instalada, que agrega los rosarios incluidos).
  final BibliotecaService Function()? biblioteca;

  /// Servicios del teléfono para este recorrido (p. ej. sin voces en español).
  final ServiciosDispositivo Function()? servicios;

  /// Preferencias guardadas antes de abrir la app (p. ej. sin consejos vistos).
  final Map<String, Object> preferencias;
}

/// Las 4 variantes de tema como preferencias guardadas (ThemeMode: 1 claro, 2 oscuro).
const variantesDeTema = <String, Map<String, Object>>{
  'claro': {'pref_theme_mode': 1},
  'oscuro': {'pref_theme_mode': 2},
  'claro alto contraste': {'pref_theme_mode': 1, 'pref_high_contrast': true},
  'oscuro alto contraste': {'pref_theme_mode': 2, 'pref_high_contrast': true},
};

/// Desplaza hasta [objetivo], lo toca y espera a que todo se asiente.
Future<void> tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

Future<void> _abrirDesdeMenu(WidgetTester tester, String opcion) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  await tocar(tester, find.text(opcion).last);
}

Future<void> _soloAgendar(WidgetTester tester, Revisar revisar, String pantalla) async {
  await _abrirDesdeMenu(tester, 'Agendar Rosario');
  await revisar(pantalla);
}

/// Los avisos de permisos, con la lista vacía y después con un recordatorio.
Future<void> _agendarConAviso(WidgetTester tester, Revisar revisar, String pantalla) async {
  await _soloAgendar(tester, revisar, '$pantalla, lista vacía');
  await tocar(tester, find.text('Nuevo'));
  await tocar(tester, find.byTooltip('Lunes'));
  await tocar(tester, find.text('Guardar'));
  await revisar('$pantalla, con un recordatorio');
}

/// Busca una oración en la biblioteca y la toca.
Future<void> _tocarOracion(WidgetTester tester, String busqueda, String titulo) async {
  // Al tocar el filtro la lista pudo desplazarse y dejar la búsqueda arriba, sin construir.
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, busqueda);
  await tester.pumpAndSettle();
  // Con letra grande en horizontal, el buscador y el filtro llenan la pantalla y el resultado queda más abajo.
  if (find.text(titulo).evaluate().isEmpty) {
    await tester.dragUntilVisible(find.text(titulo), find.byType(ListView).first, const Offset(0, -80));
  }
  await tocar(tester, find.text(titulo));
}

/// Abre Configuración y baja hasta [texto] de la tarjeta "Voz para rezar".
Future<void> _configuracionHasta(WidgetTester tester, String texto) async {
  await _abrirDesdeMenu(tester, 'Configuración');
  await tester.scrollUntilVisible(find.text(texto), 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}

final recorridos =<Recorrido>[
  Recorrido('inicio, menú y misterios del día', (tester, revisar) async {
    await revisar('inicio');
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await revisar('menú');
    Navigator.of(tester.element(find.text('Agendar Rosario'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Ver los 5 misterios'));
    await revisar('misterios del día');
    await tocar(tester, find.text('Entendido'));
  }),
  Recorrido('misterios de la semana', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Misterios de la semana');
    await revisar('misterios de la semana');
  }),
  Recorrido('rezo completo', (tester, revisar) async {
    await tocar(tester, find.text('Comenzar a Rezar'));
    for (var paso = 0; paso < 93; paso++) {
      await revisar('paso $paso');
      if (paso == 4) {
        await tocar(tester, find.byTooltip('Volver al inicio'));
        await revisar('¿Salir del rosario?');
        await tocar(tester, find.text('Seguir rezando'));
      }
      await tocar(tester, find.text(paso == 92 ? 'Terminar Rosario' : 'Continuar'));
    }
  }),
  Recorrido('rezo con voz', (tester, revisar) async {
    await tocar(tester, find.text('Comenzar a Rezar'));
    await tocar(tester, find.byTooltip('Rezar con voz'));
    await revisar('aviso de voces naturales');
    await tocar(tester, find.text('Rezar ahora'));
    await revisar('rezando con voz');
    await tocar(tester, find.byKey(const ValueKey('velocidad-voz')));
    await revisar('velocidad de la voz');
    await tocar(tester, find.text('Lenta'));
    await tocar(tester, find.byTooltip('Continuar'));
    await revisar('rezando con voz, segundo paso');
    await tocar(tester, find.text('Pausar'));
    await revisar('voz en pausa');
    await tocar(tester, find.text('Detener voz'));
    await revisar('voz detenida');
  }),
  Recorrido(
    'sin voz en español',
    (tester, revisar) async {
      await tocar(tester, find.text('Comenzar a Rezar'));
      await tocar(tester, find.byTooltip('Rezar con voz'));
      await tocar(tester, find.text('Rezar ahora'));
      await revisar('aviso sin voz en español');
      await tocar(tester, find.text('Entendido'));
      await tocar(tester, find.byTooltip('Volver al inicio'));
      await tocar(tester, find.text('Salir'));
      await _abrirDesdeMenu(tester, 'Configuración');
      await tester.scrollUntilVisible(find.text('Voz para rezar'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await revisar('configuración sin voz en español');
    },
    servicios: () => serviciosDePrueba(voz: MotorVozFalso()..voces = const []),
  ),
  Recorrido('recordatorios', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Agendar Rosario');
    await revisar('lista vacía');
    await tocar(tester, find.text('Nuevo'));
    await revisar('formulario nuevo');
    await tocar(tester, find.text('Guardar'));
    await revisar('formulario con error de días');
    await tocar(tester, find.byTooltip('Lunes'));
    await tocar(tester, find.text('Toca para cambiarla'));
    await revisar('selector de hora');
    Navigator.of(tester.element(find.byType(TimePickerDialog))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar'));
    await revisar('lista con un recordatorio');
    await tocar(tester, find.byType(Switch));
    await revisar('recordatorio desactivado');
    await tocar(tester, find.text('Rezar el Santo Rosario'));
    await revisar('formulario de edición');
    await tocar(tester, find.byTooltip('Lunes')); // quita el único día
    await tocar(tester, find.text('Guardar'));
    await revisar('formulario de edición con error de días');
    await tocar(tester, find.byTooltip('Martes')); // cambia algo para que haya qué descartar
    await tocar(tester, find.byTooltip('Cerrar'));
    await revisar('¿Descartar los cambios?');
    await tocar(tester, find.text('Seguir editando'));
    await tocar(tester, find.byTooltip('Cerrar'));
    await tocar(tester, find.text('Descartar'));
  }),
  Recorrido('eliminar un recordatorio', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Agendar Rosario');
    await tocar(tester, find.text('Nuevo'));
    await tocar(tester, find.byTooltip('Lunes'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.text('Eliminar'));
    await revisar('Eliminar recordatorio');
    await tocar(tester, find.text('Cancelar'));
  }),
  Recorrido(
    'aviso sin notificaciones',
    (tester, revisar) => _agendarConAviso(tester, revisar, 'aviso sin notificaciones'),
    gateway: () => FakeNotificationsGateway()
      ..permissions = NotificationPermissions.none
      ..permissionsAfterRequest = NotificationPermissions.none,
  ),
  Recorrido(
    'aviso sin alarmas exactas',
    (tester, revisar) => _agendarConAviso(tester, revisar, 'aviso sin alarmas exactas'),
    gateway: () =>
        FakeNotificationsGateway()..permissions = const NotificationPermissions(notifications: true, exactAlarms: false),
  ),
  Recorrido(
    'aviso sin servicio de notificaciones',
    (tester, revisar) => _agendarConAviso(tester, revisar, 'aviso sin servicio'),
    gateway: () => FakeNotificationsGateway()..failInitialize = true,
  ),
  Recorrido('configuración y acerca de', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Configuración');
    await revisar('configuración');
    await tester.scrollUntilVisible(find.text('Oscuro'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await revisar('selector de tema');
    await tester.scrollUntilVisible(find.text('Voz para rezar'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await revisar('voz para rezar');
    await tester.scrollUntilVisible(
      find.text('Restablecer configuración'),
      200,
      maxScrolls: 200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Restablecer configuración'));
    await revisar('¿Restablecer configuración?');
    await tocar(tester, find.text('Cancelar'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await _abrirDesdeMenu(tester, 'Acerca de');
    await revisar('acerca de');
  }),
  Recorrido('mis oraciones', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis oraciones');
    await revisar('mis oraciones');
    await tocar(tester, find.text('Crear oración'));
    await revisar('opciones de oración nueva');
    await tocar(tester, find.text('Escribir'));
    await revisar('formulario de oración');
    await tocar(tester, find.text('Guardar'));
    await revisar('formulario de oración con errores');
    await tester.enterText(find.byType(TextFormField).at(0), 'Por la paz');
    await tester.enterText(find.byType(TextFormField).at(1), 'Señor, danos tu paz.');
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Cerrar'));
    await revisar('descartar oración');
    await tocar(tester, find.text('Seguir editando'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.text('Mías'));
    await revisar('oraciones propias');
    await tocar(tester, find.text('Por la paz'));
    await revisar('detalle de oración propia');
    // Con letra muy grande y poca altura los botones quedan más abajo de lo que la lista construye.
    await tester.scrollUntilVisible(find.text('Eliminar'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Eliminar'));
    await revisar('eliminar oración');
    await tocar(tester, find.text('Cancelar'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    // La lista se desplazó para tocar "Mías": el filtro y la búsqueda quedaron arriba, sin construir.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('De la app'));
    await _tocarOracion(tester, 'ave maria', 'Ave María');
    await revisar('detalle de oración de la app');
  }),
  Recorrido('leer desde una foto', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis oraciones');
    await tocar(tester, find.text('Crear oración'));
    await tocar(tester, find.text('Desde una foto'));
    await revisar('elegir foto');
    await tocar(tester, find.text('Tomar foto'));
    await revisar('revisar texto leído');
    await tocar(tester, find.text('Agregar otra foto'));
    await revisar('agregar otra foto');
    await tocar(tester, find.text('Volver al texto'));
    await tocar(tester, find.byTooltip('Cerrar'));
    await revisar('descartar lectura');
    await tocar(tester, find.text('Descartar'));
  }),
  Recorrido('mis rosarios y constructor', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis rosarios');
    await revisar('mis rosarios');
    await tocar(tester, find.text('Rosario tradicional'));
    await revisar('tradicional de solo lectura');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Crear rosario'));
    await revisar('opciones de rosario nuevo');
    await tocar(tester, find.text('Empezar en blanco'));
    await revisar('nombre del rosario');
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    await revisar('¿se anuncian los misterios del día?');
    await tocar(tester, find.text('No'));
    await revisar('constructor con un bloque');
    // Con letra muy grande el aviso de arriba ocupa la pantalla y los botones de abajo quedan sin construir.
    await tester.scrollUntilVisible(find.text('Agregar oraciones'), 200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar oraciones'));
    await revisar('parte nueva');
    await tester.enterText(find.byType(TextFormField).first, 'Inicio');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Agregar oración'));
    await revisar('elegir oración');
    await _tocarOracion(tester, 'ave maria', 'Ave María');
    await revisar('parte con una oración');
    await tocar(tester, find.byTooltip('Opciones de Ave María'));
    await revisar('menú de la oración');
    Navigator.of(tester.element(find.text('Quitar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar'));
    await revisar('constructor con una parte');
    // El conjunto está arriba de la parte recién agregada.
    await tester.scrollUntilVisible(find.text('Agregar otro misterio'), -200, scrollable: find.byType(Scrollable).first);
    await tocar(tester, find.text('Agregar otro misterio'));
    await revisar('constructor con seis misterios');
    await tocar(tester, find.text('Editar').first);
    await revisar('editar misterios');
    await tocar(tester, find.text('Un grupo fijo'));
    await revisar('misterios de un grupo fijo');
    await tocar(tester, find.text('Mis meditaciones'));
    await revisar('misterios con meditaciones');
    await tocar(tester, find.text('Los del día'));
    await tocar(tester, find.text('Guardar'));
    await revisar('constructor con misterios');
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de Misterios del día'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await revisar('menú de la parte');
    Navigator.of(tester.element(find.text('Eliminar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Rezar'));
    await revisar('rezo del rosario propio');
  }),
  Recorrido('editar bloques y partes', (tester, revisar) async {
    await _abrirDesdeMenu(tester, 'Mis rosarios');
    await tocar(tester, find.text('Crear rosario'));
    await tocar(tester, find.text('Empezar en blanco'));
    await tester.enterText(find.byType(TextField), 'De mi familia');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Siguiente'));
    await tocar(tester, find.text('Sí'));
    await revisar('constructor con los misterios del día');
    await tocar(tester, find.text('Editar'));
    await revisar('editar misterios');
    await tocar(tester, find.text('Mis meditaciones'));
    await tocar(tester, find.text('Guardar'));
    await revisar('meditaciones sin escribir');
    await tocar(tester, find.text('Los del día'));
    await tocar(tester, find.descendant(of: find.byKey(const ValueKey('selector-aves')), matching: find.byTooltip('Menos')));
    await tocar(tester, find.text('Agregar jaculatoria'));
    await revisar('elegir jaculatoria');
    // Con letra grande las jaculatorias de arriba no caben en lo que la lista construye.
    await tester.scrollUntilVisible(
      find.text('Oh, Jesús mío'),
      200,
      // Con la cabecera fija el buscador también tiene un Scrollable: se usa el de la lista.
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    await tocar(tester, find.text('Oh, Jesús mío').first);
    await revisar('misterios con una jaculatoria');
    await tocar(tester, find.byTooltip('Opciones de Oh, Jesús mío'));
    await revisar('menú de la jaculatoria');
    Navigator.of(tester.element(find.text('Quitar'))).pop();
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Cerrar'));
    await revisar('descartar misterios');
    await tocar(tester, find.text('Seguir editando'));
    await tocar(tester, find.text('Guardar'));
    await tocar(tester, find.byTooltip('Opciones de Misterios del día'));
    await tocar(tester, find.text('Duplicar'));
    await revisar('dos bloques');
    await tocar(tester, find.byTooltip('Opciones de Misterios del día').first);
    await tocar(tester, find.text('Eliminar'));
    await revisar('aviso para deshacer');
    await tocar(tester, find.text('Deshacer'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Opciones de De mi familia'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tocar(tester, find.byTooltip('Opciones de De mi familia'));
    await revisar('menú del rosario');
    await tocar(tester, find.text('Eliminar'));
    await revisar('eliminar rosario');
    await tocar(tester, find.text('Cancelar'));
  }),
  Recorrido(
    'rosarios incluidos',
    (tester, revisar) async {
      await _abrirDesdeMenu(tester, 'Mis rosarios');
      await revisar('mis rosarios con los incluidos');
      await tester.scrollUntilVisible(find.text('Siete Dolores de María'), 200, scrollable: find.byType(Scrollable).first);
      await tocar(tester, find.text('Siete Dolores de María'));
      await revisar('constructor de los siete dolores');
      await tocar(tester, find.text('Rezar'));
      await revisar('rezo de los siete dolores');
    },
    biblioteca: () => BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())),
  ),
  Recorrido(
    'bienvenida',
    (tester, revisar) async {
      await revisar('bienvenida');
      await tocar(tester, find.text('Empezar'));
      await revisar('inicio tras la bienvenida');
    },
    preferencias: const {'pref_guia_vista': false},
  ),
  Recorrido(
    'consejos en pantalla',
    (tester, revisar) async {
      // Con letra muy grande y poca altura algún consejo no cabe y queda pendiente: se cierra solo si salió.
      var salieron = 0;
      Future<void> parada(String pantalla) async {
        await revisar(pantalla);
        final entendido = find.text('Entendido');
        if (entendido.evaluate().isEmpty) return;
        salieron++;
        await tocar(tester, entendido);
        await revisar('$pantalla, cerrado');
      }

      for (final opcion in ['Mis rosarios', 'Mis oraciones', 'Agendar Rosario', 'Configuración']) {
        await parada('inicio con consejo, antes de $opcion');
        await _abrirDesdeMenu(tester, opcion);
        await parada('$opcion con consejo');
        if (opcion == 'Mis rosarios') {
          await tester.scrollUntilVisible(
            find.text('Siete Dolores de María'),
            200,
            scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
          );
          await tocar(tester, find.text('Siete Dolores de María'));
          await parada('constructor con consejo');
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tocar(tester, find.text('Comenzar a Rezar'));
      for (var paso = 1; paso <= 4; paso++) {
        await parada('paso $paso con consejo');
        await tocar(tester, find.text('Continuar'));
      }
      await tocar(tester, find.byTooltip('Rezar con voz'));
      await tocar(tester, find.text('Rezar ahora'));
      // En vertical, aun con la letra más grande, caben casi todos.
      final vertical = tester.view.physicalSize.height > tester.view.physicalSize.width;
      expect(salieron, greaterThanOrEqualTo(vertical ? 8 : 0));
      expect(find.text('Entendido'), findsOneWidget);
      await parada('controles de la voz con consejo');
      await tocar(tester, find.text('Detener voz'));
    },
    preferencias: const {'pref_consejos_vistos': <String>[]},
    biblioteca: () => BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())),
  ),
  Recorrido(
    'rosario de Comenzar a Rezar',
    (tester, revisar) async {
      await tocar(tester, find.text('Rosario tradicional · Cambiar'));
      await revisar('elegir qué rosario empieza');
      await tocar(tester, find.text('Siete Dolores de María'));
      await revisar('inicio con otro rosario');
      await tocar(tester, find.text('Mis rosarios'));
      await revisar('mis rosarios con la marca en otro rosario');
      await tester.scrollUntilVisible(
        find.byTooltip('Opciones de Divina Misericordia'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tocar(tester, find.byTooltip('Opciones de Divina Misericordia'));
      await revisar('menú con usar en Comenzar a Rezar');
      // El botón de la tarjeta del tradicional también dice lo mismo: la opción del menú es la última.
      await tocar(tester, find.text('Usar en Comenzar a Rezar').last);
      await revisar('mis rosarios con la marca en el elegido desde el menú');
    },
    biblioteca: () => BibliotecaService(almacen: AlmacenEnMemoria(inicial: const DatosUsuario())),
  ),
  Recorrido('voces naturales sin descargar', (tester, revisar) async {
    await _configuracionHasta(tester, 'Descargar voces con IA');
    await revisar('bloque de descarga');
    await tocar(tester, find.text('Descargar voces con IA'));
    await revisar('confirmar la descarga');
    await tocar(tester, find.text('Cancelar'));
  }),
  Recorrido(
    'voces naturales descargando',
    (tester, revisar) async {
      await _configuracionHasta(tester, 'Cancelar descarga');
      await revisar('descargando las voces');
    },
    servicios: () => serviciosDePrueba(
      descargaVoces: DescargaVocesFalsa(estado: EstadoDescarga.descargando, bytesListos: 54000000),
    ),
  ),
  Recorrido(
    'voces naturales con error',
    (tester, revisar) async {
      await _configuracionHasta(tester, 'Reintentar');
      await revisar('la descarga falló');
    },
    servicios: () => serviciosDePrueba(
      descargaVoces: DescargaVocesFalsa(estado: EstadoDescarga.error, error: ErrorDescarga.sinEspacio),
    ),
  ),
  Recorrido(
    'voces naturales descargadas',
    (tester, revisar) async {
      await _configuracionHasta(tester, 'Mujer 1');
      await revisar('voces naturales');
      await tester.scrollUntilVisible(
        find.text('Creadas con inteligencia artificial.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await revisar('nota y borrar');
      await tocar(tester, find.text('Ver voces del teléfono (3)'));
      await revisar('voces del teléfono abiertas');
      await tocar(tester, find.text('Borrar voces con IA'));
      await revisar('confirmar borrar');
      await tocar(tester, find.text('Cancelar'));
    },
    servicios: () => serviciosDePrueba(
      voz: MotorVozFalso()..voces = [...vocesNaturales, ...MotorVozFalso().voces],
      descargaVoces: DescargaVocesFalsa(estado: EstadoDescarga.listas),
    ),
  ),
  Recorrido(
    'preparando la voz',
    (tester, revisar) async {
      await tocar(tester, find.text('Comenzar a Rezar'));
      await tocar(tester, find.byTooltip('Rezar con voz'));
      await tocar(tester, find.text('Rezar ahora'));
      // El indicador gira mientras se prepara: aquí no se espera a que todo se asiente.
      await tester.pump(const Duration(milliseconds: 600));
      await revisar('preparando la voz');
      // Con poco alto y letra grande la fila de la voz se desplaza con el texto: primero se lleva a la vista.
      await tester.ensureVisible(find.text('Detener voz'));
      await tester.pump();
      await tester.tap(find.text('Detener voz'));
      await tester.pump();
      await tester.pumpAndSettle();
    },
    servicios: () => serviciosDePrueba(voz: MotorVozFalso()..empiezaAlHablar = false),
  ),
];
