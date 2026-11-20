# Ronda 3c: rosarios incluidos, misterios a la medida y acabado en toda la app — Diseño

**Fecha:** 20 de noviembre de 2026 · **Rama:** `constructor-rosarios` · **Estado:** aprobado por el usuario en el chat, sección por sección.

Este documento amplía y modifica `docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md` (3b). Donde los dos se contradicen, manda este. Reemplaza la decisión 2 de 3b (las plantillas conservan su forma) y la decisión 6 (varios bloques de 5 misterios con "Agregar misterios").

## 1. Motivo

El usuario revisó 3b en su teléfono el 20 de noviembre de 2026. El constructor, las partes sueltas, "Desde una foto" y el rezo de un rosario propio funcionaron bien. Pidió estos cambios:

1. Crear un rosario "a partir de un rosario existente", con todos los rosarios disponibles. Las plantillas que se le recomendaron no aparecían, porque estaban ocultas en la versión publicada.
2. Que las plantillas dejen de serlo: deben ser rosarios hechos con oraciones de la biblioteca, que se puedan editar por completo, y con oraciones verificadas en fuentes reales.
3. Quitar "Agregar misterios": un rosario en blanco ya trae sus 5 misterios, y dentro se puede agregar otro misterio.
4. Quitar "Pegar" de la hoja "Crear oración", porque ya es un botón dentro de "Escribir".
5. El acabado de 3b en toda la app.
6. "Misterios de la semana" en el menú lateral.
7. Buscador y filtro fijos en Mis oraciones.
8. Validar que los colores del rezo sean agradables.

## 2. Decisiones del usuario

| # | Tema | Decisión |
|---|---|---|
| 1 | Plantillas | Desaparecen. Divina Misericordia, Siete Dolores de María y Por los difuntos llegan a Mis rosarios como rosarios propios: se editan, duplican y borran como cualquier otro. Se agregan una sola vez |
| 2 | Oraciones de esos rosarios | Entran a la biblioteca como "De la app", con su texto verificado y protegido. Para cambiarlas se usa "Crear mi versión" |
| 3 | Estructura de los tres rosarios | La de la sección 3, aprobada tal cual |
| 4 | Conjunto de misterios | Se alarga o acorta de uno en uno, de 1 a 20. Todos los misterios rezan lo mismo |
| 5 | Dónde se ven los misterios | Numerados dentro de su tarjeta en el constructor, con "Agregar otro misterio" debajo |
| 6 | Acabado | El de 3b en todas las pantallas. El rezo conserva sus fondos por sección |
| 7 | "Atrás" desde el menú | Sin cambios: vuelve a Inicio con el menú cerrado |
| 8 | "Deshacer" | Sin cambios: 10 segundos, o 20 con navegación accesible |
| 9 | Colores del rezo | Un solo morado para los misterios, como hoy. El usuario aprueba el tono con capturas antes de cerrar |
| 10 | Rosario tradicional | Sin cambios. Sigue protegido y da exactamente 93 pasos |

## 3. Rosarios incluidos

Se agregan como rosarios propios (`TipoRosario.propio`) con identificadores nuevos generados por `nuevoId()`. En la lista de pasos, cada repetición cuenta como un paso, igual que en el tradicional.

### 3.1 Divina Misericordia (62 pasos)

1. **Parte libre "Oraciones iniciales"**, 1 vuelta: Señal de la Cruz, Padre Nuestro, Ave María y Credo.
2. **Parte libre "Decenas"**, 5 vueltas: Padre Eterno ×1 y Por su dolorosa Pasión ×10.
3. **Parte libre "Oración final"**, 1 vuelta: Santo Dios ×3.

Cuenta: 4 + 5 × 11 + 3 = 62.

### 3.2 Siete Dolores de María (77 pasos)

1. **Parte libre "Oraciones iniciales"**: Señal de la Cruz y Acto de contrición.
2. **Conjunto de misterios "Los siete dolores"**: 7 misterios con "Mis meditaciones", 7 Ave Marías y sin jaculatorias. Cada dolor se reza así: anuncio, Padre Nuestro, 7 Ave Marías y Gloria. Las meditaciones, en orden:
   1. La profecía de Simeón
   2. La huida a Egipto
   3. El Niño perdido en el templo
   4. María encuentra a Jesús camino del Calvario
   5. La crucifixión y muerte de Jesús
   6. María recibe en sus brazos el cuerpo de Jesús
   7. La sepultura de Jesús
3. **Parte libre "Oraciones finales"**: Ave María ×3 (por las lágrimas de la Virgen), Virgen dolorosísima y Oración de Nuestra Señora de los Dolores.

Cuenta: 2 + 7 × 10 + 5 = 77.

### 3.3 Por los difuntos (84 pasos)

1. **Parte libre "Oraciones iniciales"**: las mismas oraciones iniciales del Rosario tradicional.
2. **Conjunto de misterios**: "Los del día", 5 misterios, 10 Ave Marías y una jaculatoria: "Dales, Señor, el descanso eterno".
3. **Parte libre "Oraciones finales"**: las mismas oraciones finales del Rosario tradicional y, al terminar, "Que las almas de los fieles difuntos".

Cuenta: 3 + 5 × 14 + 11 = 84.

### 3.4 Cómo y cuándo se agregan

- El archivo guarda la marca `"incluidos": 1`. Al cargar la biblioteca, si la marca no está, se agregan los tres rosarios al final de los rosarios propios, se pone la marca y se guarda.
- Si el usuario borra uno, no vuelve: la marca ya está.
- Si el archivo no se pudo leer (camino de archivo dañado sin respaldo), no se agrega nada en esa carga, para no escribir encima de datos que tal vez se recuperen.
- Un número mayor en la marca queda reservado para agregar más rosarios en el futuro.

## 4. Oraciones nuevas de la biblioteca

Entran como oraciones "De la app" (protegidas), visibles siempre en el filtro "De la app". Conservan los identificadores que tenían como oraciones de plantilla, para que cualquier copia vieja de una plantilla las siga encontrando y tome el texto corregido. Solo "Oración de Nuestra Señora de los Dolores" es nueva.

| Id | Título | Texto final | Fuente |
|---|---|---|---|
| `app:credo` | Credo | El Símbolo de los Apóstoles con las mayúsculas y los saltos de línea del Compendio: "Padre Todopoderoso" en la primera mención, "nació de Santa María Virgen" y un párrafo aparte desde "Creo en el Espíritu Santo". | Compendio del Catecismo, vatican.va |
| `app:padre_eterno` | Padre Eterno | "Padre Eterno, Te ofrezco el Cuerpo y la Sangre, el Alma y la Divinidad de Tu amadísimo Hijo, nuestro Señor Jesucristo, como propiciación de nuestros pecados y los del mundo entero." | santafaustina.es (Congregación de Santa Faustina), Diario 476 |
| `app:dolorosa_pasion` | Por su dolorosa Pasión | "Por su dolorosa Pasión, ten misericordia de nosotros y del mundo entero." | santafaustina.es, cita del Diario 476 |
| `app:santo_dios` | Santo Dios | "Santo Dios, Santo Fuerte, Santo Inmortal, ten piedad de nosotros y del mundo entero." | santafaustina.es, Diario 476 |
| `app:virgen_dolorosa` | Virgen dolorosísima | "Ruega por nosotros, Virgen dolorosísima,\npara que seamos dignos de las promesas de Cristo." | EWTN, "Siete Dolores de la Virgen" |
| `app:oracion_dolores` | Oración de Nuestra Señora de los Dolores | "Señor, tú has querido que la Madre compartiera los dolores de tu Hijo al pie de la Cruz; haz que la Iglesia, asociándose con María a la pasión de Cristo merezca participar de su resurrección. Por Jesucristo nuestro Señor. Amén." | Diócesis de Teruel, Delegación Diocesana de Liturgia, "Ejercicio de los Dolores de la Santísima Virgen María" |
| `app:descanso_eterno` | Dales, Señor, el descanso eterno | "Dales, Señor, el descanso eterno.\nY brille para ellos la luz perpetua.\nDescansen en paz. Amén." | Compendio del Catecismo ("El eterno reposo", en plural) y EWTN News |
| `app:descansen_en_paz` | Que las almas de los fieles difuntos | "Que las almas de todos los fieles difuntos, por la misericordia de Dios, descansen en paz. Amén." | EWTN News, oración por los difuntos en el cementerio |

- El texto final de cada oración se copia exactamente como aparece en esta tabla. El Credo se copia del Compendio y se compara palabra por palabra al implementarlo.
- `docs/fuentes-oraciones.md` reemplaza a `docs/plantillas-para-validar.md`. Registra, por oración, el texto, la URL de la fuente, la fecha de consulta (20 de noviembre de 2026) y los ajustes de forma (plural, comas, saltos de línea).
- Las oraciones del Rosario tradicional no cambian.

## 5. Modelo, motor y archivo

### 5.1 Conjunto de misterios

`BloqueMisterios` deja de tener siempre 5 misterios:

- **Cantidad:** de 1 a 20 (`LimitesBiblioteca.misterios = 20`), con 5 por omisión.
- **Por anuncio:**
  - con "No", de 1 a 20;
  - con "Los del día" o "Un grupo fijo", de 1 a 5, y se rezan los primeros del grupo;
  - con "Mis meditaciones", la cantidad es el número de textos, de 1 a 20.
- **Nombre:** opcional. Solo se puede escribir con "Mis meditaciones" y tiene un máximo de 60 caracteres. Si está vacío, el nombre sigue saliendo del anuncio. Siete Dolores lo usa para llamarse "Los siete dolores".
- `misteriosPorGrupo` sigue valiendo 5, porque es lo que tiene cada grupo.

### 5.2 Motor

- `expandirBloque` reza tantos misterios como tenga el conjunto, en el orden de 3b: anuncio, Padre Nuestro, Ave Marías, Gloria y jaculatorias.
- Los colores no cambian: el conjunto usa el morado de misterios, lo anterior el azul de iniciales y lo posterior el verde de finales.
- El Rosario tradicional produce exactamente los 93 pasos de `test/fixtures/pasos_tradicional.json`. Los archivos de prueba protegidos no se tocan.

### 5.3 Archivo

- Pasa a la versión 3. Cada conjunto guarda `"cantidad"` y, si lo tiene, `"nombre"`, y el archivo guarda la marca `"incluidos"`.
- Las versiones 1 y 2 se leen sin pérdida: un conjunto sin `"cantidad"` tiene 5 y un archivo sin marca tiene `"incluidos": 0`. En el siguiente guardado se escribe la versión 3.
- Al leer, la cantidad se limita a lo que permite su anuncio. Unas meditaciones que no estén entre 1 y 20 hacen que el archivo se trate como dañado, como ya pasa hoy con lo que no se puede interpretar.
- Una versión anterior de la app no lee la versión 3. No se debe instalar en el teléfono una versión anterior a esta.

### 5.4 Fin de las plantillas

Se quitan `PlantillaRosario`, `plantillasRosario`, `textosValidados`, el filtro de depuración `_mostrarSinValidar`, el getter `plantillas` y `TipoRosario.plantilla`. Por seguridad, un `"tipo": "plantilla"` en un archivo se lee como `propio`. Las copias viejas de plantillas siguen como partes libres.

## 6. Constructor

### 6.1 Tarjeta del conjunto de misterios

- Debajo del resumen ("Padre Nuestro, 10 Ave Marías y Gloria · Jaculatorias: …"), la tarjeta muestra la lista numerada de misterios:
  - **"Los del día":** el aviso "Hoy, jueves: luminosos" y los primeros N misterios del grupo de hoy, según el reloj de la app;
  - **un grupo fijo:** sus primeros N nombres;
  - **"Mis meditaciones":** los textos, en una línea cada uno;
  - **"No":** "Misterio 1", "Misterio 2" y así.
- Al final de la lista, dentro de la tarjeta, va el botón "Agregar otro misterio":
  - **"No", o un grupo con menos de 5:** agrega uno al final;
  - **"Mis meditaciones":** abre un diálogo "¿Qué se medita en el misterio N?" con un campo de texto y "Agregar". Cancelar no agrega nada;
  - **un grupo ya en 5:** un diálogo explica "Los misterios del día son 5." (o "Los misterios gozosos son 5.") y ofrece "Cambiar el anuncio", que abre el editor, o "Cancelar";
  - **con 20 misterios:** el botón desaparece y un texto lo explica.
- En la vista de solo lectura del tradicional se ve la lista, sin el botón.
- El lector de pantalla lee la lista como parte de la tarjeta. El botón tiene su propia etiqueta y un toque de 48 dp.

### 6.2 Editor del conjunto

- Una sección nueva, "Misterios", va después del anuncio:
  - **con "Mis meditaciones":** un campo por misterio ("Misterio 1 de 7"), cada uno con "Quitar" si hay más de uno, y "Agregar otro misterio" al final. También aparece el campo "Nombre de los misterios", con "Mis meditaciones" como sugerencia;
  - **con los demás anuncios:** un selector "Misterios" con − y +, de 1 al máximo de su anuncio.
- Al cambiar a "Los del día" o "Un grupo fijo" con más de 5, la cantidad baja a 5 y se avisa: "Estos misterios son 5: se rezarán 5."
- Al cambiar a "Mis meditaciones", aparecen tantos campos vacíos como misterios haya.
- El texto de apoyo dice "Lo que elijas aquí vale para todos los misterios."

### 6.3 Pie del constructor

- Solo muestra "Agregar oraciones".
- "Agregar misterios" aparece únicamente cuando el rosario no tiene ningún conjunto de misterios.
- Los rosarios que ya tengan varios conjuntos los conservan.

## 7. Resto de la app

- **Crear rosario:** quedan "Empezar en blanco" y "A partir de un rosario existente". La segunda lista el tradicional y todos los rosarios propios, incluidos los tres nuevos. La sección "Plantillas" de Mis rosarios desaparece.
- **Crear oración:** la hoja ofrece solo "Escribir" y "Desde una foto". Pegar sigue como botón dentro de "Escribir" (`oracion_form_screen.dart`).
- **Mis oraciones:** el buscador "Buscar oración" y el filtro Todas / De la app / Mías quedan fijos arriba. Solo se desplaza la lista. Con letra grande, la cabecera fija no tapa más de la mitad de la pantalla: si no cabe, se desplaza con la lista.
- **Misterios de la semana:**
  - Es una opción nueva del menú lateral, después de Mis oraciones, con el subtítulo "Qué se medita cada día".
  - La pantalla muestra 4 tarjetas en el orden Gozosos, Luminosos, Dolorosos y Gloriosos.
  - Cada tarjeta tiene el nombre, los días ("Lunes y sábado", "Jueves", "Martes y viernes", "Miércoles y domingo") y sus 5 misterios numerados.
  - La tarjeta del grupo de hoy lleva la marca "Hoy", y la pantalla abre desplazada hasta ella.
  - Es solo de lectura. Los días salen del mapa de `lib/data/oraciones.dart`, y "Atrás" vuelve a Inicio, como las demás opciones del menú.
- **Acabado de 3b en toda la app:**
  - **Pantallas:**
    - la pantalla de rezo: letra, espacios y botones, con sus fondos por sección;
    - Agendar Rosario y el formulario de recordatorio;
    - Configuración y Acerca de.
  - **Cómo se aplica:** mismos colores, misma Configuración y colores solo en `lib/theme/`. Cada pantalla se diseña con Frontend Design.
- **Colores del rezo:** sin cambios de tono en el código, salvo que el usuario pida un ajuste al ver las capturas.

## 8. Orden de trabajo

1. **Cierre de 3b:**
   - escribir `docs/verificacion-rediseno.md` con la revisión del teléfono;
   - correr `graphify update .`;
   - presentar las líneas `Ruling:` de las bitácoras.
2. **Modelo, motor y archivo:** cantidad, meditaciones de 1 a 20, nombre opcional, versión 3 y la marca `incluidos`.
3. **Rosarios y oraciones incluidos:**
   - quitar las plantillas;
   - agregar los tres rosarios una sola vez y las oraciones nuevas;
   - escribir `docs/fuentes-oraciones.md`.
4. **Constructor:** la lista en la tarjeta, "Agregar otro misterio", la sección "Misterios" del editor y el pie.
5. **Crear rosario, Crear oración y Mis oraciones.**
6. **Misterios de la semana.**
7. **Acabado:** rezo; Agendar Rosario y recordatorio; Configuración y Acerca de.
8. **Cierre:** auditorías de contraste y de tamaños con las pantallas nuevas, recorrido completo y revisión final de la etapa.
9. **Teléfono:**
   - instalar el release con `adb install -r`;
   - capturar las tres secciones del rezo;
   - revisión del usuario y `graphify update .`.

Después siguen la etapa 6b (voz) y las Tasks 19, 20 y 21.

## 9. Criterios de aceptación

1. "Comenzar a Rezar" produce exactamente los mismos 93 pasos que hoy.
2. Al abrir la versión nueva aparecen en Mis rosarios Divina Misericordia (62 pasos), Siete Dolores de María (77) y Por los difuntos (84), con la estructura de la sección 3. Se editan, se duplican y se borran, y uno borrado no vuelve al reiniciar la app.
3. Las oraciones de la sección 4 aparecen en "De la app" con el texto exacto de la tabla, y `docs/fuentes-oraciones.md` registra su fuente.
4. Un rosario en blanco muestra sus 5 misterios numerados en la tarjeta. "Agregar otro misterio" funciona con cada anuncio como dice la sección 6.1, y los límites de 1 a 20, y de 1 a 5 con grupo, se cumplen en la tarjeta, en el editor y al leer el archivo.
5. Un archivo de las versiones 1 y 2 se abre sin perder rosarios ni oraciones, y recibe los tres rosarios incluidos.
6. No quedan plantillas en la app ni en el código.
7. "A partir de un rosario existente" lista el tradicional y todos los rosarios propios.
8. La hoja "Crear oración" no tiene "Pegar".
9. En Mis oraciones, el buscador y el filtro siguen visibles al desplazar la lista.
10. "Misterios de la semana" está en el menú y muestra los 4 grupos con sus días y sus misterios, con el de hoy marcado.
11. El rezo, Agendar Rosario, el formulario de recordatorio, Configuración y Acerca de tienen el acabado de 3b, y la auditoría de contraste y la matriz de pantallas pasan con ellas.
12. `flutter analyze` termina sin avisos y todas las pruebas pasan.
13. El usuario aprueba los colores del rezo con capturas y revisa la ronda en su teléfono.

## 10. Fuera de alcance

- Cambiar los textos o la estructura del Rosario tradicional.
- Un color por grupo de misterios.
- Cambiar "Atrás" o la duración de "Deshacer".
- Anuncios en las partes libres que crea el usuario.
- Cambiar el modelo de varios conjuntos: los rosarios que ya tienen varios los conservan, pero no se pueden crear más desde el pie.
- La voz (etapa 6b).
