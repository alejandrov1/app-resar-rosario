# Ronda corta M3 de la voz: generar en Normal, velocidad en el reproductor, pausas naturales y más adelanto

Fecha: 2026-11-22. Rama `constructor-rosarios`. Sale de la N6 de la versión real (`866a6e0`, Mujer 1, velocidad Rápida guardada por el usuario). Siguen mandando `2026-11-21-voces-naturales-design.md`, `2026-11-22-voces-ronda-corta-design.md` y `2026-11-22-voces-ronda-corta-m2-design.md` en todo lo que esta ronda no cambia. El usuario eligió la opción **A**.

## 1. Lo que notó el usuario y la causa comprobada

| Lo que notó | Causa (medida en la PC con la misma semilla; el teléfono genera audio idéntico) |
|---|---|
| Pausa muy marcada en puntos y punto y coma | Supertonic deja ~0.41 s de silencio al inicio y ~0.49 s al final de cada audio: entre dos frases quedan ~1 s. Partir en `;` (el Padre Nuestro queda en 3 frases) multiplica esas pausas |
| Inicio de las Letanías "todo cortado" | El `speed` del modelo comprime la voz de forma no lineal: a 1.25, "Señor, ten piedad" pasa de 0.93 s de voz a 0.51 s (×1.82, 9.8 sílabas/s). En las 121 frases: mediana ×1.23, máximo ×1.82 |
| "ruega por nosotros" suena "nosotro" | La misma compresión (×1.29 a ×1.44) atropella el final |
| Dulce Madre no dijo "Amén" | A 1.25 el modelo pierde el "Amén" de "El Padre, el Hijo y el Espíritu Santo. Amén." (×1.48) y de la Señal de la Cruz (×1.39); a 1.0 sí lo dice |
| "Preparando la voz…" en las finales | La siguiente oración empieza a generarse cuando suena la última línea del paso; con el teléfono caliente (~0.06 s por letra) quedan al límite Cordero→Oración y Gloria→Salve |

Comprobado también: el reproductor no corta nada (101 de 101 frases de las finales sonaron completas, su audio + 0.13 s); a velocidad 1.0 todas las frases suenan a ~5.3 sílabas/s y con su final.

## 2. Generar siempre en Normal y acelerar en el reproductor

- El motor natural genera **siempre con `speed` 1.0**. La caché ya no depende de la velocidad: cada frase se genera una sola vez por voz.
- La velocidad elegida (Lenta 0.7, Normal 1.0, Rápida 1.25) la aplica **el reproductor** (`AudioPlayer.setPlaybackRate`, que en Android usa `PlaybackParams.setSpeed`: cambia el ritmo sin cambiar el tono). audioplayers guarda la velocidad y la aplica al arrancar cada audio.
- Cambiar la velocidad mientras suena una frase se oye **al instante**, en la frase que suena.
- Se quita la maquinaria de M2 para cambiar de velocidad sin esperas (respaldo con audio de otra velocidad, `_cambioAlSonar`, `_vozEnCurso`, `_porDecir`, `_audioParaDecir`, `_elPrimeroListo`): ya no hace falta.
- "Escuchar" en Configuración usa la muestra grabada en Normal de cada voz y el reproductor aplica la velocidad, así suena igual que en el rezo. Las 20 muestras de Lenta y Rápida (`natural-*-lenta.mp3`, `natural-*-rapida.mp3`) se borran.
- Las voces del teléfono no cambian (su motor aplica la velocidad desde la frase siguiente).
- El texto del diálogo de velocidad depende de la voz: con una voz natural, "El cambio se oye al instante."; con la del teléfono, "El cambio se oye en unos segundos.".

## 3. Pausas naturales

- Después de generar cada frase, se recorta el silencio de los extremos y se deja un margen de **0.08 s al inicio y 0.20 s al final** (silencio = ventanas de 10 ms con RMS por debajo de -40 dBFS). Si toda la frase queda bajo el umbral, no se recorta.
- Con el arranque del reproductor (~0.1-0.15 s), entre dos frases quedan ~0.4 s: una pausa natural de fin de frase.
- `frasesParaVozNatural` ya **no corta en `;` ni en `:`**: solo después de `.`, `!`, `?` o `…`. Una frase de más de 120 letras se corta en el último `;` o `:` antes del límite; si no hay, en la última coma; si no, en el último espacio. Las demás reglas (primera frase corta unida a la siguiente, frase de menos de 20 letras unida a la anterior) no cambian.
- Resultado esperado: el Padre Nuestro, primera línea, queda en 2 frases ("…santificado sea tu Nombre; venga a nosotros tu reino;" + "hágase tu voluntad en la tierra como en el cielo."); el Ave María, primera línea, igual que hoy (43 y 104 letras).

## 4. Más adelanto

- El motor guarda **varios textos preparados** (en orden, sin repetir) en lugar de uno: cuando la primera frase del texto que se dice tiene su audio, adelanta el resto de sus frases y luego las de todos los preparados, en orden y una a la vez.
- El rezo, al empezar cada paso, además de preparar la línea siguiente prepara **la primera línea del paso que viene**. Así la siguiente oración empieza a generarse desde el inicio del paso actual y no al final.

## 5. Criterios de aceptación

1. En Rápida, "Señor, ten piedad" suena con ~0.74 s de voz (0.93 / 1.25) y el "Amén" de Dulce Madre y de la Señal de la Cruz se oye; en Lenta las frases cortas no se arrastran de más.
2. Entre dos frases de una misma oración la pausa ronda 0.4 s; el Padre Nuestro ya no se parte en cada punto y coma.
3. Cambiar la velocidad a media frase se oye al instante con las voces naturales.
4. Un rosario completo en Rápida no muestra "Preparando la voz…" fuera del inicio.
5. La primera frase del rosario sigue sonando en ~5 s o menos (release).
6. `flutter analyze` sin problemas y `flutter test` completo en verde; los 93 pasos del tradicional no cambian.

## 6. Fuera de alcance

- Revisar la pronunciación de todas las oraciones con las 10 voces.
- Cargar el modelo antes de tocar la bocina.
