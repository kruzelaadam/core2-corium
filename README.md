# Corium

**Corium is an alternative firmware for the Suunto Core 2.** It keeps everything the original watch does and adds a logbook, 22 apps, a tilt-compensated compass with automatic declination, saved bearings, three alarms plus a nap and a sunrise alarm, a database of about 1200 cities and 200 harbours, a time zone and summer time by city, a temperature-compensated clock, a silent Stealth mode, a flashlight, the Czech language and dozens of new settings.

| <img src="docs/screenshots/face_log.png" width="260" alt="A log recording"> | <img src="docs/screenshots/app_tide.png" width="260" alt="Tide wave"> | <img src="docs/screenshots/mode_baro.png" width="260" alt="Big pressure graph"> |
|:---:|:---:|:---:|
| A log recording | Tide wave | Big pressure graph |

This repository has everything needed to build **Corium 2.0.3** yourself from **your own copy** of the official firmware 1.14.2: the full source code of every patch, the build and packaging scripts, the porting tools and the documentation. The official firmware itself is not here, see [Copyright and disclaimer](#copyright-and-disclaimer).

## The four projects

| Project | What it is for |
|---|---|
| **[core2-hardware](https://github.com/kruzelaadam/core2-hardware)** | **the watch itself**: everything known about the hardware: processor, display, sensors and their ranges, battery, memory, the Bluetooth chip and how the chips talk to each other, both bootloaders |
| **Corium** (this repository) | the modified firmware: sources, build, documentation |
| **[core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher)** | **the OTA tool**: Suunto Core 2 Flasher II, an app that sends the finished firmware to the watch over Bluetooth |
| **[core2-emulator](https://github.com/kruzelaadam/core2-emulator)** | **the emulator**: a Renode model of the watch with a browser console. The screenshots below come from it, and you can try a build there before it touches a real watch |

**How to get Corium into the watch:** build it here → try it in the emulator (optional) → send it with the flasher (required). Step by step in **[docs/INSTALL.md](docs/INSTALL.md)**.

## Contents

- [Highlights](#highlights)
- [Everything Corium does](#everything-corium-does): [watch face](#1-watch-face) · [stopwatch, countdown, alarms](#2-tools) · [apps](#3-apps) · [altimeter, barometer, log](#4-altimeter-barometer-and-the-log) · [compass](#5-compass) · [dive](#6-dive) · [settings](#7-settings) · [system](#8-system-behaviour)
- [Build it, patch it, flash it](#build-it-patch-it-flash-it)
- [Change it: write your own patch](#change-it-write-your-own-patch)
- [Known limits](#known-limits)
- [Repository layout](#repository-layout)
- [Data sources](#data-sources)
- [License](#license)
- [Copyright and disclaimer](#copyright-and-disclaimer)

More documents:

- **[docs/INSTALL.md](docs/INSTALL.md)**: how to get Corium into the watch, back to the official firmware, and help when it fails.
- **[docs/CONTROLS.md](docs/CONTROLS.md)**: what every button does, on one page.
- **[docs/FAQ.md](docs/FAQ.md)**: questions and answers, what survives an update and a battery change.
- **[docs/TESTED.md](docs/TESTED.md)**: what works on a real watch and what was only simulated.
- **[docs/GLOSSARY.md](docs/GLOSSARY.md)**: terms such as QNH, declination, Zulu and bootloader.
- **[docs/BUILDING.md](docs/BUILDING.md)**: how the firmware image and the patches work, how to add a setting or an app, how to test and how to port to a newer official firmware.
- **[docs/FIRMWARE.md](docs/FIRMWARE.md)**: what is known about the hardware of the watch and about the original firmware: chips, memory maps, screen system, alarms, sensors, update package, power.
- **[docs/Patches.md](docs/Patches.md)**: technical notes on every single patch, RAM and EEPROM maps.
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

Everything not listed here works as on the official firmware. The screenshots were taken with Corium 1.7.2, so some menus look a little different now and the newest functions have no picture.

**Buttons.** **UP** is top right, **NEXT** middle right, **DOWN** bottom right, **LIGHT** top left and **BACK** bottom left. "Hold" means a long press: a circle runs around the edge of the display and the function starts when it closes.

**New settings follow the original style.** UP and DOWN change the value and wrap around, NEXT confirms with a beep, BACK leaves without saving. They have their own EEPROM slots and survive switching the watch off.

## 1. Watch face

### Buttons

| Button | What it does |
|---|---|
| **NEXT** / **Hold NEXT** | goes through ALTI, BARO, COMP and DIVE / opens **Settings**, as on the original |
| **UP** | opens **Tools**. When the row of a stopwatch, countdown or log is shown (with an icon next to UP), it pauses and resumes it |
| **Hold UP** | opens **Apps** |
| **DOWN** / **BACK** | next / previous bottom row |
| **Hold DOWN** | opens **Light color** |
| **Hold BACK** | turns on the **Flashlight**. While an alarm is snoozed it cancels the snooze, as on the original |
| **Hold DOWN + BACK** | opens **Update**, also when Bluetooth is off (the official firmware hides the item then) |
| **LIGHT** | light on, or off when it is already on |
| **Hold LIGHT** | locks and unlocks the buttons |
| **Hold UP + LIGHT** | turns [Stealth](#stealth) on and off, after a question |

### Bottom row

DOWN goes through the rows in this order, BACK goes back. Rows you do not use can be turned off in `Settings > Display > Watch face > Bottom rows`.

| Row | Shows |
|---|---|
| Seconds | stay on all the time, the original turns them off after 2 minutes |
| **Var. line** | two or three items of your choice in turn |
| Dual time | `13:00 D` |
| **Zulu time** | `13:00 Z`, when Zulu time is on |
| Sunrise / sunset, steps, moon | as on the original. With Step length set, steps alternate with the distance |
| **Next alarm** | bell icon and the time of the next alarm that will ring, including Nap alarm and Sunrise al. Hidden when none is on |
| Countdown, stopwatch | while they run or are paused |
| **Log** | `Log 01:23'45` while a log is open. UP pauses and continues, BACK while paused closes the log |
| **Days until** | days left to your date, when it is on |
| **Date** | when something else is shown above the time |
| **Name day** | today's Czech holiday or name day, when Name days are on |
| **Battery** | battery icon and the level in % |
| **Date only** | an empty bottom row |
| **Temperature** | in the chosen unit, with Temp offset applied |
| **Pressure graph** | a small graph of the sea-level pressure |
| **Pressure** | sea-level pressure in hPa or inHg |
| **Altitude** | live altitude, measured right away and then every 10 seconds |

| <img src="docs/screenshots/face_battery.png" width="260" alt="Battery"> | <img src="docs/screenshots/face_pressure.png" width="260" alt="Sea-level pressure"> | <img src="docs/screenshots/face_temperature.png" width="260" alt="Temperature"> |
|:---:|:---:|:---:|
| Battery | Sea-level pressure | Temperature |
| <img src="docs/screenshots/face_nextalarm.png" width="260" alt="Next alarm"> | <img src="docs/screenshots/face_log.png" width="260" alt="Log running: UP pauses"> | <img src="docs/screenshots/face_log_paused.png" width="260" alt="Log paused: BACK closes it"> |
| Next alarm | Log running: UP pauses | Log paused: BACK closes it |

### More on the watch face

- **Date with the year**: `Wed 23.12.26`, or `12.23.26` in the M.D format. The year makes room when the icon of a countdown, stopwatch or log is shown.
- **Top line** (`Settings > Display > Watch face`): choose what stands above the time instead of the date, or let two or three items take turns. The bottom Var. line changes at the same moment, **Cycle speed** is 1 to 10 seconds.
- **Seconds ring** (`Settings > General > Time-date`): Default, Off, Always, 3 s, 5 s, 10 s, or **Analog**, which turns the ring into an analog watch with an hour hand (two marks) and a minute hand (one mark).
- **What is the watch measuring?** The word **ALTI**, **BARO** or **DIVE** is underlined according to what the automatic Alti-baro profile is doing. The Storm alarm works only in the BARO state. See `Indicator` in [Alti-baro settings](#alti-baro).
- **Icons**: the battery icon blinks while the backlight or the compass draws power. The bell blinks while a stopwatch, countdown or log runs in the background, or an alarm is snoozed. All of it can be turned off in `Indicators`. The bell is shown only when an alarm rings later today or tomorrow.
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
- **Sunrise al.**: rings up to 60 minutes before or after sunrise at your place. It follows the city in `Location`.
- Alarms set to the same minute ring together and one key closes them all. An alarm is not lost behind a snoozed one, and the change to summer or winter time neither skips nor repeats it.
- **Snooze** can be Off or 3 to 45 minutes, repeated 1 to 12 times. With Snooze off the alarm asks `Turn off?`.
- Alarms and the countdown always sound. Only [Stealth](#stealth) mutes them.

### Flashlight

`Tools > Flashlight` or hold BACK on the watch face: green light at full power for 5 minutes with a countdown. It is always green, also with a red backlight and in Stealth. Afterwards your own color, brightness and light state come back.

### Stealth

Hold UP + LIGHT on the watch face, or `Settings > General > Stealth`. After a question it mutes **everything**: key tones, alarms, the countdown, the Storm alarm and the metronome. The backlight is red, alarms do not turn it on, and a Bluetooth update is blocked. A dot blinks in the middle of the pressure trend icon. Your own settings stay as they were and return when you turn it off. A restart turns it off too. The only sound left is the siren in `Apps > Utility > Alarm`.

## 3. Apps

`Tools > Apps`, or hold UP on the watch face. The apps are sorted into five folders.

| <img src="docs/screenshots/app_storm.png" width="260" alt="Storm dist."> | <img src="docs/screenshots/app_tide.png" width="260" alt="Tide wave"> | <img src="docs/screenshots/app_epoch.png" width="260" alt="Epoch time"> |
|:---:|:---:|:---:|
| Storm dist. | Tide wave | Epoch time |
| <img src="docs/screenshots/app_tally.png" width="260" alt="Tally"> | <img src="docs/screenshots/app_boiling2.png" width="260" alt="Boiling pt. at 2452 m"> | <img src="docs/screenshots/app_level.png" width="260" alt="Level"> |
| Tally | Boiling pt. at 2452 m | Level |
| <img src="docs/screenshots/app_morse.png" width="260" alt="Morse: Encode"> | <img src="docs/screenshots/app_morse_dec.png" width="260" alt="Morse: Decode"> | <img src="docs/screenshots/app_o2.png" width="260" alt="Press O2 at 2452 m"> |
| Morse: Encode | Morse: Decode | Press O2 at 2452 m |
| <img src="docs/screenshots/app_sun.png" width="260" alt="Sun compass"> | <img src="docs/screenshots/app_pin.png" width="260" alt="PIN memory"> | <img src="docs/screenshots/app_fix_ra.png" width="260" alt="Position fix"> |
| Sun compass | PIN memory | Position fix |

| Clocks | What it does |
|---|---|
| **Epoch time** | time and the Unix time (seconds since 1.1.1970 UTC) |
| **Swatch time** | internet time in beats |
| **Binary time** | hours, minutes and seconds in binary |
| **Sidereal** | local sidereal time. NEXT shows where Polaris stands around the pole, its altitude and azimuth |
| **Days until** | counts the days to a date, also as a bottom row |
| **Name day** | Czech holiday or name day. UP and DOWN show other days, NEXT returns to today |

| Outdoor | What it does |
|---|---|
| **Sun & moon** | a compass without the magnetic sensor: point 12 at the sun and the wide mark on the ring is north. It also shows the height of the sun. NEXT switches to the moon |
| **Position fix** | aim at two landmarks you know from the map, enter the bearing and distance between them, and read how far and in which direction from each of them you are |
| **Tide wave** | draws the tide with a dot for now and lists the next high and low tides. Hold NEXT to choose one of **200 harbours**, or `Manual` with one known high tide from a local table. NEXT switches to water levels. For orientation only, not for navigation |
| **Storm dist.** | NEXT at the lightning, NEXT again at the thunder: shows how far away the storm is, in km or miles |

| Sensors | What it does |
|---|---|
| **Level** | spirit level. NEXT switches X, Y and Z. Z draws the horizon with the watch held upright |
| **G-meter** | current, lowest and highest acceleration, up to 8 g. UP or DOWN resets them |
| **Variometer** | climb and sink rate in m/s or ft/min. NEXT turns on beeps while climbing |
| **Press O2** | oxygen pressure at the current altitude in % of the sea-level value |
| **Boiling pt.** | boiling point of water at the current altitude |

| Counters | What it does |
|---|---|
| **Pool count** | counts pool lengths with the compass and the motion sensor. Set the length of the pool, NEXT starts and stops, UP and DOWN correct the count. Not tested in real swimming yet |
| **Tally** | a counter: UP adds, DOWN subtracts, hold UP resets |
| **Metronome** | UP and DOWN set the beats per minute, NEXT starts and stops |

| Utility | What it does |
|---|---|
| **Converter** | length, weight, temperature, speed, pressure, volume, area, energy, power, force, time and angle |
| **PIN memory** | up to 10 PINs of up to 8 digits. They are **not encrypted**, anyone holding the watch can read them |
| **Morse** | Encode shows the code of a letter or digit. Decode reads your key presses: a short UP is a dot, a longer one a dash |
| **Alarm** | a siren that calls for the people around you: random loud tones at full volume and a flashing red backlight. It asks first, DOWN starts it and BACK stops it. No time limit, sounds also in Stealth |

Press O2, Boiling pt. and Level fall asleep after 5 minutes without a key to save the battery. UP or DOWN wakes them. G-meter, Variometer and Pool count use their sensors only while they are open. An alarm does not reset a running measurement.

## 4. Altimeter, barometer and the log

### Log and Logbook

The log known from the first Suunto Core is back:

- The **Log** row in ALTI, BARO and DIVE: UP starts and pauses, hold DOWN marks a lap (up to 64), hold UP closes a paused log.
- While a log is open, ALTI and BARO also have rows with the **height difference**, **total ascent** and **total descent**.
- The log records in the background and has its own row on the watch face, with a pause or play icon next to UP.
- The log counts **steps** and, with Step length set, the distance.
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
- **Tilt 3D**: corrects the heading when the watch is not level. After turning it on, tilt the watch to the sides by 20 degrees or more so it can learn, usually in 10 to 30 seconds. Walking with a swinging arm does not spoil the calibration. Hold the watch **upright in front of you like a camera** and the compass shows the direction you look in. `Reset` forgets what it learned. It uses more power while the compass runs.
- **Declination**: `Manual`, or `Database`, which calculates it from your city and the date (World Magnetic Model 2025, valid to 2029).
- **Steps to go**: enter a distance and the compass shows how much is left, counted from your steps. A tone sounds at the goal. Expect an error of 5 to 10 %.
- **Locked bearing**: DOWN goes through the bearing, Steps to go, altitude, pressure, temperature and steps while the lock stays on. Hold UP locks the current direction again and restarts Steps to go, UP unlocks.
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
| **Light > Brightness** | 0 to 100 % | with a live preview |
| **Light > Duration** | 1, 2, 3, 5, 10 s | light time on the watch face |
| **Light > App light** | 10 to 360 s | light time in menus, modes and Tools, every key restarts it |
| **Light > Fade** | On, Off | the light fades in and out |
| **Raise wake > Raise to wake** | Off, **On**, Custom | On is new: active all day |
| **Raise wake > Raise sens.** | High, Middle, Low | how much you must turn the wrist |
| **Watch face > Top line** | one item or Cycle | what stands above the time |
| **Watch face > Var. line** | up to three items | a bottom row with items in turn |
| **Watch face > Cycle speed** | 1 to 10 s | for both lines |
| **Watch face > Bottom rows** | On, Off for each | rows that DOWN and BACK skip |
| **Watch face > Name days** | Off, On | Czech holidays and name days |
| **Contrast** | 0 to 100 % | with a live preview |

`Light` also holds the original Light button and Light color.

### General > Location

| Setting | Values | What it does |
|---|---|---|
| **City** | about 1200 cities | continent, country, city. One choice sets sunrise, the moon, sidereal time, declination and the home city |
| **Time** | Custom, By city, or another city | time zone and summer time of the main clock. The clock moves to the new zone at once and changes to summer time without the phone |
| **Coordinates** | | the original location for sunrise |
| **Sunrise**, **Moon**, **Sidereal** | City, Custom | what each of them uses |

### General > Time-date

| Setting | Values | What it does |
|---|---|---|
| **Zones > Dual time** | city, UTC or Custom | the city follows its own summer time |
| **Zones > Zulu time** | On, Off | UTC on the watch face |
| **Alarm opt. > Snooze**, **Snooze rep.** | Off, 3 to 45 min, 1x to 12x | |
| **Alarm opt. > Alarm light** | On, Off | light while an alarm rings |
| **Accuracy > Calibr. RTC** | −2.00 to +2.00 s/day | corrects how fast the clock runs, with the value in ppm |
| **Accuracy > TCXO RTC** | Off, On, Custom | corrects the clock for temperature. A watch crystal runs slower when it is warmer or colder than about 25 °C. The watch measures the temperature every 10 minutes and adds the lost time once a day. Custom has five crystal curves |
| **Seconds ring** | see [above](#more-on-the-watch-face) | |

### General

| Setting | Values | What it does |
|---|---|---|
| **Language** | English, Czech | Czech with accents |
| **Step > Step length** | Off, 30 to 150 cm | shows the distance next to the steps, everywhere |
| **Buttons > Auto-lock** | Off, 5 to 60 s | locks the buttons on the watch face |
| **Buttons > Hold time** | 1.0, 1.5, 2.0, 2.5 s | length of a long press, the circle follows it |
| **Buttons > Auto exit** | Off, 10, 30, 60 s | when menus return to the watch face |
| **Battery > Batt counter** | date, alert, maximum | months since the battery was changed and a reminder to replace it |
| **Battery > Indicators** | Batt. ind., Drain ind., Timer ind. | battery icon always or only when low, blinking of the battery and bell icons |
| **Stealth** | Off, On | see [Stealth](#stealth) |
| **About** | | Corium version, battery in % and mV, EEPROM and RAM usage |
| **System > Reset settings** | | also clears everything added by Corium |
| **System > Developer** | | the hidden factory test menu and a debug screen. Do not change things there you do not understand |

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
| **Alarms > Storm sens.** | 2 to 6 hPa | pressure drop that starts the Storm alarm |
| **Alarms > Alt. alarm** | −500 to 9000 m | |
| **Sensor > Abs. pres.** | | pressure as the sensor reads it |
| **Indicator** | Inline, Off, Trend, Hidden | Inline underlines ALTI, BARO or DIVE on the watch face, Off is the original, Trend shows the trend icon only while the barometer is active, Hidden shows nothing |
| **Sensor > Temp offset** | −10 to +10 °C | corrects the shown temperature for body heat |
| **Sensor > Sensitivity** | 5, 8, 10, 15, 20 m | when the profile switches to altimeter |

### Compass

Memory, Steps to go, Calibration, `Heading` (Declination, North, Tilt 3D), Mag. field and Sleep, see [Compass](#5-compass).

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
- The way steps are detected, the way the Storm alarm evaluates the pressure and the switching between altitude and pressure are the original ones.
- With the step counter off, steps are counted only while a log records or the compass counts Steps to go.
- `Sync App` was removed from `Settings > General`, `Update` stays.

---

# Build it, patch it, flash it

## What you need

| What | Version / note |
|---|---|
| Suunto Core 2 | with official firmware **1.14.2** (Bootloader 1.0.44, Bluetooth 1.0.54) or an older Corium |
| Official package | `Explorer-fw_1.14.2-A-5174928.zip`, md5 `fdaa98792f3c3daf081a172cf216a2c5` |
| Python | 3.10 or newer, standard library only. The optional `check_handlers.py` needs `capstone` |
| Arm GNU Toolchain | `arm-none-eabi-gcc`, `as`, `ld`, `objcopy`, `objdump`, `nm`, tested with 14.2.Rel1. On `PATH`, or set `ARM_TOOLCHAIN` to its `bin` folder |
| OTA tool | Suunto Core 2 Flasher II from [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher), an Android app |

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
    --out work/Application_v1.14.2-corium203.bin \
    --version-text "Corium 2.0.3"
```

Expected result:

```
wrote work/Application_v1.14.2-corium203.bin len 441326 cave 0x5590C end 0x7DBEA md5 4eb7380281bfafacb7cf7f5b97999e41
```

The same md5 means you have byte for byte the released Corium 2.0.3. A different version of the compiler can give a different md5, the C part is compiled. What the script does:

1. reads all firmware addresses from `patches/port_1_14_2.py`,
2. copies the tables it extends (menus, strings) out of **your** image into `patches/gen/`,
3. turns the text databases in `patches/data/` into tables,
4. assembles `patches/corium.s` with its parts `corium_b.s` to `corium_k.s` and compiles `corium_k.c` into a block appended after the original code,
5. redirects the patched places to the new code, after checking that each one holds the expected original bytes,
6. seals the image with a new CRC32.

A wrong or already modified input stops with an error and nothing is written.

## 3. Pack and check an OTA ZIP (optional)

The OTA tool can take the `.bin` directly. For a complete package:

```sh
python scripts/rebuild_application_zip.py \
    --base Explorer-fw_1.14.2-A-5174928.zip \
    --app work/Application_v1.14.2-corium203.bin \
    --out work/Explorer-fw_1.14.3-corium203.zip \
    --offer-version 1.14.3 --no-seal

python scripts/validate_package.py work/Explorer-fw_1.14.3-corium203.zip \
    --base Explorer-fw_1.14.2-A-5174928.zip      # must print: ok
```

Only the Application is replaced. The package is offered as 1.14.3 so that the watch takes it as an update. `validate_package.py` checks the rules of the bootloader: changed length, magic, load address, untouched version word, end pointer, CRC32 and the order of the parts.

## 4. Try it in the emulator (recommended)

Load your own `Bootloader1`, `Bootloader2` and the new Application into [core2-emulator](https://github.com/kruzelaadam/core2-emulator) and go through the screens.

## 5. Flash it

You need the Android app *Suunto Core 2 Flasher II* from [core2-ota-flasher](https://github.com/kruzelaadam/core2-ota-flasher). The whole way step by step, including the way back and what to do when something fails, is in **[docs/INSTALL.md](docs/INSTALL.md)**. In short:

1. On the phone turn off the *Nearby devices* permission of the Suunto app, but keep the app installed.
2. In the flasher pick the watch, the official version 1.14.2 and your `.bin` as *Modified Application*, then tap *Build and Verify*.
3. On the watch hold **DOWN + BACK** on the watch face and confirm `Bluetooth?`. On the official firmware use `Settings > General > Update`.
4. Tap *Flash* and wait for the result. `About` on the watch must show the Corium version.
5. To go back, use *Flash original firmware* in the same app.

After the first start choose your city in `Settings > General > Location` and set `Time` to `By city`. Check your alarms if you come from Corium 1.6.1 to 1.7.3.

If a watch ever keeps crashing, hold **all five buttons for about 15 seconds** until the update screen appears and flash again. This is original firmware and works in every version. An old crash screen can stay visible after flashing, holding all five buttons for about 30 seconds clears it.

# Change it: write your own patch

The code is Cortex-M0+ Thumb assembler, with a part in C, and almost without hard-coded firmware addresses: they all live in `patches/port_1_14_2.py`. A new On / Off setting is a few lines of tables, a new app is one screen description and a few key handlers. **[docs/BUILDING.md](docs/BUILDING.md)** explains the image format, the screen system of the watch, both examples step by step, the rules that keep the watch from crashing, testing, and porting to a newer official firmware with `find_anchors.py`.

# Known limits

- When the clock jumps over the start of an alarm's minute, for example when a sync with the phone moves it from 6:59:40 to 7:00:03, the 7:00 alarm does not ring that day.
- When only the phone changes the time zone and the city in the watch stays the same, Sunrise al. follows the sunrise of the old city. Change `Location > City`.
- A sync that moves the clock back by a few seconds can shorten a running Nap alarm by up to a minute.
- With Stealth on and the pressure trend hidden, the dot can stay lit without blinking on the ALTI screen. It clears on the watch face.
- Rarely, `Settings > Display` may not open. Go back and try again. The cause is not known.
- Not tried on a real watch yet: Pool count and DIVE in water, Alt. alarm, Sun & moon, Position fix, alarms over a time change and the real battery life. The whole list is in [TESTED.md](docs/TESTED.md).
- The flash is full, 22 bytes are left. A new function needs something else to shrink.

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
| `patches/corium_h.s` | step length, Var. line, Top line, Swatch and Binary time, Metronome, Converter, Days until |
| `patches/corium_i.s` | Stealth, Pool count, G-meter, Variometer, Sidereal, Sun & moon, Steps to go, siren |
| `patches/corium_j.s` | folders of Settings and Apps |
| `patches/corium_k.c`, `corium_k.s` | cities, time zones, alarms, declination, tides, name days, Czech |
| `patches/data/` | readable databases: cities, harbours, name days, magnetic model, Czech texts and letters |
| `patches/kdata.py` | turns the databases into tables |
| `patches/check_handlers.py` | checks the key handlers in a finished image |
| `patches/port_1_14_2.py` | every firmware address and ID, for official 1.14.2 |
| `patches/build_corium.py` | the build: official image + port map → sealed Corium image |
| `patches/find_anchors.py` | finds the same places in a newer official firmware and proposes a new port map |
| `scripts/rebuild_application_zip.py` | packs the image into an OTA ZIP |
| `scripts/validate_package.py` | checks an OTA ZIP against the bootloader rules |
| `docs/` | documentation and screenshots |

`patches/gen/` and every `.bin` and `.zip` are ignored by git on purpose.

# Data sources

| Data | Source | License |
|---|---|---|
| Cities (`cities.txt`) | [GeoNames](https://www.geonames.org/), names shortened | CC BY 4.0 |
| Harbours (`harbours.txt`) | TICON-4, [doi 10.17882/109129](https://doi.org/10.17882/109129), 15 constituents, rounded | CC BY 4.0 |
| Magnetic model (`wmm2025.txt`) | World Magnetic Model 2025, NOAA NCEI and British Geological Survey | public domain |
| Czech name days (`namedays.txt`) | Czech Wikipedia | CC BY-SA 4.0 |

# Testing

Features were tested in the [emulator](https://github.com/kruzelaadam/core2-emulator). The emulator does not model everything: the compass and tilt screens were tested with simulated sensor samples. The screenshots show sample data. What was also tried on a real watch is in [docs/TESTED.md](docs/TESTED.md).

# License

The source code, scripts and documentation are under the [MIT license](LICENSE). The databases in `patches/data/` keep the licenses of their [sources](#data-sources): cities and harbours CC BY 4.0, Czech name days CC BY-SA 4.0. The license does not cover Suunto's firmware or trademarks, and it gives nobody the right to publish a built image, because that contains Suunto's code.

# Copyright and disclaimer

- This repository contains **no Suunto firmware**: no binaries, memory dumps or keys. It holds original patch source code, build scripts and documentation. The sources contain firmware **addresses**, not firmware code.
- The build reads your official image and copies a few tables out of it into `patches/gen/`. **Never publish the official firmware, the `patches/gen/` folder or a built Corium image**, because a built image contains the official firmware.
- Corium is an independent project. It is not affiliated with or endorsed by Suunto. All trademarks belong to their owners.
- **Use it entirely at your own risk.** The software is provided "as is", without any warranty. Flashing modified firmware can make the watch unusable and may void the warranty. The authors accept no liability for damaged watches, lost data or any other consequence. Do not rely on the watch where your safety depends on it.
