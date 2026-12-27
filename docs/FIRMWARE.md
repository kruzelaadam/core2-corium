# The Suunto Core 2 inside: hardware and original firmware

What is known about the watch and its official Application firmware **1.14.2**. It was found by reading the firmware image, by running it in the [emulator](https://github.com/kruzelaadam/core2-emulator) and by flashing real watches. It describes behaviour, addresses and formats. It contains no firmware code.

The hardware has its own, more detailed documentation in [core2-hardware](https://github.com/kruzelaadam/core2-hardware), including the link between the two chips and the bootloaders. This document keeps to what is needed for changing the firmware.

All addresses are valid for 1.14.2 only. The complete machine-readable map with several hundred names is [`patches/port_1_14_2.py`](../patches/port_1_14_2.py), and the registers of the Epson chip are described in the [emulator README](https://github.com/kruzelaadam/core2-emulator#hardware). Statements marked *estimate* or *unconfirmed* were not measured on a watch.

- [1. Hardware](#1-hardware)
- [2. Memory](#2-memory)
- [3. Update package and boot](#3-update-package-and-boot)
- [4. Clock, sleep and power](#4-clock-sleep-and-power)
- [5. Display and screen system](#5-display-and-screen-system)
- [6. Buttons](#6-buttons)
- [7. Settings in EEPROM](#7-settings-in-eeprom)
- [8. Sensors](#8-sensors)
- [9. Alarms and sounds](#9-alarms-and-sounds)
- [10. Backlight](#10-backlight)
- [11. Battery](#11-battery)
- [12. Bluetooth and time from the phone](#12-bluetooth-and-time-from-the-phone)
- [13. Crashes, the test menu and the way out](#13-crashes-the-test-menu-and-the-way-out)
- [14. Traps](#14-traps)

## 1. Hardware

| Part | What it is |
|---|---|
| Main processor | Epson **S1C31W74** (die mark C31W74201), Cortex-M0+, up to 21 MHz (its internal oscillator gives up to 20 MHz), 512 KiB flash, 128 KiB RAM, LCD controller, clock with a 32.768 kHz crystal |
| Bluetooth | Nordic **nRF54L10**, its own flash and its own signed firmware with MCUboot |
| Display | segment glass, 72 segments × 32 commons: a dot matrix of 51 × 32 pixels in three bands, a ring of 120 marks and icons |
| Pressure and temperature | ST **LPS27HHW** (I2C `0x5C`) |
| Magnetometer | Bosch **BMM350** (I2C `0x14`) |
| Motion | Bosch **BMI270** (I2C `0x68`), accelerometer and gyroscope: steps and the wrist-raise gesture are detected by the sensor itself |
| Settings memory | 24xx512 I2C EEPROM, 64 KiB (I2C `0x50`) |
| Light | red and green backlight, dimmed by software (see [Backlight](#10-backlight)) |
| Sound | buzzer, tone on P1.0. P5.4 to P5.6 are high while it sounds |
| Battery | CR3032 coin cell, about 500 mAh nominal |

Inside the firmware the watch is called **Explorer**.

## 2. Memory

| Address | Contents |
|---|---|
| `0x00000000` | first stage, which runs after a reset. It is not in any package. The boot record lies in its area at `0x1D00` and `0x1E00` |
| `0x00002000` | Bootloader 1 (1.0.44) |
| `0x0000A000` | Bootloader 2 (1.0.44), the same program built for another address |
| `0x00012000` | Application. The official one ends at `0x5590C` |
| `0x0007DC00` to `0x0007FFFF` | data the firmware keeps in flash, for example factory data. Never write over it |
| `0x20000000` | variables, `.bss` ends at `0x20003AC4` |
| `0x20003AC4` to `0x20003ADF` | crash record |
| `0x20003AE0` to `0x20004AE0` | stack, 4 KiB. The original firmware uses only its upper part |
| above `0x20005FD0` | mostly unused by the original. Corium keeps history and logs there and its own blocks from `0x2001D900` |
| `0x20200000` | display RAM, two buffers of 512 bytes |

RAM is **not cleared** by a reset, by the bootloader or by flashing. The start code clears only `.bss`.

## 3. Update package and boot

An official update is a ZIP with four parts and `firmwareDescription.json`, which must be the last entry.

| Type | File | Loaded at |
|---|---|---|
| 0 | `Bootloader1_v1.0.44.bin` | `0x2000` |
| 1 | `Bootloader2_v1.0.44.bin` | `0xA000` |
| 2 | `Application_v1.14.2.bin` | `0x12000` |
| 3 | `Bluetooth_v1.0.54.zip` | Nordic chip, a signed MCUboot image |

The JSON has `meta.file_count` = 4, `meta.package_version` and for every part `type`, `version`, `filename`, `size` and `crc32`. The order in the ZIP is the order in the JSON.

**Header of an Epson image**

| Offset | Meaning |
|---|---|
| `0x00` | initial stack pointer, then the vector table |
| `0x1C`, `0x28` | magic `0xDA11C10C` |
| `0x20` | load address |
| `0x24` | load address + length − 4, the address of the trailer |
| `0x34` | version, `major << 24 | minor << 16 | patch` |
| last 4 bytes | CRC-32 (the zlib one) of everything before, little endian |

- The CRC-32 of a whole sealed file is therefore always `558161692` (`0x2144DF1C`), and that is also the `crc32` of all three Epson parts in the JSON.
- The Application is protected by this checksum, not by a signature. The Bluetooth image **is** signed, so it can only be passed on unchanged.
- Only one of the two bootloaders is active, the other is a spare that receives the next version. The active one is written in the boot record. How they work is described in [Bootloaders](https://github.com/kruzelaadam/core2-hardware/blob/main/docs/bootloaders.md).
- The bootloader computes the CRC over the received Application without its last 4 bytes and compares it with them (in Bootloader 1 the routines at `0x2C16` and `0x3350`). Nothing may follow the trailer.
- The watch asks for the parts it wants. The running Application accepts only an offer with a **newer** version. The bootloader then writes the Application when the offered version is **different** from the recorded one, or when the image in flash is damaged.
- Give a modified Application a **different length** than the installed one. In early attempts an image of the same length was not read. The reason was not found: the bootloader itself compares versions and checksums, not lengths.
- Do not change the version word at `0x34`. The higher version belongs only to the JSON.
- `Err.002C.03` on the display: `002C` is the version of the active bootloader (44, so 1.0.44) and `03` is the reason. It means that a part could not be transferred: too many failed attempts, or an image with a wrong checksum. The usual cause of a wrong checksum is an edit after the image was sealed. `02` would mean that the list of offered versions did not arrive or lacks a needed part.
- A version shown on the watch does not prove that the Application was written. The log of the transfer does: the blocks of type 2 have to add up to its whole length.

The rules are implemented in [`rebuild_application_zip.py`](../scripts/rebuild_application_zip.py) and [`validate_package.py`](../scripts/validate_package.py). The transfer itself is described in [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher).

## 4. Clock, sleep and power

- The clock runs from the 1 s interrupt of the real-time counter. It adds to raw seconds at `0x20003A87`, and the main loop turns them into the date and time at `0x2000016C`: `u16` year, then month, day, hour, minute, second as bytes. The calendar registers of the chip are never read.
- The firmware sleeps in its main loop. A counter at `0x20003AB4` says how many parts need the fast clock. When it is 0, the chip goes down to 32 kHz.
- The watchdog restarts the watch after about 8 s. A long calculation needs the fast clock (`CLK_REQ`, `CLK_REL`) and has to feed the watchdog (`WDT_KICK`).

**Work of the processor**, measured in the emulator as instructions per second, average values:

| State | Original 1.14.2 | Corium 2.0.3 |
|---|---|---|
| watch face, bottom row without seconds | 9,100 to 10,100 | 11,100 |
| watch face with seconds | 15,500 | 16,250 |
| ALTI | 20,400 | 22,000 |
| BARO | 19,000 | 9,400 |
| Compass running | 8,300 | 17,300, with Tilt 3D 53,000 |
| DIVE | 30,600 | 29,400 |
| light below 100 % | 292,000 | 303,000 |
| log every 60 s / every 1 s | – | 38,800 / 61,900 |
| G-meter / Level / Variometer | – | 132,000 / 121,000 / 97,000 |
| an alarm rings | | about 390,000 |

This is work of the processor, **not current**. The emulator cannot measure sensors, display, light or buzzer. From the datasheet of the chip (150 to 250 µA per MHz) 1,000 instructions per second are roughly 0.4 µA, *estimate*.

## 5. Display and screen system

- Three bands of the dot matrix: rows 2 to 8, 9 to 22 and 24 to 30. Row 23 is the line under ALTI, BARO, COMP and DIVE. The words themselves are printed on the glass.
- Everything is drawn from tables. A **view** has children: panels, key tables, frames, arrows. A **panel** is a label, a text with values, a select panel or a list of panels. [BUILDING.md](BUILDING.md#3-how-a-screen-works) explains how to make one.
- Values are **fields** with numbers. `notify(field)` redraws every panel bound to it. The table of fields is reached through `0x20000000`, with 12 bytes for each: size, getter, address.
- Texts are numbers into a table of 325 strings at `0x3B4A8`. Values are put into them by a formatter with typed arguments.
- The original stack of views has **7 places** (`0x20003260`). When it is full, a new screen silently does not open, and that includes a ringing alarm. Corium moves it and has 10.
- The mode is a byte at `0x200039BA`: 0 TIME, 1 ALTI, 2 BARO, 3 COMP, 4 DIVE, 5 Tools.
- The bottom row of the watch face is a list of seven views in the original: seconds, dual time, sunrise and sunset, steps, moon, countdown, stopwatch. Its index is at `0x2000394F`.
- The numbers of the ring go clockwise from just after 12 o'clock, one mark is 3 degrees.
- The original has its own language variable, but it translates only the word Calibration.

## 6. Buttons

Port 2, active low: UP `P2.0`, NEXT `P2.1`, DOWN `P2.2`, LIGHT `P2.3`, BACK `P2.4`. A long press takes 1.5 s in the original. The codes a screen receives are in [BUILDING.md](BUILDING.md#3-how-a-screen-works). Two buttons pressed within the same scan give no key event at all, so a combination has to be read from the port.

`General > Update` is hidden by the original firmware when Bluetooth and Sync App are off. It is not a fault and the update screen itself works. In Corium, holding DOWN + BACK opens it in every case.

## 7. Settings in EEPROM

- One record = data + 1 byte of checksum. **Checksum = length XOR all data bytes.** A record that does not match is replaced by its default, so an erased EEPROM (`0xFF`) means default settings.
- The original settings end at `0x1A1`. Corium uses `0x1E0` to `0x2EF`, the map is in section 2.3 of [Patches.md](Patches.md).
- `eeprom` in the factory test menu writes a test byte to `0x100` and leaves zero there, which can reset one of the original settings.

## 8. Sensors

**Pressure, altitude and depth**

- The pressure is a signed 24-bit number, hPa × 4096, so the scale ends at about 2048 hPa.
- A profile at `0x200038C5` decides what the watch does by itself: 0 the altitude is changing (ALTI, trend and Storm alarm stand still), 1 stable (BARO, trend and Storm alarm work), 2 in water (DIVE).
- Every 80 s the altitude is stored. When it differs from the one 80 to 160 s ago by **5 m or more**, the profile switches to altitude. A longer steady pressure switches it back.
- The Storm alarm comes at a drop of **4 hPa in 3 hours**, and only in the BARO profile.
- The dive row of the original cuts the maximum depth at 12 m.
- The trend icon has two halves, each up, level or down, and a dot between them.

**Compass**

- 25 measurements per second and falls asleep after 180 s in the original.
- The heading is a flat `atan2` of the X and Y axes, so it is right only when the watch is level.
- While the compass runs, the original firmware keeps correcting the centre of X and Y from everyday movements. Tilted samples pull it away. In a simulation of walking with a tilt of 15 degrees (standard deviation) the average error was 49 degrees, and 3 degrees with the correction of Corium 2.0.3. On a real watch Tilt 3D shows the right direction, its accuracy was not measured.

**Motion**

- Steps and wrist raise come from the feature engine of the sensor. The parameters are written once at the start, Corium changes them for `Raise sens.`.

## 9. Alarms and sounds

- The original has one alarm. A minute observer compares hour and minute, runs only while the alarm is on, and snoozes for 5 minutes up to 12 times. The repeat setting is not stored in EEPROM.
- An alert manager plays the alarm, the Storm alarm, the reminder of the reference and the step target. The end of a countdown is a separate beep outside of it. That is why two of them at once could silence each other.
- Stopping a sound (`0x2B59A`) in fact only mutes the buzzer. The melody goes on inside and can be heard again. `0x2B600` really ends it.
- Starting the buzzer again while it sounds switches off P5.4 to P5.6 (its drive or supply), so a continuous tone may change only the frequency.

## 10. Backlight

- The LED is switched by software: timer interrupt 13 toggles it at about 40 Hz with 20 steps, so 5 % is one step. At 100 % the pin stays on and the processor can sleep.
- The level 0 to 100 is at `0x200003D7`. The original firmware has a hidden screen for it.
- The light holds the fast clock below 100 %. A lower brightness still saves energy, because the LED takes much more than the processor.

## 11. Battery

- The voltage at `0x20003830` comes from the supply detector in steps through a table from 1700 to 4300 mV. The low-battery icon comes on below 2700 mV and goes off above 2800 mV.
- The original firmware only changes the icon when the battery is low, there is no warning tone.

**How long does it last?** Suunto states [up to 15 months](https://www.suunto.com/Products/sports-watches/suunto-core-2/suunto-core-2-all-black/) in time mode and does not publish the conditions. A 500 mAh cell gives an average of about 46 µA for 15 months. Everything below is an *estimate* built on that number. The light assumes 5 mA at full brightness, which nobody has measured.

| Extra use every day | Estimated life |
|---|---|
| none | 15 months |
| light 5 minutes at 100 / 50 / 25 / 10 / 5 % | 10.9 / 12.5 / 13.6 / 14.3 / 14.6 months |
| light 20 minutes at 100 / 25 % | 5.9 / 10.6 months |
| compass 10 minutes / 1 hour (sensor counted at up to 200 µA) | 14.5 / 12.5 months |
| log all the time, every 60 s / every 1 s | at most 12 / 10 to 11 months |

With the same use Corium costs about a week out of 15 months on an idle watch face, by the work of the processor.

## 12. Bluetooth and time from the phone

- The Epson chip talks to the Nordic chip over a serial line at 115,200 baud, in packets with a CRC-32. The Nordic chip holds the Bluetooth stack and the pairing keys and translates between the phone and the Epson chip. Its firmware 1.0.54 is a signed MCUboot image built on Zephyr. The packets and what is sent in them are described in [Communication](https://github.com/kruzelaadam/core2-hardware/blob/main/docs/communication.md).
- The phone sends UTC in seconds, the time zone in minutes and a flag for summer time. The original firmware just sets the clock from it.
- A sync that jumps over the first second of an alarm's minute makes that alarm miss its minute in Corium. The original uses the same kind of comparison, but the same test on it was not finished.

## 13. Crashes, the test menu and the way out

- After a HardFault the watch shows `PC…`, `LR…` and registers. The record lies in RAM and **survives flashing**, so even the official firmware can show an old crash of another firmware. It goes away after a restart with the power off, or by holding all five buttons for about 30 s.
- **Holding all five buttons for about 15 s opens the update screen.** It is original code and works also when the watch keeps crashing.
- The factory test menu has 12 items: version, contrast, pressure, Display, buzzer, backlight, Light Level, eeprom, acccliab, Compass, AGING, OTA. Corium shows it in `System > Developer`. `OTA` switches the watch to update mode.

## 14. Traps

Things that work in the emulator and stop a real watch:

1. **Unaligned access.** Cortex-M0+ faults on it, Renode does not. Use `scripts/strict_memory.cs` from the emulator.
2. **Garbage in RAM.** The emulator starts with zeros, the watch does not. Fill the RAM with random bytes before a test.
3. **Writes to flash.** They pass in the emulator and end with a HardFault on the watch.
4. **Long work at 32 kHz.** The emulator runs about 30 times more code at that speed than the chip, so it hides a calculation that would trigger the watchdog.
5. **Power numbers.** The emulated Bluetooth holds the fast clock. Write 0 to `0x20003AB4` before measuring.
