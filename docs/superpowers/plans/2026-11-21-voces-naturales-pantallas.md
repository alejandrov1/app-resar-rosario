# Voces naturales — Parte 3: pantallas y cierre (N3, N4, N5)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Antes de empezar, leer el índice `docs/superpowers/plans/2026-11-21-voces-naturales.md` (Global Constraints, Reglas aprendidas y Ajustes respecto al spec) y el spec `docs/superpowers/specs/2026-11-21-voces-naturales-design.md`, secciones 4.2, 5 y 7. Las pantallas se diseñan con Frontend Design dentro de las reglas del proyecto (Global Constraints).

---

## Task N3: El rezo prepara lo siguiente, "Preparando la voz…" y el aviso de una sola vez

**Files:**
- Modify: `lib/services/rezo_con_voz.dart`
- Modify: `lib/services/preferences_service.dart` (`pref_aviso_voces_naturales`)
- Modify: `lib/widgets/paso_oracion_layout.dart` (`ControlesVoz.preparando`, `_TiraVoz`)
- Modify: `lib/screens/rezo_screen.dart`
- Test: `test/services/rezo_con_voz_test.dart`, `test/services/preferences_service_test.dart`, `test/screens/rezo_screen_test.dart`, `test/support/recorridos_app.dart`

**Interfaces:**
- Consumes: `MotorVoz.preparar`, `MotorVoz.soltar`, `MotorVoz.avisos`, `hablar(..., alEmpezar)` (A2, N2); `DescargaVoces`, `EstadoDescarga`, `megabytes`, `bytesDelModelo` (N1); `DescargaVocesFalsa`, `MotorVozFalso.empiezaAlHablar`, `MotorVozFalso.empezar()`, `MotorVozFalso.preparados`, `MotorVozFalso.soltadas`, `MotorVozFalso.avisosDePrueba` (A2, N1, N2); `ConfiguracionScreen`.
- Produces:
  - `RezoConVoz({…, Timer Function(Duration duracion, void Function() alVencer)? temporizador})`, `static const Duration esperaAntesDePreparando = Duration(milliseconds: 500)`, `bool get preparandoVoz`.
  - `PreferencesService.avisoVocesNaturalesVisto` y `marcarAvisoVocesNaturales()`.
  - `ControlesVoz({…, bool preparando = false})`.

- [ ] **Step 1: Escribir las pruebas que fallan**

En `test/services/rezo_con_voz_test.dart`:

1. Agregar, antes de `void main()`:

```dart
/// Un temporizador que la prueba vence a mano.
class _TemporizadorFalso implements Timer {
  _TemporizadorFalso(this._alVencer);

  final void Function() _alVencer;
  bool _activo = true;

  @override
  void cancel() => _activo = false;

  @override
  bool get isActive => _activo;

  @override
  int get tick => 0;

  void vencer() {
    if (!_activo) return;
    _activo = false;
    _alVencer();
  }
}
```

2. Cambiar `crear` para aceptar el temporizador:

```dart
  RezoConVoz crear({
    Future<void> Function(Duration duracion)? esperar,
    Timer Function(Duration duracion, void Function() alVencer)? temporizador,
  }) =>
      RezoConVoz(
        sesion: sesion,
        motor: motor,
        pantalla: pantalla,
        preferencias: preferencias,
        esperar: esperar ?? ((duracion) async => esperas.add(duracion)),
        temporizador: temporizador,
      );
```

3. Al final de `main()`, agregar:

```dart
  test('mientras dice una frase prepara la siguiente; en la última del paso, la primera del paso que viene', () async {
    await voz.empezar();
    await pumpEventQueue();
    expect(motor.preparados, [_anuncio], reason: 'la Señal de la Cruz es una sola frase: sigue el anuncio');
    motor.terminar();
    await pumpEventQueue();
    expect(motor.dichos.last, _anuncio);
    expect(motor.preparados.last, _lineas('padrenuestro').first);
  });

  test('después de la última frase del rosario no prepara nada', () async {
    motor.hablaSola = true;
    await voz.empezar();
    await pumpEventQueue();
    final gloria = _lineas('gloria');
    expect(motor.preparados.last, gloria.length > 1 ? gloria.last : gloria.first);
    expect(motor.preparados.where((p) => p == gloria.last), hasLength(1));
  });

  test('cambiar la velocidad vuelve a preparar la frase siguiente', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.cambiarVelocidad(VelocidadVoz.lenta);
    expect(motor.preparados, [_anuncio, _anuncio]);
  });

  test('si la frase tarda más de medio segundo en sonar, avisa que prepara la voz hasta que suena', () async {
    final temporizadores = <_TemporizadorFalso>[];
    voz.dispose();
    voz = crear(temporizador: (duracion, alVencer) {
      expect(duracion, RezoConVoz.esperaAntesDePreparando);
      final temporizador = _TemporizadorFalso(alVencer);
      temporizadores.add(temporizador);
      return temporizador;
    });
    motor.empiezaAlHablar = false;
    await voz.empezar();
    await pumpEventQueue();
    expect(voz.preparandoVoz, isFalse);
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isTrue);
    motor.empezar();
    expect(voz.preparandoVoz, isFalse);
  });

  test('si la frase suena enseguida, no avisa', () async {
    final temporizadores = <_TemporizadorFalso>[];
    voz.dispose();
    voz = crear(temporizador: (duracion, alVencer) {
      final temporizador = _TemporizadorFalso(alVencer);
      temporizadores.add(temporizador);
      return temporizador;
    });
    await voz.empezar();
    await pumpEventQueue();
    temporizadores.last.vencer();
    expect(voz.preparandoVoz, isFalse);
  });

  test('detener y terminar sueltan el modelo; pausar no', () async {
    await voz.empezar();
    await pumpEventQueue();
    await voz.pausar();
    expect(motor.soltadas, 0);
    await voz.reanudar();
    await pumpEventQueue();
    await voz.detener();
    expect(motor.soltadas, 1);
    motor.hablaSola = true;
    await voz.empezar();
    await pumpEventQueue();
    expect(voz.estado, EstadoVoz.apagada);
    expect(motor.soltadas, 2);
  });
```

En `test/services/preferences_service_test.dart`, al final del grupo o de `main()`, agregar:

```dart
  test('el aviso de las voces naturales se recuerda y restablecer no lo borra', () async {
    final preferencias = await preferenciasDePrueba();
    expect(preferencias.avisoVocesNaturalesVisto, isFalse);
    preferencias.marcarAvisoVocesNaturales();
    expect(preferencias.avisoVocesNaturalesVisto, isTrue);
    preferencias.resetToDefaults();
    expect(preferencias.avisoVocesNaturalesVisto, isTrue);
    final reabierta = await preferenciasDePrueba({'pref_aviso_voces_naturales': true});
    expect(reabierta.avisoVocesNaturalesVisto, isTrue);
  });
```

(si el archivo no importa `../support/app_harness.dart`, usar la misma forma de crear preferencias que ya usa el archivo).

En `test/screens/rezo_screen_test.dart`, dentro de `group('rezar con voz', …)`:

1. Agregar `import 'package:app_resar_rosario/logic/voces_naturales.dart';`, `import 'package:app_resar_rosario/services/descarga_voces.dart';` y `import '../support/voz_natural_falsa.dart';`.
2. Cambiar `conVoz` para que, por omisión, el aviso ya se haya visto:

```dart
    Future<({RosarioSession sesion, MotorVozFalso motor, PantallaFalsa pantalla, PreferencesService preferencias})>
        conVoz(WidgetTester tester, {List<VozDisponible>? voces, bool avisoVisto = true, DescargaVoces? descarga}) async {
      final sesion = RosarioSession(reloj: () => lunes)..comenzar();
      final motor = MotorVozFalso();
      if (voces != null) motor.voces = voces;
      final pantalla = PantallaFalsa();
      final preferencias = await preferenciasDePrueba(avisoVisto ? {'pref_aviso_voces_naturales': true} : const {});
      await tester.pumpWidget(envolver(
        const RezoScreen(),
        preferencias: preferencias,
        sesion: sesion,
        servicios: serviciosDePrueba(voz: motor, pantalla: pantalla, descargaVoces: descarga),
      ));
      await tester.pumpAndSettle();
      return (sesion: sesion, motor: motor, pantalla: pantalla, preferencias: preferencias);
    }
```

3. Al final del grupo, agregar:

```dart
    testWidgets('la primera vez, la bocina ofrece las voces naturales; Rezar ahora empieza la voz', (tester) async {
      final d = await conVoz(tester, avisoVisto: false);
      await tocarBocina(tester);
      expect(find.text('Voces más naturales'), findsOneWidget);
      expect(
        find.text('Hay voces más naturales para rezar. Puedes descargarlas en Configuración (145 MB, mejor con Wi-Fi).'),
        findsOneWidget,
      );
      expect(d.motor.dichos, isEmpty);
      await tester.tap(find.text('Rezar ahora'));
      await tester.pumpAndSettle();
      expect(d.motor.dichos, [senal]);
      expect(d.preferencias.avisoVocesNaturalesVisto, isTrue);
      await tester.tap(find.text('Detener voz'));
      await tester.pumpAndSettle();
      await tocarBocina(tester);
      expect(find.text('Voces más naturales'), findsNothing, reason: 'sale una sola vez');
    });

    testWidgets('Ir a Configuración la abre encima del rezo, sin voz; al volver sigue en el mismo paso', (tester) async {
      final d = await conVoz(tester, avisoVisto: false);
      await tocarBocina(tester);
      await tester.tap(find.text('Ir a Configuración'));
      await tester.pumpAndSettle();
      expect(find.text('Configuración'), findsOneWidget);
      expect(d.motor.dichos, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(d.sesion.indice, 0);
      expect(find.byTooltip('Rezar con voz'), findsOneWidget);
      expect(d.preferencias.avisoVocesNaturalesVisto, isTrue);
    });

    testWidgets('con las voces naturales descargadas o descargándose no ofrece nada', (tester) async {
      final d = await conVoz(tester, avisoVisto: false, descarga: DescargaVocesFalsa(estado: EstadoDescarga.listas));
      await tocarBocina(tester);
      expect(find.text('Voces más naturales'), findsNothing);
      expect(d.motor.dichos, [senal]);
    });

    testWidgets('mientras se prepara la voz dice "Preparando la voz…"', (tester) async {
      final d = await conVoz(tester);
      d.motor.empiezaAlHablar = false;
      await tester.tap(find.byTooltip('Rezar con voz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Preparando la voz…'), findsNothing, reason: 'medio segundo de gracia');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Preparando la voz…'), findsOneWidget);
      expect(find.text('Pausar'), findsOneWidget, reason: 'los controles siguen');
      d.motor.empezar();
      await tester.pump();
      expect(find.text('Preparando la voz…'), findsNothing);
    });

    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      final d = await conVoz(tester);
      d.motor.avisosDePrueba.add('La voz natural no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      expect(find.text('La voz natural no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });
```

En `test/support/recorridos_app.dart`:

1. En `Recorrido('rezo con voz', …)`, después de `await tocar(tester, find.byTooltip('Rezar con voz'));`, agregar:

```dart
    await revisar('aviso de voces naturales');
    await tocar(tester, find.text('Rezar ahora'));
```

2. En el recorrido `'sin voz en español'`, después de `await tocar(tester, find.byTooltip('Rezar con voz'));`, agregar:

```dart
      await tocar(tester, find.text('Rezar ahora'));
```

Buscar otras pruebas que toquen la bocina en la pantalla del rezo (`grep -rn "Rezar con voz" test`): `test/widgets/barra_rezo_test.dart` prueba solo la barra y no cambia; cualquier otra que pase por `RezoScreen` debe tocar "Rezar ahora" o guardar `'pref_aviso_voces_naturales': true`.

- [ ] **Step 2: Correr las pruebas y ver que fallan**

Run: `flutter test test/services/rezo_con_voz_test.dart test/services/preferences_service_test.dart test/screens/rezo_screen_test.dart`
Expected: FAIL: `temporizador`, `preparandoVoz`, `avisoVocesNaturalesVisto` y el aviso no existen.

- [ ] **Step 3: La preferencia del aviso**

En `lib/services/preferences_service.dart`:

1. Agregar la clave junto a las demás: `static const String _kAvisoVocesNaturales = 'pref_aviso_voces_naturales';`
2. Agregar el campo `bool _avisoVocesNaturales;` junto a `_velocidadVoz`, y en la lista de inicialización del constructor, después de `_velocidadVoz = _leerVelocidad(_prefs)`, agregar `, _avisoVocesNaturales = _prefs.get(_kAvisoVocesNaturales) == true`.
3. Después de `cambiarVelocidadVoz`, agregar:

```dart
  /// Si ya se mostró el aviso de las voces naturales al tocar la bocina. "Restablecer configuración" no lo borra.
  bool get avisoVocesNaturalesVisto => _avisoVocesNaturales;

  void marcarAvisoVocesNaturales() {
    if (_avisoVocesNaturales) return;
    _avisoVocesNaturales = true;
    unawaited(_prefs.setBool(_kAvisoVocesNaturales, true));
    notifyListeners();
  }
```

(`resetToDefaults` no cambia: su lista de claves no incluye `_kAvisoVocesNaturales`).

- [ ] **Step 4: `RezoConVoz` prepara, avisa y suelta**

En `lib/services/rezo_con_voz.dart`:

1. Cambiar el constructor a:

```dart
  RezoConVoz({
    required this._sesion,
    required this._motor,
    required this._pantalla,
    required this._preferencias,
    Future<void> Function(Duration duracion)? esperar,
    Timer Function(Duration duracion, void Function() alVencer)? temporizador,
  })  : _esperar = esperar ?? ((duracion) => Future<void>.delayed(duracion)),
        _temporizador = temporizador ?? Timer.new {
    _sesion.addListener(_alCambiarSesion);
    _ciclo = AppLifecycleListener(onStateChange: alCambiarCicloDeVida);
  }
```

2. Después de `silencioTrasAnuncio`, agregar:

```dart
  /// Lo que una frase espera su voz antes de que aparezca "Preparando la voz…".
  static const Duration esperaAntesDePreparando = Duration(milliseconds: 500);
```

3. Después de `final Future<void> Function(Duration duracion) _esperar;`, agregar:

```dart
  final Timer Function(Duration duracion, void Function() alVencer) _temporizador;
```

y después de `bool _enPrimerPlano = true;`:

```dart
  bool _preparandoVoz = false;

  /// La frase que viene, ya pedida al motor; si cambia la velocidad, se vuelve a pedir.
  String? _siguiente;

  /// Una frase lleva más de medio segundo esperando su voz (la voz natural se está generando).
  bool get preparandoVoz => _preparandoVoz;
```

4. En `cambiarVelocidad`, después de `await _motor.fijarVelocidad(nueva);`, agregar:

```dart
    final siguiente = _siguiente;
    if (_estado == EstadoVoz.rezando && siguiente != null) unawaited(_motor.preparar(siguiente));
```

5. En `detener()`, después de `await _callar();`, agregar `await _soltarModelo();`. En `_terminar()` y en `_fallar()`, al final de cada uno, agregar `await _soltarModelo();`.

6. Reemplazar `_rezar` por:

```dart
  /// Dice el paso, guarda el silencio y avanza, hasta que se acaba el rosario o cambia el turno. Mientras dice una
  /// frase, pide al motor que prepare la siguiente.
  Future<void> _rezar(int turno) async {
    while (_vigente(turno)) {
      final paso = _sesion.pasoActual;
      final fragmentos = fragmentosParaVoz(textoParaVoz(paso, _sesion.tipoMisterio));
      for (var i = 0; i < fragmentos.length; i++) {
        _prepararSiguiente(i + 1 < fragmentos.length ? fragmentos[i + 1] : _primeraDelPasoSiguiente());
        final resultado = await _hablar(turno, fragmentos[i]);
        if (!_vigente(turno)) return;
        if (resultado == ResultadoVoz.fallo) return _fallar();
        // El teléfono la calló sin que la app lo pidiera: queda en pausa y la persona decide.
        if (resultado == ResultadoVoz.detenida) return pausar();
      }
      // Después del último paso la voz calla y la pantalla se queda ahí: la persona toca "Terminar Rosario".
      if (_sesion.esUltimo) return _terminar();
      await _esperar(esAnuncio(paso) ? silencioTrasAnuncio : silencioEntreOraciones);
      if (!_vigente(turno)) return;
      _avanzandoSola = true;
      try {
        _sesion.siguiente();
      } finally {
        _avanzandoSola = false;
      }
    }
  }

  /// La primera frase del paso que viene; en el último paso, ninguna.
  String? _primeraDelPasoSiguiente() {
    final siguiente = _sesion.indice + 1;
    if (siguiente >= _sesion.pasos.length) return null;
    final fragmentos = fragmentosParaVoz(textoParaVoz(_sesion.pasos[siguiente], _sesion.tipoMisterio));
    return fragmentos.isEmpty ? null : fragmentos.first;
  }

  void _prepararSiguiente(String? texto) {
    _siguiente = texto;
    if (texto != null) unawaited(_motor.preparar(texto));
  }

  /// Dice [texto]. Si tarda más de [esperaAntesDePreparando] en empezar a sonar, avisa "Preparando la voz…".
  Future<ResultadoVoz> _hablar(int turno, String texto) async {
    final aviso = _temporizador(esperaAntesDePreparando, () {
      if (_vigente(turno)) _cambiarPreparando(true);
    });
    try {
      return await _motor.hablar(texto, alEmpezar: () {
        aviso.cancel();
        _cambiarPreparando(false);
      });
    } finally {
      aviso.cancel();
      _cambiarPreparando(false);
    }
  }

  void _cambiarPreparando(bool valor) {
    if (_desechado || _preparandoVoz == valor) return;
    _preparandoVoz = valor;
    notifyListeners();
  }

  /// La voz se apagó: el modelo de las voces naturales se suelta (en pausa se conserva).
  Future<void> _soltarModelo() async {
    _siguiente = null;
    await _motor.soltar();
  }
```

7. En `dispose()`, dentro de `if (activa) { … }`, después de `unawaited(_callar());`, agregar `unawaited(_motor.soltar());`.

- [ ] **Step 5: "Preparando la voz…" en la tira**

En `lib/widgets/paso_oracion_layout.dart`:

1. En `ControlesVoz`, agregar al constructor `this.preparando = false,` y el campo:

```dart
  /// La voz se está generando: arriba de la fila aparece "Preparando la voz…".
  final bool preparando;
```

2. En `_TiraVoz.build`, guardar la `Row` actual en `final fila = Row(…);` y terminar con:

```dart
    if (!voz.preparando) return fila;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: colores.acento)),
              const SizedBox(width: AppTokens.espacioS),
              Flexible(
                child: Text(
                  'Preparando la voz…',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colores.acento),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.espacioS),
        fila,
      ],
    );
```

- [ ] **Step 6: El rezo: aviso de una sola vez, avisos del motor y "preparando"**

En `lib/screens/rezo_screen.dart`:

1. Agregar a los imports: `import '../logic/voces_naturales.dart';`, `import '../services/descarga_voces.dart';`, `import '../services/preferences_service.dart';`, `import '../services/servicios_dispositivo.dart';` y `import 'configuracion_screen.dart';`.

2. En `_RezoScreenState`, agregar el campo `StreamSubscription<String>? _avisos;`, y en `initState`, después de `_fallos = …;`:

```dart
    _avisos = context.read<ServiciosDispositivo>().voz.avisos.listen(_mostrarAviso);
```

En `dispose`, antes de `super.dispose();`, agregar `_avisos?.cancel();`. Después de `_avisarFallo`, agregar:

```dart
  void _mostrarAviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
  }

  /// La primera vez que se toca la bocina, si las voces naturales no están ni se están descargando, las ofrece.
  /// Devuelve verdadero solo si la persona eligió "Rezar ahora".
  Future<bool> _ofrecerVocesNaturales() async {
    final prefs = context.read<PreferencesService>();
    final descarga = context.read<DescargaVoces>();
    if (prefs.avisoVocesNaturalesVisto || descarga.listas || descarga.estado == EstadoDescarga.descargando) return true;
    final rezarAhora = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('Voces más naturales'),
        content: Text(
          'Hay voces más naturales para rezar. Puedes descargarlas en Configuración '
          '(${megabytes(bytesDelModelo)} MB, mejor con Wi-Fi).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Ir a Configuración')),
          FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Rezar ahora')),
        ],
      ),
    );
    prefs.marcarAvisoVocesNaturales();
    if (!mounted) return false;
    if (rezarAhora == false) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfiguracionScreen()));
      return false;
    }
    return rezarAhora ?? false;
  }
```

3. En `_rezarConVoz`, después de `_ocupado = true;` y dentro del `try`, antes de `final inicio = await voz.empezar();`, agregar:

```dart
      if (!await _ofrecerVocesNaturales() || !mounted) return;
```

4. En `build`, en `ControlesVoz(…)`, agregar `preparando: voz.preparandoVoz,`.

- [ ] **Step 7: Correr las pruebas**

Run: `flutter test test/services/rezo_con_voz_test.dart test/services/preferences_service_test.dart test/screens/rezo_screen_test.dart test/screens/configuracion_screen_test.dart test/responsivo_test.dart test/accesibilidad/`
Expected: PASS.

- [ ] **Step 8: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run (Git Bash): `for f in lib/services/rezo_con_voz.dart lib/services/preferences_service.dart lib/widgets/paso_oracion_layout.dart lib/screens/rezo_screen.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 9: Commit**

```bash
git add lib/services/rezo_con_voz.dart lib/services/preferences_service.dart lib/widgets/paso_oracion_layout.dart lib/screens/rezo_screen.dart test/services/rezo_con_voz_test.dart test/services/preferences_service_test.dart test/screens/rezo_screen_test.dart test/support/recorridos_app.dart
git commit -m "feat: el rezo prepara la frase siguiente, avisa mientras se genera la voz y ofrece las voces naturales" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task N4: La tarjeta "Voz para rezar" con las voces naturales

**Files:**
- Modify: `lib/widgets/tarjeta_voz.dart`
- Modify: `lib/screens/configuracion_screen.dart` (`_confirmarRestablecer`)
- Modify: `lib/screens/mis_oraciones_screen.dart` (avisos del motor)
- Modify: `lib/main.dart` (licencia OpenRAIL-M)
- Test: `test/screens/configuracion_screen_test.dart`, `test/screens/mis_oraciones_screen_test.dart`, `test/licencias_test.dart` (nuevo)

**Interfaces:**
- Consumes: `DescargaVoces` (estado, error, bytesListos, bytesTotales, listas, terminadas, descargar, cancelar, borrar), `vocesNaturales`, `nombreDeVozNatural`, `vozNaturalPorOmision`, `esVozNatural`, `megabytes`, `mensajeDeErrorDeDescarga`, `EstadoDescarga`, `ErrorDescarga` (N1); `MotorVoz.avisos`, `MotorVoz.soltar` (N2); `EscucharEnVoz` (A2); `DescargaVocesFalsa` (N1).
- Produces: la tarjeta con el bloque de descarga, la sección "Voces naturales", "Generadas por computadora.", "Borrar voces naturales" y "Ver voces del teléfono (N)"; Restablecer elige Mujer 1 con las voces descargadas; la licencia registrada.

- [ ] **Step 1: Escribir las pruebas que fallan**

En `test/screens/configuracion_screen_test.dart`, agregar `import 'package:app_resar_rosario/logic/voces_naturales.dart';` y `import '../support/voz_natural_falsa.dart';`, y al final de `main()` el grupo:

```dart
  group('Voces naturales', () {
    Future<({MotorVozFalso motor, PreferencesService preferencias, DescargaVocesFalsa descarga})> abrir(
      WidgetTester tester, {
      EstadoDescarga estado = EstadoDescarga.noDescargadas,
      ErrorDescarga? error,
      int bytesListos = 0,
      Map<String, Object> guardado = const {},
    }) async {
      final descarga = DescargaVocesFalsa(estado: estado, error: error, bytesListos: bytesListos);
      final motor = MotorVozFalso();
      if (estado == EstadoDescarga.listas) motor.voces = [...vocesNaturales, ...motor.voces];
      final preferencias = await preferenciasDePrueba(guardado);
      await tester.pumpWidget(envolver(
        const ConfiguracionScreen(),
        preferencias: preferencias,
        servicios: serviciosDePrueba(voz: motor, descargaVoces: descarga),
      ));
      await tester.pumpAndSettle();
      return (motor: motor, preferencias: preferencias, descarga: descarga);
    }

    Future<void> verTexto(WidgetTester tester, String texto) async {
      await tester.scrollUntilVisible(find.text(texto), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }

    testWidgets('sin descargar ofrece la descarga con su peso y dice que son generadas', (tester) async {
      await abrir(tester);
      await verTexto(tester, 'Descargar voces naturales');
      expect(
        find.text('Voces que suenan más naturales. Se descargan una sola vez: 145 MB. Generadas por computadora.'),
        findsOneWidget,
      );
      await verTexto(tester, 'La del teléfono');
      expect(find.text('Voces del teléfono'), findsOneWidget);
    });

    testWidgets('Descargar pide confirmar y solo con Descargar empieza a bajar', (tester) async {
      final d = await abrir(tester);
      await verTexto(tester, 'Descargar voces naturales');
      await tester.tap(find.text('Descargar voces naturales'));
      await tester.pumpAndSettle();
      expect(
        find.text('Se descargarán 145 MB. Mejor con Wi-Fi, para no gastar tus datos. Después funcionan sin internet.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(d.descarga.descargas, 0);
      await tester.tap(find.text('Descargar voces naturales'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descargar'));
      await tester.pump();
      expect(d.descarga.descargas, 1);
    });

    testWidgets('mientras descarga muestra cuánto lleva y se puede cancelar', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.descargando, bytesListos: 54000000);
      await verTexto(tester, 'Cancelar descarga');
      expect(find.text('Descargando: 54 de 145 MB'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Cancelar descarga'));
      await tester.pumpAndSettle();
      expect(d.descarga.cancelaciones, 1);
    });

    testWidgets('si falla dice por qué y Reintentar vuelve a bajar', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.error, error: ErrorDescarga.sinEspacio);
      await verTexto(tester, 'Reintentar');
      expect(find.text('No hay espacio suficiente en el teléfono. Se necesitan 145 MB.'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(d.descarga.descargas, 1);
    });

    testWidgets('al terminar avisa que quedó Mujer 1 y muestra las voces naturales', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.descargando);
      d.motor.voces = [...vocesNaturales, ...d.motor.voces];
      d.descarga.terminar();
      await tester.pumpAndSettle();
      expect(find.text('Listo. Ahora reza con la voz Mujer 1. Toca otra voz para cambiarla.'), findsOneWidget);
      await verTexto(tester, 'Mujer 1');
      expect(find.text('Mujer 1'), findsOneWidget);
    });

    testWidgets('descargadas: las 10 en su sección, la nota discreta y las del teléfono plegadas', (tester) async {
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      for (final nombre in ['Mujer 1', 'Mujer 5', 'Hombre 1', 'Hombre 5']) {
        await verTexto(tester, nombre);
        expect(find.text(nombre), findsOneWidget);
      }
      await verTexto(tester, 'Generadas por computadora.');
      expect(
        tester.getSize(find.text('Generadas por computadora.')).height,
        lessThan(tester.getSize(find.text('Hombre 5')).height),
        reason: 'la nota va en letra más chica',
      );
      await verTexto(tester, 'Ver voces del teléfono (3)');
      expect(find.text('La del teléfono'), findsNothing);
      await tester.tap(find.text('Ver voces del teléfono (3)'));
      await tester.pumpAndSettle();
      await verTexto(tester, 'La del teléfono');
      expect(find.text('La del teléfono'), findsOneWidget);
    });

    testWidgets('si la voz elegida es del teléfono, sus voces se ven abiertas', (tester) async {
      await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'es-mx-x-voz1-local|es-MX'});
      await verTexto(tester, 'Voz 1');
      expect(find.text('Voz 1'), findsOneWidget);
    });

    testWidgets('elegir una voz natural la guarda y Escuchar dice la muestra con ella', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.listas);
      await verTexto(tester, 'Hombre 2');
      await tester.tap(find.text('Hombre 2'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, (nombre: 'natural-hombre-2', idioma: 'es'));
      final semantica = tester.ensureSemantics();
      try {
        tester.semantics.tap(find.semantics.byLabel('Escuchar Hombre 2'));
        await tester.pumpAndSettle();
        expect(d.motor.usadas.last, vocesNaturales[6]);
        expect(d.motor.dichos.last, muestraDeVoz);
      } finally {
        semantica.dispose();
      }
    });

    testWidgets('Borrar pide confirmar, borra y la voz pasa a la del teléfono', (tester) async {
      final d = await abrir(tester, estado: EstadoDescarga.listas, guardado: {'pref_voz': 'natural-mujer-1|es'});
      await verTexto(tester, 'Borrar voces naturales');
      await tester.tap(find.text('Borrar voces naturales'));
      await tester.pumpAndSettle();
      expect(find.text('Se liberarán 145 MB. Podrás descargarlas otra vez.'), findsOneWidget);
      await tester.tap(find.text('Borrar'));
      await tester.pumpAndSettle();
      expect(d.descarga.borrados, 1);
      expect(d.motor.soltadas, greaterThanOrEqualTo(1));
      expect(d.preferencias.voz, isNull);
    });

    testWidgets('restablecer con las voces descargadas deja Mujer 1 y Normal', (tester) async {
      final d = await abrir(
        tester,
        estado: EstadoDescarga.listas,
        guardado: {'pref_voz': 'natural-hombre-3|es', 'pref_voz_velocidad': 'lenta'},
      );
      await verTexto(tester, 'Restablecer configuración');
      await tocar(tester, find.text('Restablecer configuración'));
      await tester.tap(find.text('Restablecer'));
      await tester.pumpAndSettle();
      expect(d.preferencias.voz, vozNaturalPorOmision.clave);
      expect(d.preferencias.velocidadVoz, VelocidadVoz.normal);
    });

    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      final d = await abrir(tester);
      d.motor.avisosDePrueba.add('La voz natural no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      expect(find.text('La voz natural no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });
  });
```

En `test/screens/mis_oraciones_screen_test.dart`, dentro de `group('Escuchar una oración', …)`, agregar:

```dart
    testWidgets('un aviso del motor sale como mensaje', (tester) async {
      await abrirAveMaria(tester);
      motor.avisosDePrueba.add('La voz natural no pudo arrancar. Se usa la voz del teléfono.');
      await tester.pump();
      expect(find.text('La voz natural no pudo arrancar. Se usa la voz del teléfono.'), findsOneWidget);
    });
```

Crear `test/licencias_test.dart`:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la licencia OpenRAIL-M de las voces naturales viene en la app y se registra', () {
    final licencia = File('assets/licencias/openrail-m-supertonic.txt').readAsStringSync();
    expect(licencia, contains('RAIL'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/licencias/openrail-m-supertonic.txt'));
    expect(File('lib/main.dart').readAsStringSync(), contains("'assets/licencias/openrail-m-supertonic.txt'"));
  });
}
```

- [ ] **Step 2: Correr las pruebas y ver que fallan**

Run: `flutter test test/screens/configuracion_screen_test.dart test/screens/mis_oraciones_screen_test.dart test/licencias_test.dart`
Expected: FAIL: la tarjeta no tiene la descarga ni las voces naturales; Mis oraciones no muestra los avisos; `main.dart` no registra la licencia.

- [ ] **Step 3: La tarjeta con las voces naturales**

En `lib/widgets/tarjeta_voz.dart`:

1. Agregar a los imports: `import '../logic/voces_naturales.dart';` y `import '../services/descarga_voces.dart';`.

2. Reemplazar el comentario de `TarjetaVoz` por:

```dart
/// La voz para rezar: las voces naturales (o su descarga), las del teléfono (plegadas si ya están las naturales),
/// cada una con "Escuchar" que se puede detener, y la velocidad, la misma del rezo.
```

3. Reemplazar `_TarjetaVozState` completo por:

```dart
class _TarjetaVozState extends State<TarjetaVoz> {
  late final MotorVoz _motor;
  late final DescargaVoces _descarga;
  late final EscucharEnVoz _escucha;
  StreamSubscription<void>? _terminadas;
  StreamSubscription<String>? _avisos;
  late bool _listasAntes;

  /// `null` mientras se leen las voces.
  List<VozDisponible>? _voces;

  /// Hay un diálogo abierto (descargar o borrar): un segundo toque no abre otro.
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _motor = context.read<ServiciosDispositivo>().voz;
    _descarga = context.read<DescargaVoces>();
    _listasAntes = _descarga.listas;
    _descarga.addListener(_alCambiarDescarga);
    _terminadas = _descarga.terminadas.listen(
      (_) => _mostrar('Listo. Ahora reza con la voz ${nombreDeVozNatural(vozNaturalPorOmision)}. '
          'Toca otra voz para cambiarla.'),
    );
    _avisos = _motor.avisos.listen(_mostrar);
    _escucha = EscucharEnVoz(motor: _motor, preferencias: context.read<PreferencesService>())
      ..addListener(_alCambiarEscucha);
    unawaited(_cargar());
  }

  Future<void> _cargar() async {
    final voces = await _motor.vocesEnEspanol();
    if (!mounted) return;
    setState(() => _voces = voces);
  }

  /// Al quedar listas o al borrarse, la lista de voces cambia.
  void _alCambiarDescarga() {
    final listas = _descarga.listas;
    if (listas == _listasAntes) return;
    _listasAntes = listas;
    unawaited(_cargar());
  }

  void _alCambiarEscucha() {
    if (mounted) setState(() {});
  }

  void _mostrar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
  }

  @override
  void dispose() {
    _descarga.removeListener(_alCambiarDescarga);
    _terminadas?.cancel();
    _avisos?.cancel();
    // Si "Escuchar" seguía hablando, calla al salir de Configuración.
    _escucha
      ..removeListener(_alCambiarEscucha)
      ..dispose();
    super.dispose();
  }

  void _escuchar(VozDisponible? voz) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    if (_escucha.suena(clave)) {
      unawaited(_escucha.detener());
    } else {
      unawaited(_escucha.escucharCon(voz, muestraDeVoz, clave: clave));
    }
  }

  Future<void> _descargar() async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final total = megabytes(_descarga.bytesTotales);
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('Descargar voces naturales'),
          content: Text(
            'Se descargarán $total MB. Mejor con Wi-Fi, para no gastar tus datos. Después funcionan sin internet.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Descargar')),
          ],
        ),
      );
      if (!mounted || !(confirmado ?? false)) return;
      unawaited(_descarga.descargar());
    } finally {
      _ocupado = false;
    }
  }

  Future<void> _borrar() async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final prefs = context.read<PreferencesService>();
      final total = megabytes(_descarga.bytesTotales);
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (dialogo) => AlertDialog(
          scrollable: true,
          title: const Text('¿Borrar las voces naturales?'),
          content: Text('Se liberarán $total MB. Podrás descargarlas otra vez.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const EtiquetaBoton('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogo, true), child: const EtiquetaBoton('Borrar')),
          ],
        ),
      );
      if (!mounted || !(confirmado ?? false)) return;
      await _escucha.detener();
      await _motor.soltar();
      if (esVozNatural(prefs.voz)) prefs.elegirVoz(null);
      await _descarga.borrar();
    } finally {
      _ocupado = false;
    }
  }

  Widget _opcion(VozDisponible? voz, String titulo, {String? subtitulo}) {
    final clave = voz == null ? _delTelefono : _claveDe(voz.clave);
    final suena = _escucha.suena(clave);
    return _OpcionVoz(
      clave: clave,
      titulo: titulo,
      subtitulo: subtitulo,
      sonando: suena,
      preparando: suena && _escucha.estado == EstadoEscucha.preparando,
      onEscuchar: () => _escuchar(voz),
    );
  }

  /// "La del teléfono" y las voces en español del teléfono; si no hay ninguna, el aviso.
  List<Widget> _vocesDelTelefono(BuildContext context, List<VozDisponible> delTelefono) {
    if (_voces != null && delTelefono.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.dentroDeTarjeta, vertical: AppTokens.espacioS),
          child: Text(avisoSinVozEnEspanol, style: AppTheme.resumen(context)),
        ),
      ];
    }
    final nombres = nombresDeVoces(delTelefono);
    return [
      _opcion(null, 'La del teléfono'),
      for (var i = 0; i < delTelefono.length; i++)
        _opcion(delTelefono[i], nombres[i], subtitulo: regionDeVoz(delTelefono[i].idioma)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesService>();
    final descarga = context.watch<DescargaVoces>();
    final voces = _voces;
    final lista = voces ?? const <VozDisponible>[];
    final naturales = [for (final voz in lista) if (voz.natural) voz];
    final delTelefono = [for (final voz in lista) if (!voz.natural) voz];
    final conNaturales = descarga.listas && naturales.isNotEmpty;
    final guardada = prefs.voz;
    // Mientras se leen las voces se respeta lo guardado; una voz que ya no está marca la del teléfono.
    final marcada =
        guardada == null || (voces != null && !lista.any((v) => v.clave == guardada)) ? _delTelefono : _claveDe(guardada);
    final nota = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Card(
      margin: EdgeInsets.zero,
      child: RadioGroup<String>(
        groupValue: marcada,
        onChanged: (clave) => prefs.elegirVoz(lista.where((v) => _claveDe(v.clave) == clave).firstOrNull),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (conNaturales) ...[
              const _Encabezado('Voces naturales'),
              for (final voz in naturales) _opcion(voz, nombreDeVozNatural(voz)),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.dentroDeTarjeta,
                  AppTokens.espacioS,
                  AppTokens.dentroDeTarjeta,
                  0,
                ),
                child: Text('Generadas por computadora.', style: nota),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.espacioS),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _borrar,
                    icon: const Icon(Icons.delete_outline),
                    label: const EtiquetaBoton('Borrar voces naturales'),
                  ),
                ),
              ),
              if (delTelefono.isNotEmpty)
                ExpansionTile(
                  title: Text('Ver voces del teléfono (${delTelefono.length + 1})'),
                  initiallyExpanded: !esVozNatural(guardada),
                  children: _vocesDelTelefono(context, delTelefono),
                ),
            ] else ...[
              _BloqueDescarga(descarga: descarga, onDescargar: _descargar),
              const _Encabezado('Voces del teléfono'),
              ..._vocesDelTelefono(context, delTelefono),
            ],
            _Velocidad(prefs: prefs),
          ],
        ),
      ),
    );
  }
}

/// El título de una sección de la tarjeta.
class _Encabezado extends StatelessWidget {
  const _Encabezado(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
        AppTokens.dentroDeTarjeta,
        AppTokens.espacioS,
      ),
      child: Semantics(header: true, child: Text(texto, style: AppTheme.tituloTarjeta(context))),
    );
  }
}

/// Antes de tener las voces naturales: qué son, cuánto pesan y el botón para bajarlas; mientras bajan, el progreso;
/// si falla, por qué y "Reintentar".
class _BloqueDescarga extends StatelessWidget {
  const _BloqueDescarga({required this.descarga, required this.onDescargar});

  final DescargaVoces descarga;
  final VoidCallback onDescargar;

  @override
  Widget build(BuildContext context) {
    final total = megabytes(descarga.bytesTotales);
    final error = descarga.error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTokens.dentroDeTarjeta, AppTokens.dentroDeTarjeta, AppTokens.dentroDeTarjeta, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text('Voces naturales', style: AppTheme.tituloTarjeta(context))),
          const SizedBox(height: AppTokens.espacioS),
          Text(
            'Voces que suenan más naturales. Se descargan una sola vez: $total MB. Generadas por computadora.',
            style: AppTheme.resumen(context),
          ),
          const SizedBox(height: AppTokens.espacioM),
          if (descarga.estado == EstadoDescarga.descargando) ...[
            LinearProgressIndicator(
              value: descarga.bytesTotales == 0 ? null : descarga.bytesListos / descarga.bytesTotales,
            ),
            const SizedBox(height: AppTokens.espacioS),
            Text('Descargando: ${megabytes(descarga.bytesListos)} de $total MB'),
            TextButton.icon(
              onPressed: descarga.cancelar,
              icon: const Icon(Icons.close),
              label: const EtiquetaBoton('Cancelar descarga'),
            ),
          ] else if (descarga.estado == EstadoDescarga.error && error != null) ...[
            Text(
              mensajeDeErrorDeDescarga(error),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: AppTokens.espacioS),
            FilledButton.tonalIcon(
              onPressed: () => unawaited(descarga.descargar()),
              icon: const Icon(Icons.refresh),
              label: const EtiquetaBoton('Reintentar'),
            ),
          ] else
            FilledButton.tonalIcon(
              onPressed: onDescargar,
              icon: const Icon(Icons.download_outlined),
              label: const EtiquetaBoton('Descargar voces naturales'),
            ),
        ],
      ),
    );
  }
}
```

(`_Velocidad` y `_OpcionVoz` no cambian).

- [ ] **Step 4: Restablecer elige Mujer 1 con las voces descargadas**

En `lib/screens/configuracion_screen.dart`, agregar `import '../logic/voces_naturales.dart';` y `import '../services/descarga_voces.dart';`. En `_confirmarRestablecer`, después de `final mensajero = ScaffoldMessenger.of(context);`, agregar `final descarga = context.read<DescargaVoces>();`, y después de `prefs.resetToDefaults();`:

```dart
      // Con las voces naturales en el teléfono, la voz inicial es Mujer 1.
      if (descarga.listas) prefs.elegirVoz(vozNaturalPorOmision);
```

- [ ] **Step 5: Mis oraciones muestra los avisos del motor**

En `lib/screens/mis_oraciones_screen.dart`, en `_OracionDetalleScreenState`, agregar el campo `StreamSubscription<String>? _avisos;`; en `initState`, al final:

```dart
    _avisos = context.read<ServiciosDispositivo>().voz.avisos.listen((texto) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(persist: false, content: Text(texto)));
    });
```

y en `dispose`, antes de soltar `_escucha`, `_avisos?.cancel();`.

- [ ] **Step 6: La licencia en la página de licencias**

En `lib/main.dart`, después del `LicenseRegistry.addLicense` de Lora, agregar:

```dart
  LicenseRegistry.addLicense(() async* {
    final licencia = await rootBundle.loadString('assets/licencias/openrail-m-supertonic.txt');
    yield LicenseEntryWithLineBreaks(const ['Supertonic 3 (voces naturales, Supertone)'], licencia);
  });
```

- [ ] **Step 7: Correr las pruebas**

Run: `flutter test test/screens/configuracion_screen_test.dart test/screens/mis_oraciones_screen_test.dart test/licencias_test.dart test/screens/rezo_screen_test.dart`
Expected: PASS. Si una prueba no encuentra un texto porque la lista no se desplazó lo suficiente, ajustar el paso de `scrollUntilVisible` (no lo que se comprueba).

- [ ] **Step 8: Análisis, pruebas completas y espacios duros**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan.

Run (Git Bash): `for f in lib/widgets/tarjeta_voz.dart lib/screens/configuracion_screen.dart lib/screens/mis_oraciones_screen.dart lib/main.dart test/licencias_test.dart; do echo "$f $(grep -c -F "$(printf '\xc2\xa0')" $f)"; done`
Expected: `0` en cada uno.

- [ ] **Step 9: Commit**

```bash
git add lib/widgets/tarjeta_voz.dart lib/screens/configuracion_screen.dart lib/screens/mis_oraciones_screen.dart lib/main.dart test/screens/configuracion_screen_test.dart test/screens/mis_oraciones_screen_test.dart test/licencias_test.dart
git commit -m "feat: descargar, elegir y borrar las voces naturales en Configuración" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Task N5: Recorridos, auditorías, matriz y revisión de la ronda

**Files:**
- Modify: `test/support/recorridos_app.dart`
- Test: `test/accesibilidad/auditoria_contraste_test.dart`, `test/responsivo_test.dart` (recorren `recorridos`; no se tocan)

**Interfaces:**
- Consumes: `Recorrido(nombre, recorrer, {servicios})`, `tocar`, `_abrirDesdeMenu` (`test/support/recorridos_app.dart`); `DescargaVocesFalsa`, `MotorVozFalso`, `vocesNaturales`, `EstadoDescarga`, `ErrorDescarga`.
- Produces: 5 recorridos nuevos que la auditoría de contraste y la matriz responsiva revisan en las 4 variantes de tema.

- [ ] **Step 1: Los recorridos**

En `test/support/recorridos_app.dart`, agregar `import 'package:app_resar_rosario/logic/voces_naturales.dart';` y `import 'voz_natural_falsa.dart';`, una función:

```dart
/// Abre Configuración y baja hasta [texto] de la tarjeta "Voz para rezar".
Future<void> _configuracionHasta(WidgetTester tester, String texto) async {
  await _abrirDesdeMenu(tester, 'Configuración');
  await tester.scrollUntilVisible(find.text(texto), 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}
```

y, al final de la lista `recorridos`, estos recorridos:

```dart
  Recorrido('voces naturales sin descargar', (tester, revisar) async {
    await _configuracionHasta(tester, 'Descargar voces naturales');
    await revisar('bloque de descarga');
    await tocar(tester, find.text('Descargar voces naturales'));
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
      await tester.scrollUntilVisible(find.text('Generadas por computadora.'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await revisar('nota y borrar');
      await tocar(tester, find.text('Ver voces del teléfono (3)'));
      await revisar('voces del teléfono abiertas');
      await tocar(tester, find.text('Borrar voces naturales'));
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
      await tester.tap(find.text('Detener voz'));
      await tester.pump();
      await tester.pumpAndSettle();
    },
    servicios: () => serviciosDePrueba(voz: MotorVozFalso()..empiezaAlHablar = false),
  ),
```

Si `tocar(tester, find.text('Rezar ahora'))` no se asienta en el recorrido "preparando la voz" (el indicador aparece a los 500 ms, dentro de su `pumpAndSettle`), reemplazar esa línea por `await tester.tap(find.text('Rezar ahora')); await tester.pump(); await tester.pump();` y anotarlo en la bitácora.

- [ ] **Step 2: Correr la auditoría y la matriz**

Run: `flutter test test/accesibilidad/auditoria_contraste_test.dart test/responsivo_test.dart`
Expected: PASS en las 4 variantes de tema y en todos los tamaños de la matriz. Si una pantalla nueva falla (contraste, desborde, toque de menos de 48 dp), **arreglar la pantalla** (`lib/widgets/tarjeta_voz.dart`, `lib/widgets/paso_oracion_layout.dart`, `lib/screens/rezo_screen.dart`), nunca la prueba ni la auditoría.

- [ ] **Step 3: Análisis, pruebas completas y criterios**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: todas pasan; anotar el total en la bitácora (antes: 909).

Revisar, uno por uno, los criterios 1 a 9 de la sección 10 del spec contra el código y las pruebas, y anotar en la bitácora dónde se cumple cada uno. El 10 se cumple en la N6.

- [ ] **Step 4: Commit**

```bash
git add test/support/recorridos_app.dart
git commit -m "test: recorridos de las voces naturales en la auditoría y la matriz" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

- [ ] **Step 5: Revisión final de la ronda**

El controlador despacha la revisión final de toda la ronda (de `91bf55c` al último commit) con superpowers:requesting-code-review, como en 6b. Los arreglos importantes se hacen antes de la N6; los menores se anotan en `.superpowers/sdd/2026-11-21-voces-naturales/minors-para-revision-final.md`.
