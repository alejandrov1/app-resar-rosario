# Etapa 3b: Rediseño del constructor y acabado visual — Plan de implementación (índice)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Las tareas están en los archivos de cada parte (tabla de abajo) y se ejecutan **en orden: R1, R2, … R11**. Los números R no tienen relación con las Tasks 1 a 21 del plan anterior.

**Goal:** Que armar un rosario sea sencillo para una persona mayor (bloques de 5 misterios ya armados, tarjetas en orden y editores con preguntas sencillas) y que la app se vea más cuidada, sin tocar el Rosario tradicional ni perder los datos guardados.

**Architecture:** `ParteRosario` pasa a ser una clase sellada con dos variantes: `ParteLibre` (lo que hoy es una parte) y `BloqueMisterios` (5 misterios con anuncio, Ave Marías y jaculatorias). El motor expande cada bloque a una parte libre de 5 vueltas, así que la pantalla de rezo y los 93 pasos del tradicional no cambian. El archivo del usuario sube a la versión 2 y sigue leyendo la 1. El constructor se reescribe como tarjetas con un botón "Editar" que abre uno de dos editores a pantalla completa. Letra y espacios nuevos viven en `lib/theme/`.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13.7, provider. Sin dependencias nuevas.

**Spec:** `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` (manda). Amplía y modifica `docs/superpowers/specs/2026-11-18-constructor-rosarios-design.md`. Se implementa todo salvo la sección 7 (rezo con voz), que tendrá su propio diseño y plan en la Etapa 6b.

## Cómo empezar en una sesión nueva

1. Rama de trabajo: `constructor-rosarios` (ya existe, contiene los dos diseños y este plan).
2. Leer el diseño `2026-11-19-rediseno-constructor-design.md` completo y este índice.
3. Ejecutar con **superpowers:subagent-driven-development**, desde la R1.
4. La validación de los textos de las plantillas (Task 15, Step 7 del plan anterior) sigue pendiente del usuario y **no bloquea** esta etapa.

## Global Constraints

Cada tarea las cumple aunque no las repita.

- **Rama:** `constructor-rosarios`. `git push`, PR o merge **solo con autorización explícita del usuario** (el repo `alejandrov1/app-resar-rosario` es público).
- **Commits:** el mensaje termina con la línea `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` (en este plan, como segundo `-m`). Agregar archivos con rutas explícitas; **nunca `git add -A` ni `git add .`**.
- **SDK:** Flutter 3.47.9, Dart 3.13.7.
- **Dependencias:** ninguna nueva. Las de la voz (`flutter_tts` y otra) son de la Etapa 6b y requieren aprobación del usuario.
- **Rosario tradicional:** `construirPasos()` sigue produciendo exactamente los 93 pasos de `test/fixtures/pasos_tradicional.json`. **Nunca se modifican** `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json` ni `test/support/resumen_pasos.dart`. Los textos del tradicional (`lib/data/oraciones.dart`) no cambian.
- **Referencia de la versión 1:** `test/fixtures/datos_version_1.json` se crea en la R1 y después **nunca se modifica**.
- **Plantillas:** conservan su forma actual (solo partes libres) y su marca `textosValidados` tal como está.
- **Límites:** título de oración 80; texto de oración 10 000; nombre de rosario o parte 60; 30 partes por rosario (los bloques cuentan); 50 oraciones por parte libre; 99 veces por oración; 1 a 20 vueltas por parte libre; 1 a 99 Ave Marías por misterio; hasta 50 jaculatorias por bloque; 1 000 pasos por rosario (si se pasa, "Rezar" se desactiva y explica por qué).
- **Archivo:** se escribe la versión 2 (cada parte guarda `"tipo": "libre"` o `"tipo": "misterios"`); la versión 1 se lee sin pérdida; una versión desconocida sigue el camino del archivo dañado.
- **Colores:** solo en `lib/theme/` (se permite `Colors.transparent`). **Ningún color nuevo.** Contraste mínimo 4.5:1 en texto y 3:1 en texto grande (≥ 24 px, o ≥ 18.66 px en negrita).
- **Letra y espacios:** se definen en `lib/theme/`. Texto normal 17 con interlineado 1.4; títulos de tarjeta 20 en seminegrita; resúmenes en `onSurfaceVariant`; Lora en las oraciones y en el nombre "Santo Rosario"; 24 entre tarjetas y 16 dentro de cada una; ancho máximo 600. Sin mayúsculas sostenidas. El escalado de texto se aplica una sola vez en `MaterialApp.builder`; prohibido multiplicar `fontSize` por un factor.
- **Jerarquía:** una sola acción principal destacada (`FilledButton` o `FloatingActionButton`) por pantalla; las demás, botones de texto, contorneados, tonales o el menú ⋮.
- **Toques:** 48 dp como mínimo y con etiqueta o tooltip.
- **Idioma:** interfaz en español (es-MX); nombres de pantallas, widgets, tema y lógica en español.
- **Contadores:** "1 de 5" lleva espacios duros. En este plan se escriben con la secuencia ` ` dentro de las cadenas de Dart (por ejemplo `'Parte ${i + 1} de $total'`), nunca con el carácter invisible.
- **Teléfono:** los implementadores nunca usan el teléfono. La revisión en el teléfono (R11) la hacen el controlador y el usuario.
- **Cierre de cada tarea:** `flutter analyze` termina con `No issues found!` y `flutter test` pasa completo. No se relaja ninguna prueba, no se usa `// ignore:` y no se corre ningún formateador.

## Reglas aprendidas en este proyecto (obligatorias)

Cada una viene de un error real de las rondas anteriores:

1. **No correr `dart format` ni ningún formateador.** El proyecto usa líneas de unos 120 columnas; un formateador reescribió 53 archivos.
2. **Botones:** toda etiqueta de texto de un botón usa `EtiquetaBoton` (`lib/widgets/etiqueta_boton.dart`), para que ninguna palabra se parta.
3. **`Semantics(excludeSemantics: true)` sobre un `InkWell` o un botón debe llevar `onTap:`.** Sin eso, el lector de pantalla anuncia el botón pero no lo puede activar. Probarlo con `tester.semantics.tap(...)`, no con `tester.tap`.
4. **Diálogos:** todo `AlertDialog` lleva `scrollable: true`.
5. **Listas:** el relleno inferior suma `MediaQuery.paddingOf(context).bottom`, y el horizontal suma `AppTokens.margenLateral(ancho)`. La app dibuja de borde a borde en Android 15.
6. **Formularios a pantalla completa:** copiar el patrón de `lib/screens/recordatorio_form_screen.dart`: ✕ con tooltip "Cerrar", título y "Guardar" con `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)`, `PopScope` con `confirmarDescarte` ("¿Descartar los cambios?") y relleno horizontal `AppTokens.margenFormulario`.
7. **`mounted`:** después de cada `await` en un `State`, comprobar `mounted` antes de usar `context`, `setState` o un `Navigator`.
8. **Doble toque:** toda acción que guarda, borra, cierra una pantalla o abre un editor lleva una bandera (`_cerrando`, `_ocupado`, `_eligiendo`…) que ignora el segundo toque.
9. **"Deshacer":** el `SnackBar` lleva `persist: false` para que desaparezca solo aunque tenga acción.
10. **Reordenar:** usar `onReorderItem` (entrega el índice ya ajustado), nunca `onReorder`. Las asas de arrastre miden 48 dp y son decorativas para el lector de pantalla; la alternativa accesible es el menú ⋮ ("Mover arriba", "Mover abajo").
11. **Modelos:** inmutables, con listas que no se pueden modificar (`List.unmodifiable`).
12. **Lo protegido:** `BibliotecaService` rechaza guardar o eliminar oraciones y rosarios protegidos; no se debilita esa regla.
13. **Fuente de pruebas:** `flutter_test` dibuja cada letra como un cuadrado, casi el doble de ancho que el texto real. Un desborde en pruebas puede no existir en el teléfono. Cuando una prueba revisa que algo cabe en un teléfono, se basa en lo que ya hace la matriz responsiva (botones dentro del área útil, etiquetas en una línea, sin excepciones) y lo demás se confirma en el teléfono (R11).
14. **Handles de semántica en pruebas:** liberar con `try/finally`, no con `addTearDown`.
15. **API de Flutter 3.47:** `RadioGroup` en lugar de `groupValue` en cada `Radio`; `initialValue` en `DropdownButtonFormField`.
16. **Windows:** PowerShell 5.1 no tiene `&&`. Para subir a GitHub: `git -c http.sslBackend=schannel push`.
17. **Secretos:** nunca leer, imprimir ni subir `android/key.properties`, `*.jks` ni `*.keystore`.

## Tareas y archivos

| Parte | Archivo | Tareas | Resultado |
|---|---|---|---|
| Modelo, archivo y tema | `2026-11-19-rediseno-constructor-modelo.md` | R1–R4 | Bloques de misterios en el modelo y el motor, archivo versión 2, edición pura y letra nueva |
| Pantallas del constructor | `2026-11-19-rediseno-constructor-pantallas.md` | R5–R8 | Editores de bloque y de parte libre, constructor de tarjetas y creación con pregunta |
| Acabado y cierre | `2026-11-19-rediseno-constructor-acabado.md` | R9–R11 | Inicio sin deslizar, "Desde una foto", auditorías, recorrido completo y revisión en el teléfono |

| Tarea | Título |
|---|---|
| R1 | Bloques de misterios en el modelo y el motor, con el tradicional intacto |
| R2 | Archivo versión 2 que abre la versión 1 sin pérdida |
| R3 | Edición de bloques, rosario en blanco y resúmenes en palabras |
| R4 | Letra, espacios y encabezados en el tema |
| R5 | Editor de un bloque de misterios y selector de jaculatorias |
| R6 | Editor de una parte libre |
| R7 | Constructor de tarjetas con camino de cuentas |
| R8 | Crear un rosario con la pregunta del anuncio y Mis rosarios pulido |
| R9 | Inicio que cabe sin deslizar |
| R10 | Mis oraciones, detalle, formulario y "Desde una foto" |
| R11 | Auditoría de contraste, matriz responsiva, recorrido completo y revisión en el teléfono |

## Criterios de aceptación del diseño (sección 9) y dónde se cumplen

| # | Criterio | Tarea |
|---|---|---|
| 1 | "Comenzar a Rezar" produce exactamente los mismos 93 pasos | R1 (prueba de referencia intacta y tradicional con `BloqueMisterios`); se vuelve a comprobar en R11 |
| 2 | En blanco pide nombre y decisión de anunciar, sin respuesta marcada; bloque de 5 misterios (Padre Nuestro, 10 Ave Marías, Gloria) que se reza completo | R3 (`crearRosarioEnBlanco`), R8 (flujo, pregunta y recorrido completo de 65 pasos) |
| 3 | En un bloque: cambiar el anuncio, Ave Marías de 1 a 99, agregar, quitar y mover jaculatorias; aplica a los 5 misterios | R1 (motor), R3 (operaciones), R5 (editor) |
| 4 | Varios bloques y partes libres en cualquier orden | R1 (motor y colores), R7 (agregar, mover, duplicar), R11 (recorrido de 131 pasos) |
| 5 | Partes libres con oraciones y sus veces, que se repiten de 1 a 20, sin anuncios | R3 (operaciones), R6 (editor) |
| 6 | Un archivo de la versión 1 se abre sin perder rosarios ni oraciones | R1 (referencia real de la versión 1), R2 (versión 2) |
| 7 | Inicio: frase, "Comenzar a Rezar" y "Mis rosarios" sin deslizar al 100 % en pantallas de 640 o más | R9 (diseño y pruebas), R11 (confirmación en el teléfono) |
| 8 | La opción de foto se llama "Desde una foto" | R10 |
| 9 | Auditoría de contraste y matriz de pantallas pasan con las pantallas nuevas | R7 y R8 (recorridos al día), R11 (recorridos completos) |
| 10 | `flutter analyze` sin avisos y todas las pruebas pasan | Cierre de cada tarea; R11 |
| 11 | El usuario revisa el rediseño en su teléfono | R11 |

## Ajustes respecto al diseño (decididos al escribir el plan)

El diseño no fija estos puntos; el plan los resuelve así:

1. **Base sellada:** además de `id`, `ParteRosario` expone `nombre`, `oracionesElegidas` (las que eligió el usuario: elementos de una parte libre o jaculatorias de un bloque), `toJson` y `fromJson`. Una parte sin `tipo` se lee como libre.
2. **`AnuncioMeditaciones`** exige exactamente 5 textos; un archivo con otro número es un error de formato. Los 5 campos son obligatorios y, como antes, sin límite de largo.
3. **Nombre de un bloque de grupo:** en minúsculas, como en el diseño ("Misterios gozosos"). La barra del rezo no cambia y sigue diciendo "Misterios Gozosos".
4. **Agregar partes:** "Agregar misterios" y "Agregar oraciones" abren el editor de una parte nueva; la parte se agrega solo al tocar "Guardar". Cerrar el editor no crea nada.
5. **Resumen de una parte libre:** hasta tres oraciones con sus veces entre paréntesis y "y N más"; "Se repite N veces" si se repite; lo que anuncia si viene de una plantilla.
6. **Editor de parte libre:** las veces se cambian con − y + en cada oración (desaparece el diálogo "Cambiar veces"); el menú ⋮ de cada oración conserva "Ver", que abre el detalle, desde donde se edita una oración propia.
7. **Jaculatorias:** se mueven y se quitan con el menú ⋮ (sin arrastre). El selector es la biblioteca en modo `elegirJaculatoria`: arriba "Del Rosario tradicional" y debajo "Todas las oraciones" con buscador y "Crear oración". Se permite repetir una jaculatoria.
8. **Creación en blanco:** el diálogo del nombre dice "Siguiente"; la pregunta tiene "Cancelar", "No" y "Sí", con "No" y "Sí" como botones iguales (contorneados) para que ninguna respuesta parezca marcada.
9. **Título del constructor:** el nombre del rosario es un botón con un lápiz pequeño; tocarlo abre "Nombre del rosario".
10. **Mis rosarios:** "Crear rosario" es la acción principal; "Rezar" de cada tarjeta pasa a botón tonal; "Duplicar" y "Eliminar" pasan al menú ⋮.
11. **Mis oraciones:** el botón "Nueva" pasa a "Crear oración" (verbo claro); la pantalla de lectura se titula "Desde una foto".
12. **Letra:** solo `bodyLarge` pasa de 16 a 17 con interlineado 1.4; los resúmenes usan ese tamaño en `onSurfaceVariant`; los encabezados de sección usan `titleMedium` en seminegrita y `primary`. El diseño dice que Lora "se queda" en el nombre "Santo Rosario", pero hoy el título de Inicio no la usa: el plan la aplica en Inicio y en la cabecera del menú.
13. **Inicio:** la ilustración toma el alto que sobra (entre 96 y 320) con `IntrinsicHeight`, y los espacios bajan a 16. Como la fuente de pruebas es más ancha, las pruebas comprueban "sin deslizar" en 411×914 y 800×1280, y en 360×640 que los botones quedan en el área útil; el 360×640 real se confirma en el teléfono.
14. **Mensajes:** "Rezar" desactivado por largo dice cuántos pasos tiene y qué hacer; los avisos de datos dañados dicen qué revisar.
15. **Camino de cuentas:** entre dos tarjetas hay un tramo de hilo con una cuenta pequeña (`EnlaceCuentas`), con colores que ya existen (`outlineVariant`, `cuenta`, `bordeCuenta`). `TramoCamino` desaparece.
16. **Puente temporal (R1 a R6):** mientras exista el constructor anterior, un bloque se muestra ahí como la parte libre que reza, sin poder editarse. La R7 lo elimina.

## Momentos en que se necesita al usuario

| Tarea | Qué hace el usuario |
|---|---|
| R11 | Conectar el teléfono con depuración USB y revisar el rediseño con el controlador |

## Herramientas

- **Superpowers:** `subagent-driven-development`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review`, `receiving-code-review`.
- **Frontend Design** (`frontend-design:frontend-design`): R4, R5, R6, R7, R8, R9, R10 y la revisión en el teléfono de la R11. La dirección es pulir el estilo actual, sin colores nuevos, siguiendo la sección 6 del diseño.
- **Graphify:** `graphify update .` al cerrar la R4, la R8 y la R11.
- **Teléfono (solo R11, controlador):** `adb` está en `%LOCALAPPDATA%\Android\Sdk\platform-tools`. Si se cambian ajustes del teléfono para probar, pedir permiso antes y restaurarlos al terminar.

## Estructura de archivos al terminar

```
lib/
  models/rosario.dart                    ParteRosario (sellada), ParteLibre, BloqueMisterios, AnuncioMisterios, FuenteMisterios
  models/oracion.dart                    LimitesBiblioteca con avesMarias y jaculatorias
  data/rosario_tradicional.dart          tradicional con un BloqueMisterios y jaculatoriasTradicionales
  logic/rosario_session.dart             expandirBloque y construirPasos con bloques
  logic/edicion_rosario.dart             operaciones de bloques, vueltas, copia y resumenParte
  services/almacen_rosarios.dart         archivo versión 2 que lee la 1
  services/biblioteca_service.dart       copiarParte y crearRosarioEnBlanco
  theme/app_tokens.dart                  letra, espacios de tarjeta e ilustración de Inicio
  theme/app_theme.dart                   bodyLarge 17/1.4, tituloTarjeta, resumen, encabezado, nombreApp
  widgets/titulo_seccion.dart            (nuevo) encabezado de sección
  widgets/camino_cuentas.dart            EnlaceCuentas (reemplaza a TramoCamino)
  widgets/preguntar_anuncio.dart         (nuevo) pregunta del anuncio al crear
  screens/editor_bloque_screen.dart      (nuevo) editor de un bloque de misterios
  screens/editor_parte_libre_screen.dart (nuevo) editor de una parte libre
  screens/constructor_rosario_screen.dart  constructor de tarjetas (reescrito)
  screens/editor_parte_screen.dart       (se elimina en la R7)
test/
  fixtures/datos_version_1.json          (nuevo) archivo real de la versión 1
  services/archivo_version_1_test.dart   (nuevo)
  screens/editor_bloque_screen_test.dart (nuevo)
  screens/editor_parte_libre_screen_test.dart (nuevo)
  screens/editor_parte_screen_test.dart  (se elimina en la R7)
  widgets/titulo_seccion_test.dart       (nuevo)
docs/
  verificacion-rediseno.md               (nuevo, R11)
```
