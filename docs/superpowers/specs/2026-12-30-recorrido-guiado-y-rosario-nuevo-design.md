# Recorrido guiado de una sola vez, ícono nuevo y rosario nuevo de Inicio

Fecha: 30 de diciembre de 2026. Rama: `constructor-rosarios` (PR #2, abierto). Reemplaza la sección 7 (consejos) y las
secciones 6.1 y 6.2 (dibujo e ícono) de `2026-12-28-modo-oscuro-imagenes-y-consejos-design.md`.

## 1. Qué pidió el dueño

Después de instalar la versión de `ef5e66c`:

1. Quitar la explicación introductoria.
2. Que la explicación de toda la app sea más dinámica: que guíe paso a paso por toda la app, **una sola vez**.
3. Que deje de aparecer algo cada vez que entra. Aclaró que no es la bienvenida: son **las explicaciones de los botones**.
4. Buscar imágenes de rosarios en línea y crear un ícono más bonito y detallado, y lo mismo con la imagen central de Inicio.

Lo marcado **[asistente]** no lo pidió: es una propuesta que puede cambiar.

## 2. Análisis

### 2.1 Por qué sale algo cada vez que entra

No es una falla de guardado. Los 14 consejos se diseñaron para salir **uno por visita**, así que cada entrada enseña uno
distinto. Se reprodujo con una prueba que abre y cierra la app:

| Apertura | Qué sale |
|---|---|
| Tras la bienvenida | `inicio_comenzar` |
| 1.ª reapertura | `inicio_misterios` |
| 2.ª | `inicio_cambiar` |
| 3.ª | `inicio_menu` |
| 4.ª en adelante | nada |

Faltarían otros 10 en el rezo y las demás pantallas. Para quien usa la app, eso es "me vuelve a aparecer". Ajustar los
consejos no lo arregla: hay que cambiar el modelo por un recorrido continuo que empieza, termina y no regresa.

Hallazgo aparte: la bienvenida solo se guarda como vista al cerrarla con «Empezar» o con Atrás. Quien sale con el botón de
inicio del teléfono y luego cierra la app la vuelve a ver (reproducido, 3 de 3). El recorrido nuevo no debe heredarlo.

### 2.2 El ícono y el dibujo actuales

- El ícono (`dibujo_icono.dart`) son círculos planos de dos colores y una cruz lisa: parece un símbolo, no un rosario.
- El dibujo de Inicio (`dibujo_rosario.dart`) tiene 59 cuentas correctas, pero de 4.5 dp de radio y con forma de corazón: a
  ese tamaño no cabe ningún detalle.

### 2.3 Referencias encontradas

Fotos de Wikimedia Commons, revisadas el 30 de diciembre de 2026. La licencia es la que declara cada ficha; se comprueba
otra vez antes de usarlas. Lámina: `.superpowers/evidencias/rosario-nuevo/referencias.png` (los números son los suyos).

| N.º | Archivo | Licencia | Qué se toma |
|---|---|---|---|
| 3 | [Art de tranché, 1](https://commons.wikimedia.org/wiki/File:Art_de_tranch%C3%A9,_1.jpg) | Dominio público | Cruz de metal con puntas de trébol; medalla; la forma suelta de la cadena |
| 4 | [Barocke Devotionalien](https://commons.wikimedia.org/wiki/File:Barocke_Devotionalien_Heiligblut_Weingarten.jpg) | Dominio público | Adornos del metal |
| 9 | [Camándula de semilla](https://commons.wikimedia.org/wiki/File:Cam%C3%A1ndula_de_semilla_de_Jos%C3%A9_Gregorio_Hern%C3%A1ndez.jpg) | CC0 | Cuentas un poco ovaladas, con brillo; cruz de madera con orilla de metal |
| 16 | [Collier, Michel Collié 2](https://commons.wikimedia.org/wiki/File:Collier_enfant_abandonn%C3%A9_Michel_Colli%C3%A9_2.JPG) | Dominio público | Cristo en relieve y letrero superior |
| 19 | [Crucifix, Rosary and Holy Bible](https://commons.wikimedia.org/wiki/File:Crucifix,_Rosary_and_Holy_Bible_with_Apocrypha_NRSV.png) | CC0 | Cuentas claras con cruz oscura |

**Ninguna sirve para ponerla tal cual [asistente]:** tienen fondo, luz de cuarto y encuadre propios, no se distinguen a
48 px y no tienen versión para modo oscuro. Se usan para mirar materiales y proporciones, y el dibujo se hace desde cero.

### 2.4 Boceto de prueba

`.superpowers/evidencias/rosario-nuevo/boceto.py` calcula la luz sobre cada pieza (cuentas, cruz, medalla y cadena) con
numpy y Pillow, que ya están en esta PC. Resultado: `boceto.png`, con tres materiales. Demuestra que se puede; no es el arte
final. Lo que enseñó:

- A 48 px solo las cuentas de **perla** se distinguen del fondo azul. Las azules y las de madera se pierden.
- Sobre el fondo claro de Inicio pasa lo contrario: la perla se confunde y las **azules** se ven bien.
- Defectos por corregir: la cadena no llega a la cruz; en el ícono la cruz toca la cuenta de abajo; el Cristo es tosco; las
  cuentas doradas tienen una raya horizontal.
- Tarda casi 6 minutos porque calcula el lienzo completo por cada cuenta. Debe calcular solo el recuadro de cada pieza.

## 3. Metas y antimetas

Metas:

1. La explicación sale una sola vez, seguida, y recorre las partes principales de la app en unos dos minutos o menos.
2. Después de terminarla, saltarla o cerrar la app a la mitad, **nada** vuelve a salir solo.
3. El ícono se reconoce como un rosario a 48 px, y el de Inicio enseña cuentas, cadena, medalla y crucifijo con volumen.

Antimetas (sería un fracaso aunque funcione):

- La persona queda atrapada: el recorrido no se puede saltar, o un control que no aparece lo deja detenido.
- El recorrido guarda, borra o programa algo, empieza la voz, o cambia una preferencia.
- El Rosario tradicional deja de tener 93 pasos.
- Se usa una foto o un dibujo ajeno sin su licencia y su crédito.

No metas: explicar cada botón; cambiar textos de oraciones, voces, recordatorios o constructor; cambiar la campana.

## 4. El recorrido

### 4.1 Cómo se siente

La pantalla se oscurece menos el control del que se habla. Una tarjeta al lado lo explica. Al avanzar, el hueco iluminado
**viaja** de un control al siguiente y la app **cambia sola de pantalla**. En los pasos "Toca", la persona toca el control
real iluminado, con un anillo que late, y ve lo que hace. La tarjeta lleva «3 de 13», una barra de avance y los botones
«Atrás», «Siguiente» y «Saltar».

### 4.2 Pasos

La pantalla de bienvenida se elimina. En su lugar, la primera vez sale una tarjeta sobre Inicio.

| N.º | Id | Pantalla | Ilumina | Tipo | Título | Texto |
|---|---|---|---|---|---|---|
| — | `saludo` | Inicio | nada | — | ¿Te enseño la app? | Son 13 pasos cortos. Lo puedes saltar cuando quieras. |
| 1 | `inicio_misterios` | Inicio | Tarjeta del día | Ver | Los misterios de hoy | Cambian solos cada día. Toca la tarjeta cuando quieras leer los cinco. |
| 2 | `inicio_cambiar` | Inicio | «· Cambiar» | Ver | Tu rosario | Este es el rosario que vas a rezar. Aquí eliges otro. |
| 3 | `inicio_comenzar` | Inicio | «Comenzar a Rezar» | Toca | Empieza a rezar | Toca el botón. Vamos a probar; no se guarda nada. |
| 4 | `rezo_continuar` | Rezo, paso 1 | «Continuar» | Toca | Oración por oración | Lee la oración y, al terminar, toca «Continuar». |
| 5 | `rezo_anterior` | Rezo, paso 2 | Flecha | Toca | ¿Quieres repetir? | Esta flecha te regresa a la oración anterior. Tócala. |
| 6 | `rezo_voz` | Rezo, paso 1 | Bocina | Ver | La app reza contigo | Con la bocina escuchas las oraciones. Puedes hacer pausa y cambiar la velocidad. |
| 7 | `rezo_avance` | Rezo, paso 1 | Barra de avance | Ver | Cuánto llevas | Esta barra se llena conforme rezas. |
| 8 | `rezo_casa` | Rezo, paso 1 | Casita | Toca | Volver al inicio | Con la casita sales del rosario. Tócala. |
| 9 | `inicio_menu` | Inicio | Menú | Toca | Todo lo demás | Aquí están tus rosarios, tus oraciones, los avisos y la configuración. |
| 10 | `rosarios_crear` | Mis rosarios | «Crear rosario» | Ver | Arma tu rosario | Crea uno con las oraciones y los misterios que elijas. |
| 11 | `oraciones_crear` | Mis oraciones | «Crear oración» | Ver | Guarda tus oraciones | Escríbelas, pégalas o léelas de una hoja con la cámara. |
| 12 | `recordatorios_nuevo` | Agendar Rosario | «Nuevo» | Ver | Que no se te pase | Programa un aviso o una alarma a tu hora. |
| 13 | `configuracion_letra` | Configuración | Tamaño del texto | Ver | A tu medida | Aquí agrandas la letra y cambias los colores. |
| — | `final` | Inicio | nada | — | ¡Listo! | Ya puedes rezar. Si quieres repetirlo: Menú, «Cómo usar la app». |

`saludo` tiene «Empezar» y «Ahora no»; `final`, solo «Entendido».

### 4.3 Reglas

- **Una sola vez.** `pref_recorrido_visto` se guarda **al mostrar el saludo**, no al cerrarlo. Cerrar la app a la mitad no
  lo repite.
- **Quien ya tenía la app** también lo ve una vez, porque la clave es nueva. Se borran `pref_guia_vista` y
  `pref_consejos_vistos`. **[asistente]**
- **No sale** si la app se abrió desde un aviso o con un texto compartido; en ese caso queda para la siguiente apertura.
- **Se repite solo a petición:** Menú → «Cómo usar la app» → subtítulo «Ver el recorrido otra vez». Empieza en el paso 1.
- **Los toques nunca llegan a la app.** La capa del recorrido los recibe todos. En los pasos "Toca", un toque en el hueco
  equivale a «Siguiente», y es el recorrido quien cambia de pantalla. Así no puede abrir diálogos ni guardar nada, y un
  doble toque no se salta pasos (se ignoran 400 ms tras cada cambio).
- **Siempre usa el Rosario tradicional** en los pasos 3 a 8, aunque se haya elegido otro para Inicio. No cambia la elección.
- **Atrás del teléfono** hace lo mismo que «Atrás»; en el paso 1 y en el saludo, cierra el recorrido.
- **Saltar o terminar** deja la app en Inicio, sin rezo empezado y con el menú cerrado.
- **Si el control no aparece en 2 segundos**, la tarjeta sale centrada, sin hueco. Nunca se detiene.
- **Si llega un texto compartido** a la mitad, el recorrido se cierra y se abre «Nueva oración».
- Se quitan todos los consejos, también el de los controles de la voz y el de arrastrar en el constructor.

### 4.4 Apariencia y accesibilidad

- Fondo oscurecido al 72 %. Hueco con 8 dp de aire y esquinas `radioM`. Viaja en 350 ms; el anillo late cada 1.2 s.
- Con las animaciones del teléfono apagadas, el hueco salta y el anillo queda fijo.
- Tarjeta de 360 dp de ancho como máximo (560 acostado), con los colores `consejo` y `sobreConsejo` de hoy. Va arriba o
  abajo del hueco, donde haya más lugar. Con letra grande, el texto se desliza y los botones quedan a la vista.
- Áreas de toque de 48 dp, o 64 con «Botones grandes». Contraste de 4.5:1 en texto y 3:1 en el anillo, en las 4 variantes.
- TalkBack y VoiceOver leen solo la tarjeta: lo de atrás queda oculto mientras dura. Al cambiar de paso anuncian el número,
  el título y el texto. En los pasos "Toca", «Siguiente» hace lo mismo que tocar el control.

## 5. Rosario de Inicio e ícono

### 5.1 Rosario de Inicio

- La vuelta es un óvalo grande, y el tramo final entra **hacia adentro** hasta el crucifijo, que queda al centro. Con la
  misma pantalla, las cuentas pasan de 4.5 a unos 5.3 dp de radio y el crucifijo mide más del doble.
- Rosario completo: 53 cuentas chicas y 6 grandes, en su orden, medalla y crucifijo unidos por la cadena.
- Dos imágenes con fondo transparente: **perla** para el tema oscuro y **azul** para el claro; cuentas grandes, medalla,
  cadena y orilla de la cruz en dorado; cruz de madera. **[asistente]**
- Cristo en relieve sobre la cruz, sencillo y sin rasgos en la cara. **[asistente]**
- En **alto contraste** sigue el dibujo plano actual (`DibujoRosario`), que ya cumple y se lee mejor.

### 5.2 Ícono

- El mismo rosario, simplificado: 20 cuentas de perla, 4 de ellas doradas, y el crucifijo al centro, sobre un azul con luz.
- A 48 px se deben distinguir las cuentas y la cruz. Android siempre deja ver solo el círculo central de 66 de 108 dp: el
  dibujo entero va dentro.
- La capa monocroma de Android es una silueta plana, sin sombras.
- La pantalla que Android 12 y posteriores muestran al abrir la app usa este ícono, así que cambia con él.

### 5.3 Origen y créditos

`docs/creditos.md` declara cada archivo nuevo como hecho en el proyecto y nombra las fotos consultadas con su licencia.

## 6. Decisiones que puede cambiar el dueño

Si no dice nada, se construye la primera opción.

| Tema | Se construye | Alternativas |
|---|---|---|
| Cuentas | Perla en oscuro y en el ícono; azul en claro | Madera en todo, con fondo del ícono más claro |
| Cruz | Con Cristo sencillo en relieve | Cruz adornada, sin figura |
| Quien ya tenía la app | Ve el recorrido una vez | No sale; solo desde el menú |

La siguiente sesión le enseña el arte terminado **antes** de ponerlo en la app.
