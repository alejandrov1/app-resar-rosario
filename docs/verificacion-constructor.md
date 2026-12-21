# Verificación manual — Constructor de rosarios y cierre 1.0.0

Dispositivo: Infinix X6871, Android 16 · Fecha: 17 de diciembre de 2026

Instalable: `santo-rosario-1.0.0-android-arm64.apk` (commit `ae13c2f`), instalado con `adb install -r` sobre la versión
anterior, con el mismo certificado; sin desinstalar ni borrar datos.

✅ pasó · ❌ falló (ver "Hallazgos") · ⏳ falta una parte que solo puede hacer una persona con el teléfono

| # | Prueba | Resultado |
|---|---|---|
| 1 | "Comenzar a Rezar" inicia el tradicional con un toque y se reza completo | ✅ Del 1 % al 100 % en unos 30 minutos; "Terminar Rosario" vuelve al inicio |
| 2 | El tradicional no se puede editar desde ninguna pantalla | ✅ Solo ofrece "Crear mi versión" y "Rezar"; no tiene menú ⋮ |
| 3 | Crear un rosario en blanco, agregar partes y oraciones, moverlas arrastrando y con el menú | ✅ Las partes se mueven con el asa ⠿, manteniendo presionada la tarjeta y con el menú; las oraciones de una parte, con el menú (H-C) |
| 4 | Cerrar la app por completo, volver a abrirla y encontrar el rosario igual | ✅ Tras forzar el cierre, el rosario conserva sus partes y su orden |
| 5 | Rezar un rosario propio con misterios del día, con un grupo fijo y con meditaciones propias | ✅ Del día: Luminosos (jueves); grupo fijo: Dolorosos; meditaciones propias: muestra la de cada misterio |
| 6 | Quitar una oración y usar "Deshacer" | ✅ Al eliminar una parte aparece "Deshacer" y la devuelve a su lugar; una oración quitada dentro de la parte se recupera al cerrar con ✕ → "Descartar" |
| 7 | Crear, editar, copiar, compartir y eliminar una oración propia | ✅ Copiar muestra "Oración copiada"; Compartir abre la hoja de Android con título y texto |
| 8 | Pegar un texto copiado de otra app | ✅ "Pegar" pone el texto en la oración. El texto se copió desde la propia app, no desde otra |
| 9 | Leer con la cámara una oración impresa, corregirla y guardarla | ⏳ Necesita una hoja impresa frente a la cámara. La lectura de imágenes sí se probó con la galería (10) |
| 10 | Elegir una foto de la galería y agregar una segunda foto a la misma oración | ✅ Lee el texto (un error menor: "yal" por "y al"); la segunda foto se agrega al final (H-D) |
| 11 | Fotografiar algo sin texto: la app explica qué hacer | ✅ "No se encontró texto. Prueba con más luz y con la hoja bien derecha.", con las opciones para seguir |
| 12 | Compartir hacia "Santo Rosario" desde otra app, con la app cerrada y abierta | ✅ En los dos casos abre "Nueva oración" con el texto; al descartar vuelve a donde estaba. Se probó enviando a la app el mismo aviso que manda la hoja de compartir |
| 13 | Modo oscuro, alto contraste y letra al 200 % en las pantallas nuevas | ❌ → corregido: H-A, H-E y H-F (falta verlo en el teléfono). Se ven bien Mis rosarios, Mis oraciones, "Desde una foto", el editor de una parte, el formulario de recordatorio y la lista de voces |
| 14 | Una alarma programada sigue sonando y abriendo la app | ✅ Como notificación y como alarma (con sonido de alarma) suena a su hora, y al tocarla abre la app. La pantalla completa no aparece (H-G) |
| 15 | Voz natural y voz del teléfono en un rosario completo. Voz natural (ronda M3): velocidad Rápida y Lenta, "Amén" completo, Letanías, pausas entre oraciones y fluidez sin cortes ni "Preparando la voz…" a media oración | ✅ / ⏳ Voz natural en todo el rosario sin "Preparando la voz" ni una vez; Rápida y Lenta cambian al instante; la voz del teléfono avanza. Falta escuchar "Amén", Letanías y pausas |
| 16 | Un recordatorio de todos los días suena una sola vez a su hora (también uno que ya existía antes de actualizar) | ✅ / ⏳ Uno nuevo sonó una sola vez y quedó una alarma para el día siguiente. El que ya existía pasó de 7 alarmas a 1; falta oírlo sonar una vez a su hora |
| 17 | Configuración → "Acerca de": versión 1.0.0, resumen de privacidad y "Licencias"; en la descarga de voces, la línea de la licencia y "Leer la licencia" | ✅ Versión 1.0.0, el resumen nuevo y Licencias con Lora y Supertonic. El diálogo de descarga no aparece porque las voces ya estaban descargadas; lo cubren las pruebas automáticas |
| 18 | Memoria durante la voz natural: `adb shell dumpsys meminfo com.alejandrovaldez.santorosario` (anotar el total) | ✅ Máximo 532 MB con la voz natural; 237 MB después |
| 19 | Intentar reproducir la ✕ del editor que no respondió | ✅ No se reprodujo: sin cambios cierra; con cambios pregunta "¿Descartar los cambios?" |

## Hallazgos

| Clave | Qué pasa | Dónde | Estado |
|---|---|---|---|
| H-A | Sin margen a los lados: los títulos y las tarjetas tocan la orilla de la pantalla | Configuración, Mis recordatorios | Corregido en `deae1d4`; falta verlo en el teléfono |
| H-B | Si la app está al frente cuando el teléfono se bloquea, sigue visible y usable sobre el bloqueo | Ya pasaba en `main` | Corregido en `d05d3e2` (opción A del dueño): solo se muestra sobre el bloqueo cuando la abre una alarma; falta verlo en el teléfono |
| H-C | La tarjeta de misterios, más alta que la pantalla, no se deja arrastrar hacia arriba: la lista se desplaza sola. Con el menú sí se mueve | Editor del rosario | Observación |
| H-D | Al leer una foto, la primera línea queda como título y también al inicio del texto | "Desde una foto" | Observación |
| H-E | A 200 %: "Nombre de los mi…" y "Si lo dejas vacío, se llama…" quedan cortados; el nombre de una parte se parte a mitad de palabra ("Mis medita / ciones") | Editor de misterios, editor del rosario | Corregido en `05d0ff6`, `ebdc306` y `6ed9f0c`; falta verlo en el teléfono |
| H-F | A 200 %, los números del reloj del selector de hora se enciman | Formulario de recordatorio | Corregido en `2d97520` (la letra del reloj llega hasta 1.2); falta verlo en el teléfono |
| H-G | El recordatorio tipo Alarma no se muestra en pantalla completa: Android negó el permiso y la app no lo pide | Ya pasaba en `main` | Corregido en `148c2b1` (opción A del dueño): Agendar avisa y lleva a dar el permiso; falta verlo en el teléfono |

Cada ❌ se analiza con **superpowers:systematic-debugging**, se corrige con su prueba y se vuelven a armar
los instalables.

## Voces con IA (18 y 21 de diciembre de 2026)

El apartado "Voces naturales" se llama ahora "Voces con IA" (commit `2934ad9`). En el emulador de 360 × 640 dp
(Android 15), con las voces sin descargar, el título con su ícono, la descripción y "Descargar voces con IA" se ven
completos al 100 % y al 200 %. El estado con las voces descargadas lo cubren las pruebas automáticas.

