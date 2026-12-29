# Verificación en el emulador: guía de primera vez y rosario de inicio

> **Documento histórico.** La guía de 7 pasos se quitó el 29 de diciembre de 2026. La reemplazan una bienvenida de una
> pantalla y 14 consejos que salen junto a cada control; su verificación está en
> [verificacion-visual.md](verificacion-visual.md). Las pruebas 1 a 7 y 12 describen una pantalla que ya no existe. Las del
> rosario de inicio (8 a 11) siguen valiendo.

- **Versión:** rama `constructor-rosarios`. Las pruebas 1 a 4, 6, 7 y 12 usaron la variante de depuración
  `com.alejandrovaldez.santorosario.prueba` (`3a27189`). Las pruebas 5 y 8 a 11 usaron la variante de producción
  `com.alejandrovaldez.santorosario` de `efceb12` (x86_64).
- **Dispositivo:** emulador `rosario_360x640` (360 × 640 dp, 1080 × 1920 px, Android 15).
- **Fecha:** 21 de diciembre de 2026.
- **Capturas:** `.superpowers/evidencias/guia/` (fuera de git).

**Resumen:** las 12 pruebas se hicieron y no hay ❌. La 5 pasa con una observación: el Atrás del sistema cerró el
emulador (fallo gráfico del emulador, no de la app) y conviene repetirla en el teléfono. Las pruebas 8 a 11 y la 7 se
hicieron con las animaciones del sistema en 0 (ver Hallazgos).

| # | Prueba | Resultado | Captura |
|---|---|---|---|
| 1 | Primera apertura, letra al 100 %: la guía sale sola; 7 pasos con «Siguiente», deslizando y «Atrás» desde el paso 2; los puntos marcan el paso; «Empezar» regresa a Inicio | ✅ (los dibujos se mueven; se comprobó que quedan quietos en el paso 3, no en los 7) | 01-paso1.png … 01-paso7.png, 01-paso4-deslizando.png, 01-inicio-tras-empezar.png |
| 2 | No vuelve: cerrar y abrir → Inicio sin guía | ✅ | 02-reabrir-sin-guia.png |
| 3 | Menú → «Cómo usar la app» → paso 7 → 200 %: la guía cambia de tamaño al momento; los 7 pasos sin cortes, botones a la vista, títulos sin palabras partidas; «Saltar» regresa a Inicio; letra de vuelta a 100 % | ✅ | 03-menu.png, 03-paso7-200-real.png, 03-200-paso1…7.png, 03-200-paso2…7-abajo.png, 03-saltar-vuelve-inicio200.png, 03-config-200.png, 03-config-100.png |
| 4 | Saltar: `pm clear`, abrir, «Saltar» → Inicio; cerrar y abrir → sin guía | ✅ (repetida tras un cierre del emulador) | 04-saltar-inicio.png, 04-reabrir-sin-guia.png |
| 5 | Atrás del sistema en la guía → Inicio, la app no se cierra; al reabrir, sin guía | ✅ con observación (el emulador se cerró; ver Hallazgos) | — |
| 6 | Texto compartido en la primera apertura: «Nueva oración» sin guía; al cerrarla, cerrar la app y abrirla, sale la guía | ✅ (texto «Dios te salve» ya cargado; al descartar queda Inicio sin guía; tras cerrar y abrir, sale la guía) | 06-compartido.png, 06-inicio-sin-guia.png, 06-guia-sale.png |
| 7 | Sin animaciones (las tres escalas en 0): los pasos cambian de golpe y los dibujos no se mueven | ✅ (a los 0.8 s de tocar «Siguiente» ya se veía el paso 2; tres capturas con 1 s de diferencia son idénticas byte a byte) | 07-c.png |
| 8 | Rosario de inicio: línea «Cambiar», hoja con los rosarios, elegir Divina Misericordia, «Comenzar a Rezar» la empieza | ✅ (la hoja marca el tradicional; la línea pasa a «Divina Misericordia · Cambiar»; «Oraciones iniciales · 1 de 4» y, más adelante, «Por su dolorosa Pasión · 2 de 10», propios de la Divina Misericordia) | 08-hoja.png, 08-linea-divina.png, 08-comenzar-divina.png, 08-divina-pasos.png |
| 9 | Un rosario propio con «Usar en Comenzar a Rezar» | ✅ (la marca estaba en Divina Misericordia y el tradicional mostraba «Usar en Comenzar a Rezar»; «Prueba guia» creado en blanco, con misterios del día, y elegido desde su menú; Inicio dice «Prueba guia · Cambiar» y «Comenzar a Rezar» lo empieza, ver Hallazgos) | 09-mis-rosarios.png, 09-inicio.png, 09-comenzar.png |
| 10 | Borrar el rosario elegido | ✅ (la marca vuelve al tradicional; Inicio dice «Rosario tradicional · Cambiar»; «Comenzar a Rezar» muestra «Oraciones iniciales · 1 de 3», el tradicional) | 10-confirmar.png, 10-lista.png, 10-comenzar.png |
| 11 | Letra al 200 % en Inicio con «Siete Dolores de María» elegido | ✅ (la línea cabe en un renglón y no tapa nada; la hoja deja tocar cada opción: se deslizó y se eligió «Por los difuntos»; ver Hallazgos) | 11-inicio200.png, 11-hoja200.png, 11-hoja200-desliz.png, 11-difuntos200.png |
| 12 | Lector de pantalla | ✅ en el árbol de accesibilidad; no se escuchó TalkBack (la imagen lo trae instalado) | 12-guia-paso7.png, 12-inicio.png |

## Hallazgos

No hay ❌. Observaciones:

- **Prueba 5:** con la variante de producción de `efceb12`, se abrió la guía en la primera apertura y se mandó Atrás.
  El registro del sistema muestra la devolución de llamada de Atrás de la app y el cierre de la ruta de la guía (la
  devolución de llamada de la ventana pasa a prioridad -1, lo que indica que Inicio es la raíz y la app sigue abierta).
  En la siguiente apertura aparece Inicio sin guía, así que quedó marcada como vista. Cada vez, el proceso del
  emulador se cerró menos de un segundo después de Atrás (código 139). También se cerró con Atrás desde «Mis rosarios»,
  así que la guía no es la causa. En Configuración del sistema, Atrás no lo cerró (2 de 2). La app tiene
  `enableOnBackInvokedCallback` desde junio de 2025 y Atrás funciona en el teléfono del usuario. Se recomienda
  repetir la prueba 5 en el teléfono.
- **Cierres del emulador en las pruebas 8 a 11:** al tocar «Comenzar a Rezar» en Inicio con las animaciones del
  sistema en 1, el emulador se cerró dos veces (código 139, misma causa gráfica). Con las tres escalas de animación en
  0 ya no se cerró, así que las pruebas 8 a 11 se hicieron así. Pasos: abrir la app, tocar «Comenzar a Rezar».
- **Prueba 9:** el primer paso del rosario propio se muestra como «Misterios Gozosos · 1 de 5», con «1.º Misterio
  Gozoso» (los misterios del lunes); la parte se llama «Misterios del día» y se resuelve al del día. El nombre se
  escribió «Prueba guia» (sin tilde) porque `adb input text` no escribe «í». Ese rosario se borró en la prueba 10.
- **Datos que ya tenía la variante de producción:** ya existía un rosario propio «Prueba» y copias propias de Divina
  Misericordia, Siete Dolores de María y Por los difuntos. Al terminar quedaron elegido el tradicional y la letra al
  100 %, como al empezar.
- **Prueba 11:** al 200 % en Inicio, la tarjeta «Lunes» queda recortada por el botón «Comenzar a Rezar» (se ve solo
  el renglón del día). Es la distribución de Inicio con letra grande en 360 × 640 dp, no la línea del rosario de
  inicio, y no se evaluó aquí si es un defecto.
- **Prueba 12:** se revisó el árbol de accesibilidad (volcado de `uiautomator`, que muestra las etiquetas de
  semántica de Flutter) y no se escuchó TalkBack. En la guía: «Paso N de 7» (N de 1 a 7), «Saltar», «Atrás»,
  «Siguiente» y «Empezar» con su nombre, y cada título y texto como un solo elemento; los dibujos decorativos no
  aparecen con etiqueta. En Inicio: «Rosario que empieza: Rosario tradicional. Cambiar», como un solo botón. No se
  pudo comprobar con este volcado que los títulos sean encabezados; eso lo cubren las pruebas de semántica.
- **Prueba 4:** el primer intento quedó invalidado porque el emulador se desconectó justo al tocar «Saltar» y apareció
  encima una pantalla de novedades de Google Calendar; se repitió completa y pasó.
- **Con el emulador en `-gpu guest`:** Inicio aparece unos segundos antes de que salga la guía (la guía abre después
  del primer cuadro); no es un defecto, solo se nota por la lentitud.
