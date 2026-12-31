# Recorrido guiado y rosario nuevo. Plan de construcción

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** cambiar la bienvenida y los 14 consejos por un recorrido guiado que sale una sola vez, y estrenar un ícono y un rosario de Inicio detallados.

**Architecture:** `RecorridoGuiado` (ChangeNotifier) guarda en qué paso va; `CapaRecorrido` se dibuja encima del `Navigator`, en el `builder` de `MaterialApp`, así sobrevive a los cambios de pantalla. Cada paso declara en qué lugar de la app ocurre y una función lleva la app a ese lugar, de modo que avanzar, retroceder y saltar usan el mismo camino. El arte lo genera un programa de `tool/` y entra como imagen; el alto contraste conserva el dibujo por código.

**Tech Stack:** Flutter, provider, shared_preferences, `flutter_launcher_icons` (ya instalados). Python con numpy y Pillow, solo para generar el arte. Sin dependencias nuevas en la app.

**Spec:** `docs/superpowers/specs/2026-12-30-recorrido-guiado-y-rosario-nuevo-design.md`

## Para empezar

- Rama `constructor-rosarios`, desde `172006a` o el commit que agregó este plan. PR #2 hacia `main` abierto y en verde: **no se une** hasta que Alejandro pruebe esta versión y lo autorice.
- Causa ya confirmada por Alejandro y reproducida: los consejos salen uno por visita. No hay que volver a investigarla.
- Boceto y referencias, fuera de git: `.superpowers/evidencias/rosario-nuevo/`.
- Dos partes independientes: A (tareas 1 a 5, recorrido) y B (tareas 6 a 8, arte). La 6 se puede hacer primero para que Alejandro vea el arte pronto.

## Global Constraints

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en `lib/theme/`.
- Textos en español de México, comentarios en español, archivos en CRLF. Etiquetas con `EtiquetaBoton`.
- Toque de 48 dp, o 64 con «Botones grandes». Contraste de 4.5:1 en texto y 3:1 en controles, en las 4 variantes.
- El Rosario tradicional tiene 93 pasos. No se tocan `pasos_tradicional_test.dart`, `pasos_tradicional.json`, `resumen_pasos.dart` ni `datos_version_1.json`.
- Los títulos y textos de los pasos se copian letra por letra de la tabla 4.2 del diseño.
- La campana y el canal `rosario_alarms_v2` no cambian.
- Un emulador a la vez, sin ventana, y nada pesado (compilar o probar) mientras esté encendido. No tocar el antivirus.
- No leer `key.properties` ni archivos `.jks`/`.keystore`; los APK se compilan sin abrirlos.
- Commits terminan con la línea `Co-Authored-By` vigente en la sesión. La rama se sube sin preguntar; el PR no se une sin autorización.

## Review Focus

1. Cerrar la app a la mitad del recorrido y volver a abrirla: no sale nada. → Tarea 3
2. Botón o gesto Atrás de Android durante el recorrido, estando en Inicio: retrocede un paso y no cierra la app. → Tarea 3
3. Letra al 300 % con el teléfono acostado: los botones de la tarjeta se ven y se puede saltar. → Tarea 4
4. Texto compartido desde otra app a la mitad del recorrido: se cierra y se abre «Nueva oración». → Tarea 3
5. Quien eligió otro rosario para Inicio conserva su elección después del recorrido. → Tarea 2

---

## Parte A. Recorrido

### Task 1: los pasos y lo que se guarda

**Files:**
- Create: `lib/logic/recorrido.dart`, `test/logic/recorrido_test.dart`
- Modify: `lib/services/preferences_service.dart`, `test/services/preferences_service_test.dart`

**Interfaces — Produces:**
- `enum LugarRecorrido { inicio, rezo, misRosarios, misOraciones, agendar, configuracion }`
- `enum PasoRecorrido` con los 15 valores de la tabla 4.2, en su orden (`saludo` … `fin`), y los campos `String id`, `LugarRecorrido lugar`, `String titulo`, `String texto`, `bool seToca`, `int indiceRezo` (0 salvo `rezoAnterior`, que es 1).
- `int? get numero` (1 a 13; `null` en `saludo` y `fin`) y `const int totalPasosRecorrido = 13`.
- `PreferencesService.recorridoVisto` (`bool`, clave `pref_recorrido_visto`) y `void marcarRecorridoVisto()`.

El valor final se llama `fin` porque `final` es palabra reservada; su `id` es `'final'`.

- [ ] **Step 1: pruebas que fallan**

```dart
test('son 13 pasos numerados entre el saludo y el final', () {
  expect(PasoRecorrido.values, hasLength(15));
  expect(PasoRecorrido.values.first.id, 'saludo');
  expect(PasoRecorrido.values.last.id, 'final');
  expect([for (final p in PasoRecorrido.values) ?p.numero], [for (var i = 1; i <= 13; i++) i]);
});
test('se tocan comenzar, continuar, la flecha, la casita y el menú', () {
  expect([for (final p in PasoRecorrido.values) if (p.seToca) p.id],
      ['inicio_comenzar', 'rezo_continuar', 'rezo_anterior', 'rezo_casa', 'inicio_menu']);
});
// En preferences_service_test.dart:
test('el recorrido visto se conserva al reabrir y al restablecer', () async { /* marcar, releer: true; restablecer: true */ });
test('quien viene de los consejos no lo tiene visto y se limpian las claves viejas', () async {
  SharedPreferences.setMockInitialValues({'pref_guia_vista': true, 'pref_consejos_vistos': ['inicio_menu']});
  final prefs = await SharedPreferences.getInstance();
  expect(PreferencesService(prefs).recorridoVisto, isFalse);
  await Future<void>.delayed(Duration.zero);
  expect(prefs.containsKey('pref_guia_vista') || prefs.containsKey('pref_consejos_vistos'), isFalse);
});
```

- [ ] **Step 2:** `flutter test test/logic/recorrido_test.dart test/services/preferences_service_test.dart` → fallan porque no existe.
- [ ] **Step 3:** escribir los pasos y la preferencia. La limpieza de las claves viejas se activa en la tarea 5, cuando ya nadie las lee; hasta entonces su prueba va con `skip: 'tarea 5'`.
- [ ] **Step 4:** mismas pruebas → pasan.
- [ ] **Step 5:** commit `feat: los 13 pasos del recorrido guiado y su preferencia`.

### Task 2: el que lleva la app a cada lugar

**Files:**
- Create: `lib/services/recorrido_guiado.dart`, `test/services/recorrido_guiado_test.dart`

**Interfaces**
- Consumes: `PasoRecorrido`, `PreferencesService`, `RosarioSession` (`comenzar()`, `siguiente()`, `anterior()`, `reiniciar()`, `indice`, `enInicio`).
- Produces:

```dart
class RecorridoGuiado extends ChangeNotifier {
  RecorridoGuiado({required PreferencesService preferencias, required RosarioSession sesion,
      required GlobalKey<NavigatorState> navegador, DateTime Function()? reloj});
  PasoRecorrido? get paso;            // null: no hay recorrido
  bool get activo;
  void empezar({bool conSaludo = true}); // conSaludo: false desde el menú
  void siguiente();
  void anterior();                    // en saludo y en el paso 1, cierra
  void saltar();
  void registrar(PasoRecorrido paso, BuildContext ancla);
  void soltar(PasoRecorrido paso, BuildContext ancla);
  BuildContext? anclaDe(PasoRecorrido paso);
}
```

Reglas de la implementación:
- `empezar()` llama a `marcarRecorridoVisto()` de inmediato.
- Un solo método privado `_llevarA(PasoRecorrido)` deja la app como el paso lo pide, venga de donde venga: `popUntil((r) => r.isFirst)` si el lugar cambia; `sesion.reiniciar()` fuera del rezo; en el rezo, `sesion.comenzar()` **sin argumentos** (el tradicional) y `siguiente()`/`anterior()` hasta `indiceRezo`; en las otras pantallas, `push` de su `MaterialPageRoute`.
- El paso 9 (menú) no abre el menú de verdad: al avanzar va directo a Mis rosarios. Así no hay un menú que cerrar.
- `siguiente()` y `anterior()` ignoran llamadas durante 400 ms después de un cambio, medidos con `reloj`. `saltar()` nunca se ignora.
- `saltar()` y pasar de `fin` llaman a `_llevarA(PasoRecorrido.saludo)` y dejan `paso` en `null`.

- [ ] **Step 1: pruebas que fallan**, con una app mínima que use la misma llave de navegador:
  - `recorre los 15 pasos y cada uno queda en su pantalla`: tras cada `siguiente()`, la pantalla visible corresponde a `paso.lugar`.
  - `regresar desde Mis rosarios vuelve a Inicio, y desde el paso 6 deja el rezo en la primera oración`.
  - `saltar desde cualquier paso deja Inicio, sin rezo y sin pantallas encima` (un caso por cada uno de los 15).
  - `queda visto en cuanto empieza`: `empezar()` → `recorridoVisto` es `true` sin avanzar.
  - `no cambia el rosario elegido para Inicio`: con `rosarioDeInicio = 'mio'`, al terminar sigue siendo `'mio'`, y en el paso 3 los pasos de la sesión son 93.
  - `un doble toque avanza un solo paso`.
- [ ] **Step 2:** `flutter test test/services/recorrido_guiado_test.dart` → fallan.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** pasan.
- [ ] **Step 5:** commit `feat: el recorrido lleva la app de pantalla en pantalla`.

### Task 3: la capa, cuándo sale y el botón Atrás

**Files:**
- Create: `lib/widgets/capa_recorrido.dart`, `test/widgets/capa_recorrido_test.dart`, `test/recorrido_guiado_test.dart`
- Modify: `lib/app.dart`, `lib/screens/principal_screen.dart`, `lib/theme/seccion_colores.dart`, `test/support/app_harness.dart`

**Interfaces**
- Consumes: `RecorridoGuiado`; `huecoParaConsejo` de `lib/logic/lugar_consejo.dart` (se conserva).
- Produces: `CapaRecorrido({required Widget child})`; `AnclaRecorrido({required PasoRecorrido paso, required Widget child})`, que registra y suelta su contexto y sin `RecorridoGuiado` arriba solo muestra a su hijo; `TarjetaRecorrido`; `SeccionesTema.veloRecorrido` y `SeccionesTema.anilloRecorrido`.

Decisiones:
- `SantoRosarioApp` pasa a `StatefulWidget`: crea la llave del navegador y `RecorridoGuiado`, y los libera.
- `CapaRecorrido` va dentro del `MediaQuery` que ya pone `builder`, para que la tarjeta respete la letra elegida. Siempre es el mismo árbol (`Stack` con `child` dentro de `AbsorbPointer`, `ExcludeSemantics` y `ExcludeFocus`, que se encienden con `activo`), para que las pantallas no pierdan su estado.
- La capa está fuera del `Navigator`: no hay `Overlay`. En la tarjeta no se usan `tooltip` ni `showDialog`.
- El hueco se mide después de cada cuadro mientras el recorrido está activo. Antes de medir, `Scrollable.ensureVisible` si el control está en una lista. Si a los 2 s no hay control, tarjeta centrada.
- **Atrás:** el estado de `SantoRosarioApp` se registra con `WidgetsBinding.instance.addObserver` en `initState`, antes de que exista `MaterialApp`, y su `didPopRoute` devuelve `true` con el recorrido activo. El manifiesto tiene `enableOnBackInvokedCallback="true"`: en Inicio, Android cierra la app sin avisarle a Flutter, así que mientras está activo hay que llamar a `SystemNavigator.setFrameworkHandlesBack(true)`, y volver a llamarlo después de cada cambio de ruta, porque `WidgetsApp` lo corrige. Al terminar, dejarlo como lo pida `Navigator.canPop()`. Esto se comprueba en el emulador; las pruebas no bastan.
- `PrincipalScreen._abrirBienvenidaSiFalta` pasa a `_empezarRecorridoSiFalta`, con las mismas tres condiciones de hoy y `recorridoVisto`. `_abrir` (texto compartido) llama antes a `saltar()`.
- `preferenciasDePrueba` da `pref_recorrido_visto: true`; se agrega `const Map<String, Object> sinRecorrido = {'pref_recorrido_visto': false}`.

- [ ] **Step 1: pruebas que fallan**
  - En `capa_recorrido_test.dart`: el hueco rodea al control con 8 dp; tocar el hueco avanza en un paso "Toca" y no hace nada en uno de "Ver"; tocar fuera no hace nada y el control de abajo no recibe el toque; sin control, a los 2 s la tarjeta sale centrada y se puede seguir; sin animaciones el hueco salta; el lector de pantalla solo encuentra la tarjeta y anuncia «Paso 3 de 13».
  - En `test/recorrido_guiado_test.dart`, con la app completa y la función `reabrir` de `principal_screen_test.dart`:

```dart
testWidgets('sale la primera vez y nunca más, aunque se cierre a la mitad', (tester) async {
  await tester.pumpWidget(await appDePrueba(preferencias: sinRecorrido));
  await tester.pumpAndSettle();
  expect(find.text('¿Te enseño la app?'), findsOneWidget);
  for (var i = 0; i < 5; i++) {
    await reabrir(tester);
    expect(find.byType(TarjetaRecorrido), findsNothing, reason: 'reapertura ${i + 1}');
  }
});
```

  - Además: `Ahora no` no vuelve a salir; con aviso o texto compartido no sale y queda pendiente; un texto compartido a la mitad lo cierra y abre «Nueva oración»; `handlePopRoute` en el paso 4 lleva al 3, y en el saludo lo cierra sin cerrar la app.
  - Cuidado: el anillo que late no termina nunca. Con el recorrido abierto, usar `pump` con tiempo y no `pumpAndSettle`, o apagar las animaciones en la prueba. Ajustar el ejemplo de arriba si el saludo también anima.
- [ ] **Step 2:** `flutter test test/widgets/capa_recorrido_test.dart test/recorrido_guiado_test.dart` → fallan.
- [ ] **Step 3:** implementar.
- [ ] **Step 4:** pasan.
- [ ] **Step 5:** commit `feat: el recorrido ilumina cada control y sale una sola vez`.

### Task 4: anclas en las pantallas y pantallas difíciles

**Files:**
- Modify: `inicio_screen.dart`, `mis_rosarios_screen.dart`, `mis_oraciones_screen.dart`, `agendar_rosario_screen.dart` (en `lib/screens/`); `barra_rezo.dart`, `paso_oracion_layout.dart`, `control_tamano_texto.dart`, `app_drawer.dart` (en `lib/widgets/`); `test/support/recorridos_app.dart`, `test/responsivo_test.dart`, `test/theme/contraste_botones_test.dart`, `test/widgets/app_drawer_test.dart`

- [ ] **Step 1: pruebas que fallan**
  - `los 13 pasos encuentran su control` con la app completa, en 411×914 y 360×640.
  - En `recorridos_app.dart`, el recorrido «bienvenida» y el de «consejos en pantalla» se cambian por uno que avanza los 15 pasos. `responsivo_test` lo corre en sus tamaños, hasta 300 % y acostado, y comprueba que la tarjeta quede en el área útil, que «Siguiente» y «Saltar» se vean, y que la tarjeta no tape el hueco cuando hay lugar para ambos.
  - Contraste: texto de la tarjeta 4.5:1 y anillo 3:1 contra el velo, en las 4 variantes.
  - Menú: «Cómo usar la app» dice «Ver el recorrido otra vez», cierra el menú y empieza en el paso 1.
- [ ] **Step 2:** correrlas → fallan.
- [ ] **Step 3:** poner `AnclaRecorrido` en los 13 controles. La casita (`rezoCasa`) no tenía ancla: es el primer botón de `BarraRezo`. `ControlTamanoTexto` ancla la tarjeta completa. Mientras existan los consejos, las dos anclas conviven.
- [ ] **Step 4:** pasan.
- [ ] **Step 5:** commit `feat: el recorrido pasa por Inicio, el rezo y las cuatro pantallas del menú`.

### Task 5: quitar la bienvenida y los consejos

**Files:**
- Delete: `lib/screens/bienvenida_screen.dart`, `lib/logic/consejos.dart`, `lib/widgets/consejos_pantalla.dart`, `test/screens/bienvenida_screen_test.dart`, `test/logic/consejos_test.dart`, `test/widgets/consejos_pantalla_test.dart`, `test/consejos_test.dart`
- Modify: `rezo_screen.dart`, `constructor_rosario_screen.dart`, `configuracion_screen.dart`, las pantallas y piezas de la tarea 4, `preferences_service.dart`, `app.dart`, `principal_screen_test.dart`, `app_harness.dart`

- [ ] **Step 1:** antes de borrar, mover a `capa_recorrido.dart` lo que se reutilice (la forma con punta y la medida del texto). `lugar_consejo.dart` y su prueba se quedan.
- [ ] **Step 2:** quitar `ConsejosPantalla`, `AnclaConsejo`, `EvitarConsejo`, `observadorPantallas`, `guiaVista`, `consejosVistos` y sus métodos. En `rezo_screen.dart` se van `_consejoVoz`, `_pasoInicialVoz`, `_pasoDelConsejoVoz`, `_cerrarConsejoVoz` y `_alCambiarVoz`; en `ControlesVoz`, `onConsejoEntendido` y `anunciarConsejo`.
- [ ] **Step 3:** activar la limpieza de claves viejas de la tarea 1 y quitar su `skip`.
- [ ] **Step 4:** pasar a `test/recorrido_guiado_test.dart` los casos de `principal_screen_test.dart` que sigan valiendo (aviso, texto compartido, error al leerlo) y borrar los demás del grupo «la bienvenida de la primera vez».
- [ ] **Step 5:** `Grep` de `Consejo|Bienvenida|guiaVista|consejosVistos` en `lib` y `test`: solo quedan `lugar_consejo`, los colores `consejo*` y la prueba de limpieza de claves.
- [ ] **Step 6:** `flutter analyze` limpio y suite completa en verde. Anotar el número nuevo de pruebas; el anterior era 1,480 y debe bajar por las borradas.
- [ ] **Step 7:** commit `feat: el recorrido sustituye a la bienvenida y a los consejos`.

---

## Parte B. Arte

### Task 6: el programa que dibuja el rosario

**Files:**
- Create: `tool/rosario_con_volumen.py`, a partir de `.superpowers/evidencias/rosario-nuevo/boceto.py`

**Interfaces — Produces:** `python tool/rosario_con_volumen.py [--boceto]` escribe `assets/images/rosario-claro.webp`, `assets/images/rosario-oscuro.webp` (1500 × 1050, fondo transparente, menos de 300 KB cada una), `tool/icono/completo.png`, `tool/icono/frente.png` y `tool/icono/monocromo.png` (1024). Con `--boceto`, solo la lámina en `.superpowers/evidencias/rosario-nuevo/`.

- [ ] **Step 1:** calcular cada pieza solo en su recuadro. Debe terminar en menos de 60 segundos; el boceto tarda casi 6 minutos.
- [ ] **Step 2:** corregir los defectos del boceto:
  - la cadena del tramo final llega a la argolla de la cruz, y las 5 cuentas se reparten hasta ahí;
  - en el ícono, la cruz deja al menos 3 % del lado libre hasta las cuentas;
  - las cuentas doradas pierden la raya horizontal;
  - el Cristo tiene proporciones creíbles (cabeza inclinada, torso, piernas juntas, paño) y sin rasgos en la cara;
  - eslabones visibles entre cuentas.
- [ ] **Step 3:** mirar las referencias 3, 9 y 16 junto a la lámina y ajustar materiales. No calcar ninguna.
- [ ] **Step 4:** comprobar en la lámina: Inicio en claro y oscuro a 312 × 218 dp; ícono a 300, 72 y 48 px, en círculo y en cuadrado redondeado; monocromo.
- [ ] **Step 5:** enviar la lámina a Alejandro con `SendUserFile` y preguntarle si le gusta o qué cambia. **Las tareas 7 y 8 esperan su respuesta**; mientras tanto se puede seguir con la parte A.
- [ ] **Step 6:** commit `feat: programa que dibuja el rosario con volumen`.

### Task 7: el rosario en Inicio

**Files:**
- Create: `lib/widgets/ilustracion_rosario.dart`, `test/widgets/ilustracion_rosario_test.dart`, `assets/images/rosario-claro.webp`, `assets/images/rosario-oscuro.webp`
- Modify: `lib/screens/inicio_screen.dart`, `pubspec.yaml`, `test/screens/principal_screen_test.dart`, `docs/creditos.md`

**Interfaces — Produces:** `IlustracionRosario()`: imagen clara u oscura según el tema, o `DibujoRosario` en alto contraste; siempre con la etiqueta «Imagen de un rosario».

- [ ] **Step 1: pruebas que fallan**
  - Claro usa `rosario-claro.webp`; oscuro, `rosario-oscuro.webp`; en las dos variantes de alto contraste hay un `DibujoRosario` y ninguna imagen.
  - Una sola etiqueta «Imagen de un rosario» en las 4 variantes.
  - Cada imagen pesa menos de 300 KB, y sus cuatro esquinas son transparentes.
  - Las pruebas de tamaño de `principal_screen_test.dart` (entre 96 y 320) miden `IlustracionRosario`.
- [ ] **Step 2:** correrlas → fallan.
- [ ] **Step 3:** implementar con `Image.asset(fit: BoxFit.contain)` y `precacheImage` al iniciar Inicio, para que no parpadee. El alto contraste se lee de `PreferencesService.useHighContrast`.
- [ ] **Step 4:** agregar los créditos: hechas con `tool/rosario_con_volumen.py`, y una nota con las fotos consultadas, su licencia y su enlace. Volver a abrir cada ficha para confirmar la licencia.
- [ ] **Step 5:** `flutter test test/widgets/ilustracion_rosario_test.dart test/screens/principal_screen_test.dart test/creditos_test.dart` → pasan.
- [ ] **Step 6:** commit `feat: rosario detallado en Inicio, con versión clara y oscura`.

### Task 8: el ícono

**Files:**
- Delete: `lib/widgets/dibujo_icono.dart`, `tool/exportar_icono.dart`
- Modify: `flutter_launcher_icons.yaml`, `lib/theme/seccion_colores.dart` (`ColoresIcono`, si nadie más lo usa), `test/icono_test.dart`, `docs/creditos.md`; todos los PNG del ícono

- [ ] **Step 1:** ampliar `icono_test.dart`: `monocromo.png` es de un solo color; `completo.png` no tiene transparencia. Las pruebas de zona segura y de metadatos siguen igual.
- [ ] **Step 2:** el programa exporta también `android/app/src/main/ic_launcher-playstore.png` (512) y `assets/icons/icono-rosario.png` (192), sin metadatos.
- [ ] **Step 3:** el fondo adaptable pasa de color a imagen: `tool/icono/fondo.png` con el azul con luz, en `adaptive_icon_background`.
- [ ] **Step 4:** `dart run flutter_launcher_icons`. Revisar con `git status` que solo cambien íconos.
- [ ] **Step 5:** `flutter test test/icono_test.dart test/creditos_test.dart` → pasan.
- [ ] **Step 6:** commit `feat: ícono con un rosario detallado`.

---

## Cierre

### Task 9: revisión, emuladores e instalables

- [ ] **Step 1:** suite completa y `flutter analyze`. Dividir la suite en grupos y correrlos a la vez, pero **arrancarlos escalonados**: dos arranques simultáneos de Flutter chocan (`PathExistsException`) y uno se cuelga.
- [ ] **Step 2:** un revisor nuevo, sin este contexto, lee el diseño y los cambios desde el commit de este plan. Corregir lo que encuentre.
- [ ] **Step 3:** emuladores, uno a la vez (`santo_samsung_s24`, `santo_google_pixel9`, `rosario_360x640`):

| Prueba | Dónde |
|---|---|
| Instalación limpia: recorrido completo, pasos 1 a 13 | S24 y Pixel 9 |
| Cerrar y abrir la app 5 veces después: no sale nada | S24 |
| Forzar el cierre en el paso 6 y abrir: no sale nada | S24 |
| Instalar encima de la versión de `ef5e66c`: sale una vez y se conservan oraciones y rosarios | S24 |
| Gesto y botón Atrás en el saludo y en los pasos 1, 4 y 10: la app no se cierra | S24 y Pixel 9 |
| «Cómo usar la app» lo repite | Pixel 9 |
| TalkBack: lee la tarjeta y «Siguiente» avanza con doble toque | S24 |
| Letra al 200 %, acostado, alto contraste y animaciones apagadas | Pixel 9 y chico |
| Ícono en el cajón, con tema, y al abrir la app | S24 y Pixel 9 |

- [ ] **Step 4:** resultados en `docs/verificacion-visual.md`, con lo que no se pudo comprobar; marcar como histórica la parte de los consejos. Enviar láminas a Alejandro.
- [ ] **Step 5:** subir, esperar CI e iOS en verde, y mirar la captura del simulador de iPhone.
- [ ] **Step 6:** subir la versión a `1.0.0+2`, para distinguir esta instalación de la anterior en «Acerca de». Compilar los dos APK, comprobar que la firma siga siendo la misma (SHA-256 del certificado `2a046491…377d`), bajar el IPA del CI, copiar los tres a `C:\Users\Alejandro\Desktop\santo-rosario-instalables\` y rehacer `SHA256.txt`.
- [ ] **Step 7:** actualizar la descripción del PR #2 (menciona la bienvenida, los 14 consejos y el número de pruebas) y `docs/instalar.md` si hace falta.
- [ ] **Step 8:** decirle a Alejandro qué probar en su teléfono y pedir autorización para unir el PR.

La versión anterior del IPA en Drive y la huella de `instalar-iphone.md` se cambian juntas, cuando él suba el archivo.
