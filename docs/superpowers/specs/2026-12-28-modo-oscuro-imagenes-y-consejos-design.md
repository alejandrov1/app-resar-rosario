# Modo oscuro y botones, imágenes propias y consejos en pantalla

Fecha: 28 de diciembre de 2026. Rama: `constructor-rosarios`.

## 1. Qué pidió el dueño

- Mejorar el modo oscuro y los botones de toda la app con los estándares de la industria, "para que los botones en todos
  lados se vean bonitos y igual que las letras e infografías".
- Revisar que las imágenes no tengan riesgos de derechos de autor.
- Que las instrucciones aparezcan "a medida que interactúas con la app", explicando en pantalla para qué sirve cada cosa,
  en lugar de la guía actual.
- Pruebas en emuladores de Android de al menos dos modelos y marcas diferentes.

Aprobó este orden: (1) colores y botones, (2) dibujo, ícono y sonido, (3) consejos junto a cada botón. Las decisiones
marcadas **[asistente]** no las pidió: son propuestas que puede cambiar al revisar este documento.

## 2. Metas, no metas y antimetas

Metas:

1. En las 4 variantes de tema, todo botón principal (`FilledButton` relleno) se distingue de su fondo (3:1 o más) y su
   texto se lee (4.5:1 o más). Los tonales ("Rezar" en Mis rosarios, las voces) y los flotantes conservan los colores de
   Material: son secundarios, su texto ya cumple y el W3C no pide contraste al fondo de un botón con texto legible.
   **[asistente]**
2. Todos los botones de acción usan una sola letra, y "Botones grandes" los agranda todos.
3. Ningún archivo de imagen o sonido de la app es de origen desconocido, y hay un documento que lo respalda.
4. Quien abre la app por primera vez aprende usándola, con un consejo a la vez.

No metas: cambiar los textos de las oraciones, el orden de los pasos, el constructor, las voces o los recordatorios; subir
la versión de la app; publicar en tiendas; reescribir el historial de git.

Antimetas (sería un fracaso aunque funcione):

- Un consejo tapa el botón que explica, el botón principal o el texto que se está rezando con voz.
- Un consejo impide tocar la app o vuelve a salir solo después de verse.
- El modo claro o el alto contraste pierden contraste.
- El rosario tradicional deja de tener sus 93 pasos.

## 3. Restricciones del proyecto

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en
  `lib/theme/`, textos en español de México y comentarios en español.
- No se modifican `test/logic/pasos_tradicional_test.dart`, `test/fixtures/pasos_tradicional.json`,
  `test/support/resumen_pasos.dart` ni `test/fixtures/datos_version_1.json`.
- Etiquetas con `EtiquetaBoton`, áreas de toque de 48 dp o más, contenido limitado a `AppTokens.anchoMaximo`.
- `responsivo_test`, la auditoría de contraste y los recorridos siguen pasando.

## 4. Opciones consideradas

| Tema | Elegida | Descartadas |
|---|---|---|
| Botones en oscuro | Fondo claro y letra oscura, como el esquema oscuro de Material 3. Contraste con la tarjeta: de 1.6–1.9 a 10 | Agregar un borde al botón actual: se distingue, pero sigue apagado. Aclarar un poco el azul: no llega a 3:1 sin perder el texto blanco |
| Dibujo del rosario | Dibujarlo con código (`CustomPainter`) | Comprar una imagen: hay que guardar licencia y tener versión oscura. Generarla con IA: en México lo creado solo con IA no tiene protección de autor clara |
| Instrucciones | Consejos junto a cada botón, hechos en la app | `showcaseview` (MIT): oscurece la pantalla, interrumpe y no documenta soporte de lector de pantalla. Mejorar las 7 pantallas: se olvidan antes de usarse |

La guía del 21 de diciembre había descartado los consejos porque "no guían de principio a fin". El dueño ahora los pide de
forma expresa, y Apple y Nielsen Norman Group los recomiendan sobre los tutoriales iniciales. Este documento reemplaza la
sección 5 de `2026-12-21-guia-y-rosario-de-inicio-design.md`.

## 5. Fase 1: colores y botones

### 5.1 Colores

| Dónde | Hoy | Nuevo | Contraste nuevo |
|---|---|---|---|
| Oscuro, botón de oraciones iniciales | `1E3A8A` con blanco | `B6C4FF` con `132A6B` | 10.1 con la tarjeta, 7.9 el texto |
| Oscuro, botón de misterios | `581C87` con blanco | `DDB8FF` con `4A0C7A` | 10.1 y 7.6 |
| Oscuro, botón de oraciones finales | `14532D` con blanco | `9BD5A8` con `06391A` | 10.2 y 7.8 |
| Claro, `primary` del esquema | gris azulado de la semilla | `1D4ED8` con blanco | 6.7 el texto; 5.5 como texto en diálogos |
| Claro, botón de oraciones iniciales | `2563EB` | `1D4ED8` | 6.1 con la tarjeta, 4.0 con el punto más oscuro de Inicio |

- Los botones claros de misterios y oraciones finales, y las dos variantes de alto contraste, no cambian.
- El azul claro es `1D4ED8` y no el `2563EB` de la maqueta: como texto dentro de un diálogo, `2563EB` da 4.2 y no llega a
  4.5. **[asistente]**
- La cabecera del menú usa hoy el color del botón. En oscuro quedaría una franja clara muy brillante, así que
  `SeccionesTema` suma `cabecera` y `sobreCabecera`: en oscuro `1E2B4D` con `BFDBFE` (9.8); en las demás variantes, los
  colores del botón. **[asistente]**

### 5.2 Letra y tamaño

- Rellenos, tonales, con borde, elevados, de texto y flotantes comparten un estilo: el `labelLarge` del tema con 17 puntos
  y seminegrita (hoy hay 18 en unos y 14 en otros). Se parte del tema para no perder la familia de letra del sistema.
- Esquinas de `radioM` en todos, salvo los flotantes, que conservan la forma de Material.
- Alto mínimo de 48 dp; con "Botones grandes", 64 dp en todos, incluidos los de texto, los flotantes, los de ícono y los
  selectores segmentados. La letra de los segmentados y de las etiquetas (chips) no cambia, porque sus opciones ya van
  justas en 360 dp. **[asistente]**

### 5.3 Acciones que borran

- Estilo compartido `BotonDestructivo` (`lib/widgets/`): botón de texto con el color `error`, sin relleno.
- Se usa en los 7 avisos de hoy: eliminar recordatorio, eliminar oración, eliminar rosario, borrar voces, restablecer
  configuración y los dos "¿Descartar los cambios?".
- En los de eliminar, borrar y restablecer, "Cancelar" queda como botón de texto. En los de descartar, "Seguir editando"
  pasa a relleno, igual que "Seguir rezando". El aviso repetido de `recordatorio_form_screen.dart` se cambia por
  `confirmar_descarte.dart` si su texto es el mismo.

## 6. Fase 2: dibujo, ícono y sonido propios

### 6.1 Dibujo del rosario

- `lib/widgets/dibujo_rosario.dart`: un `CustomPainter` con un rosario completo: 5 decenas de 10 cuentas, 4 cuentas
  grandes entre ellas, medalla, y el tramo final con 1 cuenta grande, 3 chicas, 1 grande y la cruz.
- Se compone desde cero. No se calca ni se sigue la forma de la imagen actual.
- La medalla lleva una "M" con una cruz sencilla o queda lisa; no lleva rostros. **[asistente]**
- Colores nuevos en `SeccionesTema`: `dibujo` (claro `6D3FC0`, 4.0 o más; oscuro `B6A4F0`, 6.7 o más), con el dorado
  `cuenta` en las cuentas grandes. En alto contraste, el color de `tituloInicio`.
- Va directo sobre el fondo de Inicio, sin el recuadro blanco. Conserva la aparición suave, los límites
  `imagenInicioMinima` e `imagenInicioMaxima` y la etiqueta "Imagen de un rosario".
- Se borran `assets/images/imagen-rosario.png`, `RosaryImageWidget`, `fondoFoto`, `fondoFotoOscuro` y `sombraFoto`. Las
  pruebas del marco de la foto se cambian por pruebas del dibujo.

### 6.2 Ícono de la app

- Sale del mismo dibujo, simplificado para leerse a 48 dp: un círculo de pocas cuentas con la cruz al centro, en blanco y
  dorado sobre azul `1E3A8A`. **[asistente]**
- Un programa en `tool/` lo exporta a PNG de 1024. `flutter_launcher_icons` genera Android (normal, adaptable y monocromo
  para los íconos con tema de Android 13) e iOS. El contenido importante queda dentro del 66 % central.
- También se regeneran `ic_launcher-playstore.png` (512) y el ícono de "Acerca de". Ningún PNG lleva metadatos: una prueba
  comprueba que no tengan bloques de texto (`tEXt`, `iTXt`, `zTXt`, `eXIf`).
- `ic_notification.xml` es una cruz de trazo simple hecha en el proyecto y se queda.

### 6.3 Sonido de la alarma

- Una campana sintetizada con un programa de `tool/` (suma de tonos con caída), sin grabaciones de terceros: de 8 a 12
  segundos, con volumen parecido al actual.
- Reemplaza el contenido de `alarm_sound.mp3` con el mismo nombre. El canal `rosario_alarms_v2` no cambia, para respetar lo
  que cada persona ajustó en su teléfono. Se comprueba en el emulador que una app ya instalada use el sonido nuevo; si no
  lo hace, se crea `rosario_alarms_v3` y se borra el anterior.

### 6.4 Créditos

- `docs/creditos.md` lista cada archivo de `assets/`, el sonido y los íconos con autor, licencia y cómo se hizo. Una prueba
  falla si un archivo de `assets/` no aparece ahí.
- `docs/fuentes-oraciones.md` suma las fuentes de las oraciones del tradicional. Los textos no cambian. Si una no coincide
  con ninguna fuente, se anota la más parecida y sus diferencias, o "fuente no encontrada", y se avisa al dueño al final; no
  detiene el trabajo.
- La frase de Inicio pierde las comillas, porque no se conoce quién la dijo.
- Los archivos viejos siguen en el historial público de git. Quitarlos exige reescribirlo y no se hace aquí; es una decisión
  aparte del dueño.

## 7. Fase 3: consejos en pantalla

### 7.1 Primera apertura

- Una sola pantalla en lugar de siete. Título: "Bienvenido a Santo Rosario". Texto: "Elige el tamaño de la letra. Después,
  la app te irá explicando cada cosa mientras la usas." Debajo, el control de tamaño de letra y el botón "Empezar".
- Conserva las reglas de hoy: usa `pref_guia_vista`, no sale con texto compartido ni al abrir desde un aviso, y Atrás la da
  por vista. Se retiran los 7 pasos e `IlustracionGuia`.

### 7.2 Los consejos

| Id | Pantalla y momento | Señala | Texto |
|---|---|---|---|
| `inicio_comenzar` | Inicio, primera vez | "Comenzar a Rezar" | Toca aquí para empezar. La app te lleva oración por oración. |
| `inicio_misterios` | Inicio, siguiente visita | Tarjeta del día | Estos son los misterios de hoy. Toca la tarjeta para verlos. |
| `inicio_cambiar` | Inicio, siguiente visita | Línea "· Cambiar" | Toca aquí si quieres empezar con otro rosario. |
| `inicio_menu` | Inicio, siguiente visita | Menú | Aquí están tus oraciones, los recordatorios y la configuración. |
| `rezo_continuar` | Rezo, 1.er paso | "Continuar" | Cuando termines esta oración, toca «Continuar». |
| `rezo_anterior` | Rezo, 2.º paso | Flecha | ¿Quieres repetir una oración? Esta flecha te regresa. |
| `rezo_voz` | Rezo, 3.er paso | Bocina | ¿Prefieres escuchar? Toca la bocina y la app reza contigo. |
| `rezo_avance` | Rezo, 4.º paso | Barra de avance | Esta barra muestra cuánto llevas del rosario. |
| `voz_controles` | Al empezar la voz | Velocidad y "Detener voz" | Aquí cambias la velocidad o detienes la voz. |
| `rosarios_crear` | Mis rosarios | "Crear rosario" | Aquí armas tu propio rosario con las oraciones que elijas. |
| `constructor_orden` | Constructor con 2 partes o más | Asa de arrastre | Arrastra desde aquí para cambiar el orden. |
| `oraciones_crear` | Mis oraciones | "Crear oración" | Escribe una oración, pégala o léela de una hoja con la cámara. |
| `recordatorios_nuevo` | Agendar Rosario | "Nuevo" | Programa un aviso o una alarma para rezar a tu hora. |
| `configuracion_letra` | Configuración | Tamaño del texto | Mueve este control para agrandar la letra de toda la app. |

"Visita" es cada vez que la pantalla queda al frente: al abrir la app o al volver de otra pantalla o del rezo. En los pasos
del rezo cuenta la posición (1.º a 4.º) en cualquier rosario; si el consejo ya se vio, no sale nada.

### 7.3 Reglas

- Un consejo a la vez y como máximo uno por visita o por paso.
- Se cierra con "Entendido", al usar el control que señala, al cambiar de paso o al salir de la pantalla. En todos los casos
  queda visto. No tiene límite de tiempo.
- No bloquea: lo que está fuera del globo se puede tocar, y ese toque hace lo de siempre.
- Con la voz activa solo puede salir `voz_controles`. Si la voz empieza con otro consejo abierto, ese se cierra.
- `voz_controles` no flota: ocupa su propio renglón justo encima de "Velocidad" y "Detener voz", y el área del texto se
  encoge y se desliza. Así no tapa lo que se reza ni el botón principal. **[asistente]**
- Si el consejo que sigue en Inicio señala algo que no está a la vista, en esa visita sale el siguiente que sí lo esté; el
  otro queda pendiente. La pantalla no se desplaza sola. **[asistente]**
- No sale con un diálogo, una hoja o el menú abiertos, ni si el control señalado no está a la vista.
- Ningún consejo sale mientras `pref_guia_vista` no sea verdadera. Si la primera apertura fue desde un aviso o un texto
  compartido, esa vez no hay bienvenida ni consejos; empiezan la siguiente vez. Con la bienvenida ya vista, abrir desde un
  aviso sí permite consejos, porque no bloquean. **[asistente]**
- Quien actualiza desde la versión anterior también los ve, una vez cada uno. **[asistente]**

### 7.4 Cómo se ve

- Globo con una punta hacia el control, el texto y el botón "Entendido" de 48 dp. Ancho máximo de 360 dp y 16 dp de margen.
- Colores nuevos `consejo` y `sobreConsejo`: en oscuro crema `FFF3D1` con `2A2000`; en claro azul `172554` con blanco; en
  alto contraste, los colores invertidos del fondo y un borde.
- Va arriba o abajo del control, donde quepa sin tapar el control ni el botón principal. Si con letra grande no cabe, se
  muestra como una tarjeta sin punta que nombra el control y cuyo texto se puede deslizar; sigue sin tapar el botón
  principal.
- Aparece con un desvanecido de 200 ms, o de golpe si el teléfono pide quitar animaciones.
- El lector de pantalla lo anuncia al salir, y "Entendido" es alcanzable. El foco no se mueve solo.

### 7.5 Volver a verlos y guardar

- En el menú, "Cómo usar la app" cambia su subtítulo a "Volver a ver los consejos". Al tocarlo, los borra de los vistos,
  regresa a Inicio y muestra "Los consejos volverán a aparecer."
- `PreferencesService` guarda los vistos en `pref_consejos_vistos` (lista de ids). Un id desconocido se ignora.
  "Restablecer configuración" no los borra.
- La decisión de qué consejo toca es una función pura en `lib/logic/`; el globo es un solo widget en `lib/widgets/`.

## 8. Pruebas

### 8.1 Automáticas

- Contraste de botones: en las 4 variantes, cada botón principal (no los tonales ni los flotantes) contra la tarjeta y contra los fondos donde aparece (3:1), y
  su texto (4.5:1). La auditoría de texto actual sigue igual.
- Tema: misma letra y mismo alto en todos los tipos de botón, con y sin "Botones grandes".
- Los 7 avisos usan el estilo destructivo.
- Dibujo: se pinta en las 4 variantes sin errores y con el número correcto de cuentas.
- Consejos: cada id sale en su momento, una sola vez, y se cierra por cada camino; nunca tapa el control ni el botón
  principal (se comparan sus rectángulos); reglas de la voz; volver a verlos.
- `appDePrueba` da los consejos por vistos, salvo que la prueba pida lo contrario. Un recorrido nuevo con consejos entra en
  `responsivo_test` (hasta 300 %) y en la auditoría de contraste.

### 8.2 En emuladores

| Emulador | Marca y modelo | Pantalla | Android |
|---|---|---|---|
| `santo_google_pixel9` | Google Pixel 9 | 1080 × 2424, 420 ppp (411 × 923 dp) | 16 |
| `santo_samsung_s24` | Samsung Galaxy S24 | 1080 × 2340, 480 ppp (360 × 780 dp) | 15 |
| `rosario_360x640` (ya existía) | Teléfono chico | 1080 × 1920, 480 ppp (360 × 640 dp) | 15 |

En el Pixel y el Galaxy, completo; en el chico, solo Inicio, rezo y consejos con letra al 200 %:

1. Instalación limpia: bienvenida y los 14 consejos, cada uno una vez; cerrar y abrir, y no se repiten.
2. Claro, oscuro y alto contraste en Inicio, rezo (las 3 secciones), diálogos, recordatorios y configuración.
3. "Botones grandes" y letra al 200 %.
4. Ícono en el cajón de apps, también con íconos con tema.
5. Alarma a 2 minutos con la app cerrada: suena la campana nueva. Se repite instalando encima de la versión anterior.
6. Rezo con voz: solo sale `voz_controles`.
7. TalkBack encendido: anuncia el consejo y se puede cerrar.
8. Botón Atrás en cada pantalla nueva.

**Límite:** el emulador del Galaxy reproduce su pantalla y su versión de Android, no el software de Samsung (One UI: sus
letras, su ahorro de batería y sus avisos). Para eso sirve Samsung Remote Test Lab, con teléfonos reales a distancia y
cuenta de Samsung del dueño, o un teléfono prestado. Se hace solo si el dueño lo quiere.

**Fallas conocidas del emulador en esta PC:** se arranca sin ventana y con `-gpu swiftshader_indirect`, uno a la vez por la
memoria. En `rosario_360x640`, la tecla Atrás y algunas animaciones cerraron el emulador (código 139). Si pasa en los
nuevos, se anota como "sin verificar en emulador" y se prueba en el teléfono del dueño, con su permiso.

Resultados en `docs/verificacion-visual.md`, con una fila por prueba y emulador; capturas en `.superpowers/evidencias/`.

## 9. Entrega

- Cada fase termina con todas las pruebas en verde, su revisión en los dos emuladores y capturas enviadas al dueño. El
  trabajo sigue sin esperar respuesta; el dibujo, el ícono y la campana quedan en commits separados para poder cambiarlos si
  no le gustan. **[asistente]**
- Al final: instalables nuevos con sus huellas y las guías que mencionen la guía de 7 pasos actualizadas.
- Subir la rama está autorizado; el PR y la unión a `main` se piden aparte.

## 10. Lo que queda a quien construye

La forma exacta del dibujo y del ícono, los tonos de la campana, los nombres internos y la técnica para colocar el globo,
respetando lo anterior.
