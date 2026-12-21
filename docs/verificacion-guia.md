# Verificación en el emulador: guía de primera vez y rosario de inicio

- **Versión:** `3a27189` (rama `constructor-rosarios`), variante de depuración `com.alejandrovaldez.santorosario.prueba`.
- **Dispositivo:** emulador `rosario_360x640` (360 × 640 dp, 1080 × 1920 px, Android 15).
- **Fecha:** 21 de diciembre de 2026.
- **Capturas:** `.superpowers/evidencias/guia/` (fuera de git).

**Resumen:** la verificación quedó incompleta. Las pruebas 1 a 4 se hicieron y pasaron. El emulador se cerró tres veces
(en la prueba 4 y dos veces en la 5) y no volvió a levantar, así que las pruebas 5 a 12 no se pudieron hacer.

| # | Prueba | Resultado | Captura |
|---|---|---|---|
| 1 | Primera apertura, letra al 100 %: la guía sale sola; 7 pasos con «Siguiente», deslizando y «Atrás» desde el paso 2; los puntos marcan el paso; «Empezar» regresa a Inicio | ✅ (los dibujos se mueven; se comprobó que quedan quietos en el paso 3, no en los 7) | 01-paso1.png … 01-paso7.png, 01-paso4-deslizando.png, 01-inicio-tras-empezar.png |
| 2 | No vuelve: cerrar y abrir → Inicio sin guía | ✅ | 02-reabrir-sin-guia.png |
| 3 | Menú → «Cómo usar la app» → paso 7 → 200 %: la guía cambia de tamaño al momento; los 7 pasos sin cortes, botones a la vista, títulos sin palabras partidas; «Saltar» regresa a Inicio; letra de vuelta a 100 % | ✅ | 03-menu.png, 03-paso7-200-real.png, 03-200-paso1…7.png, 03-200-paso2…7-abajo.png, 03-saltar-vuelve-inicio200.png, 03-config-200.png, 03-config-100.png |
| 4 | Saltar: `pm clear`, abrir, «Saltar» → Inicio; cerrar y abrir → sin guía | ✅ (repetida tras un cierre del emulador) | 04-saltar-inicio.png, 04-reabrir-sin-guia.png |
| 5 | Atrás del sistema en la guía → Inicio, la app no se cierra | no aplica: el emulador se cerró (ver Hallazgos) | — |
| 6 | Texto compartido en la primera apertura | no aplica: el emulador se cerró | — |
| 7 | Sin animaciones | no aplica: el emulador se cerró | — |
| 8 | Rosario de inicio: línea «Cambiar», hoja con 4 opciones, elegir Divina Misericordia | no aplica: el emulador se cerró (solo se vio «Rosario tradicional · Cambiar» en Inicio, sin la hoja) | 01-inicio-tras-empezar.png |
| 9 | Un rosario propio con «Usar en Comenzar a Rezar» | no aplica: el emulador se cerró | — |
| 10 | Borrar el rosario elegido | no aplica: el emulador se cerró | — |
| 11 | Letra al 200 % en Inicio con «Siete Dolores de María» elegido | no aplica: el emulador se cerró (en Inicio al 200 % con el tradicional, la línea se lee en un renglón y no tapa el contenido: 03-saltar-vuelve-inicio200.png) | — |
| 12 | Lector de pantalla | no aplica: no se llegó a esta prueba; la imagen no se revisó por si traía TalkBack | — |

## Hallazgos

No hay ❌ en las pruebas hechas. Observaciones:

- **Prueba 5 (no concluyente):** las dos veces que se mandó `KEYCODE_BACK` con la guía abierta tras `pm clear`, `adb`
  contestó `error: closed` y el emulador quedó sin conexión; la segunda vez ya no volvió. Pudo ser el fallo gráfico del
  emulador (cierre con segfault que ya había ocurrido con otros comandos), pero no se pudo descartar que el Atrás en
  la guía lo provoque. Falta repetirla en un emulador estable o en un teléfono.
- **Prueba 4:** el primer intento quedó invalidado porque el emulador se desconectó justo al tocar «Saltar» y apareció
  encima una pantalla de novedades de Google Calendar; se repitió completa y pasó.
- **Con el emulador en `-gpu guest`:** Inicio aparece unos segundos antes de que salga la guía (la guía abre después
  del primer cuadro); no es un defecto, solo se nota por la lentitud.
