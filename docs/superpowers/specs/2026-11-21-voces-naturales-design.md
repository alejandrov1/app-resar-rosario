# Etapa 6b, segunda ronda: ajustes a la voz y voces naturales — Diseño

**Fecha:** 21 de noviembre de 2026 · **Rama:** `constructor-rosarios` · **Estado:** aprobado por el usuario en el chat, sección por sección. Falta su revisión del documento escrito.

Continúa el spec de la etapa 6b (`docs/superpowers/specs/2026-11-21-rezo-con-voz-design.md`). El usuario probó la voz en su teléfono (V6) y pidió:
- que "Lenta" se note más lenta que "Normal";
- cambiar la velocidad sin que la oración vuelva a empezar;
- elegir la velocidad también en Configuración;
- poder detener "Escuchar";
- escuchar las oraciones desde Mis oraciones;
- el mismo tamaño de letra en "Velocidad" y "Detener voz";
- voces que suenen naturales, de hombre y de mujer, sin problemas de derechos.

## 1. Cómo se eligieron las voces naturales

| Opción | Resultado |
|---|---|
| Piper (5 voces de México y España) | Descartada por el usuario: "muy pausado entre palabras". Además necesita eSpeak NG (GPLv3), que obligaría a publicar la app como GPL |
| Grabar las oraciones con voces humanas | Descartada: "quiero que todas las oraciones sean homogeneas en cuanto a la voz". Las oraciones que cada persona escribe o edita no se pueden grabar |
| Entrenar un modelo con voces propias | No vale la pena: pide 30 minutos o más de grabación por persona y una tarjeta de video, y el resultado suena como Piper |
| **Supertonic 3** (Supertone), versión int8 de sherpa-onnx | **Elegida.** Al usuario le gustaron las 10 voces. No usa eSpeak. Corre en el teléfono y lee cualquier texto |

**Medido en el teléfono del usuario** (Infinix X6871, MediaTek MT6896, 8 núcleos), con el Ave María completa (18.3 s de voz), la API de C de sherpa-onnx 2.0.2 y 4 hilos:

| Calidad (pasos) | Tiempo de generación |
|---|---|
| 8 | 9.9 s |
| 5 | 6.9 s |
| 4 | 5.9 s |

- Con 8 hilos tardó 19.0 s y con 2 hilos 14.0 s. La carga del modelo tardó 1.3 s.
- El usuario oyó las calidades 8, 5 y 4 y eligió la **calidad 8**.

## 2. Decisiones del usuario

| # | Tema | Decisión |
|---|---|---|
| 1 | Motor de voces naturales | Supertonic 3 int8 con sherpa-onnx, calidad 8, 4 hilos |
| 2 | Cómo llega el modelo | Se descarga desde la app, una sola vez. La voz del teléfono queda como respaldo |
| 3 | Cuántas voces | Las 10, en su propia sección "Voces naturales": "Mujer 1" a "Mujer 5" y "Hombre 1" a "Hombre 5". Las voces del teléfono van en otra sección |
| 4 | Al terminar la descarga | Se elige sola "Mujer 1" y un aviso lo dice |
| 5 | De dónde se descarga | De una Release del repositorio del usuario, con los 7 archivos sin comprimir, comprobados con SHA-256. Subirla requiere su autorización |
| 6 | Dónde se ofrece la descarga | En la tarjeta "Voz para rezar" y en un aviso de una sola vez al tocar la bocina por primera vez |
| 7 | "Escuchar" en Mis oraciones | Un botón arriba del texto, en la pantalla de la oración |
| 8 | Velocidades | Lenta 0.7, Normal 1.0, Rápida 1.2, en los dos motores |
| 9 | Arquitectura | Un segundo motor de voz detrás de la interfaz `MotorVoz` (sección 6) |
| 10 | Dependencias nuevas | `sherpa_onnx`, `audioplayers` y `crypto`, con compuerta (sección 8, N0) |
| 11 | Aviso de voz generada | Discreto: letra chica y tenue al final de la sección de voces naturales |
| 12 | Diseño | Secciones 1 a 5 aprobadas en el chat |

## 3. Parte 1: ajustes a la voz

1. **Lenta más lenta:** `VelocidadVoz.lenta` pasa de 0.8 a 0.7. Normal sigue en 1.0 y Rápida en 1.2. En el motor natural es el parámetro `speed` de Supertonic (0.7 alarga el Ave María de 18.3 s a 26.1 s).
2. **Cambiar la velocidad sin reiniciar:**
   - `RezoConVoz.cambiarVelocidad` guarda la velocidad y la fija en el motor, pero ya no corta ni repite el paso.
   - La frase que suena termina a la velocidad anterior. La nueva velocidad se oye desde la siguiente frase (cada renglón del texto es una frase).
   - El diálogo "Velocidad de la voz" agrega la línea: "El cambio se oye desde la siguiente frase."
   - Si la siguiente frase ya estaba preparada con la voz natural, se vuelve a preparar con la nueva velocidad.
3. **Velocidad en Configuración:** debajo de las voces, en la tarjeta "Voz para rezar", el título "Velocidad" y un `SegmentedButton` con "Lenta", "Normal" y "Rápida". Usa la misma preferencia `pref_voz_velocidad` que el rezo. "Escuchar" suena a esa velocidad.
4. **"Escuchar" se puede detener:**
   - Al tocar "Escuchar", el botón cambia a "Detener".
   - Mientras se genera la voz, gira un indicador en lugar del ícono. Mientras suena, se ve el ícono de detener.
   - Tocar "Detener" calla la voz. Tocar "Escuchar" en otra voz calla la anterior y suena la nueva.
   - Al terminar, el botón vuelve a "Escuchar".
   - El lector de pantalla dice "Escuchar Mujer 1" o "Detener Mujer 1".
5. **Escuchar en Mis oraciones:**
   - En `OracionDetalleScreen`, un botón "Escuchar" con ícono de bocina arriba del texto. Se comporta como el del punto 4.
   - Lee la oración completa con la voz y la velocidad guardadas, frase por frase con `fragmentosParaVoz`: cada renglón es una frase y "solo/a" se dice "solo o sola".
   - Calla al salir de la pantalla y cuando la app deja de verse.
   - Sin ninguna voz en español, muestra el aviso `avisoSinVozEnEspanol` con "Entendido".
6. **El mismo tamaño de letra en el rezo:** en `_TiraVoz`, el botón de velocidad dice solo "Lenta", "Normal" o "Rápida", junto al ícono `Icons.speed`. El lector de pantalla dice "Velocidad: Normal". Así cabe junto a "Detener voz" sin reducirse.

## 4. Parte 2: voces naturales

### 4.1 El modelo y su licencia

- Modelo: `sherpa-onnx-supertonic-3-tts-int8-2026-05-11`, 7 archivos, 145 295 768 bytes en total. El idioma se pide con `{"lang": "es"}`.

| Archivo | Bytes | SHA-256 |
|---|---|---|
| `duration_predictor.int8.onnx` | 3700147 | `c3eb91414d5ff8a7a239b7fe9e34e7e2bf8a8140d8375ffb14718b1c639325db` |
| `text_encoder.int8.onnx` | 36416150 | `c7befd5ea8c3119769e8a6c1486c4edc6a3bc8365c67621c881bbb774b9902ff` |
| `vector_estimator.int8.onnx` | 78400833 | `20cd86fa5c6effedfda0e7cffe5b0569ca401c440a0c3a1d72bf39286c0db3fd` |
| `vocoder.int8.onnx` | 25991073 | `e923d60f53f95eb1ce235f1dc33ec56d9c057823c96fa6f8acf98f32b0da6152` |
| `tts.json` | 8253 | `42078d3aef1cd43ab43021f3c54f47d2d75ceb4e75f627f118890128b06a0d09` |
| `unicode_indexer.bin` | 262144 | `8402ca48e5189a8950138580b0fff64db6f072f24ac07cd54ba8b2fbb9883b30` |
| `voice.bin` | 517168 | `67d5209b0ee8ce6c74105ffbe12fe6a7628aea3b4ba2fcb308a4a67938a93ce8` |

- Voces: los identificadores 0 a 4 del modelo son de mujer (tono medido de 159 a 195 Hz) y los 5 a 9 son de hombre (de 86 a 126 Hz). En la app: Mujer 1 = 0 … Mujer 5 = 4; Hombre 1 = 5 … Hombre 5 = 9.
- Licencia del modelo: OpenRAIL-M (BigScience Open RAIL-M). Pide decir de forma clara que la voz es generada por computadora y prohíbe imitar a una persona sin su permiso. La app:
  - dice "Generadas por computadora." en la sección de voces naturales y en el bloque de descarga;
  - registra el texto de la licencia en la página de licencias de Flutter con `LicenseRegistry.addLicense`;
  - incluye el archivo `LICENSE` de OpenRAIL-M en la Release.

### 4.2 La descarga

- **Origen:** la Release `voces-supertonic-3` del repositorio `alejandrov1/app-resar-rosario`, con los 7 archivos sueltos, sin comprimir, más el `LICENSE`. La dirección base es `https://github.com/alejandrov1/app-resar-rosario/releases/download/voces-supertonic-3/`. La lista de archivos con su tamaño y huella va escrita en el código (sección 6).
- **Pruebas en desarrollo:** la dirección base se puede cambiar con `--dart-define=VOCES_URL=...` para usar un servidor en la PC. Solo la versión de depuración permite HTTP sin cifrar hacia ese servidor (`android:usesCleartextTraffic` en `android/app/src/debug/AndroidManifest.xml`). Las versiones de publicación ignoran `VOCES_URL` y siempre usan GitHub.
- **Antes de descargar:** el bloque "Voces naturales" de la tarjeta "Voz para rezar" dice: "Voces que suenan más naturales. Se descargan una sola vez: 145 MB. Generadas por computadora." Debajo va el botón "Descargar voces naturales".
- **Confirmación:** un `AlertDialog(scrollable: true)` con el título "Descargar voces naturales" y el texto "Se descargarán 145 MB. Mejor con Wi-Fi, para no gastar tus datos. Después funcionan sin internet.", y los botones "Cancelar" y "Descargar".
- **Durante:** una barra de progreso, el texto "Descargando: <MB listos> de 145 MB" (por ejemplo, "Descargando: 54 de 145 MB", en megabytes enteros) y el botón "Cancelar descarga".
  - La descarga sigue aunque la persona salga de Configuración, mientras la app esté abierta.
  - Si la app se cierra, los archivos ya comprobados se conservan. La próxima vez solo se baja lo que falta, y el archivo que quedó a medias vuelve a empezar.
- **Comprobación:** cada archivo se guarda primero como `<nombre>.parte`, se comprueba su tamaño y su SHA-256, y solo entonces se renombra. Si no coincide, se borra y se muestra "La descarga llegó dañada. Vuelve a intentarlo."
- **Al terminar:** se elige "Mujer 1" y un `SnackBar(persist: false)` dice "Listo. Ahora reza con la voz Mujer 1. Toca otra voz para cambiarla."
- **Errores,** cada uno con el botón "Reintentar":
  - sin conexión: "No hay conexión a internet. Vuelve a intentarlo cuando tengas conexión.";
  - sin espacio: "No hay espacio suficiente en el teléfono. Se necesitan 145 MB.";
  - cualquier otro: "No se pudo descargar. Vuelve a intentarlo más tarde."
- **Borrar:** "Borrar voces naturales", al final de la sección, pide confirmar con "Se liberarán 145 MB. Podrás descargarlas otra vez." y los botones "Cancelar" y "Borrar". Si la voz elegida era natural, pasa a "La del teléfono".
- **Dónde se guardan:** en `getApplicationSupportDirectory()/voces/supertonic-3-int8/`, la carpeta privada de la app y no la caché, para que el teléfono no la borre solo. Se borra al desinstalar la app.
- **Privacidad:** la app solo se conecta a internet para esta descarga, y solo cuando la persona toca "Descargar". No envía datos de la persona. La versión de publicación ya trae el permiso `INTERNET`, que agrega una librería, así que no hay permisos nuevos. La Task 19 lo dirá en la política de privacidad.

### 4.3 El motor natural

- **`MotorVozNatural` implementa `MotorVoz`:**
  - `vocesEnEspanol()`: las 10 voces si el modelo está completo; si no, ninguna.
  - `usarVoz`, `fijarVelocidad`, `hablar(texto)` y `detener()`.
  - `preparar(texto)`, nuevo: genera la voz sin decirla. `MotorVozDelTelefono` lo implementa sin hacer nada.
- **Hilo aparte:** la generación corre en un `Isolate` propio que tiene el modelo cargado, para que la pantalla nunca se congele.
  - El modelo se carga la primera vez que se usa (1.3 s en el teléfono del usuario).
  - Usa 4 hilos y calidad 8.
  - Se suelta al salir del rezo, de Configuración o de la pantalla de una oración, porque ocupa unos 300 MB de memoria mientras está cargado.
- **Caché en memoria:** lo generado se guarda por texto, voz y velocidad mientras el motor está cargado. El tope es de 40 MB, unos 7 minutos de voz a 44.1 kHz y 16 bits; al llenarse se borra lo usado hace más tiempo. El Ave María se genera una vez y las siguientes suenan al instante.
- **Reproducir:** con `audioplayers`, desde los bytes WAV generados. Al terminar da `ResultadoVoz.termino`; si se detiene, `detenida`; si falla, `fallo`.
- **Vigilantes:**
  - para generar, 30 s más 150 ms por letra;
  - para sonar, la duración del audio más 5 s.
  - Si alguno se vence, la frase da `fallo`.
- **Preparar lo que sigue:** mientras suena una frase, `RezoConVoz` pide `preparar` de la siguiente, aunque sea del paso que viene. Así entre oraciones solo queda el silencio de siempre (1 s, o 3 s tras un anuncio).

### 4.4 Selector y preferencias

- **`MotorVozElegido` implementa `MotorVoz`** y junta los dos motores:
  - Ofrece primero las voces naturales, si el modelo está completo, y después las del teléfono.
  - Cada llamada va al motor de la voz elegida.
  - `detener()` calla los dos.
- **`VozDisponible`** gana el campo `natural`: verdadero en las 10 voces de Supertonic. Su `nombre` es `natural-mujer-1` … `natural-hombre-5` y su idioma `es`.
- **`pref_voz`** mantiene su formato `nombre|idioma`, por ejemplo `natural-mujer-1|es`.
- **Una voz guardada que ya no está**, porque se borraron las voces naturales o falta un archivo, se cambia por la del teléfono sin fallar. Es la misma regla de hoy.
- **Nombres en pantalla:** "Mujer 1" a "Mujer 5" y "Hombre 1" a "Hombre 5". Las voces del teléfono siguen con "Femenina", "Masculina" o "Voz 1", "Voz 2"…
- **Preferencia nueva:** `pref_aviso_voces_naturales`, verdadera cuando ya se mostró el aviso de la bocina.

## 5. Pantallas

Se construyen con Frontend Design y las reglas del proyecto: toques de 48 dp, `EtiquetaBoton`, `AlertDialog(scrollable: true)`, `SnackBar(persist: false)`, `mounted` después de cada `await`, banderas contra el doble toque, colores solo de `lib/theme/`, listas con `paddingOf(context).bottom` y `margenLateral`.

### 5.1 Configuración, tarjeta "Voz para rezar"

```
Voz para rezar
  VOCES NATURALES
  (•) Mujer 1                  [Escuchar]
  ( ) Mujer 2 … Hombre 5       [Escuchar]
  Generadas por computadora.             <- letra chica y tenue
  Borrar voces naturales
  > Ver voces del teléfono (6)
  VELOCIDAD
  [ Lenta | Normal | Rápida ]
```

- **Con las voces naturales descargadas:** las voces del teléfono ("La del teléfono" y las demás) quedan plegadas en "Ver voces del teléfono (N)", donde N cuenta "La del teléfono" y cada voz. Si la voz elegida es del teléfono, la sección se muestra abierta.
- **Sin descargar:** arriba va el bloque de descarga (sección 4.2) y las voces del teléfono se ven abiertas, como hoy.
- **Mientras descarga:** el bloque muestra el progreso. Las voces del teléfono siguen disponibles.
- "Escuchar" dice `muestraDeVoz` ("Dios te salve, María, llena eres de gracia.").

### 5.2 Rezo

- **Aviso de una sola vez:** al tocar la bocina, si `pref_aviso_voces_naturales` es falsa y las voces naturales no están descargadas ni descargándose, aparece un `AlertDialog(scrollable: true)`:
  - título "Voces más naturales";
  - texto "Hay voces más naturales para rezar. Puedes descargarlas en Configuración (145 MB, mejor con Wi-Fi).";
  - botones "Ir a Configuración" y "Rezar ahora" (`FilledButton`, la acción principal).
  - Al cerrarlo de cualquier forma, la preferencia pasa a verdadera.
  - "Rezar ahora" empieza la voz con la del teléfono.
  - "Ir a Configuración" abre Configuración encima del rezo. Al volver, la persona sigue en el mismo paso, sin voz.
- **"Preparando la voz…":** una línea con un indicador chico arriba de los botones "Velocidad" y "Detener voz".
  - Aparece cuando una frase lleva más de medio segundo esperando su voz, y se quita al empezar a sonar.
  - El lector de pantalla la anuncia (`Semantics(liveRegion: true)`).
  - "Pausar", "Paso anterior", "Continuar" y los demás controles siguen funcionando.
- El botón de velocidad dice "Lenta", "Normal" o "Rápida" (sección 3, punto 6).

### 5.3 Mis oraciones, pantalla de una oración

- El botón "Escuchar" va arriba del texto, antes de las letanías o del texto normal. Usa el mismo comportamiento de la sección 3, punto 4.
- Los botones de abajo ("Compartir", "Copiar", "Editar" o "Crear mi versión", "Eliminar") no cambian.

## 6. Arquitectura

Unidades pequeñas, cada una con un propósito y probable por separado:

- **`lib/models/voz.dart`:** `VelocidadVoz.lenta` en 0.7. `VozDisponible` gana `natural` (falso por omisión).
- **`lib/logic/voces_naturales.dart`** (nuevo, lógica pura):
  - las 10 voces (`VozDisponible` con su número en el modelo) y sus nombres en pantalla;
  - la lista de archivos del modelo (nombre, tamaño, SHA-256);
  - `URL` base, con el `--dart-define` de desarrollo.
- **`lib/services/descarga_voces.dart`** (nuevo): `DescargaVoces`, un `ChangeNotifier` que vive mientras la app está abierta.
  - Estado: no descargadas, descargando (bytes listos de 145 295 768), listas o error (sin conexión, sin espacio, dañada u otro).
  - Acciones: `descargar`, `cancelar`, `borrar` y `revisar` (comprueba que estén los 7 archivos con su tamaño).
  - El cliente HTTP y la carpeta se inyectan, para probar sin red.
- **`lib/services/generador_voz.dart`** (nuevo): la interfaz `GeneradorVoz` (`cargar`, `generar(texto, voz, velocidad)` que da bytes WAV, `soltar`) y la implementación real con `sherpa_onnx` en un `Isolate`. En las pruebas, un doble.
- **`lib/services/motor_voz_natural.dart`** (nuevo): `MotorVozNatural` (generador, caché, `audioplayers` y vigilantes) y `CacheVoz` (tope de 40 MB, borra lo usado hace más tiempo).
- **`lib/services/motor_voz.dart`:** `MotorVoz` gana `preparar(texto)`. Se agrega `MotorVozElegido`.
- **`lib/services/escuchar_en_voz.dart`** (nuevo): `EscucharEnVoz`, un `ChangeNotifier` con estado callada, preparando o hablando, y `escuchar(texto)` y `detener()`. Usa un turno, como `RezoConVoz`, para que una lectura vieja no toque el estado. Lo usan Configuración y Mis oraciones.
- **`lib/services/rezo_con_voz.dart`:**
  - `cambiarVelocidad` sin reiniciar;
  - `preparar` de la siguiente frase;
  - `preparandoVoz`, verdadero cuando una frase lleva más de medio segundo esperando.
- **`lib/services/servicios_dispositivo.dart`:** `voz` pasa a ser el `MotorVozElegido`. Se agrega `descargaVoces`. Los dobles van en `test/support/servicios_falsos.dart`.
- **`lib/services/preferences_service.dart`:** la clave `pref_aviso_voces_naturales`.
- **Pantallas:** `configuracion_screen.dart` (`_TarjetaVoz`), `paso_oracion_layout.dart` (`_TiraVoz` y la línea "Preparando la voz…"), `rezo_screen.dart` (el aviso de una sola vez y el diálogo de velocidad) y `mis_oraciones_screen.dart` (`OracionDetalleScreen`).
- **Licencia:** `LicenseRegistry.addLicense` con el texto de OpenRAIL-M, en un archivo de `assets/` o en una constante.
- **Sin cambios:** el Rosario tradicional sigue dando exactamente 93 pasos y no se tocan los archivos de prueba protegidos.

## 7. Fallas

1. **Faltan archivos o están incompletos al cargar:** `revisar` lo detecta. Las voces naturales desaparecen de la lista, vuelve el bloque de descarga y la voz guardada pasa a la del teléfono.
2. **El modelo no arranca** (falta de memoria o un teléfono incompatible): ese rezo, o ese "Escuchar", sigue con "La del teléfono" y un `SnackBar` dice "La voz natural no pudo arrancar. Se usa la voz del teléfono." La preferencia no cambia.
3. **Falla a media frase:** el aviso de hoy, "La voz se detuvo. Toca la bocina para seguir."
4. **Teléfono lento:** si genera más despacio de lo que habla, entre oraciones aparece "Preparando la voz…". No se cambia de voz por su cuenta.
5. **Vigilantes vencidos:** la frase da `fallo` y se aplica el punto 3.

## 8. Orden de trabajo

**Parte 1 (sin dependencias nuevas):**
1. **A1:** velocidades (Lenta 0.7, cambiar sin reiniciar, la línea del diálogo, la etiqueta corta en el rezo).
2. **A2:** `EscucharEnVoz` y Configuración (velocidad, "Escuchar"/"Detener").
3. **A3:** "Escuchar" en Mis oraciones.

**Parte 2:**
4. **N0, compuerta:**
   - Agregar `sherpa_onnx`, `audioplayers` y `crypto` (versiones estables actuales compatibles con Flutter 3.47.9).
   - `flutter pub get`, `flutter build apk --release` y las pruebas de `test/plataforma/`.
   - Medir el peso del APK.
   - Con autorización del usuario: en su teléfono, generar un Ave María desde la app con Supertonic y confirmar que la pantalla no se congela.
   - Si algo falla, detenerse y presentar opciones.
5. **N1:** `voces_naturales.dart` y `DescargaVoces`.
6. **N2:** `GeneradorVoz`, `MotorVozNatural`, `CacheVoz`, `MotorVozElegido` y preferencias.
7. **N3:** `RezoConVoz` prepara lo siguiente, "Preparando la voz…" y el aviso de una sola vez.
8. **N4:** Configuración: bloque de descarga, voces naturales, voces del teléfono plegadas, "Borrar" y la licencia.
9. **N5:** auditoría, matriz y revisión final.
10. **N6:** con autorización del usuario, crear la Release `voces-supertonic-3` con los 7 archivos y el `LICENSE`. Después instalar con `adb install -r` y probar con el usuario.

Después: `docs/verificacion-voz.md`, `graphify update .`, actualizar el traspaso y la memoria. Luego siguen la Task 19, la Task 20 y la Task 21 (iPhone: `sherpa_onnx` también funciona en iOS y la descarga es la misma).

## 9. Pruebas

- **Lógica pura:** la lista de voces y sus nombres, los archivos del modelo y la `URL` base.
- **`DescargaVoces`,** con un cliente HTTP falso y una carpeta temporal:
  - descarga completa, progreso y elección de Mujer 1;
  - huella que no coincide;
  - seguir donde se quedó;
  - cancelar;
  - sin conexión, sin espacio y otro error;
  - borrar;
  - `revisar` con archivos faltantes o de otro tamaño.
- **`CacheVoz`:** el tope y el borrado de lo usado hace más tiempo.
- **`MotorVozNatural`,** con generador y reproductor falsos: decir, detener, preparar, la caché, los vigilantes, el fallo al arrancar y soltar el modelo.
- **`MotorVozElegido`:** el orden de las voces, a qué motor va cada llamada y una voz guardada que ya no está.
- **`RezoConVoz`:** cambiar la velocidad sin reiniciar, preparar la frase siguiente (también la del paso que viene), `preparandoVoz` y el arranque fallido que pasa a la voz del teléfono.
- **`EscucharEnVoz`:** los estados, detener y una lectura vieja que no toca el estado.
- **Pantallas:**
  - la tarjeta "Voz para rezar": bloque de descarga y sus estados, voces naturales, plegado, velocidad, "Escuchar"/"Detener" y "Borrar";
  - la pantalla de una oración: "Escuchar", "Detener" y el aviso sin voz en español;
  - el rezo: "Preparando la voz…", el aviso de una sola vez y el mismo tamaño de letra en "Velocidad" y "Detener voz".
- **Recorridos:** Configuración con voces naturales y el rezo con "Preparando la voz…" pasan la auditoría de contraste y la matriz responsiva.
- **Las 909 pruebas actuales siguen en verde.** `flutter analyze` limpio.
- **Teléfono,** con autorización del usuario:
  - la descarga, elegir voz, "Escuchar"/"Detener" y la velocidad en Configuración;
  - "Escuchar" en Mis oraciones, incluidas las letanías;
  - un rosario completo con voz natural, con letanías, bloqueo de pantalla, cambio de velocidad y saltos de paso;
  - la temperatura y la espera entre oraciones durante todo el rosario.

## 10. Criterios de aceptación

1. "Lenta" se oye claramente más lenta que "Normal". Cambiar la velocidad no reinicia la oración: se oye desde la siguiente frase.
2. La velocidad se elige en el rezo y en Configuración, y es la misma en los dos lugares.
3. "Escuchar" se puede detener, en Configuración y en Mis oraciones. En Mis oraciones lee la oración completa.
4. En el rezo, "Velocidad" y "Detener voz" tienen el mismo tamaño de letra.
5. Las voces naturales se descargan desde Configuración, se comprueban con SHA-256, se pueden cancelar, reintentar y borrar. Al terminar queda elegida "Mujer 1".
6. Con una voz natural, el rezo completo suena sin congelar la pantalla, y entre oraciones solo queda el silencio de siempre, salvo la primera frase o después de saltar de paso.
7. Si faltan archivos o el modelo no arranca, la app sigue con la voz del teléfono sin cerrarse.
8. La app dice "Generadas por computadora." y la licencia OpenRAIL-M aparece en la página de licencias.
9. El tradicional sigue dando 93 pasos, `flutter analyze` está limpio y todas las pruebas pasan.
10. El usuario lo prueba en su teléfono y lo aprueba.

## 11. Fuera de alcance

- Voces propias (Voice Builder de Supertone) o grabadas.
- Elegir la calidad o el número de hilos en la app.
- Guardar en disco la voz generada para otros días.
- Rezar con voz con el teléfono bloqueado o la app en segundo plano.
- Resaltar en pantalla la palabra que se está diciendo.
- iPhone (Task 21).

## 12. Decisiones que tomé sin preguntar (para revisar)

| Decisión | Si fue un error, cuesta |
|---|---|
| "Restablecer configuración" deja la velocidad en Normal y la voz en "Mujer 1" si las voces naturales están descargadas; si no, en "La del teléfono". No borra las voces descargadas | Cambiar una línea |
| "Restablecer configuración" no vuelve a mostrar el aviso de la bocina | Cambiar una línea |
| La caché vive en memoria mientras el motor está cargado (tope de 40 MB) y no se guarda en disco | Si se quiere guardar en disco: una tarea más y espacio en el teléfono |
| El modelo se suelta al salir del rezo, de Configuración o de una oración, aunque se vuelva a cargar después (1.3 s) | Ajustar cuándo se suelta |
| El archivo a medias vuelve a empezar, en lugar de seguir desde el byte donde quedó | Seguir desde el byte: más código. El archivo más grande es de 78 MB |
| "Preparando la voz…" aparece después de medio segundo de espera | Cambiar un número |
| La línea "Generadas por computadora." también va en el bloque de descarga | Quitar la frase |
| "Escuchar" en Mis oraciones calla cuando la app deja de verse, en lugar de quedar en pausa | Agregar pausa y reanudar |
