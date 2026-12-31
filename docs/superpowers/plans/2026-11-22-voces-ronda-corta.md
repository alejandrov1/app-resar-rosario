# Plan: ronda corta de la voz (muestras al instante, Rápida 1.25, leyenda del teléfono)

Spec (manda): `docs/superpowers/specs/2026-11-22-voces-ronda-corta-design.md`. Siguen valiendo las secciones "Global Constraints", "Reglas aprendidas" y "Ajustes respecto al spec" de `docs/superpowers/plans/2026-11-21-voces-naturales.md`, salvo la velocidad Rápida, que ahora es 1.25.

Una sola tarea (M1). Los 30 MP3 ya están generados en `assets/voces/muestras/` (sin commit): no se vuelven a generar.

## Task M1: Muestras grabadas, Rápida 1.25 y leyenda del teléfono

**Files:**
- Modify: `pubspec.yaml` (asset `assets/voces/muestras/`)
- Add: `assets/voces/muestras/*.mp3` (30, ya están en el árbol)
- Modify: `lib/models/voz.dart` (`VelocidadVoz.rapida` 1.25)
- Create: `lib/services/muestras_voz.dart`
- Modify: `lib/services/reproductor_voz.dart` (tipo de audio)
- Modify: `lib/services/motor_voz_natural.dart` (atajo de la muestra)
- Modify: `lib/services/servicios_dispositivo.dart` (muestras reales)
- Modify: `lib/widgets/tarjeta_voz.dart` (leyenda)
- Modify: `test/support/voz_natural_falsa.dart` (dobles)
- Test: `test/logic/voces_telefono_test.dart`, `test/services/motor_voz_natural_test.dart`, `test/services/muestras_voz_test.dart` (nuevo), `test/screens/configuracion_screen_test.dart`

**Interfaces:**
- `abstract interface class MuestrasVoz { Future<Uint8List?> leer(VozDisponible voz, VelocidadVoz velocidad); }` en `lib/services/muestras_voz.dart`, con `class MuestrasDeLaApp implements MuestrasVoz` que lee `assets/voces/muestras/natural-<voz>-<velocidad>.mp3` con `rootBundle.load` (`<voz>` = el nombre de la voz sin el prefijo `natural-`; `<velocidad>` = `VelocidadVoz.name`) y devuelve `null` si la voz no es natural o si el archivo no existe. Una función pura `String rutaDeMuestra(VozDisponible voz, VelocidadVoz velocidad)` para probar las 30 rutas.
- `Duration duracionDeMp3(Uint8List mp3)`: CBR de 48 kbps → `bytes * 8 / 48000` segundos (sirve para el vigilante de "terminó de sonar").
- `ReproductorVoz.tocar(Uint8List audio, {String tipo = 'audio/wav', void Function()? alEmpezar})`; `ReproductorAudioplayers` pasa `mimeType: tipo` a `BytesSource`. `ReproductorVozFalso` guarda el tipo de cada audio tocado.
- `MotorVozNatural` gana `MuestrasVoz? muestras` (opcional; sin él, no hay atajo) y guarda la voz elegida (`VozDisponible`) y la `VelocidadVoz` (no solo el número y el factor).

- [ ] **Step 1: Rápida 1.25**
`VelocidadVoz.rapida('Rápida', 1.25)`. Ajustar solo las aserciones que esperaban 1.2: `test/logic/voces_telefono_test.dart:71` (`[0.7, 1.0, 1.25]`) y `test/services/motor_voz_natural_test.dart:102` (`1.25`). Buscar otras con `grep -rn "1\.2\b" lib test`.

- [ ] **Step 2: Pruebas que fallan**
- `muestras_voz_test.dart`: las 30 rutas de `rutaDeMuestra` (de `natural-mujer-1-lenta.mp3` a `natural-hombre-5-rapida.mp3`) y que cada una existe en disco y está declarada (leer `pubspec.yaml`); una voz del teléfono no tiene muestra; `duracionDeMp3` de 48000 bytes es 8 s.
- `motor_voz_natural_test.dart`: con un doble de `MuestrasVoz`, `hablar(muestraDeVoz)` con Mujer 2 en Lenta toca la muestra de esa voz y esa velocidad con tipo `audio/mpeg`, sin cargar el modelo ni generar (`generador.cargas == 0`, `generador.generados` vacío); `detener()` mientras suena la calla (`detenida`); si el doble devuelve `null`, se genera como siempre; otro texto se genera como siempre; `preparar(muestraDeVoz)` no genera nada.
- `configuracion_screen_test.dart`: "Vienen instaladas en tu teléfono." sale al final de las voces del teléfono sin voces naturales y, con ellas, al abrir "Ver voces del teléfono (N)"; mismo tamaño y color que "Generadas por computadora."; no sale con el aviso de "sin voz en español".
Correr y ver que fallan por lo esperado.

- [ ] **Step 3: Implementar**
- `muestras_voz.dart` como dicen las interfaces.
- `ReproductorVoz.tocar` con `tipo`; `ReproductorAudioplayers` con `BytesSource(audio, mimeType: tipo)`.
- `MotorVozNatural.hablar`: si `texto == muestraDeVoz` y `muestras` da bytes para la voz y la velocidad actuales, después de `await _reproductor.detener()` y con el mismo manejo del turno, tocar la muestra con `tipo: 'audio/mpeg'` y el vigilante `duracionDeMp3(bytes) + margenAlSonar`; no tocar `_cargar`, la caché ni `_pendiente` más que hoy (si había una frase pendiente, se queda pendiente). `preparar(muestraDeVoz)` con muestra disponible no hace nada.
- `ServiciosDispositivo.reales`: `MotorVozNatural(…, muestras: MuestrasDeLaApp())`.
- `pubspec.yaml`: `- assets/voces/muestras/`.
- `tarjeta_voz.dart`: la leyenda "Vienen instaladas en tu teléfono." con el mismo estilo `nota` que "Generadas por computadora.", al final de la lista del teléfono en los dos casos.

- [ ] **Step 4: Verificar y commit**
`flutter analyze` → `No issues found!`; `flutter test` completo en verde (1098 o más; 600000 ms o segundo plano); revisión de bytes de espacios duros en cada archivo tocado → 0.
```bash
git add pubspec.yaml assets/voces/muestras lib/models/voz.dart lib/services/muestras_voz.dart lib/services/reproductor_voz.dart lib/services/motor_voz_natural.dart lib/services/servicios_dispositivo.dart lib/widgets/tarjeta_voz.dart test/support/voz_natural_falsa.dart test/logic/voces_telefono_test.dart test/services/motor_voz_natural_test.dart test/services/muestras_voz_test.dart test/screens/configuracion_screen_test.dart
git commit -m "feat: Escuchar suena al instante con muestras grabadas, Rápida a 1.25 y leyenda de las voces del teléfono" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
(Agregar a `git add` cualquier otro archivo tocado, con su ruta.)

## Después (controlador)
Recompilar "Rosario (prueba)", instalar con `adb install -r` y seguir la N6 con el usuario: "Escuchar" al instante en las 30 combinaciones, la leyenda, y luego el rosario.
