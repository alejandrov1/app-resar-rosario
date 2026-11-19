# Rediseño del constructor, acabado visual y rezo con voz — Diseño

**Fecha:** 19 de noviembre de 2026 · **Rama:** `constructor-rosarios` · **Estado:** aprobado por el usuario en el chat, sección por sección.

Este documento amplía y modifica `docs/superpowers/specs/2026-11-18-constructor-rosarios-design.md`. Donde los dos se contradicen, manda este. Reemplaza las secciones 4.3 (constructor) y 4.4 (misterios de una parte) del diseño anterior, y ajusta su sección 5.1 (modelos).

## 1. Motivo

El usuario probó en su teléfono las Etapas 0 a 6. Todo funcionó, pero pidió cuatro cambios:

1. Armar un rosario es complejo para una persona mayor: hoy hay que agregar a mano cada Padre Nuestro y cada Ave María.
2. Un misterio siempre es un Padre Nuestro y diez Ave Marías, así que debe venir ya armado.
3. La app debe verse más cuidada, con un punto medio de experiencia: cómoda para adultos mayores sin volverse pesada para los demás.
4. Los rosarios deben poder rezarse solos con voz.

## 2. Decisiones del usuario

| # | Tema | Decisión |
|---|---|---|
| 1 | Gloria | Fijo al final de cada misterio |
| 2 | Plantillas | Conservan su forma actual (Divina Misericordia, Siete Dolores, Por los difuntos) |
| 3 | Rosario nuevo | Se crea con un bloque de 5 misterios ya cargado. Al crearlo, la persona decide si se anuncian los misterios del día, sin respuesta marcada de antemano |
| 4 | Jaculatorias | Ninguna viene cargada. Se agregan eligiendo entre las del Rosario tradicional o desde la biblioteca de oraciones |
| 5 | Anuncios | Solo se eligen en el bloque de misterios. Las partes libres no tienen anuncios |
| 6 | Bloques | Un rosario puede tener varios bloques de 5 misterios. En cada bloque se puede cambiar el número de Ave Marías |
| 7 | Constructor | Tarjetas en orden, con un botón "Editar" que abre preguntas sencillas |
| 8 | Personalización | Mejor acabado visual sin cambiar los colores. Configuración se queda igual |
| 9 | Voz | Etapa nueva después del rediseño, con la pantalla encendida. En Configuración se elige voz masculina o femenina. El detalle se define en esa etapa |
| 10 | Textos | Los textos del Rosario tradicional no cambian |

También se acordó:

- La frase de Inicio debe caber sin deslizar.
- "Con la cámara" pasa a llamarse "Desde una foto", porque también abre la galería.

## 3. Conceptos

- **Bloque de misterios.** Son siempre 5 misterios. Cada misterio se reza en este orden:
  1. Anuncio, si se eligió uno.
  2. Un Padre Nuestro.
  3. Las Ave Marías.
  4. El Gloria.
  5. Las jaculatorias, en el orden elegido.

  El número de Ave Marías y las jaculatorias son los mismos para los 5 misterios del bloque.
- **Parte libre.** Tiene un nombre, sus oraciones (cada una con cuántas veces se reza) y cuántas veces se repite la parte completa.
- **Anuncio de un bloque.** Hay cuatro opciones:
  - Ninguno.
  - Misterios del día.
  - Un grupo fijo: Gozosos, Dolorosos, Gloriosos o Luminosos.
  - Mis meditaciones: 5 textos, uno por misterio.

## 4. Modelo y motor

### 4.1 Modelos

`ParteRosario` pasa a ser una clase sellada con dos variantes.

```dart
sealed class ParteRosario { String get id; }

class ParteLibre extends ParteRosario {
  final String id;
  final String nombre;
  final List<ElementoParte> elementos;
  final FuenteMisterios misterios;   // SinMisterios(vueltas) en lo que crea el usuario
}

sealed class AnuncioMisterios {}
class SinAnuncio extends AnuncioMisterios {}
class AnuncioDelDia extends AnuncioMisterios {}
class AnuncioGrupo extends AnuncioMisterios { final TipoMisterio tipo; }
class AnuncioMeditaciones extends AnuncioMisterios { final List<String> textos; }  // exactamente 5

class BloqueMisterios extends ParteRosario {
  final String id;
  final AnuncioMisterios anuncio;
  final int avesMarias;              // 1 a 99; 10 por omisión
  final List<String> jaculatorias;   // ids de oraciones, en orden; vacía por omisión
}
```

- El nombre visible de un bloque se deriva de su anuncio: "Misterios del día", "Misterios gozosos", "Mis meditaciones" o "Misterios".
- `ParteLibre` conserva `FuenteMisterios` para que las plantillas y sus copias no pierdan sus anuncios. El editor solo permite cambiar las vueltas cuando la fuente es `SinMisterios`. En los demás casos muestra el anuncio como texto de solo lectura y lo conserva al guardar.
- Todos los modelos siguen siendo inmutables, con listas que no se pueden modificar.

### 4.2 Motor

`construirPasos` expande cada `BloqueMisterios` en 5 vueltas con el orden de la sección 3. Usa `app:padrenuestro`, `app:avemaria` (con `veces = avesMarias`), `app:gloria` y las jaculatorias elegidas.

- **Colores:** un bloque cuenta como parte con vueltas, así que usa el color de misterios. Las partes anteriores usan el de iniciales y las posteriores el de finales, igual que hoy.
- **Rosario tradicional:** se expresa con un `BloqueMisterios(anuncio: AnuncioDelDia(), avesMarias: 10, jaculatorias: [María, Madre de gracia; Sagrado Corazón; Oh Jesús mío])` entre sus partes de oraciones iniciales y finales. Debe producir exactamente los 93 pasos de `test/fixtures/pasos_tradicional.json`. Esa prueba no se modifica.
- **Plantillas:** no cambian.

### 4.3 Almacenamiento

- El archivo pasa a la versión 2, y cada parte guarda `"tipo": "libre"` o `"tipo": "misterios"`.
- Un archivo de la versión 1 se lee sin pérdida: cada parte se interpreta como parte libre con su fuente de misterios. La versión 2 se escribe en el siguiente guardado.
- Un archivo de una versión desconocida sigue el camino de archivo dañado que ya existe.

### 4.4 Límites

Se mantienen los del diseño anterior. Además:

- Ave Marías por misterio: de 1 a 99.
- Jaculatorias por bloque: hasta 50.
- Los bloques cuentan dentro del máximo de 30 partes.
- Con varios bloques un rosario puede pasar de 1 000 pasos. En ese caso "Rezar" se desactiva y explica por qué, como hoy.

## 5. Constructor

### 5.1 Crear un rosario

- "Crear rosario" ofrece "Empezar en blanco" o "Partir de una plantilla o del tradicional".
- "Empezar en blanco" pide el nombre y después pregunta "¿Quieres que se anuncien los misterios del día?", con "Sí" y "No" y ninguna opción marcada. Crea el rosario con un bloque de 5 misterios: Padre Nuestro, 10 Ave Marías, Gloria y sin jaculatorias. Si la respuesta fue "Sí", el anuncio es el de los misterios del día; si fue "No", no hay anuncio.
- Cancelar en cualquier paso no crea nada.

### 5.2 Pantalla del rosario

- Las partes aparecen como tarjetas en orden, unidas por una línea discreta con pequeñas cuentas. La línea es decorativa para el lector de pantalla.
- Cada tarjeta muestra:
  - el nombre de la parte;
  - un resumen en palabras, por ejemplo "5 misterios · Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: Oh Jesús mío";
  - un botón "Editar".
- El menú ⋮ de cada tarjeta ofrece "Mover arriba", "Mover abajo", "Duplicar" y "Eliminar". Al eliminar aparece "Deshacer", que vence a los pocos segundos.
- Mantener presionada una tarjeta permite arrastrarla. El menú es la alternativa accesible.
- Al final de la lista están "+ Agregar misterios" y "+ Agregar oraciones". Ambos desaparecen al llegar al máximo de partes y lo explican con un texto.
- "Rezar" queda fijo abajo. Si no se puede rezar, el botón lo explica al tocarlo.
- El nombre del rosario se cambia desde el título.
- El lector de pantalla anuncia cada tarjeta con su nombre, su posición ("Parte 2 de 4") y sus acciones.

### 5.3 Editar un bloque de misterios

Es una pantalla completa con ✕ "Cerrar", "Guardar" y el aviso "¿Descartar los cambios?" si se sale sin guardar.

1. **"¿Se anuncian los misterios?":** No, Los del día, Un grupo fijo o Mis meditaciones. "Un grupo fijo" muestra la elección del grupo. "Mis meditaciones" muestra cinco campos, uno por misterio.
2. **"Ave Marías por misterio":** botones − y + alrededor de un número grande, de 1 a 99.
3. **"Jaculatorias al final de cada misterio":**
   - Muestra la lista elegida, y cada jaculatoria se puede quitar o mover arriba y abajo.
   - "+ Agregar jaculatoria" abre un selector. Arriba aparecen las tres jaculatorias del Rosario tradicional y debajo la biblioteca completa con buscador, incluidas las oraciones propias.

### 5.4 Editar una parte libre

Es una pantalla completa con el mismo patrón de cerrar, guardar y descartar. Contiene:

- el nombre de la parte;
- sus oraciones, cada una con cuántas veces se reza (de 1 a 99), con quitar y mover;
- "+ Agregar oración", que abre la biblioteca o permite escribir una oración nueva;
- "Repetir la parte", de 1 a 20 veces.

### 5.5 Rosario tradicional y plantillas

Se muestran con las mismas tarjetas en modo de solo lectura: sin "Editar", sin menú y sin arrastre, con "Rezar" y "Crear mi versión".

## 6. Acabado visual

Mantiene los colores, Configuración y los temas claro y oscuro.

- **Letra:**
  - Lora se queda en el texto de las oraciones y en el nombre "Santo Rosario".
  - El texto normal de la interfaz pasa de 16 a 17 puntos, con un interlineado de 1.4.
  - Los títulos de tarjeta pasan a 20 puntos en seminegrita, y los resúmenes van en un tono más suave.
  - No se usan mayúsculas sostenidas.
  - Los tamaños se definen en `lib/theme/` y el escalado de Configuración sigue aplicándose una sola vez.
- **Jerarquía:** una sola acción principal destacada por pantalla. Las demás acciones van como botones de texto o en el menú ⋮.
- **Espacios:** 24 puntos entre tarjetas y 16 dentro de cada tarjeta. Todas las tarjetas comparten el mismo estilo de borde y sombra, y se mantiene el ancho máximo de 600.
- **Sello propio:** el camino de cuentas aparece solo en el constructor y en el avance del rezo.
- **Inicio:** la ilustración se reduce según el alto de la pantalla para que la frase completa, "Comenzar a Rezar" y "Mis rosarios" quepan sin deslizar con el tamaño de letra al 100 % en pantallas de 640 puntos de alto o más. Con letra más grande, la pantalla puede deslizarse.
- **Textos:**
  - "Con la cámara" pasa a "Desde una foto", con la aclaración "Toma una foto o elige una imagen".
  - Los botones usan verbos claros.
  - Los errores dicen qué pasó y qué hacer.
- **Alcance:**
  - Reciben este acabado: Inicio, Mis rosarios, el constructor y sus editores, Mis oraciones y su detalle, el formulario de oración y la lectura de fotos.
  - La pantalla de rezo, los recordatorios y Configuración solo heredan la letra nueva.
- **Reglas que siguen vigentes:** contraste de 4.5:1 en texto normal y 3:1 en texto grande, toques de 48 dp, `EtiquetaBoton` en todos los botones y colores solo en `lib/theme/`.

## 7. Rezo con voz (etapa posterior)

Tendrá su propio diseño corto al comenzar su etapa. Ya quedan fijados estos puntos:

- **Uso:** un botón "Rezar con voz" en la pantalla de rezo. La app lee cada paso, avanza sola y repite las Ave Marías. Hay botones para pausar, reanudar y cambiar la velocidad.
- **Pantalla:** funciona con la pantalla encendida. Seguir con el teléfono bloqueado queda fuera de esta versión.
- **Voz:** usa las voces del teléfono y la app no envía nada. En Configuración se elige voz masculina o femenina. Si el teléfono no tiene una de las dos voces en español, la app lo explica.
- **Dependencias:** se usarán paquetes nuevos (probablemente `flutter_tts` y uno para mantener la pantalla encendida). Requieren la aprobación del usuario y una comprobación de que compilan en Android e iOS, como en la Etapa 0.

## 8. Orden de trabajo

1. **Etapa 3b: Rediseño (nueva).** Incluye:
   - el modelo y el motor con bloques;
   - la lectura de la versión 1;
   - el constructor de tarjetas y sus dos editores;
   - la creación con pregunta de anuncios;
   - el acabado visual, Inicio y "Desde una foto";
   - las auditorías y el recorrido completo;
   - una revisión con el usuario en su teléfono.

   Reutiliza `BibliotecaService`, `lib/logic/edicion_rosario.dart` y la biblioteca de oraciones. Reemplaza `lib/screens/constructor_rosario_screen.dart`, `lib/screens/editor_parte_screen.dart` y lo que no sirva de `lib/widgets/camino_cuentas.dart`.
2. **Etapa 6b: Voz (nueva).**
3. **Task 19:** privacidad y tiendas, ahora incluyendo la voz.
4. **Task 20:** pruebas en el teléfono, revisión final y cierre de la rama.
5. **Task 21:** iPhone, en una etapa posterior que requiere Mac.

La validación de los textos de las plantillas (Task 15, Step 7) sigue pendiente del usuario y no bloquea estas etapas.

## 9. Criterios de aceptación

1. "Comenzar a Rezar" produce exactamente los mismos 93 pasos que hoy.
2. Un rosario creado en blanco pide el nombre y la decisión de anunciar los misterios, sin respuesta marcada. Se crea con un bloque de 5 misterios (Padre Nuestro, 10 Ave Marías y Gloria) y se reza completo.
3. En un bloque se puede cambiar el anuncio, ajustar las Ave Marías de 1 a 99 y agregar, quitar y mover jaculatorias. Los cambios aplican a los 5 misterios.
4. Un rosario puede tener varios bloques y partes libres en cualquier orden.
5. Las partes libres tienen oraciones con sus veces y se repiten de 1 a 20 veces, sin anuncios.
6. Un archivo de datos de la versión 1 se abre sin perder rosarios ni oraciones.
7. En Inicio, la frase completa, "Comenzar a Rezar" y "Mis rosarios" caben sin deslizar con letra al 100 % en pantallas de 640 puntos de alto o más.
8. La opción de foto se llama "Desde una foto".
9. La auditoría de contraste y la matriz de pantallas pasan con las pantallas nuevas.
10. `flutter analyze` termina sin avisos y todas las pruebas pasan.
11. El usuario revisa el rediseño en su teléfono.

Los criterios del rezo con voz se fijan en su etapa.

## 10. Fuera de alcance

- Cambiar los textos del Rosario tradicional.
- Anuncios en las partes libres que crea el usuario.
- Un "modo sencillo" o ajustes nuevos en Configuración, salvo la voz.
- Colores nuevos.
- Rezo con voz con el teléfono bloqueado.
