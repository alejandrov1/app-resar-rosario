# Verificación visual en emuladores: fases 1 y 2

- **Fecha:** 28 de diciembre de 2026.
- **Versión:** variante de prueba `com.alejandrovaldez.santorosario.prueba` (x86_64, depuración). El Pixel 9 y el chico usaron
  `73983df`. El S24 usó `7e2607c` en claro, oscuro y parte del alto contraste, y `a603986` en lo demás.
- **Emuladores:** Google Pixel 9 (Android 16), Samsung Galaxy S24 (Android 15) y uno chico de 360 × 640 dp (Android 15).
  El del Galaxy tiene su pantalla y su versión de Android, no el software de Samsung (One UI).
- **Pruebas automáticas de `73983df`:** 1399, todas pasan. `flutter analyze`, sin problemas.
- **Capturas:** `.superpowers/evidencias/visual-fase1/` (fuera de git).

✅ pasa · ⚠️ pasa con observación · ⬜ sin verificar en emulador · — no se pide

| Prueba | Pixel 9 | S24 | Chico |
|---|---|---|---|
| Inicio con el dibujo nuevo: claro, oscuro y los dos altos contrastes | ✅ | ✅ | ✅ claro |
| Rezo, tres secciones, en claro y oscuro | ✅ | ✅ | ✅ claro |
| Rezo en alto contraste | ✅ | ✅ | — |
| Aviso «¿Salir del rosario?»: lo destacado es «Seguir rezando» | ✅ | ✅ | ✅ |
| Menú, Configuración y Recordatorios en claro | ✅ | ✅ | — |
| Menú, Configuración y Recordatorios en oscuro | ⚠️ falta Configuración | ✅ | — |
| Configuración y Recordatorios en alto contraste | ✅ | ⚠️ Configuración solo en claro | — |
| Selectores con todas las opciones del mismo tamaño | ✅ | ✅ | — |
| «Botones grandes» y letra al 200 %: Inicio y rezo | ✅ | ✅ | ✅ |
| «Botones grandes» y letra al 200 %: Configuración, Recordatorios y selector de hora | ✅ | ✅ | — |
| Atrás del sistema en Configuración, Recordatorios y Mis rosarios vuelve a Inicio | ✅ | ✅ | — |
| Atrás en el rezo regresa un paso | — | ✅ | — |
| Ícono en el cajón de apps y en la pantalla de arranque | ✅ | — | ✅ cajón |
| Ícono con tema de Android 13 | ⬜ | ⬜ | — |
| Inicio en horizontal | ⬜ | ⬜ | ⬜ |
| Alarma a su hora con la app cerrada | ✅ | ⚠️ con la app en segundo plano | — |
| Al actualizar encima, el canal de alarma sigue y apunta al sonido nuevo | — | ✅ | — |
| Lector de pantalla (TalkBack) | ⬜ | ⬜ | — |

## Detalle de la alarma

- **Pixel 9:** se cerró el proceso a las 18:58:53. Android lo despertó a las 19:00:00, el aviso salió a las 19:00:02 por el
  canal `rosario_alarms_v2` y se abrió un reproductor de tipo alarma. Quedó programada la del día siguiente.
- **S24:** se instaló la versión nueva encima de la anterior. El canal se conservó con la misma dirección del sonido
  (`raw/alarm_sound`), y ese archivo es la campana nueva dentro del APK. La alarma salió a las 19:00:00.
- El emulador corre sin audio: que la campana se oiga bien se comprueba en un teléfono.

## Hallazgos

- **Las opciones de los selectores se encogían** en 360 dp («Sistema», «Normal»). Corregido: van en fila si caben y en
  columna si no.
- **Aviso «System UI isn't responding»** al arrancar los emuladores: es de Android, por la carga de la PC. En un tramo
  Android cerró la app por falta de respuesta mientras la PC compilaba. Repetido sin carga, no volvió a pasar.
- **La pantalla de arranque sigue el modo del teléfono**, no el de la app: con el teléfono en claro y la app en oscuro se
  ve blanca un momento. Es una limitación de Android; no se cambió.
- **La tecla Atrás no cerró el Pixel 9 ni el S24**, a diferencia de lo anotado en verificaciones anteriores.

## Pendiente

- Inicio en horizontal, ícono con tema y TalkBack (en un emulador o en el teléfono). El acomodo horizontal sí tiene prueba
  automática (`principal_screen_test.dart`) y el ícono con tema, la de `icono_test.dart`.
- Escuchar la campana en un teléfono.
