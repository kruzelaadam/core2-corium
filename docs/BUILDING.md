# Building, changing and porting Corium

How the firmware image of the Suunto Core 2 is put together, how Corium gets into it and how to add something of your own. The build commands themselves are in the [README](../README.md#build-it-patch-it-flash-it). Notes on every single patch are in [Patches.md](Patches.md) (in Czech), facts about the watch and the original firmware in [FIRMWARE.md](FIRMWARE.md).

- [1. The Application image](#1-the-application-image)
- [2. How the build works](#2-how-the-build-works)
- [3. How a screen works](#3-how-a-screen-works)
- [4. Example: a new setting](#4-example-a-new-setting)
- [5. Example: a new app](#5-example-a-new-app)
- [6. Hooking the original code](#6-hooking-the-original-code)
- [7. Memory](#7-memory)
- [8. Rules that keep the watch from crashing](#8-rules-that-keep-the-watch-from-crashing)
- [9. Testing](#9-testing)
- [10. Porting to a newer official firmware](#10-porting-to-a-newer-official-firmware)

## 1. The Application image

The watch runs an Epson S1C31W74 (Cortex-M0+). The Application is one flat binary that is loaded at `0x12000`, so address = file offset + `0x12000`.

| Offset | Meaning | What the build does |
|---|---|---|
| `0x00` | initial stack pointer and vector table | one vector (backlight PWM) points to Corium |
| `0x1C`, `0x28` | magic `0xDA11C10C` | nothing |
| `0x20` | load address `0x12000` | nothing |
| `0x24` | end of the body, `0x12000 + length - 4` | updated |
| `0x34` | firmware version word, `0x010E0002` for 1.14.2 | **never changed** |
| last 4 bytes | CRC32 of everything before, little endian | recomputed |

CRC32 over a whole sealed file always gives `558161692`. Two more rules matter for the update:

- The length must **differ** from the original, otherwise the watch does not read the file.
- Padding is `0xA5`, never `0xFF` or `0x00`, so that it cannot be mistaken for erased flash.

The Application may use flash from `0x12000` to `0x80000`, and the firmware keeps its own data from `0x7DC00`. Corium 2.0.3 ends at `0x7DBEA`, so only **22 bytes are free**. The build stops when the image would reach the data at `0x7DC00`.

## 2. How the build works

`patches/build_corium.py` turns the official image into Corium:

1. Checks that the input is a sealed Application with the version word of the port map.
2. Loads `patches/port_<version>.py`. It has five dictionaries: `FUNC` (functions), `DATA` (tables, panels, styles), `RAM` (variables), `IDS` (string, field and EEPROM numbers) and `SITE` (places to patch).
3. Copies the tables Corium extends out of the image into `patches/gen/*.bin` and writes all addresses as `.equ` lines into `patches/gen/port.inc`.
4. Turns the text files in `patches/data/` into tables with `kdata.py`: cities, harbours, name days, the magnetic model, Czech texts and letters.
5. Assembles `corium.s`, which includes `corium_b.s` to `corium_k.s`, compiles `corium_k.c` with `gcc -Os` and links both to the *code cave*: a block appended right after the original body (`0x5590C`).
6. Checks that every pointer in the cave is aligned to 4 bytes.
7. Rewrites the patch sites and seals the image.

Every patch site goes through one of these helpers, which stop the build when the original bytes are not what they should be:

| Helper | Use |
|---|---|
| `img.put(addr, new, old, what)` | 32-bit word, usually a pointer to a table |
| `img.put16(addr, new, old, what)` | one Thumb instruction |
| `img.putraw(addr, new, old, what)` | any bytes |
| `img.putbl(addr, new_target, old_target, what)` | redirect a `BL` call |

`patches/gen/` holds tables from the official firmware. It is ignored by git and must stay out of it.

## 3. How a screen works

The watch draws its screens from tables. Corium uses the same system, so most of a new screen is data:

- A **view** is `{name, children, count}`. Children are three words each: `{handler, 0, data}`, with `HND_PANEL` for something drawn and `HND_KEYS` for the key table. The count word with `0x1e00` added makes the view return to the watch face by itself.
- A **panel** is text or a list of panels. Dynamic text is bound to a *field*: when somebody calls `notify(FIELD)`, every panel bound to it is drawn again.
- The **key table** has pairs `{function, key code}`:

| Code | Event | Code | Event |
|---|---|---|---|
| `0x01` | the view was entered or uncovered again | `0x48` | DOWN pressed |
| `0x04` | the view was left or covered | `0x49` | DOWN released |
| `0x05`, `0x06` | the view itself opened / closed | `0x4D` | DOWN repeated while held |
| `0x40` | UP pressed | `0x51` | NEXT |
| `0x41` | UP released | `0x59` | BACK |
| `0x44` | long UP | `0x5C` | automatic return |
| `0x45` | UP repeated while held | | |

- A **menu** is a list of records `{HND_OPEN, string number, view}`.
- **Strings** are numbers into a string table. Corium appends its own at `strtab` in `corium.s` and numbers them `STR_N+0`, `STR_N+1` and so on in the same order.
- The dot-matrix part is 51 × 32 pixels. The bottom row holds about 10 to 12 characters. The big digits have no letters.

## 4. Example: a new setting

Settings that choose one of several values share one editor. `General > Hold time` shows all the pieces:

1. **RAM and EEPROM.** Take a free byte of RAM and a free EEPROM address (section 7). A record needs one byte more than its data, for the checksum.

   ```python
   # port_1_14_2.py, IDS
   "EE_HOLD":         0x2B6,    # Hold time index + checksum
   ```
   ```asm
   .equ HOLD_IX,     NX_RAM+129
   hdRec:      .word 1, HOLD_IX, hdDefault, EE_HOLD   @ {size, variable, default, EEPROM address}
   hdDefault:  .byte 1
   ```
2. **Loading.** Call `persLoad` with the record in one of the `boot_*` functions and replace a value out of range with the default.
3. **The choices**, as strings:

   ```asm
   hdWords:    .word hd10Str, hd15Str, hd20Str, hd25Str
   ```
4. **The editor.** Add a line at the end of `geDesc` in `corium.s`: `{variable, record, highest index, choices, kind}`. Kind 0 shows words, 1 and 2 show numbers with a unit.

   ```asm
   .word HOLD_IX, hdRec, 3,       hdWords, 0
   ```
5. **The screen**, with one macro and a list of what it draws. Its enter function only sets the number of the line in `geDesc`.

   ```asm
   GE_VIEW hd, ge_enter_hd, STR_HOLD
   hdPanel:     .word 2, nmhdView, hdPanelList, 2
   hdPanelList: .word hdTitle, geWord
   ```
6. **The title.** Append the string to `strtab` and add its `STR_…` number.
7. **The menu item**, in the list of the menu it belongs to, mostly a folder in `corium_j.s`:

   ```asm
   .word HND_OPEN, STR_HOLD, hdView
   ```

UP, DOWN, NEXT, BACK, the beep, blinking and saving come with the shared editor. Your code only reads `HOLD_IX`.

A Czech text is one line `English|Czech` in `patches/data/czech.txt`. `kdata.py` prints what is too wide, texts without a translation are listed in `gen/cz_missing.txt`.

## 5. Example: a new app

`Apps > Tally` in `corium_d.s` is the shortest complete app. It has:

- a view `tlView` with a frame, a panel, a key table and the arrows next to the buttons that do something,
- a panel with a title and two texts made with the `TXTP` macro. Type `T_FN` calls your own function to print the text,
- handlers for `0x01` (enter), `0x04` (exit), UP, DOWN and long UP. BACK and the automatic return use the shared `cal_back` and `cal_top`.

```asm
tlView:     .word nmTlView, tlCh, 6                 @ no automatic return
tlKeys:
    .word tl_enter,    0x01
    .word tl_exit,     0x04
    .word tl_up_press, 0x40
    .word tl_up_rel,   0x41
    .word tl_reset,    0x44
    .word tl_dn,       0x48
    .word tl_dn,       0x4d
    .word cal_back,    0x59
    .word cal_top,     0x5c

tl_mid_r:                        @ prints the big number
    push    {lr}
    ldr     r3, =TALLY
    ldr     r0, [r3]
    movs    r1, #1
    bl      pnum
    pop     {pc}
```

Then add the title string and one line to the folder it belongs to in `corium_j.s` (`Clocks`, `Outdoor`, `Sensors`, `Counters`, `Utility`). After changing a value, call `notify` with `FIELD` to draw it again.

An app that measures something has to stop measuring on `0x04`, or it drains the battery.

## 6. Hooking the original code

1. Find the `BL` instruction or the table pointer you want to change. The emulator with a debugger, or a disassembler such as `arm-none-eabi-objdump -b binary -marm -Mforce-thumb --adjust-vma=0x12000 -D`, shows where a function is called from.
2. Give the place a name in `SITE` and the original function a name in `FUNC`.
3. Redirect it in `build_corium.py`:

   ```python
   img.putbl(S["BL_STORM_OPEN"], sym["stm_open"], F["STORM_OPEN"], "storm alarm screen stays until confirmed")
   ```
4. Your function does its work and then calls or jumps to the original one. Keep `r4` to `r7` and return what the caller expects.
5. Add a search rule to `find_anchors.py`, so that the place can be found in the next firmware.

## 7. Memory

| Area | Use |
|---|---|
| flash `0x5590C` and up | Corium code and tables |
| `FREE_RAM` = `0x20003AE0` | Corium variables, 672 bytes at the bottom of the stack area |
| `NX_RAM` = `0x2001D900` | 832 bytes for functions since 1.7.2 |
| `0x2001DC40` | view stack with 10 places, the original has 7 |
| `0x2001DC80` | 256 bytes of `corium_k.c`: city, time zone, alarms, cycles |
| `0x20005FD0` to `0x2001D900` | history and logs. Survive a restart, not a battery change |
| EEPROM `0x1E0` to `0x2EF` | Corium settings. The original ones end at `0x1A1` |

None of this RAM is cleared by the original start code. `early_init` in `corium_f.s` clears the Corium blocks first thing after reset, so a new variable has to lie inside one of them.

The maps of all used bytes are in sections 2.2 and 2.3 of [Patches.md](Patches.md) and in the headers of the `.s` files. EEPROM wears out: store settings there, not counters or measurements.

## 8. Rules that keep the watch from crashing

- **Nothing the firmware writes to may point into flash.** Select panels and editors write into their data. The emulator lets such a write pass, the real watch stops with a HardFault.
- **Align words to 4 bytes.** Cortex-M0+ faults on unaligned access, the emulator does not. Put `.align 2` after strings and bytes.
- **Place `.ltorg`** often enough, literals reach only about 1 KB.
- `ldrsb` and `ldrsh` exist only with a register offset. The firmware's `DIVMOD` is unsigned and its `PRINT_NUM` takes 16 bits.
- Data shared with an interrupt is read and written with interrupts disabled.
- `0x01` can arrive repeatedly, for example after an alarm covered the screen. Do not reset the state of an app there, use `0x05`.
- The view stack has 10 places and one has to stay free for an alarm.
- A long calculation has to ask for the fast clock (`CLK_REQ`, `CLK_REL`) and feed the watchdog (`WDT_KICK`). At 32 kHz more than about 150,000 instructions risk a restart.
- A key handler gets its own address in `r0` and the key in `r1`. Nothing else is set.
- Never change the version word at `0x34`, the bootloaders or the Bluetooth part.

## 9. Testing

Use [core2-emulator](https://github.com/kruzelaadam/core2-emulator) with your own images. Before flashing check at least:

1. **Every new screen** opens, reacts to all five buttons and leaves nothing behind on the display.
2. **No writes to flash**: read `0x12000 .. 0x12000 + length` back from the running emulator and compare it with the `.bin`. There must be no difference.
3. **Stack**: read RAM from the end of the Corium variables up to the initial stack pointer. At least 1 KB should stay untouched.
4. **An alarm over your screen**, locked buttons, leaving with long BACK and a restart.
5. **Strict memory**: load `scripts/strict_memory.cs` from the emulator and go through all screens. The report must contain only `alive`.
6. **Garbage at the start**: fill the RAM with random bytes before a reset, and the EEPROM records with random values that have a valid checksum. Both crashes that Corium ever caused on a real watch would have been found by points 5 and 6.
7. `python patches/check_handlers.py <image>` ends with `suspicious 0` (after a build, needs `pip install capstone`).
8. `validate_package.py` prints `ok`.

The emulator has no Bluetooth and no real magnetic field, so check those on the watch.

## 10. Porting to a newer official firmware

1. Take the new Application out of its official package.
2. Let the tool find the known places in it:

   ```sh
   python patches/find_anchors.py \
       --ref work/Application_v1.14.2.bin --ref-port 1_14_2 \
       --target work/Application_vX.Y.Z.bin \
       --out patches/port_X_Y_Z.py
   ```

   It searches by the names of screens in the image, by code signatures that ignore call targets, and by the literals next to them.
3. Go through everything marked `TODO` or `MANUAL`. `FREE_RAM` always has to be checked by hand: it must lie above the variables of the firmware and well below the used stack. Check also that the original settings do not reach into EEPROM `0x1E0` and up.
4. Build with `--port X_Y_Z`. The build stops at the first place that does not match.
5. Test everything again (section 9). Some things can change without the code around them changing, for example the meaning of a variable.

To check the tool itself, run it against the known firmware:

```sh
python patches/find_anchors.py --ref work/Application_v1.14.2.bin \
    --target work/Application_v1.14.2.bin --verify-port 1_14_2
```

It finds 573 of 575 entries. `FREE_RAM` is manual and four known differences are reported: `BEEP_PAT`, `AX_EXCL`, `IRQ_PWM_PRIO` and `BL_IOSC_CAL`. The tool has not been used on another firmware version yet.
