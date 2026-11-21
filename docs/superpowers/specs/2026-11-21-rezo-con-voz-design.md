# Etapa 6b: rezar con voz — Diseño

**Fecha:** 21 de noviembre de 2026 · **Rama:** `constructor-rosarios` · **Estado:** aprobado por el usuario en el chat, sección por sección. Falta su revisión del documento escrito.

Desarrolla la sección 7 del spec de 3b (`docs/superpowers/specs/2026-11-19-rediseno-constructor-design.md`), que dejó fijados estos puntos:
- un botón "Rezar con voz" en la pantalla de rezo;
- la app lee cada paso, avanza sola y repite las Ave Marías;
- botones para pausar, reanudar y cambiar la velocidad;
- solo con la pantalla encendida;
- voces del teléfono, sin enviar nada;
- elección de voz en Configuración;
- dependencias aprobadas por el usuario y con compuerta de compilación.

## 1. Decisiones del usuario

| # | Tema | Decisión |
|---|---|---|
| 1 | Cómo reza la voz | La oración completa, y tras una pausa corta pasa a la siguiente. La persona reza a la par o escucha. Funciona igual con las oraciones propias |
| 2 | Elegir la voz | En Configuración se listan las voces en español del teléfono, cada una con "Escuchar". Donde el teléfono indica el tipo, dice "Femenina" o "Masculina"; donde no, "Voz 1", "Voz 2"… |
| 3 | Dependencias | `flutter_tts` (hablar) y `wakelock_plus` (pantalla encendida). La primera tarea es la compuerta de compilación |
| 4 | Controles | Con la voz activa: "Pausar"/"Reanudar" como acción principal, "Velocidad" (Lenta, Normal, Rápida) y "Detener voz". "Paso anterior" y "Continuar" siguen: la voz salta a ese paso y sigue desde ahí. La velocidad se recuerda |
| 5 | Experiencia y Configuración | Las secciones 2 y 3 de este documento, aprobadas tal cual |

## 2. Rezar con voz

- **Empezar:** un botón con ícono de bocina en la barra del rezo, junto a la casita, con la etiqueta y el tooltip "Rezar con voz". La voz empieza en el paso donde está la persona.
- **Qué lee:**
  - **Pasos de oración:** solo el texto de la oración, sin el título. Las Ave Marías se rezan una por una, con las cuentas avanzando en la pantalla.
  - **Anuncio de un misterio:** el título en palabras y lo que se medita. Con "Los del día" o un grupo: "Primer misterio gozoso. La Encarnación del Hijo de Dios.". Con meditaciones: "Meditación uno. La profecía de Simeón.". Los ordinales van de "Primer" a "Quinto" y los números de "uno" a "veinte".
  - Las letanías se leen como están escritas: cada salto de línea es una pausa natural de la voz.
- **Ritmo:**
  - 1 segundo de silencio entre una oración y la siguiente.
  - 3 segundos de silencio después del anuncio de un misterio, para meditar.
  - Velocidad: Lenta, Normal (por omisión) o Rápida, es decir, 80 %, 100 % y 120 % de la velocidad normal del motor de voz del teléfono. Los silencios no cambian con la velocidad.
- **Al terminar:** después del último paso la voz calla y la pantalla se queda en ese paso. La persona toca "Terminar Rosario".
- **Interrupciones:**
  - Si la app deja de estar en primer plano (otra app, pantalla bloqueada o llamada), la voz se pausa y al volver se ve "Reanudar".
  - Al reanudar se repite el paso actual desde el principio.
  - Si se toca la casita o se sale del rosario, la voz se detiene.
- **Saltar:** "Paso anterior" y "Continuar" cortan lo que se está diciendo, mueven el paso y la voz sigue desde el nuevo paso. Si estaba en pausa, se mueve el paso y sigue en pausa.
- **Pantalla:** se mantiene encendida solo mientras la voz reza. En pausa, detenida o fuera del rezo, el teléfono se apaga como siempre.
- **Sin voz en español:** al tocar la bocina, si el teléfono no tiene ninguna voz en español, un aviso (`AlertDialog`) lo explica: "Tu teléfono no tiene una voz en español. Puedes instalarla en los ajustes del teléfono, en «Texto a voz»." con "Entendido". La voz no empieza.
- **Si el motor de voz falla mientras reza:** la voz se detiene y un aviso dice "La voz se detuvo. Toca la bocina para seguir.".

## 3. Configuración

- **Tarjeta nueva "Voz para rezar",** con el mismo acabado que las demás tarjetas de Configuración.
- **Primera opción:** "La del teléfono", marcada por omisión.
- **Voces:** debajo, las voces en español del teléfono, primero las de México (`es-MX`) y después las demás (`es-*`).
  - Nombre: "Femenina" o "Masculina" si el teléfono informa el tipo; si no, "Voz 1", "Voz 2"… en el orden de la lista. Si hay dos del mismo tipo, se numeran: "Femenina 2".
  - Cada voz tiene un botón "Escuchar" que dice "Dios te salve, María, llena eres de gracia." con esa voz y la velocidad guardada.
- **Guardado:** la voz elegida y la velocidad se guardan en las preferencias. "Restablecer configuración" las devuelve a "La del teléfono" y "Normal".
- **Si falta la voz:** si la voz guardada ya no existe en el teléfono, se usa la del teléfono sin fallar y la tarjeta marca "La del teléfono".

## 4. Arquitectura

Unidades pequeñas y probables por separado:

- **`lib/logic/lectura_voz.dart`:** lógica pura.
  - `String textoParaVoz(PasoRosario paso, TipoMisterio delDia)`: lo que se dice en cada paso.
  - `bool esAnuncio(PasoRosario paso)`: define el silencio de 3 segundos.
  - Los ordinales y números en palabras.
- **`lib/services/motor_voz.dart`:**
  - La interfaz `MotorVoz`: lista de voces disponibles (`VozDisponible`: identificador, idioma y tipo femenina, masculina o desconocida), elegir voz, fijar velocidad, `hablar(texto)` (termina cuando acaba de hablar o se detiene) y `detener()`.
  - La implementación real con `flutter_tts`.
- **`lib/services/pantalla_encendida.dart`:** la interfaz `PantallaEncendida` (`mantener()`, `soltar()`) y la implementación real con `wakelock_plus`.
- **Dependencias del teléfono:** `ServiciosDispositivo` gana `voz` y `pantalla`, con dobles en `test/support/servicios_falsos.dart`, igual que los servicios que ya tiene.
- **`lib/services/rezo_con_voz.dart`:** un `ChangeNotifier` `RezoConVoz`.
  - Estado: apagada, rezando o en pausa; y la velocidad.
  - Acciones: `empezar`, `pausar`, `reanudar`, `detener`, `irAnterior`, `irSiguiente`.
  - Usa `RosarioSession`, `MotorVoz`, `PantallaEncendida`, las preferencias y una función de espera que se inyecta (en pruebas, sin tiempo real).
  - Escucha el ciclo de vida de la app para pausar.
  - Cada vuelta del ciclo comprueba que no se haya pausado, detenido o movido el paso mientras esperaba.
- **Preferencias:** `PreferencesService` gana dos claves, `pref_voz` (identificador e idioma de la voz, o vacío) y `pref_voz_velocidad` (`lenta`, `normal` o `rapida`), incluidas en `resetToDefaults`.
- **Pantallas:**
  - `rezo_screen.dart` y `paso_oracion_layout.dart`: la bocina y los controles.
  - `configuracion_screen.dart`: la tarjeta "Voz para rezar".
  - Se diseñan con Frontend Design y las reglas del proyecto: 48 dp, `EtiquetaBoton`, una sola acción principal, colores solo de `lib/theme/` y espacios duros con la secuencia de escape de Dart (barra invertida seguida de u00A0).
- **El Rosario tradicional sigue dando exactamente 93 pasos:** la voz no cambia el motor.

## 5. Pruebas

- **Lógica de lectura:** el texto de cada tipo de paso, los ordinales, los números hasta veinte y los anuncios de los tres rosarios incluidos.
- **Controlador, con voz, pantalla y espera falsas:**
  - el orden de lo leído en un rosario corto;
  - los silencios (1 y 3 s);
  - saltar adelante y atrás;
  - pausar, reanudar (repite el paso) y detener;
  - pausar al salir de la app;
  - la pantalla encendida solo al rezar;
  - el fin del rosario;
  - el aviso sin voz en español;
  - el fallo del motor.
- **Pantallas:** la bocina, los controles (con el doble toque) y la tarjeta de Configuración ("Escuchar", elegir y restablecer).
- **Recorridos:** el rezo con voz activa y Configuración con voces falsas pasan la auditoría de contraste y la matriz responsiva.
- **Teléfono:** instalar con `adb install -r` y rezar un rosario completo con voz. Probar las voces que tenga el teléfono, pausar, saltar y salir de la app. Con autorización del usuario, como en la C12 de 3c.

## 6. Orden de trabajo

1. **V0, compuerta:** agregar `flutter_tts` y `wakelock_plus` (versiones estables actuales compatibles con Flutter 3.47.9), `flutter pub get`, `flutter build apk --release` y las pruebas de configuración de Android e iOS (`test/plataforma/`). Ajustar `minSdk` o la configuración de iOS solo si un paquete lo exige. Si algo falla, detenerse y presentar opciones al usuario.
2. **V1:** lógica de lectura.
3. **V2:** `MotorVoz`, `PantallaEncendida`, preferencias y `RezoConVoz`.
4. **V3:** la bocina y los controles en el rezo.
5. **V4:** la tarjeta "Voz para rezar" en Configuración.
6. **V5:** auditorías, recorridos y revisión final de la etapa.
7. **V6:** revisión en el teléfono con el usuario.

Después siguen la Task 19 (privacidad y tiendas, que debe decir que la voz se genera en el teléfono), la Task 20 (cierre de la rama) y la Task 21 (iPhone, con Mac).

## 7. Criterios de aceptación

1. La bocina empieza a rezar con voz desde el paso actual; la voz lee el texto de cada oración, el anuncio en palabras y repite las Ave Marías, y avanza sola con 1 s de silencio, o 3 s tras un anuncio.
2. "Pausar", "Reanudar" (repite el paso), "Velocidad" (Lenta, Normal, Rápida, recordada) y "Detener voz" funcionan. "Paso anterior" y "Continuar" mueven la voz.
3. La voz se pausa al salir de la app y se detiene al salir del rosario; la pantalla queda encendida solo mientras reza.
4. Sin voz en español aparece el aviso y la voz no empieza.
5. En Configuración se elige la voz entre las del teléfono, con "Escuchar". "Restablecer configuración" vuelve a "La del teléfono" y "Normal", y una voz guardada que desaparece no rompe nada.
6. El tradicional sigue dando 93 pasos, `flutter analyze` está limpio y todas las pruebas pasan, incluidas la auditoría y la matriz.
7. El usuario reza un rosario completo con voz en su teléfono.

## 8. Fuera de alcance

- Rezar con voz con el teléfono bloqueado o la app en segundo plano.
- Decir el título de cada oración.
- La guía en dos partes (la voz dice la primera mitad y la persona responde).
- Voces descargadas de internet o generadas fuera del teléfono.
- Cambiar textos de las oraciones.
