# Verificación visual en emuladores

## Fase 3: bienvenida y consejos

- **Fecha:** 29 de diciembre de 2026.
- **Versión:** `ef5e66c`, variante de prueba (x86_64, depuración). El primer recorrido del Pixel 9, los dos altos contrastes del
  Pixel incluidos, usó `eb1040e`; los dos defectos que mostró se corrigieron en `ef5e66c` y se volvieron a ver ahí.
- **Pruebas automáticas de `ef5e66c`:** 1480, todas pasan. `flutter analyze`, sin problemas. CI e iOS, en verde.
- **Capturas:** `.superpowers/evidencias/consejos/` (fuera de git).

✅ pasa · ⚠️ pasa con observación · — no se pide o no se hizo

| Prueba | Pixel 9 | S24 | Chico |
|---|---|---|---|
| Instalación limpia: bienvenida y los consejos, uno por visita y cada uno una vez | ✅ 13 de 14 (sin voz) | ✅ los 14 | — |
| Cerrar y abrir: no se repiten; «Volver a ver los consejos» los devuelve | ✅ | ✅ | — |
| Atrás en la bienvenida lleva a Inicio | — | ✅ | — |
| Consejos en oscuro y en los dos altos contrastes: Inicio, Configuración y rezo | ✅ | ✅ | — |
| Letra al 200 % con «Botones grandes» | ✅ | ✅ | ✅ el de Configuración se desliza |
| Acostado: Inicio y rezo | ✅ | ⚠️ faltan dos por alto | — |
| Rezo con voz: solo sale el consejo de los controles | — | ⚠️ no se oyó la voz | — |
| Lector de pantalla (TalkBack) | — | ⚠️ sin probar el doble toque | — |
| Ícono con tema de Android 13 | ✅ | — | — |

### Hallazgos de la fase 3

- **Corregido: acostado, el consejo de la barra de avance salía cortado.** Si no cabe a lo alto, el globo se ensancha y lleva
  «Entendido» al lado.
- **Corregido: en Configuración el consejo tapaba la frase de muestra.** Ahora señala el control con su muestra. Si no hay
  lugar (S24 al 200 %), solo cuida el deslizador.
- **S24 acostado:** los consejos de la bocina y de la barra no caben sin tapar nada. Quedan pendientes y salen en vertical, como
  dice el diseño.
- **Voz:** los emuladores no traen voz en español y no pudieron bajar una: el antivirus de la PC cambia los certificados de las
  conexiones seguras y el emulador los rechaza. Se copiaron a mano las voces de la app (mismas huellas SHA-256). El consejo
  salió junto a los controles, sin otros. El emulador tardó más que el límite de espera en generar la primera frase y la app
  detuvo la voz.
- **TalkBack:** enfoca el texto del consejo y «Entendido» por separado. El doble toque que lo cierra no se pudo simular; lo cubre
  una prueba automática. No se escuchó el anuncio.

## Fases 1 y 2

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
| Menú, Configuración y Recordatorios en oscuro | ✅ Configuración en la fase 3 | ✅ | — |
| Configuración y Recordatorios en alto contraste | ✅ | ✅ Configuración en oscuro, en la fase 3 | — |
| Selectores con todas las opciones del mismo tamaño | ✅ | ✅ | — |
| «Botones grandes» y letra al 200 %: Inicio y rezo | ✅ | ✅ | ✅ |
| «Botones grandes» y letra al 200 %: Configuración, Recordatorios y selector de hora | ✅ | ✅ | — |
| Atrás del sistema en Configuración, Recordatorios y Mis rosarios vuelve a Inicio | ✅ | ✅ | — |
| Atrás en el rezo regresa un paso | — | ✅ | — |
| Ícono en el cajón de apps y en la pantalla de arranque | ✅ | — | ✅ cajón |
| Ícono con tema de Android 13 | ✅ en la fase 3 | ⬜ | — |
| Inicio en horizontal | ✅ en la fase 3 | ✅ en la fase 3 | ⬜ |
| Alarma a su hora con la app cerrada | ✅ | ⚠️ con la app en segundo plano | — |
| Al actualizar encima, el canal de alarma sigue y apunta al sonido nuevo | — | ✅ | — |
| Lector de pantalla (TalkBack) | ⬜ | ⚠️ en la fase 3 | — |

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

## Pendiente en un teléfono

- Escuchar la campana.
- Con TalkBack, oír un consejo y cerrarlo con doble toque.
- Rezar con voz con el consejo de los controles a la vista.
