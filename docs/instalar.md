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

La app no está en la App Store. Se instala con un programa llamado Sideloadly y un Apple ID gratuito.

Dos cosas que conviene saber desde el principio:

- La app **deja de abrir a los 7 días**. Hay que volver a instalarla con los mismos pasos (o usar la renovación automática, si se configura; ver más abajo).
- Un iPhone puede tener **máximo 3 apps instaladas de esta manera** con un Apple ID gratuito.

### En la computadora

1. Instala **iTunes** y **iCloud desde el sitio de Apple**, no las versiones de Microsoft Store.
2. Instala **Sideloadly** desde su sitio oficial, sideloadly.io.
3. Se recomienda crear un **Apple ID aparte**, solo para esto. Sideloadly es de un tercero y pide la contraseña del Apple ID; dice que solo la envía a Apple, pero es más seguro no usar el Apple ID principal.
4. Conecta el iPhone a la computadora con el cable. Si el iPhone pregunta, toca **Confiar** y escribe su código.
5. Abre Sideloadly, arrastra el archivo `.ipa` y escribe el Apple ID de firma. Pulsa **Start** y escribe la contraseña cuando la pida.

### En el iPhone

1. Abre **Ajustes → General → VPN y gestión de dispositivos**. Toca el perfil con el Apple ID que usaste y elige **Confiar**. Si el iPhone muestra **Permitir y reiniciar** (según Apple, en iOS 18 o posterior), tócalo y, cuando se reinicie, sigue las instrucciones en la pantalla. En algunos iPhone este menú se llama **Admón. de dispositivos y VPN**.
2. Activa el **Modo de desarrollador** (iOS 16 o posterior): **Ajustes → Privacidad y seguridad → Modo de desarrollador**. El iPhone se reinicia y pide confirmar. Si esa opción no aparece, instala primero la app con Sideloadly: aparece después.
3. Abre Santo Rosario.

### Cada 7 días

1. Cuando la app deje de abrir, repite los pasos de la computadora con el mismo archivo `.ipa` y **el mismo Apple ID**. Así se conservan los datos de la app.
2. Con otro Apple ID no se garantiza que se conserven los datos.

Sideloadly también ofrece, al instalar, una opción para renovar la app automáticamente. Según su página de preguntas frecuentes, para que funcione hace falta una computadora con Sideloadly y el iPhone conectado por USB, o en la misma red Wi-Fi si se activó la conexión por Wi-Fi; además, el iPhone debe tener la pantalla encendida para ser detectado, y a veces hay que abrir iTunes. Si no se cumple, se renueva a mano como se explicó arriba.

## Fuentes

- [Preguntas frecuentes de Sideloadly](https://sideloadly.io/faq): límite de 7 días, máximo de 3 apps, renovación automática, el perfil de confianza, el Modo de desarrollador y el envío de la contraseña solo a Apple.
- [Apple: confiar en una app empresarial](https://support.apple.com/es-lamr/118254): la página de Apple donde se documenta el paso de **Confiar** y, en iOS 18 o posterior, **Permitir y reiniciar**.
- [Microsoft: Get-FileHash](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash): el cmdlet calcula la huella de un archivo y usa SHA256 por omisión.
