# How to get Corium into the watch

Corium is not offered as a finished file, because a built image contains Suunto's firmware. You build it on your own computer from your own copy of the official firmware, and then send it to your own watch.

```mermaid
flowchart LR
    A[Official firmware 1.14.2<br>your own copy] --> B[core2-corium<br>build the .bin]
    B --> C[core2-emulator<br>try it, optional]
    B --> D[core2-ota-flasher<br>send it over Bluetooth]
    C --> D
    D --> E[Your Suunto Core 2]
```

| Tool | Needed? | What for |
|---|---|---|
| **core2-corium** (this repository) | yes | builds the Corium `.bin` |
| **[core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher)** | **yes** | the Android app *Suunto Core 2 Flasher II* sends the `.bin` to the watch. The official Suunto app cannot do that |
| **[core2-emulator](https://github.com/kruzelaadam/core2-emulator)** | no, recommended | runs the `.bin` on a computer, so you can look at it before the watch gets it |

> **Read this first.** Flashing modified firmware is **at your own risk**. It can make the watch unusable and may void the warranty. Nobody from these projects is liable for damage. Please also read [What is allowed](#what-is-allowed).

## What you need

- a **Suunto Core 2** with the official firmware **1.14.2** or an older Corium, charged to about 25 % or more
- an **Android phone** with Bluetooth, paired with the watch, and the official Suunto app installed on it (the flasher uses its Bluetooth library)
- a **computer** with Python and the Arm GNU Toolchain to build Corium, and with JDK 17 to 21 and the Android SDK 35 to build the flasher

## Step 1: Build and install the flasher

There is no ready APK. Follow [Build](https://github.com/kruzelaadam/core2-ota-flasher/tree/main/android-ota-flasher-2#build) in the flasher repository and install the app on your phone. The catalog key is optional, the app has a built-in list of official versions.

## Step 2: Get your copy of the official firmware

You need `Explorer-fw_1.14.2-A-5174928.zip`, md5 `fdaa98792f3c3daf081a172cf216a2c5`. This repository does not contain it and does not link to it.

Flasher II downloads it from Suunto's server when you choose version 1.14.2, and checks it. The app keeps it in its private storage. From your own debug build you can copy it to the computer:

```sh
adb exec-out run-as cz.core2flash cat files/firmware/Explorer-fw_1.14.2-A-5174928.zip > Explorer-fw_1.14.2-A-5174928.zip
```

On Windows run this in the Command Prompt or Git Bash. Windows PowerShell damages binary files redirected with `>`. Then compare the md5.

## Step 3: Build Corium

Follow [steps 1 and 2 in the README](../README.md#1-take-the-application-out-of-the-official-package). The result is `work/Application_v1.14.2-corium203.bin`. Compare its md5 with the one in the README: when it matches, you have exactly the released Corium.

## Step 4: Try it in the emulator (optional)

1. Install [core2-emulator](https://github.com/kruzelaadam/core2-emulator#setup) and open its console in the browser.
2. Take `Bootloader1_v1.0.44.bin` and `Bootloader2_v1.0.44.bin` out of the same official package.
3. Upload both bootloaders and the Corium `.bin` together, with `boot App`.
4. Go through the setup and the screens. `Settings > General > About` must show the Corium version.

The emulator has no Bluetooth, no light, no sound and no real sensors. An image that works there can still fail on a watch, so changes of your own need the [other tests](BUILDING.md#9-testing) too.

## Step 5: Flash the watch

1. **Phone:** in Android settings turn off the **Nearby devices** permission of the Suunto app. Force stop is not enough. Keep the app installed.
2. **Flasher II:** pick your watch and the official version **1.14.2**. Leave *Flash original firmware* and *Custom ZIP* off.
3. Under **Modified Application** choose `Application_v1.14.2-corium203.bin`. Keep the form *Sealed image*, which is the default.
4. Tap **Build and Verify**. The app takes both bootloaders and Bluetooth from the official package and checks everything. When it reports an error, stop: nothing has been sent.
5. **Watch:** open the update screen. On Corium hold **DOWN + BACK** on the watch face and confirm `Bluetooth?`, on the official firmware use `Settings > General > Update`. If Update is missing there, turn Bluetooth on in the watch first.
6. Tap **Flash**, confirm the update on the watch, keep both next to each other and the app open until it shows the result.

`Settings > General > About` on the watch then shows `Corium 2.0.3`. The firmware version stays 1.14.2 on purpose, so the flasher can report *Not confirmed* even when the update worked. About is what counts.

## Step 6: After the first start

- Choose your city in `Settings > General > Location > City` and set `Time` to `By city`.
- Check your alarms, especially when you come from Corium 1.6.1 to 1.7.3.
- Turn the *Nearby devices* permission of the Suunto app on again if you use it.

## Back to the official firmware

In Flasher II choose 1.14.2, turn on **Flash original firmware** and flash. The app offers Suunto's firmware under a higher version so that the watch accepts it.

## When something goes wrong

| Problem | What to do |
|---|---|
| The flasher is blocked by another app | turn off *Nearby devices* for the Suunto app and uninstall older flashers |
| The watch does not start the download | the offered version must be higher than the installed one, and the length of the image different from the installed one |
| The watch wants to continue an older download | offer the next version in *Expert mode*, for example 1.14.4 |
| The transfer stopped | the watch checks the whole image before it uses it. Start again, and if the watch wants to continue from the middle, offer the next version as above |
| `002C.03` on the watch | the transfer of a part failed: too many failed attempts, or an image with a wrong checksum. Try again with the phone close to the watch. If it comes back, build the image again and do not edit the finished `.bin` |
| **The watch keeps crashing** | hold **all five buttons for about 15 seconds** until the update screen appears, then flash again. It is a function of the original firmware |
| An old crash screen after flashing | it stays in memory over a restart and an update. Hold all five buttons for about 30 seconds to clear it, or restart the watch with the power off |

## What is allowed

This is not legal advice. The rules differ between countries, and you are responsible for following yours and Suunto's terms.

- Use your **own watch** and your **own copy** of the official firmware, downloaded from Suunto.
- **Do not share** the official firmware, a built Corium `.bin`, an OTA ZIP or the `patches/gen/` folder, not even in a shared folder or an issue. They contain Suunto's code. Share the sources instead.
- Do not publish Suunto's app, its libraries or its catalog key.
- The Bluetooth firmware is signed by Suunto and stays untouched. Corium bypasses no signature and unlocks nothing that is paid for.
- Corium, the emulator and the flasher are independent projects. They are not affiliated with or endorsed by Suunto. All trademarks belong to their owners.
