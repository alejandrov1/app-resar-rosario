# Créditos de imágenes, sonidos, letras y voces

Todo lo que la app lleva dentro y no es código ni texto de oraciones, con su autor y su licencia. Las fuentes de las
oraciones están en `docs/fuentes-oraciones.md`. Una prueba (`test/creditos_test.dart`) falla si se agrega un archivo y no
aparece aquí.

## Hecho en este proyecto

| Archivo | Qué es | Cómo se hizo |
|---|---|---|
| `assets/images/virgen-claro.webp`, `assets/images/virgen-oscuro.webp` | La Virgen de Inicio, con el rosario en las manos | Dibujados por código, desde cero, con `tool/virgen_del_rosario.py`. No calcan ninguna imagen. |
| `assets/icons/icono-rosario.png` | Ícono en «Acerca de» | Mismo programa. |
| `tool/icono/completo.png`, `tool/icono/frente.png`, `tool/icono/monocromo.png`, `tool/icono/fondo.png`, `tool/icono/noche.png`, `tool/icono/tinte.png` | Originales del ícono | Mismo programa. |
| `android/app/src/main/ic_launcher-playstore.png` | Ícono de 512 px | Mismo programa. |
| `android/app/src/main/res/mipmap-*` y `drawable-*` (`launcher_icon.png`, `ic_launcher_foreground.png`, `ic_launcher_monochrome.png`, `ic_launcher_background.png`) | Ícono de Android | `flutter_launcher_icons`, a partir de los originales. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | Ícono de iPhone | `flutter_launcher_icons`, a partir de los originales. |
| `android/app/src/main/res/drawable/ic_notification.xml` | Cruz de las notificaciones | Trazo simple hecho a mano. |
| `android/app/src/main/res/raw/alarm_sound.mp3` | Campana de la alarma | Sintetizada por `tool/campana.dart` y convertida a MP3 con ffmpeg. Sin grabaciones. |

## De otras personas, con licencia

| Archivo | Autor | Licencia |
|---|---|---|
| `assets/fonts/Lora-Variable.ttf`, `assets/fonts/Lora-Italic-Variable.ttf` | The Lora Project Authors | SIL Open Font License 1.1, incluida en `assets/fonts/OFL.txt` |
| `assets/voces/muestras/*.mp3` (10 muestras de voz) | Audio generado en este proyecto con las voces de Supertonic 3, de Supertone | El modelo usa BigScience Open RAIL-M, incluida en `assets/licencias/openrail-m-supertonic.txt`. |
| Modelo de voces con IA (se descarga, no viene en la app) | Supertone (Supertonic 3) | BigScience Open RAIL-M, la misma |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/` (3 PNG vacíos de 1 × 1) | Plantilla de Flutter | BSD de 3 cláusulas; vienen con Flutter |
| Íconos de la interfaz (Material Icons) | Google | Apache 2.0; vienen con Flutter |

Las licencias de la letra Lora y de las voces se pueden leer en la app, en Configuración → Acerca de.

## Lo que se quitó

El 28 de diciembre de 2026 se cambiaron tres archivos cuyo autor no se conocía: la imagen del rosario de Inicio, el ícono
anterior y el sonido de alarma anterior. Ya no van en la app, pero siguen en el historial público de git.
