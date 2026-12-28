# Fase 2: dibujo, ícono, campana y créditos. Plan de implementación

> **Para quien ejecuta:** usar superpowers:executing-plans, tarea por tarea. El dueño pidió seguir con esta fase al cerrar
> la 1: se ejecuta en esta sesión y al final revisa un agente nuevo. Cada tarea va en su propio commit, para poder cambiar
> el dibujo, el ícono o la campana por separado si no le gustan.

**Meta:** que ninguna imagen ni sonido de la app dependa de un autor desconocido, y que el rosario de Inicio se vea bien en
las 4 variantes de tema.

**Arquitectura:** la geometría del rosario es una clase pura (`GeometriaRosario`) que da posiciones y tamaños; un
`CustomPainter` la pinta en Inicio y otro, más simple, pinta el ícono. Los programas de `tool/` exportan los PNG y la campana.

**Tecnología:** Flutter 3.47 (`CustomPainter`, `dart:ui`), `flutter_launcher_icons` (ya instalado), ffmpeg solo para generar.

**Diseño:** `docs/superpowers/specs/2026-12-28-modo-oscuro-imagenes-y-consejos-design.md`, secciones 6 y 8.

## Restricciones globales

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en `lib/theme/`.
- No tocar `pasos_tradicional_test.dart`, `pasos_tradicional.json`, `resumen_pasos.dart` ni `datos_version_1.json`.
- Los textos de las oraciones no cambian. No se calca ni se sigue la forma de la imagen anterior.
- El canal `rosario_alarms_v2` no cambia, salvo que el emulador muestre que no toma el sonido nuevo.

## Foco de revisión

1. Inicio en 360 × 640 y en horizontal: el dibujo se ve completo en su alto mínimo (96) y no se recorta (tarea 1).
2. Animaciones del sistema apagadas: el dibujo aparece sin transición (tarea 1).
3. Ícono recortado en círculo por el teléfono: la cruz y las cuentas quedan dentro del 66 % central (tarea 2).
4. Actualizar encima de una versión instalada: la alarma suena con la campana nueva (tarea 3).
5. Un archivo nuevo en `assets/` sin crédito: falla una prueba (tarea 4).

### Tarea 1: dibujo del rosario

**Archivos:** crear `lib/widgets/dibujo_rosario.dart` y `test/widgets/dibujo_rosario_test.dart`; modificar
`seccion_colores.dart`, `app_tokens.dart`, `inicio_screen.dart`, `pubspec.yaml`, `pulido_test.dart`,
`principal_screen_test.dart` y la auditoría de contraste; borrar `rosary_image_widget.dart` y `assets/images/`.

**Entrega:** `enum TipoCuenta { chica, grande }`; `GeometriaRosario(Size)` con `List<CuentaDibujo> cuentas` (`centro`,
`radio`, `tipo`), `Rect medalla`, `Rect cruz`; `DibujoRosario()`; `SeccionesTema.dibujo`.

- [ ] Prueba: 53 cuentas chicas y 6 grandes; en 96, 200 y 320 de alto, cuentas, medalla y cruz caben en el lienzo y ninguna
  cuenta se encima con otra; se pinta en las 4 variantes; la etiqueta "Imagen de un rosario" existe.
- [ ] Prueba: `dibujo` contra cada color de `fondoInicio`, 3:1 o más en las 4 variantes. Valores: claro `6D3FC0`, oscuro
  `B6A4F0`, alto contraste el de `tituloInicio`.
- [ ] Verlas fallar, implementar, pasar, y mirar el dibujo exportado a PNG en las 4 variantes antes del commit.
- [ ] La frase de Inicio pierde las comillas.

### Tarea 2: ícono

**Archivos:** crear `lib/widgets/dibujo_icono.dart`, `tool/exportar_icono.dart` y `test/icono_test.dart`; modificar
`flutter_launcher_icons.yaml`, `app_drawer.dart` si hace falta y los PNG generados.

- [ ] Pintor con un círculo de cuentas y la cruz al centro, blanco y dorado sobre `1E3A8A`. Se exporta completo (1024 y 512),
  solo el frente (transparente) y monocromo.
- [ ] `flutter test tool/exportar_icono.dart` y después `dart run flutter_launcher_icons`.
- [ ] Prueba: ningún PNG de `assets/`, Android o iOS lleva `tEXt`, `iTXt`, `zTXt` o `eXIf`; el frente deja vacío lo que cae
  fuera del 66 % central; existe `<monochrome>` en el ícono adaptable; el de 1024 de iOS no tiene transparencia.
- [ ] Verlo a 48 px y recortado en círculo.

### Tarea 3: campana

**Archivos:** crear `tool/campana.dart`; reemplazar `android/app/src/main/res/raw/alarm_sound.mp3`; prueba en
`test/campana_test.dart`.

- [ ] `dart run tool/campana.dart SALIDA.wav`: suma de tonos con caída, varias campanadas, de 8 a 12 s, sin saturar. Se
  convierte con ffmpeg a MP3 sin metadatos y con volumen parecido al actual (se mide con `volumedetect`).
- [ ] Prueba: el programa da siempre los mismos datos, dura de 8 a 12 s, no pasa del máximo y termina en silencio.
- [ ] Emulador: instalar la versión anterior, crear la alarma, actualizar encima y comprobar que suena el archivo nuevo.

### Tarea 4: créditos y fuentes

**Archivos:** crear `docs/creditos.md` y `test/creditos_test.dart`; modificar `docs/fuentes-oraciones.md`.

- [ ] Prueba: cada archivo de `assets/`, el sonido y los íconos aparecen en `docs/creditos.md`.
- [ ] Buscar la fuente de cada oración del tradicional; anotar diferencias o "fuente no encontrada". No cambiar textos.

### Tarea 5: verificación

- [ ] `flutter analyze`, suite completa, y en el Pixel 9 y el S24: Inicio en las 4 variantes, el ícono en el cajón (normal y
  con tema) y la alarma con la app cerrada. Resultados en `docs/verificacion-visual.md`.
- [ ] Revisión de un agente nuevo, correcciones, subir y enviar capturas al dueño.
