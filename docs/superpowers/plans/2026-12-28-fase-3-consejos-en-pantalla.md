# Fase 3: consejos en pantalla. Plan de construcción

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una bienvenida de una sola pantalla y 14 consejos que salen junto a cada control mientras se usa la app.

**Architecture:** cada pantalla se envuelve en `ConsejosPantalla`, que decide con una función pura qué consejo toca y dibuja un globo en un `Stack` de la misma pantalla (así los diálogos quedan encima y lo de fuera se puede tocar). `AnclaConsejo` marca el control que se señala y `EvitarConsejo` lo que no se puede tapar. `voz_controles` es un renglón de `PasoOracionLayout`, no un globo.

**Tech Stack:** Flutter, provider, shared_preferences. Sin dependencias nuevas.

**Spec:** `docs/superpowers/specs/2026-12-28-modo-oscuro-imagenes-y-consejos-design.md`, secciones 7, 8 y 9.

**Ejecución:** en la sesión, con un revisor nuevo al final. El diseño ya está aprobado y el trabajo sigue sin esperar respuesta (sección 9).

## Global Constraints

- Sin dependencias nuevas, sin formateador automático, sin `// ignore:`, máximo 120 columnas, colores solo en `lib/theme/`.
- Textos en español de México; comentarios en español. Etiquetas con `EtiquetaBoton`.
- Áreas de toque de 48 dp, o 64 con "Botones grandes". Contraste de 4.5:1 en texto y 3:1 en controles, en las 4 variantes.
- El Rosario tradicional tiene 93 pasos.
- No se tocan `pasos_tradicional_test.dart`, `resumen_pasos.dart`, `datos_version_1.json` ni `pasos_tradicional.json`.
- Globo: ancho máximo 360 dp, margen 16 dp, "Entendido" de 48 dp, desvanecido de 200 ms.
- Los textos de los 14 consejos se copian letra por letra de la tabla 7.2.

## Decisiones de este plan

- **Se guarda como visto al mostrarse.** Todos los caminos de cierre terminan en "visto", así que guardarlo al salir cubre también que el teléfono cierre la app.
- **Espera de 400 ms antes de salir.** Si la persona sigue de largo (o llega un texto compartido), el consejo no se gasta.
- **Un diálogo, una hoja o el menú solo esconden el globo**; al cerrarlos vuelve. Abrir otra pantalla sí lo cierra.
- **"Visita"** la cuenta un `RouteObserver<PageRoute>`: cerrar un diálogo no es otra visita.
- **Lado del globo:** el del hueco más alto entre el control y lo que no se puede tapar. Si el texto no cabe ahí, sale como tarjeta sin punta, con el nombre del control y texto deslizable. Si junto al control no hay lugar («Cambiar» está pegado a «Comenzar a Rezar»), la tarjeta va en el hueco libre más alto de la pantalla. Si no cabe ni eso, el control cuenta como "no a la vista" y el consejo queda pendiente: tapar el control o el botón principal es una antimeta.
- **`voz_controles` no se cierra cuando la voz avanza sola**, solo cuando la persona cambia de paso: la primera oración dura unos 12 segundos y el diseño pide que no tenga límite de tiempo.
- **`rezo_continuar` no sale si el primer paso es el último**: el botón dice "Terminar Rosario".
- **Eligiendo una oración para una parte** (`MisOracionesScreen(elegir: true)`) no sale `oraciones_crear`.

## Review Focus

1. Un control que se usa con TalkBack (sin toque en pantalla) también cierra su consejo. → Tarea 3
2. Girar el teléfono o cambiar la letra con el globo abierto: se recoloca y no tapa el control. → Tarea 3
3. Letra al 300 % en horizontal: no tapa el botón principal ni se desborda; si no cabe, queda pendiente. → Tarea 5
4. "Volver a ver los consejos" con un consejo escondido bajo el menú: empieza por el primero, sin duplicados. → Tarea 4
5. Arrastrar una parte en el constructor mientras el globo señala su asa: no falla la copia que Flutter pone en el aire. → Tarea 4

---

### Task 1: Qué consejo toca y qué se guarda

**Files:**
- Create: `lib/logic/consejos.dart`, `test/logic/consejos_test.dart`
- Modify: `lib/services/preferences_service.dart`, `test/services/preferences_service_test.dart`, `test/support/app_harness.dart`

**Interfaces (Produces):**
- `enum Consejo { inicioComenzar, … }` con `String id`, `String texto`, `String control` (nombre para la tarjeta) y `static Consejo? deId(String id)`.
- `Consejo? consejoQueToca({required List<Consejo> candidatos, required Set<Consejo> vistos, required bool guiaVista, required bool Function(Consejo) aLaVista})`
- `Consejo? consejoDelPaso(int indice, {required bool esUltimo})`
- `PreferencesService`: `Set<Consejo> get consejosVistos`, `void marcarConsejoVisto(Consejo)`, `void olvidarConsejos()`. Clave `pref_consejos_vistos`.

- [ ] Pruebas: los 14 ids y textos exactos; sin guía vista no toca ninguno; salta los vistos y los que no están a la vista; pasos 0 a 3 dan continuar, anterior, voz y avance, y el 4 ninguno; `esUltimo` en el paso 0 da `null`.
- [ ] Pruebas de preferencias: se guardan y se releen; un id desconocido o un valor que no es lista se ignora; `resetToDefaults` no los borra; `olvidarConsejos` los borra; marcar dos veces avisa una.
- [ ] Verlas fallar, implementar, verlas pasar.
- [ ] `preferenciasDePrueba` da los 14 por vistos, salvo que se pase `pref_consejos_vistos`.
- [ ] Commit.

### Task 2: Bienvenida de una pantalla

**Files:**
- Create: `lib/screens/bienvenida_screen.dart`, `test/screens/bienvenida_screen_test.dart`
- Delete: `lib/screens/guia_screen.dart`, `lib/widgets/ilustracion_guia.dart` y sus pruebas
- Modify: `principal_screen.dart`, `app_drawer.dart`, `control_tamano_texto.dart` (comentario), `docs/creditos.md`, sus pruebas y `test/support/recorridos_app.dart`

**Interfaces (Produces):** `BienvenidaScreen()`.

- [ ] Pruebas: título "Bienvenido a Santo Rosario", texto exacto de 7.1, deslizador que cambia la letra al momento, "Empezar" y Atrás la dan por vista. Se conservan las de texto compartido y aviso de `principal_screen_test.dart`.
- [ ] Prueba del menú: subtítulo "Volver a ver los consejos"; al tocarlo se borran los vistos, se regresa a Inicio y sale "Los consejos volverán a aparecer."
- [ ] Implementar, correr y commit.

### Task 3: El globo y su pantalla

**Files:**
- Create: `lib/widgets/consejos_pantalla.dart`, `lib/logic/lugar_consejo.dart`, `test/logic/lugar_consejo_test.dart`, `test/widgets/consejos_pantalla_test.dart`
- Modify: `lib/theme/seccion_colores.dart`, `lib/app.dart`, `test/support/app_harness.dart`, `test/theme/contraste_botones_test.dart`

**Interfaces (Produces):**
- `SeccionesTema.consejo`, `.sobreConsejo` (`Color`), `.bordeConsejo` (`Color?`, solo en alto contraste).
- En `consejos_pantalla.dart`: `final observadorPantallas = RouteObserver<PageRoute<dynamic>>()`
- `({Rect hueco, bool abajo}) huecoParaConsejo({required Rect area, required Rect objetivo, required List<Rect> evitar})`
- `ConsejosPantalla({required List<Consejo> consejos, required Widget child, Object? visita, bool activo = true, bool escondido = false})`
- `AnclaConsejo({required Consejo consejo, required Widget Function(BuildContext, VoidCallback usar) builder})`: `usar` cierra el consejo si es el que está abierto. Sin `ConsejosPantalla` arriba no hace nada.
- `EvitarConsejo({required Widget child})`
- `TextoConsejo`: contenido compartido (texto y "Entendido") y `static double alto(BuildContext, Consejo, double ancho)`, para el globo y el renglón de la voz.

- [ ] Colores: oscuro `FFF3D1`/`2A2000`; claro `172554`/`FFFFFF`; alto contraste claro `000000`/`FFFFFF` y oscuro `FFFFFF`/`000000`, con borde. Prueba: 4.5:1 en las 4 variantes.
- [ ] Pruebas de `huecoParaConsejo`: elige el lado más alto; no cruza lo que hay que evitar; lo que comparte renglón con el control cuenta como parte de él.
- [ ] Pruebas del widget: sale tras la espera, una vez; se cierra con "Entendido", con `usar`, al cambiar `visita`, al abrir otra pantalla; un toque fuera hace lo de siempre y no lo cierra; un diálogo lo esconde y vuelve; un consejo por visita; volver de otra pantalla es otra visita; fuera de la vista sale el siguiente; no tapa el control ni lo que hay que evitar, tampoco después de girar; es región viva; con animaciones quitadas sale completo; se activa por semántica.
- [ ] Implementar, correr y commit.

### Task 4: Los consejos en las pantallas

**Files:** Modify `inicio_screen.dart`, `mis_rosarios_screen.dart`, `constructor_rosario_screen.dart`, `mis_oraciones_screen.dart`, `agendar_rosario_screen.dart`, `configuracion_screen.dart`, `control_tamano_texto.dart`, `rezo_screen.dart`, `barra_rezo.dart`, `paso_oracion_layout.dart`. Test: `test/consejos_test.dart`.

- [ ] Inicio: 4 anclas (botón, tarjeta, línea "· Cambiar", menú), `EvitarConsejo` en "Comenzar a Rezar", `activo: sesion.enInicio`, `escondido` con el menú abierto.
- [ ] Rezo: `visita: sesion.indice`, candidato `consejoDelPaso`, ninguno con la voz activa; ancla en Continuar, flecha, bocina y barra; `EvitarConsejo` en la fila de botones.
- [ ] `voz_controles`: renglón propio encima de la fila de la voz, en `PasoOracionLayout(consejoVoz: Widget?)`. Se cierra con "Entendido", "Velocidad", "Detener voz", al cambiar de paso la persona y al acabar la voz.
- [ ] Las demás: una ancla cada una; en el constructor, solo si es editable y tiene 2 partes o más, `EvitarConsejo` en "Rezar".
- [ ] Prueba por id: sale en su momento, una sola vez. Más las de voz de 7.3, volver a verlos y arrastrar con el globo abierto.
- [ ] Commit.

### Task 5: Todas las medidas y el contraste

**Files:** Modify `recorridos_app.dart` (`Recorrido.preferencias`), `responsivo_test.dart`, `auditoria_contraste_test.dart`; `test/consejos_test.dart`.

- [ ] Recorrido "consejos en pantalla" en las 12 combinaciones, "botones grandes" y las 4 variantes.
- [ ] En cada parada, el globo queda dentro del área útil y no cruza el control ni el botón principal.
- [ ] En 360×640 y 411×914, hasta 200 %, los 4 de Inicio y los 4 del rezo salen (con Roboto).
- [ ] Suite completa y `flutter analyze`. Commit y subir.

### Task 6: Revisión, emuladores y entrega

- [ ] Revisor nuevo sobre el rango de commits; corregir lo que se confirme, con prueba.
- [ ] Emuladores según 8.2, uno a la vez y sin compilar mientras corren; resultados en `docs/verificacion-visual.md`; capturas a Alejandro.
- [ ] Instalables nuevos con huellas y guías al día (`docs/verificacion-guia.md`, copia del escritorio).
