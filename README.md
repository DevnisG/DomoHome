# DomoHome

**Control local de luces Tuya y una cerradura compatible desde macOS.** DomoHome es una app nativa, bilingüe y pensada para la barra de menú, con configuración independiente para cada integración.

**v1.0.1 · compilación 8 · 31 de diciembre de 2026 · macOS 14 o posterior**

[English](#english)

## Funciones

- Encender, apagar y alternar luces individualmente, por grupo o en conjunto.
- Controlar luces compatibles con Tuya LAN 3.3 en la red local.
- Recibir el timbre Tuya en un modal compacto con Abrir/Ignorar, también en segundo plano, y solicitar apertura manual dentro de una ventana DP9 vigente.
- Consultar una cerradura mediante la API de Tuya Cloud.
- Iniciar en segundo plano y ver el ícono, la versión y los atajos globales en el menú.
- Controlar las luces con la voz y usar Siri y Atajos para las luces y la cerradura.
- Elegir español o inglés y personalizar nombres y grupos.

La integración de luces y la de cerradura se configuran por separado. La apertura remota depende de las capacidades del modelo; algunas cerraduras requieren que primero se inicie una solicitud desde el dispositivo.

## Requisitos

- macOS 14 o posterior.
- Para compilar desde el código fuente, Xcode con el SDK de macOS y el [SDK de .NET 10 fijado para el servicio del timbre](Helpers/TuyaMessageService/global.json).
- Para luces: dispositivos compatibles con Tuya LAN 3.3, accesibles en la red local, y sus IP, IDs y claves locales.
- Para cerradura: un proyecto Tuya Cloud con permisos para el dispositivo y sus credenciales.

El diseño usa Liquid Glass cuando está disponible y ofrece materiales nativos como alternativa en versiones anteriores de macOS.

## Instalación desde el código fuente

Seguí los pasos de [Desarrollo](#desarrollo). Para uso local, elegí **Sign to Run Locally** en Xcode y compilá el esquema **DomoHome**. En **Product → Show Build Folder in Finder**, buscá `DomoHome.app` dentro de **Products** y copiala a `~/Applications` o `/Applications`. Si ya tenés una copia, cerrala desde **Salir** en la barra de menú antes de reemplazarla.

## Primer inicio

1. Abrí DomoHome y buscá su ícono en la barra de menú. La ventana queda cerrada incluso si volvés a abrir la app desde Finder.
2. Elegí **Mostrar** para abrir el panel o **Ajustes → Dispositivos** para agregar luces y configurar la cerradura.
3. En **Ajustes → Atajos de teclado**, asigná las combinaciones que querés ver junto a las acciones del menú.

## Inicio en segundo plano

Con DomoHome en Aplicaciones, activá **Ajustes → Ajustes generales → Iniciar con la Mac**. Si ya usás un lanzador externo, elegí un solo método. Al iniciar sesión quedan activos el menú, los atajos y el timbre configurado. Si DomoHome está cerrada, podés iniciarla con el panel visible con `open -a DomoHome --args --show`.

## Siri y Atajos

En el menú de DomoHome se muestran las combinaciones asignadas a las luces y a la cerradura. Si el Llavero no está disponible, las acciones quedan deshabilitadas y las asignaciones se conservan.

Abrí **Siri y Atajos…** desde el menú o buscá esa sección en Ajustes. Elegí si «la luz» corresponde a todas las luces o a un grupo. Si ese grupo cambia de integrantes, elegilo de nuevo antes de usar Siri.

Las frases integradas incluyen el nombre de la app. Para omitirlo, creá un atajo personal por acción en Atajos. Usá el nombre de la primera columna y agregá la acción de DomoHome del mismo nombre.

| Atajo personal | Frase integrada | Frase con el atajo personal |
| --- | --- | --- |
| Prendé la luz | Oye Siri, prendé la luz con DomoHome | Oye Siri, prendé la luz |
| Apagá la luz | Oye Siri, apagá la luz con DomoHome | Oye Siri, apagá la luz |
| Abrí la puerta | Oye Siri, abrí la puerta con DomoHome | Oye Siri, abrí la puerta |

Si Siri interpreta una frase como una orden de Casa, elegí un nombre distinto en Atajos.

La apertura requiere una solicitud vigente del timbre, la sesión local desbloqueada y confirmación. Si la solicitud vence o cambia mientras confirmás, DomoHome cancela la operación. Siri se configura en macOS y funciona por separado del micrófono de DomoHome.

## Comandos de voz locales

Configurá al menos una luz. Elegí **Comando de voz** en la barra de menú o asignale un atajo en **Ajustes → Atajos de teclado**. La primera vez, macOS pide acceso al reconocimiento de voz y al micrófono. Esperá a ver **Escuchando…** y decí una sola orden en el idioma de la app.

- «Prendé la luz de la cocina» si el grupo o la luz se llama Cocina.
- «Alterná escritorio» para cambiar el estado de Escritorio.
- «Apagá todas las luces» para apagar el conjunto.

Repetí el atajo o cerrá el aviso para cancelar. El micrófono se detiene al terminar la frase o después de ocho segundos. DomoHome requiere reconocimiento local disponible en la Mac, no guarda audio ni transcripciones y descarta órdenes ambiguas. El micrófono de DomoHome solo controla luces. Para solicitar la apertura de la puerta por voz, usá Siri.

## Timbre Tuya

La recepción del timbre es opcional. El ZIP de distribución incluye el servicio necesario. Para abrir desde el aviso, el menú o un atajo de teclado, necesitás una solicitud vigente del timbre (DP9) y una sesión de macOS desbloqueada.

## Desarrollo

Desde la raíz del proyecto, prepará el servicio del timbre y abrí el esquema **DomoHome** en Xcode. En una Mac Intel, reemplazá `osx-arm64` por `osx-x64`.

```sh
bash scripts/build-tuya-helper.sh osx-arm64
open DomoHome.xcodeproj
```

Para comprobar la compilación sin una cuenta de firma personal, ejecutá este comando. Para ejecutar la app, usá la opción de firma local indicada arriba.

```sh
xcodebuild -project DomoHome.xcodeproj -scheme DomoHome \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

Las pruebas usan datos ficticios. El último comando verifica una copia local de Release, el servicio del timbre, las acciones de Siri y la suma SHA-256 de un ZIP temporal. Ajustá la ruta si instalaste la app en otra carpeta.

```sh
bash scripts/test-configuration.sh
bash scripts/test-doorbell-process.sh
bash scripts/package-release.sh --test-archive "$HOME/Applications/DomoHome.app"
```

### Distribución con Developer ID

Configurá `DOMOHOME_SIGNING_IDENTITY` con una identidad Developer ID Application y `DOMOHOME_NOTARY_PROFILE` con el perfil de notarización del Llavero. Usá una carpeta nueva fuera del repositorio. La auditoría requiere Gitleaks.

```sh
bash scripts/audit-secrets.sh
bash scripts/package-release.sh "$HOME/DomoHome-1.0.1"
```

El script usa Apple Silicon por defecto. Si configuraste el perfil de notarización, envía la app a Apple, adjunta el comprobante y verifica el resultado. Después genera `DomoHome-1.0.1-arm64.zip` y su archivo `.sha256`.

## Licencia y autoría

Distribuido bajo la licencia [MIT](LICENSE). Copyright © 2026 Denis Gontero · [GitHub: DevnisG](https://github.com/DevnisG).

---

## English

**Control Tuya lights and a compatible smart lock from macOS.** DomoHome is a native, bilingual app with a menu bar interface and independent setup for each integration.

**v1.0.1 · build 8 · December 31, 2026 · macOS 14 or later**

### Features

- Turn lights on, off, or toggle them individually, by group, or all at once.
- Control compatible Tuya LAN 3.3 lights over the local network.
- Check a lock and request an unlock through the Tuya Cloud API.
- Start in the background and see the app icon, version and global shortcuts in the menu.
- Control lights with local voice commands and use Siri and Shortcuts for lights and the lock.
- Receive doorbell alerts with Open and Ignore actions even when the main panel is closed.
- Choose Spanish or English and customize device names and groups.

Lights and the lock are configured independently. Remote unlocking depends on the device model; some locks require a request to be initiated at the device first.

### Requirements

- macOS 14 or later.
- Building from source requires Xcode with the macOS SDK and the [.NET 10 SDK pinned for the doorbell helper](Helpers/TuyaMessageService/global.json).
- For lights: Tuya LAN 3.3 compatible devices reachable on the local network, with their IP addresses, device IDs, and local keys.
- For a lock: a Tuya Cloud project authorized for the device and its credentials.

Liquid Glass is used when available, with native materials as a fallback on earlier macOS versions.

### Install from source

Follow the [development steps](#development). For local use, select **Sign to Run Locally** in Xcode and build the **DomoHome** scheme. Choose **Product → Show Build Folder in Finder**, locate `DomoHome.app` under **Products** and copy it to `~/Applications` or `/Applications`. If you already have a copy, choose **Quit** from its menu bar icon before replacing it.

### First launch

1. Open DomoHome and look for its menu bar icon. The panel stays closed even if you reopen the app from Finder.
2. Choose **Show** to open the panel or **Settings → Devices** to add lights and configure the lock.
3. Assign shortcuts in **Settings → Keyboard shortcuts**. The menu displays them next to their actions.

### Background launch

Move DomoHome to Applications and enable **Settings → General settings → Start at login**. Use just one startup method if you already have an external launcher. The menu, shortcuts and configured doorbell remain active at login. If DomoHome is not running, use `open -a DomoHome --args --show` to start it with the panel visible.

### Siri and Shortcuts

The DomoHome menu shows keyboard shortcuts for lights and the lock. If Keychain is unavailable, actions are disabled and bindings are retained.

Open **Siri & Shortcuts** in the menu or Settings and choose all lights or a single group for “the light”. If group membership changes, select the group again.

Built-in phrases include the app name. To leave it out, create one personal shortcut per action in Shortcuts. Use the first column for the shortcut name and add the matching DomoHome action.

| Personal shortcut | Built-in phrase | Personal shortcut phrase |
| --- | --- | --- |
| Turn on the light | Hey Siri, turn on the light with DomoHome | Hey Siri, turn on the light |
| Turn off the light | Hey Siri, turn off the light with DomoHome | Hey Siri, turn off the light |
| Open the door | Hey Siri, open the door with DomoHome | Hey Siri, open the door |

If Siri routes a phrase to Home, choose a distinct shortcut name.

Opening the door requires a current doorbell request, an unlocked local session and confirmation. A changed or expired request cancels the operation. Siri runs independently of DomoHome’s microphone.

### Local voice commands

Configure at least one light. Choose **Voice command** from the menu bar or assign a shortcut in **Settings → Keyboard shortcuts**. Allow speech recognition and microphone access on first use. Wait for **Listening…** and speak one command in the app language.

- “Turn on the kitchen lights” for a light or group named Kitchen.
- “Toggle desk” for a light or group named Desk.
- “Turn off all lights” for every light.

Press the shortcut again or close the prompt to cancel. The microphone stops after a pause or eight seconds. DomoHome requires on-device recognition, stores no audio or transcripts and ignores ambiguous commands. The in-app microphone controls lights only. Use Siri to request an unlock by voice.

### Tuya doorbell

Doorbell alerts are optional. The distribution ZIP includes the helper. Opening the door from an alert, the menu or a keyboard shortcut requires an active doorbell request (DP9) and an unlocked macOS session.

### Development

From the project root, build the doorbell helper and open the **DomoHome** scheme in Xcode. Use `osx-x64` on Intel Macs.

```sh
bash scripts/build-tuya-helper.sh osx-arm64
open DomoHome.xcodeproj
```

To check the build without a personal signing account, run the following command. To run the app, use the local signing option above.

```sh
xcodebuild -project DomoHome.xcodeproj -scheme DomoHome \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

The tests use synthetic data. The last command checks a local Release build, its doorbell helper, its Siri actions and the SHA-256 checksum of a temporary ZIP. Adjust the path if you installed the app elsewhere.

```sh
bash scripts/test-configuration.sh
bash scripts/test-doorbell-process.sh
bash scripts/package-release.sh --test-archive "$HOME/Applications/DomoHome.app"
```

#### Distribution with Developer ID

Set `DOMOHOME_SIGNING_IDENTITY` to a Developer ID Application identity and `DOMOHOME_NOTARY_PROFILE` to the notarization profile in Keychain. Use a new directory outside the repository. The audit requires Gitleaks.

```sh
bash scripts/audit-secrets.sh
bash scripts/package-release.sh "$HOME/DomoHome-1.0.1"
```

The default target is Apple Silicon. With the notarization profile configured, the script submits the app to Apple, staples the ticket and verifies the result. It then creates `DomoHome-1.0.1-arm64.zip` and its `.sha256` file.

### License and author

Released under the [MIT License](LICENSE). Copyright © 2026 Denis Gontero · [GitHub: DevnisG](https://github.com/DevnisG).

---

### Inicio / Home

![DomoHome home screen](github/imgs/home.jpeg)

### Ajustes / Settings

![DomoHome settings](github/imgs/settings.jpeg)

### Alerta de Timbre / Doorbell Alert

![DomoHome dbalert](github/imgs/dorbell_alert.jpeg)

### Barra de menú / Menu bar

![DomoHome menu bar](github/imgs/menubar.png)
