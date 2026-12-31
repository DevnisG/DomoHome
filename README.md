# DomoHome

**Control local de luces Tuya y una cerradura compatible desde macOS.** DomoHome es una app nativa, bilingüe y pensada para la barra de menú, con configuración independiente para cada integración.

**v1.0.1 · 31 de diciembre de 2026 · macOS 14 o posterior**

[English](#english)

## Funciones

- Encender, apagar y alternar luces individualmente, por grupo o en conjunto.
- Controlar luces compatibles con Tuya LAN 3.3 en la red local.
- Recibir el timbre Tuya en un modal compacto con Abrir/Ignorar, también en segundo plano, y solicitar apertura manual dentro de una ventana DP9 vigente.
- Consultar una cerradura mediante la API de Tuya Cloud.
- Ejecutar acciones desde la barra de menú o con atajos de teclado globales.
- Elegir español o inglés y personalizar nombres y grupos.

La integración de luces y la de cerradura se configuran por separado. La apertura remota depende de las capacidades del modelo; algunas cerraduras requieren que primero se inicie una solicitud desde el dispositivo.

## Requisitos

- macOS 14 o posterior.
- Xcode con el SDK de macOS para compilar desde el proyecto.
- Para luces: dispositivos compatibles con Tuya LAN 3.3, accesibles en la red local, y sus IP, IDs y claves locales.
- Para cerradura: un proyecto Tuya Cloud con permisos para el dispositivo y sus credenciales.

El diseño usa Liquid Glass cuando está disponible y ofrece materiales nativos como alternativa en versiones anteriores de macOS.

## Empezar

1. Abrí `DomoHome.xcodeproj` en Xcode.
2. Seleccioná el esquema `DomoHome` y ejecutá la app.
3. En **Ajustes → Dispositivos**, agregá las luces o configurá la cerradura.
4. Asigná atajos y elegí idioma y sonido en las secciones correspondientes de Ajustes.

También podés compilar sin configurar una cuenta de firma personal:

```sh
xcodebuild -project DomoHome.xcodeproj \
  -scheme DomoHome \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

La firma y notarización necesarias para distribuir una app macOS son un paso separado de la compilación local.

## Inicio en segundo plano

Con DomoHome en Aplicaciones, activá **Ajustes → Ajustes generales → Iniciar con la Mac**. Si ya usás un lanzador externo, elegí un solo método de inicio. Al iniciar sesión quedan activos el menú, los atajos y el timbre configurado. Para abrir el panel, elegí **Mostrar** o **Ajustes** en el menú que tiene el ícono y la versión de DomoHome. Abrir la app desde Finder o volver a ejecutarla deja el panel oculto si estaba cerrado. Si DomoHome no está en ejecución, podés iniciar la app con el panel visible desde Terminal con `open -a DomoHome --args --show`.

## Siri y Atajos

En el menú de DomoHome se muestran las combinaciones asignadas a las luces y a la cerradura. Si el Llavero no está disponible, las acciones quedan deshabilitadas y las asignaciones se conservan.

Abrí **Siri y Atajos…** desde el menú o buscá esa sección en Ajustes. Elegí si «la luz» corresponde a todas las luces o a un grupo. Si ese grupo cambia de integrantes, elegilo de nuevo antes de usar Siri.

Para usar frases cortas en la Mac, creá tres atajos personales en Atajos. En cada uno agregá la acción de DomoHome del mismo nombre. Decí «Oye Siri» seguido de «Prendé la luz», «Apagá la luz» o «Abrí la puerta». Si Siri interpreta una frase como una orden de Casa, elegí un nombre distinto en Atajos.

La apertura requiere una solicitud vigente del timbre, la sesión local desbloqueada y confirmación. Si la solicitud vence o cambia mientras confirmás, DomoHome cancela la operación. Siri se configura en macOS y funciona por separado del micrófono de DomoHome.

## Comandos de voz locales

Configurá al menos una luz. Elegí **Comando de voz** en la barra de menú o asignale un atajo en **Ajustes → Atajos de teclado**. La primera vez, macOS pide acceso al reconocimiento de voz y al micrófono. Esperá a ver **Escuchando…** y decí una sola orden en el idioma de la app.

- «Prendé la luz de la cocina» si el grupo o la luz se llama Cocina.
- «Alterná escritorio» para cambiar el estado de Escritorio.
- «Apagá todas las luces» para apagar el conjunto.

Repetí el atajo o cerrá el aviso para cancelar. El micrófono se detiene al terminar la frase o después de ocho segundos. DomoHome requiere reconocimiento local disponible en la Mac, no guarda audio ni transcripciones y descarta órdenes ambiguas. Solo controla luces. La cerradura queda fuera del control por voz.

## Timbre Tuya

La recepción es opt-in y requiere preparar el helper autocontenido. Todos los accesos a Abrir, incluido ⌥ C si está asignado, validan una ventana DP9 vigente y una sesión de macOS desbloqueada, sin pedir Touch ID. El antiguo atajo Esperar solicitud ahora funciona como apertura manual alternativa. Las luces locales conservan su integración.

## Desarrollo

Las pruebas de configuración usan datos ficticios y un almacén de credenciales en memoria:

```sh
bash scripts/test-configuration.sh
```

## Licencia y autoría

Distribuido bajo la licencia [MIT](LICENSE). Copyright © 2026 Denis Gontero · [GitHub: DevnisG](https://github.com/DevnisG).

---

## English

**Control Tuya lights and a compatible smart lock from macOS.** DomoHome is a native, bilingual app with a menu bar interface and independent setup for each integration.

**v1.0.1 · December 31, 2026 · macOS 14 or later**

### Features

- Turn lights on, off, or toggle them individually, by group, or all at once.
- Control compatible Tuya LAN 3.3 lights over the local network.
- Check a lock and request an unlock through the Tuya Cloud API.
- Run actions from the menu bar or with global keyboard shortcuts.
- Choose Spanish or English and customize device names and groups.

Lights and the lock are configured independently. Remote unlocking depends on the device model; some locks require a request to be initiated at the device first.

### Requirements

- macOS 14 or later.
- Xcode with the macOS SDK to build the project.
- For lights: Tuya LAN 3.3 compatible devices reachable on the local network, with their IP addresses, device IDs, and local keys.
- For a lock: a Tuya Cloud project authorized for the device and its credentials.

Liquid Glass is used when available, with native materials as a fallback on earlier macOS versions.

### Getting started

1. Open `DomoHome.xcodeproj` in Xcode.
2. Select the `DomoHome` scheme and run the app.
3. Open **Settings → Devices** to add lights or configure a lock.
4. Set shortcuts, language, and sound in the corresponding Settings sections.

You can also build locally without a personal signing account:

```sh
xcodebuild -project DomoHome.xcodeproj \
  -scheme DomoHome \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

The signing and notarization required to distribute a macOS app are separate from a local build.

### Background launch

Move DomoHome to Applications and enable **Settings → General settings → Start at login**. Use just one startup method if you already have an external launcher. The menu, shortcuts and configured doorbell remain active at login. Choose **Show** or **Settings** in the menu with the app icon and version to open the panel. Launching from Finder or reopening the app keeps a closed panel hidden. If DomoHome is not running, use `open -a DomoHome --args --show` in Terminal to launch it with the panel visible.

### Siri and Shortcuts

The DomoHome menu shows keyboard shortcuts for lights and the lock. If Keychain is unavailable, actions are disabled and bindings are retained.

Open **Siri & Shortcuts** in the menu or Settings and choose all lights or a single group for “the light”. If group membership changes, select the group again.

For short phrases on Mac, create a personal shortcut for each DomoHome action in Shortcuts. Use matching names and say “Hey Siri” followed by “Turn on the light”, “Turn off the light” or “Open the door”. If Siri routes a phrase to Home, choose a distinct shortcut name.

Opening the door requires a current doorbell request, an unlocked local session and confirmation. A changed or expired request cancels the operation. Siri runs independently of DomoHome’s microphone.

### Local voice commands

Configure at least one light. Choose **Voice command** from the menu bar or assign a shortcut in **Settings → Keyboard shortcuts**. Allow speech recognition and microphone access on first use. Wait for **Listening…** and speak one command in the app language.

- “Turn on the kitchen lights” for a light or group named Kitchen.
- “Toggle desk” for a light or group named Desk.
- “Turn off all lights” for every light.

Press the shortcut again or close the prompt to cancel. The microphone stops after a pause or eight seconds. DomoHome requires on-device recognition, stores no audio or transcripts and ignores ambiguous commands. Voice commands only control lights and cannot unlock the door.

### Tuya doorbell

Opt-in doorbell alerts show a compact Open/Ignore panel, including while the main window is minimized or closed, using a bundled self-contained helper. All opening entry points require a current DP9 window and an unlocked macOS session, without a Touch ID prompt.

### Development

Configuration checks use synthetic data and an in-memory credential store:

```sh
bash scripts/test-configuration.sh
```

### License and author

Released under the [MIT License](LICENSE). Copyright © 2026 Denis Gontero · [GitHub: DevnisG](https://github.com/DevnisG).

---

### Inicio / Home

![DomoHome home screen](github/imgs/home.jpeg)

### Ajustes / Settings

![DomoHome settings](github/imgs/settings.jpeg)

### Alerta de Timbre / Dorbell Alert

![DomoHome dbalert](github/imgs/dorbell_alert.jpeg)

### Barra de menú / Menu bar

![DomoHome menu bar](github/imgs/menubar.png)