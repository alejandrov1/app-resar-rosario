# Cómo instalar Santo Rosario

Esta guía es para quien instala la app en el teléfono de otra persona. Los pasos son cortos y se pueden hacer con calma.

Los archivos vienen en una carpeta (`santo-rosario-instalables`):

- `santo-rosario-1.0.0-android-arm64.apk`: para Android. Sirve en casi todos los teléfonos de los últimos años.
- `santo-rosario-1.0.0-android-universal.apk`: para Android. Pesa más y sirve en cualquier teléfono, incluso en los viejos.
- `santo-rosario-1.0.0-iphone.ipa`: para iPhone.
- `SHA256.txt`: la huella de cada archivo, para comprobar que no se dañó ni se cambió.

## Antes de empezar: comprobar un archivo (opcional)

En Windows:

1. Abre la carpeta donde guardaste los archivos.
2. Haz clic derecho en un espacio vacío de la carpeta y elige la opción para abrir una terminal ahí (en Windows 11 suele decir "Abrir en Terminal"). Si no aparece, abre PowerShell desde el menú Inicio y escribe `cd`, un espacio y la ruta de la carpeta.
3. Escribe `Get-FileHash nombre-del-archivo` y pulsa Enter. Por omisión usa SHA256, la misma huella de `SHA256.txt`; si quieres, puedes escribir `Get-FileHash nombre-del-archivo -Algorithm SHA256`.
4. Compara el resultado de la columna `Hash` con la línea de ese archivo en `SHA256.txt`. Deben ser iguales.

## Android

### Cuál archivo elegir

1. Usa el **arm64**. Funciona en casi todos los teléfonos de los últimos años.
2. Usa el **universal** solo si el arm64 no se instala.
3. Una vez que elijas uno, quédate con ese tipo en las siguientes versiones. El arm64 lleva un número de versión mayor que el universal, así que el universal ya no se instala encima del arm64 sin desinstalar antes.

### Pasos

1. Pasa el archivo `.apk` al teléfono (cable USB, memoria o la nube que ya use).
2. En el teléfono, abre el archivo desde la app de Archivos (o desde el navegador, si lo bajaste con él).
3. Si el teléfono avisa que no se puede instalar desde esa fuente, toca **Ajustes** y activa **Permitir desde esta fuente** para esa misma app (la de Archivos o el navegador). Luego regresa.
4. Toca **Instalar**. Si Play Protect pregunta, elige instalar de todos modos.
5. Toca **Abrir**.

Si ya había un "Santo Rosario" instalado con la misma clave de firma, no lo desinstales. Instala encima y se conservan los datos.

## iPhone, con una computadora Windows

La app no está en el App Store. Se instala gratis con **SideStore**, una tienda de apps comunitaria que se pone en el iPhone una sola vez, desde la computadora, con el programa **iloader**. Después, SideStore renueva la app desde el propio iPhone, sin computadora.

Lo que conviene saber desde el principio:

- Con un Apple ID gratuito, Apple firma cada app por **7 días**. SideStore la renueva antes de que venza. Si pasan los 7 días sin renovarla, la app no abre hasta que se renueve, pero sus datos se quedan en el iPhone.
- Para renovar, el iPhone necesita **Wi-Fi** y la app gratuita **LocalDevVPN** conectada.
- Con un Apple ID gratuito caben **máximo 3 apps** instaladas así. SideStore ocupa una y Santo Rosario otra.
- SideStore depende de que Apple no cambie sus sistemas. Si un día falla, ve a "Si algo falla", al final de esta sección.

### Lo que necesitas

- Una computadora con Windows de 64 bits. No sirve en Windows de 32 bits ni en Windows 10 para ARM.
- El cable USB del iPhone.
- Un código de bloqueo puesto en el iPhone.
- Un **Apple ID**. Se recomienda uno aparte, creado solo para esto: iloader y SideStore son programas de terceros y piden su contraseña. Usa siempre el mismo Apple ID; así la app se renueva y se reinstala sin perder sus datos.

### 1. En la computadora: poner SideStore en el iPhone

1. Instala **iTunes**, desde Microsoft Store o desde el sitio de Apple. Si después iloader no reconoce el iPhone, prueba con la app **Dispositivos Apple** de Microsoft Store.
2. Instala **iloader** desde su página oficial, github.com/nab138/iloader (en la sección *Releases*, el archivo que termina en `.msi`).
3. Conecta el iPhone a la computadora con el cable. Si el iPhone pregunta, toca **Confiar** y escribe su código.
4. Abre iloader, inicia sesión con el Apple ID (respeta mayúsculas y minúsculas), elige el iPhone y pulsa **Install SideStore (Stable)**. Espera a que termine.

### 2. En el iPhone: preparar SideStore

1. Abre **Ajustes → General → VPN y gestión de dispositivos**. En **App de desarrollador**, toca el Apple ID que usaste y elige **Confiar**. Si aparece **Permitir y reiniciar**, tócalo y escribe el código cuando lo pida. En algunos iPhone este menú se llama **Admón. de dispositivos y VPN**.
2. Activa el **Modo de desarrollador**: **Ajustes → Privacidad y seguridad**, hasta abajo. El iPhone se reinicia y pide confirmar.
3. Instala **LocalDevVPN** desde el App Store (es gratis). Ábrela, acepta que agregue su configuración de VPN y toca **Connect**.
4. Abre SideStore. Si pregunta por la red local o por las notificaciones, toca **Permitir**.
5. Inicia sesión con el mismo Apple ID que usaste en iloader.
6. Ve a **My Apps** y toca el contador **7 DAYS** junto a SideStore. Si pregunta por un certificado, toca **Yes** o **Refresh Now**. Al terminar, el iPhone vuelve a la pantalla de inicio y muestra una notificación.

### 3. Instalar Santo Rosario

1. Pasa el archivo `.ipa` a la app **Archivos** del iPhone. Por ejemplo, súbelo desde la computadora a Google Drive o a iCloud Drive. En el iPhone, ábrelo desde la app de esa nube y elige **Guardar en Archivos** (con iCloud Drive ya aparece en Archivos).
2. Revisa que LocalDevVPN esté conectada.
3. En SideStore, ve a **My Apps**, toca **+** (arriba a la izquierda) y elige el archivo `.ipa`. Si pregunta por el identificador de la app, deja el que propone.
4. Espera a que termine. Santo Rosario aparece en My Apps, con su contador de días, y en la pantalla de inicio.
5. Abre Santo Rosario.

### Para que no caduque

1. Deja LocalDevVPN conectada. SideStore intenta renovar las apps por su cuenta, en segundo plano, cuando hay Wi-Fi.
2. Una vez por semana, abre SideStore, ve a **My Apps** y revisa los contadores. Si alguno marca 2 días o menos, toca **Refresh All**.
3. No borres SideStore: sin él no se puede renovar la app.

### Si algo falla

- **"No Wi-Fi or VPN Connection" o "AFC Connection Failure":** revisa que haya Wi-Fi y que LocalDevVPN esté conectada. Apaga cualquier bloqueador de anuncios o de DNS. Cierra y abre SideStore, y desconecta y vuelve a conectar LocalDevVPN. Si sigue, renueva el archivo de emparejamiento (el punto siguiente).
- **Error del archivo de emparejamiento** (suele pasar después de actualizar o restablecer el iPhone): conecta el iPhone a la computadora, abre iloader y pulsa **Delete Stored Pairing**. Toca **Confiar** en el iPhone, pulsa **Manage Pairing File** y luego **Place** junto a SideStore.
- **Error al iniciar sesión (503, -22441 o -45063):** en los ajustes de SideStore, en la parte de Anisette, apaga **On-Device Anisette**, elige el servidor **SideStore (new)**, apaga **Auto Rotation**, reinicia **adi.pb** y vuelve a iniciar sesión.
- **SideStore ya no abre** (pasaron los 7 días sin renovar) **o dejó de funcionar después de actualizar iOS:** repite la sección 1 con el mismo Apple ID. Después, si Santo Rosario no abre, renuévalo en My Apps; si no aparece ahí, repite la sección 3 con el mismo Apple ID: se instala encima y conserva sus datos.

## Fuentes

- [SideStore: requisitos](https://docs.sidestore.io/docs/installation/prerequisites): Windows de 64 bits, iTunes o Dispositivos Apple, iloader, y que la VPN debe estar encendida para instalar o renovar.
- [SideStore: instalación](https://docs.sidestore.io/docs/installation/install): los pasos en iloader y en el iPhone (Confiar, Permitir y reiniciar, Modo de desarrollador, iniciar sesión y el contador de 7 días).
- [SideStore: problemas comunes](https://docs.sidestore.io/docs/troubleshooting/common-issues) y [archivo de emparejamiento](https://docs.sidestore.io/docs/advanced/pairing-file): las soluciones de "Si algo falla" y el botón **+** para importar un `.ipa`.
- [SideStore en GitHub](https://github.com/SideStore/SideStore): la renovación en segundo plano y el periodo de 7 días; [sus versiones](https://github.com/SideStore/SideStore/releases): reinstalar con iloader tras el cambio de iOS 26.4.
- [iloader](https://github.com/nab138/iloader): el programa para poner SideStore en el iPhone y colocar el archivo de emparejamiento.
- [LocalDevVPN en el App Store](https://apps.apple.com/app/id6755608044) y [guía de Gigazine](https://gigazine.net/gsc_news/en/20260628-sidestore-sideloading-ios/): conectar LocalDevVPN y el botón **Refresh All**.
- [Apple: comparar membresías](https://developer.apple.com/support/compare-memberships): con un Apple ID gratuito, las apps duran 7 días y caben 3 por dispositivo.
- [Apple: confiar en una app empresarial](https://support.apple.com/es-lamr/118254): la página de Apple donde se documenta el paso de **Confiar** y, en iOS 18 o posterior, **Permitir y reiniciar**.
- [Microsoft: Get-FileHash](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash): el cmdlet calcula la huella de un archivo y usa SHA256 por omisión.
