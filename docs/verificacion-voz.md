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

Las capturas están en `.superpowers/evidencias/voz-6b/` y `.superpowers/evidencias/voz-6b-ronda2/` (fuera de git).
