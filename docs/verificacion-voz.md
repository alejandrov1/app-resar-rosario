# Verificación de la voz en el teléfono (etapa 6b y voces naturales)

**Fechas:** 21 y 22 de noviembre de 2026 · **Teléfono:** Infinix X6871 (Android, 1080×2436, letra al 100 %) · **Instalación:** siempre con `adb install -r`, sin borrar datos.

## Versiones instaladas

| Versión | Commit | APK | Para qué |
|---|---|---|---|
| "Santo Rosario" (release) | `a6172f6` | 89.0 MB | Etapa 6b, voz del teléfono (V6) |
| "Rosario (prueba)" (depuración, `VOCES_URL=http://127.0.0.1:8000/`) | `279765f`, `30dd1db`, `c3057e6` | 306.4 MB | Voces naturales servidas desde la PC (N6) |
| "Santo Rosario" (release) | `866a6e0` | 175.2 MB (167.0 MB según Flutter; tres arquitecturas) | Versión real: descarga desde GitHub |

Paquetes: `flutter_tts` 4.2.5, `wakelock_plus` 1.8.2, `sherpa_onnx` 2.0.2, `audioplayers` 6.8.1 (`audioplayers_android` 5.3.0) y `crypto` 3.0.8.

Voces naturales: Supertonic 3 int8 de sherpa-onnx (licencia OpenRAIL-M), 7 archivos, 145295768 bytes, calidad 8, 4 hilos, semilla `'42'`. Release: https://github.com/alejandrov1/app-resar-rosario/releases/tag/voces-supertonic-3 (7 archivos + `LICENSE`; `voice.bin` responde 200 con 517168 bytes).

Voces del teléfono (motor `com.google.android.tts`): en la V6 había 5 voces es-US; el 22 de noviembre "Ver voces del teléfono (12)" muestra "La del teléfono" y 11 voces (5 de Estados Unidos y 6 de España).

## Etapa 6b: voz del teléfono (V6, release `a6172f6`)

- El rezo avanza solo (Señal → Acto de contrición → Invocaciones → misterio en ~34 s; Ave Marías cada ~17-22 s), con 1 s entre oraciones y 3 s tras el anuncio.
- Pantalla encendida mientras la voz reza; Pausar, Reanudar, Detener voz, Continuar y Paso anterior funcionan; salir de la app deja la voz en "Reanudar"; la casita → Salir detiene la voz.
- Siete Dolores anuncia "La profecía de Simeón" y 7 Ave Marías; un rosario hasta el final calla en el último paso y deja "Terminar Rosario".
- El usuario: "solo o sola" suena bien; pidió que cambiar la velocidad no reinicie la oración, elegir la velocidad en Configuración, poder detener "Escuchar", oír las oraciones desde Mis oraciones y voces más naturales. Se resolvió en la ronda de voces naturales.

## Voces naturales (N6, "Rosario (prueba)")

| Qué | Resultado |
|---|---|
| Descarga desde la PC (145 MB) | ~3 s; Mujer 1 elegida y aviso "Listo. Ahora reza con la voz Mujer 1. Toca otra voz para cambiarla." |
| Cancelar y Reintentar | Cancelar deja solo archivos completos; Reintentar sigue desde el que faltaba |
| Borrar | Pide confirmación ("Se liberarán 145 MB…") y vuelve a "La del teléfono" |
| "Escuchar" en Configuración (30 muestras grabadas) | Suena a los 0.07-0.17 s del toque, sin cargar el modelo; "Detener" la calla |
| Leyendas | "Generadas por computadora." y "Vienen instaladas en tu teléfono." a la izquierda, en letra chica, y el lector de pantalla lee cada una en su lugar |
| Mis oraciones | Acto de contrición: suena a los 5.4 s (antes de las frases cortas, 19.2 s); Letanías: 3.5 s y 0.05-0.08 s entre líneas |
| Rosario | Primera frase a los 6.9 s (antes 10.8 s); sin huecos entre frases ni oraciones fuera de las pausas de 1 s y 3 s |
| Pronunciación | Con la semilla fija la misma oración suena igual siempre; "bendito es el fruto" (Mujer 1, Normal) se oye bien |
| Cambiar la velocidad a media oración | Sin silencios; se oye en unos segundos: al terminar la frase en curso si esa velocidad ya se usó (1.2 s y 7.8 s), de 10 a 22 s la primera vez. El diálogo dice "El cambio se oye en unos segundos." |
| Saltar, Pausar, Reanudar | La frase siguiente suena a los 0.11 s; Pausar corta al instante; Reanudar suena a los 0.12-0.23 s |
| Bloquear la pantalla | La voz se corta a los 0.5 s, queda en "Reanudar" y suelta el modelo |
| Memoria | Con el modelo, Native Heap ~265-354 MB; al detener la voz o salir, baja a ~66-71 MB |
| Pantalla encendida | Con un rosario en curso, con voz o sin ella; al salir se quita |
| Temperatura | 34-39 °C (cargando con corriente) |

## Versión real (release `866a6e0`)

- Instalada encima de la anterior con `adb install -r`: `Success`, datos conservados.
- La bocina sin voces naturales muestra una sola vez "Voces más naturales" ("Ir a Configuración" / "Rezar ahora"); la descarga desde la Release de GitHub terminó y dejó Mujer 1.
- Rezo con voz natural (velocidad guardada del usuario: Rápida): "Preparando la voz…" al inicio y primera frase a los 4.6 s; frases seguidas.
- Rosario completo hasta el final (terminó a las 22:30, sin pausas desde las 22:06): la voz calla en el último paso ("Oraciones finales · 10 de 10") y deja "Terminar Rosario"; la pantalla deja de mantenerse encendida; el modelo se suelta (Native Heap 80 MB); 37.9 °C cargando con corriente.

## Ronda M3 (depuración `02e2192`, emulador; 2026-12-17)

El usuario pidió probarla en un emulador en lugar del teléfono. Emulador `rosario_360x640` (Android 15, x86_64, 2 GB, 4 núcleos), abierto con `-gpu swiftshader_indirect -feature -Vulkan`: con la gráfica automática se cerraba solo (controlador Intel viejo, sin Vulkan).

| Prueba | Resultado |
|---|---|
| Descarga de las voces (servidor de la PC con `adb reverse`) | 145 MB en ~12 s; queda Mujer 1 |
| Dónde vive el modelo | `files/voces/supertonic-3-int8`, con los 7 archivos (lo que supone la regla de respaldo de Android) |
| Rezo con voz natural, Rápida | Del 1 % al 43 % sin cierres ni errores en el registro |
| Memoria | Native Heap 280-336 MB |
| Cambio de velocidad a media oración | El diálogo dice "El cambio se oye al instante."; pasa a Lenta |
| Fluidez | No se puede juzgar: la PC (i7-10610U) quedó al 100 % y la voz se genera más lento de lo que suena. "Preparando la voz…" salió a media oración (Invocaciones 57 s, primer Padre Nuestro 28 s) y desapareció cuando las Ave María ya estaban generadas |

**Veredicto:** el usuario aprobó seguir sin escucharla ("apruébalo y lo escuchamos al final en el teléfono"). El sonido de Rápida y Lenta, las pausas y la fluidez se escuchan en su teléfono durante la verificación final (Task 14 del plan del cierre), con el APK definitivo.

Las capturas están en `.superpowers/evidencias/voz-6b/` y `.superpowers/evidencias/voz-6b-ronda2/` (fuera de git).

## Ronda M3 en el teléfono (Task 14, prueba 15)

Infinix X6871 (Android 16), APK de versión arm64. El resultado completo está en `docs/verificacion-constructor.md`, prueba 15.

- **Comprobado:**
  - La voz natural lee el rosario completo sin que salga "Preparando la voz…" ni una vez.
  - Rápida y Lenta cambian al instante.
  - La voz del teléfono avanza.
- **Falta escuchar:** el "Amén" completo, las Letanías y las pausas entre oraciones.

## Voces con IA (21 de diciembre de 2026)

El apartado se llama ahora "Voces con IA" (commit `2934ad9`). Lo único que cambió son los textos: el motor y el modelo
son los mismos. En el emulador se ve bien al 100 % y al 200 % (detalle en `docs/verificacion-constructor.md`).
