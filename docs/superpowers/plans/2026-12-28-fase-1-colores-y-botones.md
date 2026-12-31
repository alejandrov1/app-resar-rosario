# Fase 1: colores y botones. Plan de implementación

> **Para quien ejecuta:** usar superpowers:executing-plans, tarea por tarea. El dueño pidió empezar de inmediato:
> se ejecuta en esta sesión y al final revisa un agente nuevo.

**Meta:** que los botones se distingan en las 4 variantes de tema y usen una sola letra y un solo alto.

**Arquitectura:** todo sale de `lib/theme/`. Las pantallas solo cambian donde fijan un alto propio, en la cabecera del menú
y en los 7 avisos que borran, que comparten `BotonDestructivo`.

**Tecnología:** Flutter 3.47, Material 3.

**Diseño:** `docs/superpowers/specs/2026-12-28-modo-oscuro-imagenes-y-consejos-design.md`, secciones 5 y 8.

## Restricciones globales

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en `lib/theme/`.
- No tocar `pasos_tradicional_test.dart`, `pasos_tradicional.json`, `resumen_pasos.dart` ni `datos_version_1.json`.
- Etiquetas con `EtiquetaBoton`; áreas de toque de 48 dp o más.

## Foco de revisión

1. Letra al 300 % en 360 × 640: los botones de texto, ahora más grandes, no se cortan ni desbordan (`responsivo_test`).
2. "Botones grandes" con letra al 200 % en 360 × 640: nada se desborda (tarea 2, prueba nueva).
3. Menú abierto en oscuro: la cabecera no deslumbra y sus íconos del sistema se leen (tarea 1).
4. Texto `primary` dentro de diálogos en claro: 4.5 o más (tarea 1).
5. Tocar "Eliminar" sigue borrando y "Cancelar" no (tarea 3, pruebas de pantalla existentes).

### Tarea 1: colores

**Archivos:** `lib/theme/seccion_colores.dart`, `lib/theme/app_theme.dart`, `lib/widgets/app_drawer.dart`,
`test/theme/contraste_botones_test.dart` (nuevo), `test/pulido_test.dart`.

**Produce:** `SeccionesTema.cabecera` y `SeccionesTema.sobreCabecera` (`Color`); `AppTheme.azul = Color(0xFF1D4ED8)`.

- [ ] Prueba nueva, en las 4 variantes: `boton` contra `surfaceContainerLow` ≥ 3 y `sobreBoton` contra `boton` ≥ 4.5 en las
  3 secciones; botón de iniciales contra cada color de `fondoInicio` ≥ 3; `primary` contra `surface`,
  `surfaceContainerLow` y `surfaceContainerHigh` ≥ 4.5; `sobreCabecera` contra `cabecera` ≥ 4.5; en oscuro, la luminancia
  de `cabecera` < 0.1; en claro, `primary == iniciales.boton`.
- [ ] Verla fallar. Cambiar los valores de la tabla 5.1. Cabecera: oscuro `1E2B4D` y `BFDBFE`; las demás, `boton` y
  `sobreBoton`. Usarla en `AppDrawer` y en la prueba del menú de `pulido_test`. Verla pasar. Commit.

### Tarea 2: letra y tamaño

**Archivos:** `lib/theme/app_theme.dart`, `lib/theme/app_tokens.dart`, `lib/widgets/barra_rezo.dart`,
`lib/widgets/paso_oracion_layout.dart`, `test/theme/app_theme_test.dart`, `test/responsivo_test.dart`.

**Produce:** `AppTokens.textoBoton = 17`; `AppTheme.altoBoton(BuildContext) → double`.

- [ ] Pruebas: relleno, con borde, elevado y de texto comparten `textStyle` (17, w600, la familia de `labelLarge`) y alto de
  48, o 64 con botones grandes; el flotante usa el mismo estilo y mide 56 o 64; ícono y segmentado, 48 o 64. En
  `responsivo_test`, todos los recorridos con `pref_large_buttons` en 360 × 640 y texto al 200 %, sin excepciones.
- [ ] Verlas fallar. Agregar los temas que faltan; las barras del rezo usan `altoBoton`. Verlas pasar. Commit.

### Tarea 3: acciones que borran

**Archivos:** `lib/widgets/boton_destructivo.dart` (nuevo), los 6 archivos con avisos, `recordatorio_form_screen.dart` (pasa
a `confirmarDescarte`), `test/widgets/boton_destructivo_test.dart` (nuevo), pruebas de Mis oraciones y Mis rosarios.

**Produce:** `BotonDestructivo({required String texto, required VoidCallback onPressed})`.

- [ ] Pruebas: el botón es un `TextButton` con el color `error`; `confirmarDescarte` muestra "Seguir editando" relleno y
  "Descartar" destructivo; ningún archivo de `lib/` tiene un `FilledButton` con "Eliminar", "Borrar", "Restablecer" o
  "Descartar".
- [ ] Verlas fallar, cambiar los avisos, verlas pasar. Commit.

### Tarea 4: verificación

- [ ] `flutter analyze` y toda la suite. Compilar la variante de prueba y revisar en `santo_google_pixel9` y
  `santo_samsung_s24` los puntos 2, 3 y 8 de la sección 8.2 que apliquen; en el chico, Inicio y rezo al 200 %.
- [ ] Escribir `docs/verificacion-visual.md`, pedir la revisión del código, corregir, commit y subir.
