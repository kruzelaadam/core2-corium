# Corium

**Corium is an alternative firmware for the Suunto Core 2.** It keeps everything the original watch does and adds a logbook, eleven apps, a tilt-compensated compass, saved bearings, three alarms plus a nap and a sunrise alarm, a temperature-compensated clock, automatic summer time, Zulu time, a flashlight and dozens of new settings.

| <img src="docs/screenshots/face_log.png" width="260" alt="A log recording"> | <img src="docs/screenshots/app_tide.png" width="260" alt="Tide wave"> | <img src="docs/screenshots/mode_baro.png" width="260" alt="Big pressure graph"> |
|:---:|:---:|:---:|
| A log recording | Tide wave | Big pressure graph |

This repository has everything needed to build **Corium 1.7.2** yourself from **your own copy** of the official firmware 1.14.2: the full source code of every patch, the build and packaging scripts, the porting tools and the documentation. The official firmware itself is not here, see [Copyright and disclaimer](#copyright-and-disclaimer).

## The three projects

| Project | What it is for |
|---|---|
| **Corium** (this repository) | the modified firmware: sources, build, documentation |
| **[core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher)** | **the OTA tool**: Suunto Core 2 Flasher II, an app that sends the finished firmware to the watch over Bluetooth |
| **[core2-emulator](https://github.com/kruzelaadam/core2-emulator)** | **the emulator**: a Renode model of the watch with a browser console. Every screenshot below comes from it, and you can try a build there before it touches a real watch |

## Contents

- [Highlights](#highlights)
- [Everything Corium does](#everything-corium-does): [watch face](#1-watch-face) · [stopwatch, countdown, alarms](#2-tools) · [apps](#3-apps) · [altimeter, barometer, log](#4-altimeter-barometer-and-the-log) · [compass](#5-compass) · [dive](#6-dive) · [settings](#7-settings) · [system](#8-system-behaviour)
- [Build it, patch it, flash it](#build-it-patch-it-flash-it)
- [Change it: write your own patch](#change-it-write-your-own-patch)
- [Repository layout](#repository-layout)
- [Copyright and disclaimer](#copyright-and-disclaimer)

More documents:

- **[docs/BUILDING.md](docs/BUILDING.md)**: how the firmware image and the patches work, how to add a setting or an app, how to test and how to port to a newer official firmware.
- **[docs/Patches.md](docs/Patches.md)**: technical notes on every single patch, RAM and EEPROM maps (in Czech).
- **[CHANGELOG.md](CHANGELOG.md)**: release notes of every version.

## Highlights

| <img src="docs/screenshots/alti_log.png" width="260" alt="Log in the altimeter"> | <img src="docs/screenshots/logbook_sum0.png" width="260" alt="Logbook with a profile"> | <img src="docs/screenshots/app_tide.png" width="260" alt="Tide wave: next low and high tide"> |
|:---:|:---:|:---:|
| **Log** in the altimeter | **Logbook** with a profile | **Tide wave**: next low and high tide |
| <img src="docs/screenshots/face_analog.png" width="260" alt="Analog seconds ring"> | <img src="docs/screenshots/app_sun.png" width="260" alt="Sun compass"> | <img src="docs/screenshots/app_level_z.png" width="260" alt="Level with a horizon"> |
| **Analog** seconds ring | **Sun compass** | **Level** with a horizon |
| <img src="docs/screenshots/app_storm.png" width="260" alt="Storm dist."> | <img src="docs/screenshots/cd_popup.png" width="260" alt="Repeating countdown"> | <img src="docs/screenshots/dive3.png" width="260" alt="Max depth of a dive"> |
| **Storm dist.** | **Repeating** countdown | **Max depth** of a dive |

---

# Everything Corium does

Everything not listed here works as on the official firmware.

**Buttons.** **UP** is top right, **NEXT** middle right, **DOWN** bottom right, **LIGHT** top left and **BACK** bottom left. "Hold" means a long press: a circle runs around the edge of the display and the function starts when it closes.

**New settings follow the original style.** UP and DOWN change the value and wrap around, NEXT confirms with a beep, BACK leaves without saving. They have their own EEPROM slots and survive switching the watch off.

## 1. Watch face

### Buttons

| Button | What it does |
|---|---|
| **UP** | opens **Tools**. When the row of a stopwatch, countdown or log is shown (with an icon next to UP), it pauses and resumes it |
| **Hold UP** | opens **Apps** |
| **DOWN** / **BACK** | next / previous bottom row |
| **Hold DOWN** | opens **Light color** |
| **Hold BACK** | turns on the **Flashlight**. While an alarm is snoozed it cancels the snooze, as on the original |
| **Hold DOWN + BACK** | opens **Update**, also when Bluetooth is off (the official firmware hides the item then) |
| **LIGHT** | light on, or off when it is already on |
| **Hold LIGHT** | locks and unlocks the buttons |

### Bottom row

DOWN goes through the rows in this order, BACK goes back:

| Row | Shows |
|---|---|
| Seconds | stay on all the time, the original turns them off after 2 minutes |
| Dual time | `13:00 D` |
| Zulu time | `13:00 Z`, when Zulu time is on |
| Sunrise / sunset, steps, moon | as on the original |
| **Next alarm** | bell icon and the time of the next alarm that will ring, including Nap alarm and Sunrise al. Hidden when none is on |
| Countdown, stopwatch | while they run or are paused |
| **Log** | `Log 01:23'45` while a log is open. UP pauses and continues, BACK while paused closes the log |
| **Battery** | battery icon and the level in % |
| **Date only** | an empty bottom row |
| **Temperature** | in the chosen unit, with Temp offset applied |
| **Pressure graph** | a small graph of the sea-level pressure |
| **Pressure** | sea-level pressure in hPa or inHg |
| **Altitude** | live altitude, measured every second. After a minute without a key it slows down to every 10 seconds |

| <img src="docs/screenshots/face_battery.png" width="260" alt="Battery"> | <img src="docs/screenshots/face_pressure.png" width="260" alt="Sea-level pressure"> | <img src="docs/screenshots/face_temperature.png" width="260" alt="Temperature"> |
|:---:|:---:|:---:|
| Battery | Sea-level pressure | Temperature |
| <img src="docs/screenshots/face_nextalarm.png" width="260" alt="Next alarm"> | <img src="docs/screenshots/face_log.png" width="260" alt="Log running: UP pauses"> | <img src="docs/screenshots/face_log_paused.png" width="260" alt="Log paused: BACK closes it"> |
| Next alarm | Log running: UP pauses | Log paused: BACK closes it |

### More on the watch face

- **Date with the year**: `Wed 23.12.26`, or `12.23.26` in the M.D format. The year makes room when the icon of a countdown, stopwatch or log is shown.
- **Seconds ring** (`Settings > General > Time-date`): Default, Off, Always, 3 s, 5 s, 10 s, or **Analog**, which turns the ring into an analog watch with an hour hand (two marks) and a minute hand (one mark).
- **What is the watch measuring?** The word **ALTI**, **BARO** or **DIVE** is underlined according to what the automatic Alti-baro profile is doing. The Storm alarm works only in the BARO state. See `Indicator` in [Alti-baro settings](#alti-baro).
- **Icons**: the battery icon blinks while the backlight or the compass draws power. The bell blinks while a stopwatch, countdown or log runs in the background, or an alarm is snoozed. All of it can be turned off in `Indicators`.
- After a stopwatch or countdown is cleared, the bottom row returns to your last choice.

## 2. Tools

`Tools` holds Countdown, Stopwatch, Alarm, **Flashlight**, **Apps** and Settings.

| <img src="docs/screenshots/sw_lap.png" width="260" alt="Stopwatch: time of lap 2"> | <img src="docs/screenshots/cd_repeat.png" width="260" alt="Countdown with Repeat"> | <img src="docs/screenshots/al_edit4.png" width="260" alt="Alarm on chosen days"> |
|:---:|:---:|:---:|
| Stopwatch: time of lap 2 | Countdown with Repeat | Alarm on chosen days |
| <img src="docs/screenshots/al_nap.png" width="260" alt="Nap alarm"> | <img src="docs/screenshots/al_sunrise.png" width="260" alt="Sunrise al."> | <img src="docs/screenshots/flashlight.png" width="260" alt="Flashlight"> |
| Nap alarm | Sunrise al. | Flashlight |

### Stopwatch

- Before the start, DOWN chooses the bottom row: **Time**, **Lap** or **Split**.
- In Lap or Split, NEXT stores a mark while the stopwatch keeps running, up to 30 marks. DOWN browses them: `L2 0:12.3` is lap 2, `S2 0:24.6` the time from the start to mark 2.
- BACK only leaves. The stopwatch keeps running and the marks stay.
- Hold UP stops a running stopwatch and resets a stopped one with all marks.

### Countdown

- **Repeat**: hold UP on a reset countdown to turn it on or off. At zero the countdown rings, starts again right away and asks `Repeat?`. NEXT or DOWN keeps it going, BACK stops it, also with locked buttons. Without an answer it repeats at most as many times as `Snooze rep.` allows.
- A paused countdown stays paused when you leave. Hold UP resets it.

### Alarms

- **Alarm 1, 2 and 3**: each has its own time and repeat: Once, Everyday, Weekdays, Weekend or **Custom**, where you turn single days on and off (`MTWTF--`).
- **Nap alarm**: rings once after 15, 30, 45, 60, 90, 120, 150 or 180 minutes.
- **Sunrise al.**: rings up to 60 minutes before or after sunrise at your place.
- **Snooze** can be Off or 3 to 45 minutes, repeated 1 to 12 times. With Snooze off the alarm asks `Turn off?`.
- Alarms and the countdown always sound, they cannot be muted.

### Flashlight

`Tools > Flashlight` or hold BACK on the watch face: green light at full power for 5 minutes with a countdown. Afterwards your own color, brightness and light state come back.

## 3. Apps

`Tools > Apps`, or hold UP on the watch face.

| <img src="docs/screenshots/app_storm.png" width="260" alt="Storm dist."> | <img src="docs/screenshots/app_tide.png" width="260" alt="Tide wave"> | <img src="docs/screenshots/app_epoch.png" width="260" alt="Epoch time"> |
|:---:|:---:|:---:|
| Storm dist. | Tide wave | Epoch time |
| <img src="docs/screenshots/app_tally.png" width="260" alt="Tally"> | <img src="docs/screenshots/app_boiling2.png" width="260" alt="Boiling pt. at 2452 m"> | <img src="docs/screenshots/app_level.png" width="260" alt="Level"> |
| Tally | Boiling pt. at 2452 m | Level |
| <img src="docs/screenshots/app_morse.png" width="260" alt="Morse: Encode"> | <img src="docs/screenshots/app_morse_dec.png" width="260" alt="Morse: Decode"> | <img src="docs/screenshots/app_o2.png" width="260" alt="Press O2 at 2452 m"> |
| Morse: Encode | Morse: Decode | Press O2 at 2452 m |
| <img src="docs/screenshots/app_sun.png" width="260" alt="Sun compass"> | <img src="docs/screenshots/app_pin.png" width="260" alt="PIN memory"> | <img src="docs/screenshots/app_fix_ra.png" width="260" alt="Position fix"> |
| Sun compass | PIN memory | Position fix |

| App | What it does |
|---|---|
| **Storm dist.** | NEXT at the lightning, NEXT again at the thunder: shows how far away the storm is, in km or miles |
| **Tide wave** | enter one known high tide from a local tide table. The app follows the 12 h 25 min tide cycle, draws the wave with a dot for now and lists the next high and low tides about a month ahead. The wave is higher at spring tides. Accuracy is about 30 to 60 minutes |
| **Epoch time** | time and the Unix time (seconds since 1.1.1970 UTC) |
| **Tally** | a counter: UP adds, DOWN subtracts, hold UP resets |
| **Boiling pt.** | boiling point of water at the current altitude |
| **Level** | spirit level. NEXT switches X, Y and Z. Z draws the horizon with the watch held upright |
| **Morse** | Encode shows the code of a letter or digit. Decode reads your key presses: a short UP is a dot, a longer one a dash |
| **Press O2** | oxygen pressure at the current altitude in % of the sea-level value |
| **Sun compass** | a compass without the magnetic sensor: point 12 at the sun and the wide mark on the ring is north. Uses your location, date and time |
| **PIN memory** | up to 10 PINs of up to 8 digits. They are **not encrypted**, anyone holding the watch can read them |
| **Position fix** | aim at two landmarks you know from the map, enter the bearing and distance between them, and read how far and in which direction from each of them you are |

Press O2, Boiling pt. and Level fall asleep after 5 minutes without a key to save the battery. UP or DOWN wakes them. An alarm does not reset a running measurement in Storm dist., Morse or Level.

## 4. Altimeter, barometer and the log

### Log and Logbook

The log known from the first Suunto Core is back:

- The **Log** row in ALTI, BARO and DIVE: UP starts and pauses, hold DOWN marks a lap (up to 64), hold UP closes a paused log.
- While a log is open, ALTI and BARO also have rows with the **height difference**, **total ascent** and **total descent**.
- The log records in the background and has its own row on the watch face, with a pause or play icon next to UP.
- **Rec interval**: 1, 5, 10, 30 or 60 seconds. When the memory of a log fills up, it goes on at half the rate and never stops by itself.
- **Logbook** (`Settings > Alti-baro > Memory`): the last 10 logs with a profile, highest and lowest point, ascent and descent with their speeds, laps and a scrolling graph. A log can be locked (up to 9) or deleted. A new log replaces the oldest unlocked one.
- **Memory > Alti-baro**: 10 days of altitude or pressure, one sample every 30 minutes.

Logs and history survive a restart, but not a battery change or a firmware update.

| <img src="docs/screenshots/alti_log.png" width="260" alt="Log row in ALTI"> | <img src="docs/screenshots/alti_diff.png" width="260" alt="Height difference"> | <img src="docs/screenshots/alti_ascent.png" width="260" alt="Total ascent"> |
|:---:|:---:|:---:|
| Log row in ALTI | Height difference | Total ascent |
| <img src="docs/screenshots/logbook_list1.png" width="260" alt="Logbook, a locked log"> | <img src="docs/screenshots/logbook_sum0.png" width="260" alt="Profile and highest point"> | <img src="docs/screenshots/logbook_sum2.png" width="260" alt="Ascent, time and speed"> |
| Logbook, a locked log | Profile and highest point | Ascent, time and speed |
| <img src="docs/screenshots/logbook_sum5.png" width="260" alt="Lap time and split"> | <img src="docs/screenshots/ab_memory.png" width="260" alt="10-day history"> | <img src="docs/screenshots/mode_baro.png" width="260" alt="Big graph in BARO"> |
| Lap time and split | 10-day history | Big graph in BARO |

### Barometer

- **BARO** shows a **big pressure graph** with twice the resolution of the original (0.5 hPa per pixel). The pressure moved to the bottom row.
- **Storm alarm** stays on the screen until you confirm it, also with locked buttons. **Storm sens.** sets how big a drop in 3 hours starts it: 2 to 6 hPa, 4 is the original.
- **Reference > Pressure** asks whether the pressure you entered is **QNH** (reduced to sea level) or **Real** (measured at your place).

### Altimeter

- **Alt. alarm**: rings when you climb or descend past the chosen altitude, then switches itself off.
- **Save ref**: three stored reference altitudes with Set, Save, Edit and Delete.
- **Sensitivity**: how big an altitude change switches the automatic profile from barometer to altimeter. Higher values keep the barometer on inside a building.
- **Wider range**: altitude below −500 m down to about −5000 m (2050 hPa), more than 10 000 ft on every screen.

## 5. Compass

| <img src="docs/screenshots/mode_comp.png" width="260" alt="Compass"> | <img src="docs/screenshots/comp_mem.png" width="260" alt="Saved bearings"> | <img src="docs/screenshots/app_fix_b.png" width="260" alt="Position fix aims with the compass"> |
|:---:|:---:|:---:|
| Compass | Saved bearings | Position fix aims with the compass |

- **Memory**: three saved bearings with Set, Save, Edit and Delete. `Set` locks the bearing and opens the compass.
- **Tilt 3D**: corrects the heading when the watch is not level. After turning it on, tilt the watch to the sides for a few seconds so it can learn. Hold the watch **upright in front of you like a camera** and the compass shows the direction you look in. `Reset` forgets what it learned. It uses more power while the compass runs.
- **North**: true north (with declination) or magnetic north.
- **Mag. field**: strength of the magnetic field in µT. The Earth's field is about 25 to 65 µT.
- **Sleep**: 10 seconds to 6 minutes. The compass no longer falls asleep during calibration and never runs in the background.

## 6. Dive

- **Dive row**: dive time. It starts under water, stops at the surface and adds up.
- **Max row**: the deepest point, no longer cut off at 12 m.
- Both reset when you leave DIVE. The log works here too.

| <img src="docs/screenshots/dive2.png" width="260" alt="Dive time"> | <img src="docs/screenshots/dive3.png" width="260" alt="Max depth"> | <img src="docs/screenshots/dive1.png" width="260" alt="Log in DIVE"> |
|:---:|:---:|:---:|
| Dive time | Max depth | Log in DIVE |

The Core 2 is not a dive computer. Do not use it as one.

## 7. Settings

| <img src="docs/screenshots/set_brightness.png" width="260" alt="Brightness"> | <img src="docs/screenshots/set_stormsens.png" width="260" alt="Storm sens."> | <img src="docs/screenshots/set_hold.png" width="260" alt="Hold time"> |
|:---:|:---:|:---:|
| Brightness | Storm sens. | Hold time |
| <img src="docs/screenshots/set_tone.png" width="260" alt="Alarm tone"> | <img src="docs/screenshots/set_dst.png" width="260" alt="DST"> | <img src="docs/screenshots/About_appAboutSwView.png" width="260" alt="About"> |
| Alarm tone | DST | About |

### Display

| Setting | Values | What it does |
|---|---|---|
| **Raise to wake** | Off, **On**, Custom | On is new: active all day |
| **Raise sens.** | High, Middle, Low | how much you must turn the wrist |
| **Brightness** | 0 to 100 % | with a live preview |
| **Duration** | 1, 2, 3, 5, 10 s | light time on the watch face |
| **App light** | 10 to 360 s | light time in menus, modes and Tools, every key restarts it |
| **Contrast** | 0 to 100 % | with a live preview |
| **Fade** | On, Off | the light fades in and out |

### General > Time-date

| Setting | Values | What it does |
|---|---|---|
| **Dual time** | city or Custom | 41 cities on five continents and UTC. The city follows its own summer time |
| **Default TZ** | steps of 15 min | your home time zone, used for Zulu, Epoch and Dual time |
| **Zulu time** | On, Off | UTC on the watch face, computed from Default TZ and DST |
| **Calibr. RTC** | −2.00 to +2.00 s/day | corrects how fast the clock runs, with the value in ppm |
| **TCXO RTC** | Off, On, Custom | corrects the clock for temperature. A watch crystal runs slower when it is warmer or colder than about 25 °C. The watch measures the temperature every 10 minutes and adds the lost time once a day. Custom has five crystal curves |
| **Seconds ring** | see [above](#more-on-the-watch-face) | |
| **Snooze**, **Snooze rep.** | Off, 3 to 45 min, 1x to 12x | |
| **Alarm light** | On, Off | light while an alarm rings |
| **DST** | Off, EU, USA, Australia | automatic summer and winter time |

### General

| Setting | Values | What it does |
|---|---|---|
| **Auto-lock** | Off, 5 to 60 s | locks the buttons on the watch face |
| **Hold time** | 1.0, 1.5, 2.0, 2.5 s | length of a long press, the circle follows it |
| **Auto exit** | Off, 10, 30, 60 s | when menus return to the watch face |
| **Indicators** | Batt. ind., Drain ind., Timer ind. | battery icon always or only when low, blinking of the battery and bell icons |
| **Batt counter** | date | months since the battery was changed |
| **About** | | Corium version, battery in % and mV, EEPROM and RAM usage |
| **Reset settings** | | also clears everything added by Corium |
| **Developer** | | the hidden factory test menu and a debug screen. Do not change things there you do not understand |

### Tones

| Setting | Values | What it does |
|---|---|---|
| **Alerts** | On, Off for each | sounds of Storm alarm, Reference and Step target |
| **Hourly beep** | Off, Always, Custom | a double beep every full hour, Custom has a start and an end hour |
| **Alarm tone** | Default, Rising, Chirp, Double, Melody, Siren | plays while you browse |
| **Volume** | 1 to 10 | with a preview beep, alarms stay audible at 1 |

### Alti-baro

| Setting | Values | What it does |
|---|---|---|
| **Memory** | | Alti-baro history, Logbook, Rec interval |
| **Reference** | | Altitude, **Pressure** (QNH / Real) and **Save ref** |
| **Storm sens.** | 2 to 6 hPa | pressure drop that starts the Storm alarm |
| **Alt. alarm** | −500 to 9000 m | |
| **Abs. pres.** | | pressure as the sensor reads it |
| **Indicator** | Inline, Off, Trend, Hidden | Inline underlines ALTI, BARO or DIVE on the watch face, Off is the original, Trend shows the trend icon only while the barometer is active, Hidden shows nothing |
| **Temp offset** | −10 to +10 °C | corrects the shown temperature for body heat |
| **Sensitivity** | 5, 8, 10, 15, 20 m | when the profile switches to altimeter |

### Compass

Memory, Sleep, North, Mag. field and Tilt 3D, see [Compass](#5-compass).

## 8. System behaviour

- **Button lock everywhere**: hold LIGHT also in ALTI, BARO, COMPASS, DIVE, Tools and Apps. Alarms and other questions can still be answered.
- **Same keys for every question**: in `Repeat?`, `Delete?` and `Bluetooth?`, NEXT is yes and BACK is no.
- **`Bluetooth?`** is asked before Update, so that a wrong key does not start it.
- **Units and formats**: every new screen follows the chosen units, Time format and Date format.
- **Backlight**: no flicker during tones, and a key in the last second before the light goes out keeps it on.
- **Battery**: the log measures only when it stores a value, live rows slow down when nobody presses a key, sensors stop when you leave their screen.

## What Corium does not change

- Both bootloaders and the Bluetooth firmware stay byte-identical to the official ones.
- The firmware version word stays 1.14.2.
- The original settings keep their places in EEPROM.
- The step counter, the way the Storm alarm evaluates the pressure and the switching between altitude and pressure are the original ones.
- `Sync App` was removed from `Settings > General`, `Update` stays.

---

# Build it, patch it, flash it

## What you need

| What | Version / note |
|---|---|
| Suunto Core 2 | with official firmware **1.14.2** (Bootloader 1.0.44, Bluetooth 1.0.54) or an older Corium |
| Official package | `Explorer-fw_1.14.2-A-5174928.zip`, md5 `fdaa98792f3c3daf081a172cf216a2c5` |
| Python | 3.10 or newer, standard library only |
| Arm GNU Toolchain | `arm-none-eabi-as`, `ld`, `objcopy`, `objdump`, `nm`, tested with 14.2.Rel1. On `PATH`, or set `ARM_TOOLCHAIN` to its `bin` folder |
| OTA tool | [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher) 0.4.4 |

You have to get the official package yourself. The OTA tool can download it from Suunto's catalog on your phone.

## 1. Take the Application out of the official package

```sh
mkdir -p work
unzip -j Explorer-fw_1.14.2-A-5174928.zip Application_v1.14.2.bin -d work
md5sum work/Application_v1.14.2.bin     # 01c2e00704af2486c403ebfcf05da985, 276749 bytes
```

The patches are written for exactly this image.

## 2. Patch it

```sh
python patches/build_corium.py \
    --app work/Application_v1.14.2.bin \
    --port 1_14_2 \
    --out work/Application_v1.14.2-corium172.bin \
    --version-text "Corium 1.7.2"
```

Expected result:

```
wrote work/Application_v1.14.2-corium172.bin len 352672 cave 0x5590C end 0x6819C md5 1ccd18a2c0c4977694712b4195b46f8e
```

The same md5 means you have byte for byte the released Corium 1.7.2. What the script does:

1. reads all firmware addresses from `patches/port_1_14_2.py`,
2. copies the tables it extends (menus, strings) out of **your** image into `patches/gen/`,
3. assembles `patches/corium.s` and its parts `corium_b.s` to `corium_g.s` into a block appended after the original code,
4. redirects the patched places to the new code, after checking that each one holds the expected original bytes,
5. seals the image with a new CRC32.

A wrong or already modified input stops with an error and nothing is written.

## 3. Pack and check an OTA ZIP (optional)

The OTA tool can take the `.bin` directly. For a complete package:

```sh
python scripts/rebuild_application_zip.py \
    --base Explorer-fw_1.14.2-A-5174928.zip \
    --app work/Application_v1.14.2-corium172.bin \
    --out work/Explorer-fw_1.14.3-corium172.zip \
    --offer-version 1.14.3 --no-seal

python scripts/validate_package.py work/Explorer-fw_1.14.3-corium172.zip \
    --base Explorer-fw_1.14.2-A-5174928.zip      # must print: ok
```

Only the Application is replaced. The package is offered as 1.14.3 so that the watch takes it as an update. `validate_package.py` checks the rules of the bootloader: changed length, magic, load address, untouched version word, end pointer, CRC32 and the order of the parts.

## 4. Try it in the emulator (recommended)

Load your own `Bootloader1`, `Bootloader2` and the new Application into [core2-emulator](https://github.com/kruzelaadam/core2-emulator) and go through the screens.

## 5. Flash it

1. On the watch hold **DOWN + BACK** on the watch face and confirm `Bluetooth?`. On the official firmware use `Settings > General > Update`.
2. Make sure the Suunto app cannot connect to the watch.
3. Send the `.bin` or the ZIP with [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher) 0.4.4 and follow its README.
4. To go back, flash the official 1.14.2 package with the same tool, offered under a higher version.

After the first start check `Default TZ` and `DST`.

# Change it: write your own patch

The code is Cortex-M0+ Thumb assembler without a single hard-coded firmware address: they all live in `patches/port_1_14_2.py`. A new On / Off setting is a few lines of tables, a new app is one screen description and a few key handlers. **[docs/BUILDING.md](docs/BUILDING.md)** explains the image format, the screen system of the watch, both examples step by step, the rules that keep the watch from crashing, testing, and porting to a newer official firmware with `find_anchors.py`.

# Repository layout

| Path | What it is |
|---|---|
| `patches/corium.s` | main source: entry hooks, watch face, display and general settings, all shared tables |
| `patches/corium_b.s` | bottom rows, alarms, first apps, TCXO RTC, laps, Tide wave |
| `patches/corium_c.s` | big barometer graph, repeating countdown, DST regions, Alarm tone, battery counter |
| `patches/corium_d.s` | Volume, button lock, Auto exit, Dual time cities, Sunrise al., Tally, Boiling pt., Level, Morse |
| `patches/corium_e.s` | Memory: log, Logbook, history, log row on the watch face |
| `patches/corium_f.s` | compass memory, Tilt 3D, dive rows, Press O2, Sun compass, PIN memory |
| `patches/corium_g.s` | Position fix, Hold time, confirmations, Storm alarm screen, app sleep |
| `patches/port_1_14_2.py` | every firmware address and ID, for official 1.14.2 |
| `patches/build_corium.py` | the build: official image + port map → sealed Corium image |
| `patches/find_anchors.py` | finds the same places in a newer official firmware and proposes a new port map |
| `scripts/rebuild_application_zip.py` | packs the image into an OTA ZIP |
| `scripts/validate_package.py` | checks an OTA ZIP against the bootloader rules |
| `docs/` | documentation and screenshots |

`patches/gen/` and every `.bin` and `.zip` are ignored by git on purpose.

# Testing

Every feature was tested in the [emulator](https://github.com/kruzelaadam/core2-emulator). The emulator does not model everything: the compass and tilt screens were tested with simulated sensor samples. The screenshots show sample data.

# Copyright and disclaimer

- This repository contains **no Suunto firmware**: no binaries, memory dumps or keys. It holds original patch source code, build scripts and documentation. The sources contain firmware **addresses**, not firmware code.
- The build reads your official image and copies a few tables out of it into `patches/gen/`. **Never publish the official firmware, the `patches/gen/` folder or a built Corium image**, because a built image contains the official firmware.
- Corium is an independent project. It is not affiliated with or endorsed by Suunto. All trademarks belong to their owners.
- **Use it entirely at your own risk.** The software is provided "as is", without any warranty. Flashing modified firmware can make the watch unusable and may void the warranty. The authors accept no liability for damaged watches, lost data or any other consequence. Do not rely on the watch where your safety depends on it.
