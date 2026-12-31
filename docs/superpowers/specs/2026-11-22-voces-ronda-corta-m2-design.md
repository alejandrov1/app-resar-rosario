# Ronda corta M2 de la voz: frases cortas, sin huecos, misma voz siempre y pantalla encendida en todo el rezo

Fecha: 2026-11-22. Rama `constructor-rosarios`. Sale de la N6 (prueba en el teléfono) de la segunda ronda de la voz. Siguen mandando `2026-11-21-voces-naturales-design.md` y `2026-11-22-voces-ronda-corta-design.md` en todo lo que esta ronda no cambia.

## 1. Lo que se midió y lo que pidió el usuario

Medido en el teléfono (Mujer 1, Normal, `30dd1db`):

| Caso | Hoy |
|---|---|
| "Escuchar" en Configuración (30 muestras) | suena a los 0.07-0.17 s (bien) |
| Rosario: la Señal de la Cruz empieza a sonar | 10.8 s después del toque, con "Preparando la voz…" |
| Rosario: silencio antes del Acto de contrición (una línea de 393 letras) | 8.7 s, con "Preparando la voz…" |
| Mis oraciones: Acto de contrición | 19.2 s hasta que suena |
| Ave Marías, Invocaciones, saltar, pausar, reanudar, bloquear, memoria | bien, sin huecos |

El motor natural genera cada línea completa antes de decirla y prepara solo la línea siguiente.

El usuario:

1. Eligió la **A**: con las voces naturales, partir cada línea en frases cortas.
2. "La voz de la mujer 1 en el ave maria en la parte bendito es el fruto dice y ese es el fruto, en la voz normal"; en Rápida y en otra prueba en Normal sonó bien; "en algunos rezos también veo que cambia algunas palabras". Validado: Supertonic genera distinto cada vez (la misma línea dio 4 audios distintos en la PC) y la app guarda una sola generación por sesión de voz, así que un error se repite en las 53 Ave Marías. Con `extra` `seed` fija el audio sale idéntico (comprobado en la PC con sherpa-onnx 2.0.2).
3. "La idea es que todo sea fluido, y cuando cambie de velocidad también sea fluido". "Preparando la voz…" le gusta como espacio al inicio, "pero los demás rezos tienen que ser fluidos".
4. Eligió la **A**: la pantalla encendida durante todo el rezo, con voz o sin ella.

## 2. Frases cortas (solo voces naturales)

- El motor natural parte cada texto que le piden decir o preparar en frases, con `frasesParaVozNatural`:
  - corta después de cada `.`, `!`, `?`, `;`, `:` o `…` seguido de espacio;
  - una frase de más de **120** letras se corta en la última coma antes del límite (o, si no hay, en el último espacio; si tampoco, a la medida);
  - una frase de menos de **20** letras se une a la anterior si juntas no pasan de 120 ("Amén." va con la frase que cierra); si es la primera, se une a la siguiente, para que la primera frase no suene sola mientras la segunda se genera.
- Resultado con los textos de la app: Señal de la Cruz 2 frases (80 y 60 letras); Ave María, primera línea, 2 frases (43 y 104); segunda línea, 1 frase (102); Acto de contrición 5 frases (77, 120, 65, 64, 63); Salve 6 frases (la más larga, 95).
- Las voces del teléfono no cambian: siguen con `fragmentosParaVoz` como hoy.
- Para quien llama (el rezo, "Escuchar") nada cambia: `hablar(texto)` dice todas las frases del texto una tras otra y devuelve `termino` al acabar la última; `alEmpezar` se llama cuando empieza a sonar la primera.

## 3. Sin huecos: adelantar frases

- En cuanto la primera frase de un texto tiene su audio, el motor genera por adelantado, en orden y una a la vez, el resto de las frases de ese texto y luego las del texto que le pidieron preparar.
- Generar es más rápido que hablar (en el teléfono, unos 0.04 s por letra contra unos 0.07 s por letra de voz), así que después de la primera frase no debería quedar silencio entre frases ni entre oraciones.
- Detener (saltar, pausar, salir) deja de adelantar: a lo más se termina la frase que ya se estaba generando.
- "Preparando la voz…" sigue igual: sale si la primera frase tarda más de medio segundo en sonar.

## 4. Cambiar la velocidad sin esperas

- Al cambiar la velocidad mientras suena una frase, el motor adelanta con la velocidad nueva las frases que faltan de ese texto (y el rezo vuelve a preparar la línea siguiente, como hoy).
- Al llegar a una frase: si ya está generada con la velocidad nueva, suena esa; si no, pero ya está generada con otra velocidad, suena esa (sin esperar) y la de la velocidad nueva queda pedida; si ninguna está lista, suena la que termine primero entre la nueva y la que se estaba generando con otra velocidad.
- Esto vale solo si la velocidad cambió con la voz en curso (sonando o en el silencio entre oraciones, sin que nadie la haya detenido), y hasta que se detenga (pausa, salto, salir). Con la voz detenida (en pausa, o en Configuración antes de "Escuchar") la velocidad nueva se respeta siempre, aunque haya audio ya generado con otra.
- El texto del diálogo pasa a "El cambio se oye en unos segundos." (decisión del usuario en la N6, opción A). Medido en el teléfono: si la velocidad nueva ya se usó en ese rosario, se oye al terminar la frase en curso (1.2 s y 7.8 s); la primera vez, de 10 a 22 s. El cambio al instante (estirar el audio con `PlaybackParams.setSpeed`) se validó como posible solo con las voces naturales y se descartó (opción B).

## 5. Misma voz siempre: semilla fija

- El generador pasa `extra: {'lang': 'es', 'seed': '42'}` (la semilla como texto, igual que en la prueba de la PC).
- Con la misma oración, voz y velocidad sale siempre el mismo audio, en todas las Ave Marías y en todas las sesiones.
- Si una palabra sale mal con una voz, sale mal siempre: se corrige cambiando la semilla (un número). Se revisa al oído en la N6.
- Las 30 muestras de "Escuchar" no cambian.

## 6. Pantalla encendida en todo el rezo

- La pantalla se mantiene encendida mientras haya un rosario en curso (la sesión no está en el inicio), con la voz encendida, en pausa o apagada. Al salir del rosario o terminarlo, vuelve a apagarse como siempre.
- Si la voz termina el rosario sola (dijo el último paso), la pantalla también vuelve a apagarse como siempre, aunque la sesión siga en el último paso hasta que la persona toque "Terminar Rosario": así no queda encendida toda la noche si el teléfono quedó a un lado. Si la persona vuelve a moverse de paso, se mantiene encendida otra vez.
- Lo maneja `RezoConVoz`, que ya escucha a la sesión. La voz ya no enciende ni suelta la pantalla.

## 7. Leyenda de las voces del teléfono

- Con las voces naturales descargadas, "Vienen instaladas en tu teléfono." dentro de "Ver voces del teléfono (N)" va alineada a la izquierda, como "Generadas por computadora.", y con un poco de aire abajo (hoy sale centrada y pegada a la línea).
- El lector de pantalla lee "Generadas por computadora." y "Vienen instaladas en tu teléfono." cada una en su lugar (hoy junta la segunda con el texto de la descarga).

## 8. Criterios de aceptación

1. Rosario con voz natural en Normal: la primera frase suena antes que hoy (meta: 6 s o menos tras el toque) y después no hay silencios de más de 1.5 s entre frases ni entre oraciones, fuera de las pausas de 1 s y 3 s.
2. Mis oraciones: el Acto de contrición empieza a sonar en 6 s o menos.
3. Cambiar la velocidad a media oración no deja silencios; la nueva velocidad se oye en la frase siguiente o en la que sigue.
4. La misma oración suena igual cada vez (misma voz y velocidad), también después de detener y volver a empezar.
5. Con un rosario en curso la pantalla no se apaga, con voz o sin ella; al salir, vuelve al tiempo normal.
6. La leyenda del teléfono sale alineada a la izquierda y el lector de pantalla la lee en su lugar.
7. `flutter analyze` sin problemas y `flutter test` completo en verde; los 93 pasos del tradicional no cambian.

## 9. Fuera de alcance

- Cargar el modelo antes de tocar la bocina (ocupa ~300 MB aunque no se use la voz). Se mide la espera de la N6 y, si hace falta, se propone en otra ronda.
- Revisar con reconocimiento de voz la pronunciación de todas las oraciones con las 10 voces.
