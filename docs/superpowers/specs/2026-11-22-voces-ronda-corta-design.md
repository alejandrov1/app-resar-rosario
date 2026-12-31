# Ronda corta de la voz: muestras al instante, Rápida 1.25 y leyenda de las voces del teléfono

Fecha: 2026-11-22. Rama `constructor-rosarios`. Sale de la prueba en el teléfono (N6) de la segunda ronda de la voz (`2026-11-21-voces-naturales-design.md`, que sigue mandando en todo lo que esta ronda no cambia).

## 1. Lo que pidió el usuario

Probó las 10 voces naturales en "Rosario (prueba)": "me gustan como suenan". Pidió tres cosas:

1. "Escuchar" en Configuración tarda la primera vez con cada voz y con cada velocidad (carga del modelo ~1.3 s más generar la frase de muestra). Quiere que suene al instante. Eligió la opción **A**: las muestras van grabadas dentro de la app.
2. Una leyenda para las voces del teléfono que diga de dónde vienen, como "Generadas por computadora." en las naturales. Eligió la **A**: "Vienen instaladas en tu teléfono."
3. "aumenta la velocidad de las rápidas a 125": Rápida pasa de 1.2 a **1.25**.

## 2. Muestras grabadas de "Escuchar"

- La frase de muestra no cambia: `muestraDeVoz` = "Dios te salve, María, llena eres de gracia.".
- 30 archivos MP3 en `assets/voces/muestras/`, uno por voz natural y velocidad: `natural-<voz>-<velocidad>.mp3`, con `<voz>` de `mujer-1` a `mujer-5` y de `hombre-1` a `hombre-5`, y `<velocidad>` `lenta`, `normal` o `rapida` (los mismos nombres que `pref_voz_velocidad`).
- Se generaron en la PC con el mismo modelo y la misma configuración que la app (Supertonic 3 int8, calidad 8, 4 hilos, `{'lang': 'es'}`, velocidades 0.7, 1.0 y 1.25), y se pasaron a MP3 mono de 44.1 kHz a 48 kbps constantes. Suman 685779 bytes (de 2.52 s a 5.32 s cada una).
- Cuando la voz natural elegida en el motor dice exactamente `muestraDeVoz`, toca el MP3 de su voz y su velocidad sin cargar el modelo ni generar nada: suena al instante y no ocupa la memoria del modelo. "Detener" la calla igual que hoy.
- Si el archivo no se puede leer, se usa el camino de siempre (cargar y generar).
- Todo lo demás (Mis oraciones, el rezo, cualquier otro texto) sigue generándose en el teléfono como hoy.
- Las muestras solo se usan con las voces naturales descargadas; la sección "Voces naturales" sigue apareciendo solo con las voces descargadas (sin cambio).

## 3. Rápida 1.25

`VelocidadVoz.rapida` pasa a `'Rápida', 1.25` en los dos motores. Lenta 0.7 y Normal 1.0 no cambian. Los silencios del rezo no cambian.

## 4. Leyenda de las voces del teléfono

- Texto: "Vienen instaladas en tu teléfono."
- Va al final de la lista de voces del teléfono, con el mismo estilo que "Generadas por computadora." (letra chica y tenue: `bodySmall` con `onSurfaceVariant`).
- Sale en los dos casos: sin voces naturales (la sección "Voces del teléfono" abierta) y con ellas (dentro de "Ver voces del teléfono (N)" cuando se abre).
- Si el teléfono no tiene voces en español (aviso de siempre), no sale.

## 5. Criterios de aceptación

1. Con las voces naturales descargadas, "Escuchar" en cualquiera de las 10 voces y en cualquiera de las 3 velocidades suena al instante, también la primera vez y después de salir y volver a Configuración. Sin cargar el modelo.
2. "Detener" calla la muestra al instante.
3. Rápida es 1.25 en las voces naturales y en las del teléfono.
4. "Vienen instaladas en tu teléfono." aparece al final de las voces del teléfono, en los dos casos, con el mismo estilo que "Generadas por computadora.".
5. La app crece unos 0.7 MB.
6. `flutter analyze` sin problemas y `flutter test` completo en verde; los 93 pasos del tradicional no cambian.

## 6. Fuera de alcance

- Oír las voces naturales antes de descargarlas (las muestras lo permitirían; no se pidió).
- Hacer más rápida la primera frase de Mis oraciones y del rezo (se mide en la N6).
