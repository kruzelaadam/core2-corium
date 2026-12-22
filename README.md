# Corium

Corium is an alternative firmware for the **Suunto Core 2**. It is not a firmware image. It is a set of patches that you apply to **your own copy** of the official Suunto Core 2 Application firmware **1.14.2**. The result is **Corium 1.4.2**.

Corium keeps everything the original watch does. On top of that it adds three alarms and a Nap Alarm, automatic DST, Zulu time, a temperature-compensated clock and a stopwatch with laps and splits. It also adds a repeating countdown, a big barometer graph, an altitude alarm, apps (storm distance, tide wave, Unix time), many more bottom-line views and display, backlight and sound settings.

- **[FEATURES.md](FEATURES.md)**: what every feature does and how to use it on the watch.
- **[CHANGELOG.md](CHANGELOG.md)**: release notes of every Corium version.
- **[docs/Patches.md](docs/Patches.md)**: technical documentation of every patch, the image format and the porting guide (in Czech).

## Copyright and disclaimer

- This repository contains **no Suunto firmware**: no binaries, memory dumps, keys or proprietary libraries. It holds only original patch source code (Thumb assembler), build scripts and documentation. The patch sources contain firmware **addresses**, not firmware code.
- The build reads your official image at build time. It copies a few tables (strings, menus) out of it into `patches/gen/`, which is ignored by git. **Never commit or publish the official firmware, the `patches/gen/` folder or a built Corium image.**
- Corium is an independent project. It is not affiliated with or endorsed by Suunto. All trademarks belong to their owners.
- **Use it entirely at your own risk.** The software is provided "as is", without any warranty. Flashing modified firmware can make the watch unusable and may void the warranty. The authors accept no liability for damaged watches, lost data or any other consequence.

## What you need

| What | Version / note |
|---|---|
| Suunto Core 2 | running official firmware **1.14.2** (package `Explorer-fw_1.14.2`, Bootloader 1.0.44, Bluetooth 1.0.54) |
| Official Application image | `Application_v1.14.2.bin` from the official 1.14.2 OTA package, **276 749 bytes, md5 `01c2e00704af2486c403ebfcf05da985`** |
| Official OTA package (only to build a ZIP) | `Explorer-fw_1.14.2-A-5174928.zip`, md5 `fdaa98792f3c3daf081a172cf216a2c5` |
| Python | 3.10 or newer, standard library only |
| Arm GNU Toolchain | `arm-none-eabi-as`, `ld`, `objcopy`, `nm` (tested with 14.2.Rel1) on `PATH`, or set `ARM_TOOLCHAIN` to its `bin` folder |
| Flasher | [Core 2 OTA Flasher](https://github.com/kruzelaadam/core2-ota-flasher) (Suunto Core 2 Flasher II, version 0.4.4) |

You have to get the official package yourself. For example, Flasher II can download it from Suunto's catalog on your phone. `Application_v1.14.2.bin` is one of the files inside the ZIP. Check its md5 before you build: the patches are written for this exact image.

## Building Corium 1.4.2

### 1. Extract the official Application image

```sh
mkdir -p work
unzip -j Explorer-fw_1.14.2-A-5174928.zip Application_v1.14.2.bin -d work
md5sum work/Application_v1.14.2.bin     # must be 01c2e00704af2486c403ebfcf05da985
```

### 2. Build the Corium image

```sh
python patches/build_corium.py \
    --app work/Application_v1.14.2.bin \
    --port 1_14_2 \
    --out work/Application_v1.14.2-corium142.bin \
    --version-text "Corium 1.4.2"
```

The script does the following:

1. Reads every firmware address from `patches/port_1_14_2.py`.
2. Copies the tables it extends out of your image into `patches/gen/`.
3. Assembles `patches/corium.s` (which includes `corium_b.s` and `corium_c.s`) into a code cave appended after the original code.
4. Rewrites every patch site.
5. Re-seals the image (CRC32 trailer, end pointer).

Before writing, it checks every patch site against its expected original value. A different or already modified input therefore stops with an error instead of producing a broken image.

Expected result with the toolchain above:

```
wrote work/Application_v1.14.2-corium142.bin len 319016 cave 0x5590C end 0x5FE24 md5 9bf88351c2e7e42500909fd01c147a73
```

The version shown in `Settings > General > About` comes from `--version-text`. Keep `"Corium 1.4.2"`. The firmware version word at offset `0x34` is never changed.

### 3. (Optional) Build and check an OTA ZIP

Flasher II can flash the `.bin` directly and builds the package itself. If you want a complete ZIP instead:

```sh
python scripts/rebuild_application_zip.py \
    --base Explorer-fw_1.14.2-A-5174928.zip \
    --app work/Application_v1.14.2-corium142.bin \
    --out work/Explorer-fw_1.14.3-corium142.zip \
    --offer-version 1.14.3 --no-seal

python scripts/validate_package.py work/Explorer-fw_1.14.3-corium142.zip \
    --base Explorer-fw_1.14.2-A-5174928.zip      # must print: ok
```

The ZIP keeps Bootloader 1, Bootloader 2 and Bluetooth byte-identical to the official package. It replaces only the Application and offers it as version 1.14.3, so the watch accepts it as an update. `validate_package.py` checks the rules the bootloader enforces: length change, Epson magic, load address, unchanged version word, end pointer, CRC32 seal, part order and sizes.

### 4. Flash

1. On the watch, hold **DOWN + BACK** on the main watch face. This opens `Update` (on the official firmware, use `Settings > General > Update`).
2. Flash `Application_v1.14.2-corium142.bin` (or the ZIP) with Flasher II 0.4.4. Follow the flasher's README.
3. Make sure the Suunto app cannot connect to the watch while flashing.
4. To go back to the official firmware, flash the official 1.14.2 package with the flasher (offered under a higher version).

Corium settings are stored in free EEPROM slots, so the original settings stay intact.

## Repository layout

| Path | What it is |
|---|---|
| `patches/corium.s`, `corium_b.s`, `corium_c.s` | the Corium code (Cortex-M0+ Thumb assembler), with no hard-coded firmware addresses |
| `patches/port_1_14_2.py` | every firmware address and ID the patches use, for official 1.14.2 |
| `patches/build_corium.py` | the build: official image + port map → sealed Corium image |
| `patches/find_anchors.py` | porting helper: finds the same anchors in a newer official firmware and proposes a new `port_<ver>.py` |
| `scripts/rebuild_application_zip.py` | packs a sealed Application into an OTA ZIP based on the official package |
| `scripts/validate_package.py` | offline check of an OTA ZIP against the bootloader rules |
| `docs/Patches.md` | detailed description of every patch, RAM / EEPROM maps, porting and release rules |

Generated files (`patches/gen/`) and every `.bin` / `.zip` are ignored by git on purpose.

## Testing

Every feature was tested in a Renode model of the watch, [core2-emulator](https://github.com/kruzelaadam/core2-emulator), and then on a real Core 2.

## Porting to a newer official firmware

See section 4 of [docs/Patches.md](docs/Patches.md). In short:

1. Run `find_anchors.py --ref <1.14.2 image> --target <new image> --out patches/port_<ver>.py` to generate a new port map.
2. Resolve the anchors it cannot find.
3. Build with `--port <new>`.
4. Test in the emulator before flashing.
