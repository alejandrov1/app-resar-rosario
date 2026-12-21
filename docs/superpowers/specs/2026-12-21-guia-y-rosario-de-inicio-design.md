# Guía de la app y rosario de "Comenzar a Rezar"

Fecha: 21 de diciembre de 2026. Pedido del dueño: "que cuando sea la primera vez que se instale la app haya algo que te
guíe paso a paso y explique cómo funcionan las cosas, algo entendible, dinámico y que ayude", y "que se pueda dejar
cualquier rosario disponible para iniciar desde el botón de iniciar rosario". El dueño pidió no hacerle preguntas: las
decisiones de este documento son del asistente y cada una dice lo que cuesta si es incorrecta.

## 1. Por qué

- Nada en la app explica cómo se usa. Quien la abre por primera vez (muchas veces una persona mayor que la recibió
  instalada) no sabe que puede escuchar el rezo, crear rosarios, guardar oraciones con la cámara o agendar avisos.
- "Comenzar a Rezar" siempre empieza el rosario tradicional. Quien reza a diario otro rosario (por ejemplo, la Divina
  Misericordia o uno propio) tiene que ir cada vez a "Mis rosarios".

## 2. Metas, no metas y antimetas

Metas:

1. La primera vez que se abre la app aparece una guía paso a paso, animada, que se entiende con letra al 300 %, con
   alto contraste y con lector de pantalla, y que se puede saltar.
2. La guía se puede volver a ver desde el menú.
3. Cualquier rosario que se pueda rezar (el tradicional, los incluidos y los propios) se puede elegir para
   "Comenzar a Rezar". Inicio dice cuál está elegido.

No metas:

- Señalar con flechas o recortes ("coach marks") los botones reales de cada pantalla.
- Cambiar el rezo, el constructor ni los recordatorios.
- Subir la versión de la app ni la del archivo de datos.

Antimetas (sería un fracaso aunque funcione):

- La guía tapa o rompe la apertura por texto compartido o por una notificación.
- La guía vuelve a salir sola después de verla o saltarla.
- "Comenzar a Rezar" con el tradicional deja de dar los mismos 93 pasos de hoy.
- Un rosario elegido que se borró o quedó vacío deja el botón sin funcionar.

## 3. Restricciones (las de todo el proyecto)

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en
  `lib/theme/`, textos en español de México y comentarios en español.
- Nunca se modifican `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`,
  `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`. El tradicional tiene 93 pasos.
- Botones con `EtiquetaBoton`, áreas táctiles de 48 dp o más, contenido limitado a `AppTokens.anchoMaximo`, márgenes
  con `AppTokens.margenLateral`, contraste WCAG (4.5:1; 3:1 en texto grande).
- Las pruebas de toda la app (`responsivo_test`, `auditoria_contraste_test`, recorridos) siguen pasando.

## 4. Opciones consideradas

| Opción | Qué es | Por qué no / por qué sí |
|---|---|---|
| **A (elegida)** | Guía de pantalla completa con pasos que se deslizan, cada uno con una ilustración animada hecha con los mismos colores y formas de la app, y un último paso donde se ajusta la letra en vivo | Funciona igual con letra al 300 %, con lector de pantalla y en cualquier tamaño de pantalla. Explica también lo que no se ve en Inicio (el menú y sus pantallas) |
| B | Recortes y flechas sobre los botones reales de Inicio | Solo puede señalar lo que hay en Inicio; con letra grande los recortes tapan el contenido; el lector de pantalla no los sigue bien |
| C | Consejos sueltos la primera vez que se abre cada pantalla | No guía de principio a fin; reparte avisos que interrumpen |

Para el rosario de inicio:

| Opción | Qué es | Por qué no / por qué sí |
|---|---|---|
| **A (elegida)** | Inicio muestra debajo del botón qué rosario empieza, con "Cambiar" para elegir otro de una lista; en "Mis rosarios" el elegido lleva una marca y cada rosario tiene en su menú "Usar en Comenzar a Rezar" | Se descubre desde Inicio y también desde donde se administran los rosarios |
| B | Solo una opción en Configuración | Lejos de donde se reza; nadie la encuentra |
| C | Solo desde "Mis rosarios" | Inicio no diría qué rosario va a empezar |

## 5. Diseño: la guía

### 5.1 Cuándo aparece

- Al abrir la app, si la preferencia `pref_guia_vista` no es verdadera, `PrincipalScreen` abre la guía como pantalla
  completa después del primer cuadro.
- Si la app se abrió con un texto compartido (la oración nueva se abre sola), esa vez no se muestra; sale la siguiente
  vez que se abra la app.
- Se marca como vista al terminarla, al tocar "Saltar" o al salir con el botón Atrás del sistema. No se vuelve a
  mostrar sola.
- "Restablecer configuración" no la borra (igual que el aviso de las voces).
- Decisión: también la ven una vez quienes actualizan desde la versión anterior (no tienen la preferencia). Costo si es
  incorrecta: quien ya conoce la app la salta una vez con un toque.

### 5.2 Cómo se ve y se usa

- Pantalla completa con el fondo de Inicio. Arriba a la derecha "Saltar". Abajo, "Atrás" (desde el paso 2) y
  "Siguiente"; en el último paso, "Empezar". Entre ellos, puntos que marcan el paso; el lector de pantalla dice
  "Paso N de 7".
- Los pasos se cambian con los botones o deslizando. Cada paso tiene una ilustración arriba y, abajo, un título y un
  texto corto. Con letra grande el contenido de cada paso se desplaza; los botones quedan fijos y a la vista.
- Las ilustraciones se dibujan con widgets y colores del tema (sin imágenes nuevas) y se mueven suavemente (un botón que
  late, una barra de avance que se llena, ondas de sonido, tarjetas que se reordenan, una campana que se mece, letras
  que crecen). Si el teléfono pide quitar animaciones (`MediaQuery.disableAnimations`), quedan quietas.
- Las ilustraciones son decorativas para el lector de pantalla; el título de cada paso es encabezado.

### 5.3 Los siete pasos (textos exactos)

| # | Título | Texto |
|---|---|---|
| 1 | Bienvenido a Santo Rosario | Te mostramos en un minuto cómo usar la app. Puedes saltar esta guía cuando quieras y volver a verla desde el menú. |
| 2 | Reza paso a paso | Toca «Comenzar a Rezar». La app te muestra cada oración en orden: toca «Continuar» para avanzar y la flecha para regresar. La barra de arriba te dice cuánto llevas. |
| 3 | Reza en voz alta | Toca la bocina para que la app rece contigo. En Configuración eliges la voz y la velocidad; las voces con IA suenan más naturales. |
| 4 | Tus rosarios | En «Mis rosarios» puedes crear tu propia versión: agrega partes y oraciones y cambia su orden. También eliges qué rosario empieza al tocar «Comenzar a Rezar». |
| 5 | Tus oraciones | En «Mis oraciones» guardas tus oraciones: escríbelas, pégalas o léelas de una hoja impresa con la cámara. También puedes copiarlas y compartirlas. |
| 6 | Recordatorios | En «Agendar Rosario» programas un aviso o una alarma para rezar a tu hora, los días que tú elijas. |
| 7 | A tu medida | Elige aquí el tamaño de la letra. En Configuración también puedes activar alto contraste, botones grandes y el tema oscuro. |

El paso 7 tiene, además, el control del tamaño de letra de Configuración (el mismo, con la misma preferencia): al
moverlo, la guía cambia de tamaño en ese momento.

### 5.4 Volver a verla

- En el menú, una opción nueva "Cómo usar la app", con subtítulo "Guía paso a paso", antes de "Acerca de". Abre la misma
  guía; al terminar o saltar regresa a donde estaba.

## 6. Diseño: el rosario de "Comenzar a Rezar"

### 6.1 Qué se guarda

- La preferencia `pref_rosario_inicio` guarda el id del rosario elegido. Sin valor, es el tradicional.
- `PreferencesService` gana `rosarioDeInicio` (el id o `null`) y `elegirRosarioDeInicio(String? id)`; `null` vuelve al
  tradicional. "Restablecer configuración" no lo cambia. Decisión: es una elección sobre qué se reza, no una
  preferencia de pantalla. Costo si es incorrecta: una línea en `resetToDefaults`.
- Una función pura en `lib/logic/` resuelve el rosario a rezar: con el id guardado busca el rosario; si no existe (se
  borró) o no se puede rezar (`motivoParaNoRezar` no es nulo), devuelve el tradicional. Nunca se borra la preferencia
  por esto: si el rosario borrado se recupera con "Deshacer", vuelve a quedar elegido.

### 6.2 Inicio

- "Comenzar a Rezar" empieza el rosario resuelto. Con el tradicional se llama a `sesion.comenzar()` exactamente como hoy
  (mismos 93 pasos); con otro, igual que "Rezar" en "Mis rosarios" (`comenzar(rosario:, oraciones:
  biblioteca.mapaOraciones)`).
- Debajo del botón, una línea tocable dice qué rosario empieza: "Rosario tradicional · Cambiar" (el nombre del rosario
  resuelto). Toda la línea es un botón de 48 dp o más; el lector de pantalla la lee como "Rosario que empieza:
  <nombre>. Cambiar".
- "Cambiar" abre una hoja inferior "Elige qué rosario empieza" con una lista de opciones: primero "Rosario tradicional",
  después los rosarios de "Mis rosarios" que se pueden rezar, en el orden de esa pantalla. El elegido aparece marcado.
  Tocar uno lo guarda y cierra la hoja.
- Con letra al 300 % en 360 × 640 dp, la zona fija de abajo (botón, línea y "Mis rosarios") no debe tapar el contenido:
  el diseño puede acomodar la línea, pero las pruebas de `responsivo_test` deciden.

### 6.3 Mis rosarios

- La tarjeta del rosario elegido (incluida la del tradicional) muestra la marca "Empieza con «Comenzar a Rezar»", con un
  ícono, en letra chica y con los colores del tema.
- El menú ⋮ de cada rosario propio que se pueda rezar suma "Usar en Comenzar a Rezar" (no aparece en el que ya está
  elegido). La tarjeta fija del tradicional no tiene menú: si el elegido es otro, muestra un botón de texto "Usar en
  Comenzar a Rezar".

## 7. Pruebas y verificación

- La preferencia de la guía se da por vista en `appDePrueba`, `envolver` y `preferenciasDePrueba` salvo que una prueba
  pida lo contrario, para que las pruebas de hoy sigan empezando en Inicio.
- Pruebas nuevas: la guía sale la primera vez y no después; "Saltar", "Empezar" y Atrás la marcan como vista; con texto
  compartido no sale; desde el menú se abre y regresa; el control de letra del paso 7 cambia la preferencia; el lector
  de pantalla oye "Paso N de 7" y los encabezados; sin animaciones queda quieta. Un recorrido nuevo de la guía entra en
  `responsivo_test` y en la auditoría de contraste.
- Rosario de inicio: preferencias; la función que resuelve (sin id, id borrado, rosario vacío, rosario propio); Inicio
  empieza el elegido y con el tradicional da los mismos pasos; la hoja de "Cambiar"; la marca y el menú de
  "Mis rosarios". Un recorrido de "Cambiar" entra en los mismos dos conjuntos.
- En el emulador (360 × 640 dp, la variante de prueba con datos limpios): la guía completa al 100 % y al 200 %, saltarla,
  volver a verla desde el menú, elegir un rosario propio y empezar a rezarlo, borrar el elegido y ver que Inicio vuelve
  al tradicional.
- Al final: instalables de Android firmados con la clave del dueño, el IPA de la corrida de iOS en verde, la carpeta del
  Escritorio con sus huellas y la guía de Drive con la huella nueva.

## 8. Lo que queda a quien construye

- La forma exacta de cada ilustración, la duración de las animaciones y el diseño de la línea "· Cambiar" en Inicio,
  respetando lo anterior.
- Los nombres de clases, archivos y claves internas que no aparecen aquí.
