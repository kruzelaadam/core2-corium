# Corium 1.4.2: features

This guide covers everything Corium adds to or changes on the official Suunto Core 2 firmware 1.14.2, ordered the way you meet it on the watch. Everything not listed here works exactly as on the official firmware.

Buttons on the Core 2: **UP** (top right), **NEXT** (middle right, the "middle button"), **DOWN** (bottom right), **Light** (top left) and **BACK** (bottom left). "Hold" means a long press. While you hold a button for a long-press function, a circle spins around the edge of the display. It appears after a short moment of holding, and the function starts when the circle is complete.

New settings keep the original style. UP / DOWN change the value and wrap around from the end back to the start. NEXT confirms with a beep. BACK goes one step back or leaves without saving. Corium settings are stored in their own EEPROM slots and survive a restart.

---

## 1. Main watch face

### Buttons on the watch face

| Button | What it does |
|---|---|
| **UP** (short) | opens **Tools** directly. If a stopwatch or countdown is running or paused (its icon is shown next to UP), UP pauses / resumes it as on the original firmware |
| **Hold UP** | opens **Tools > Apps** |
| **DOWN** (short) | next bottom-line view |
| **BACK** (short) | previous bottom-line view (cycles backwards) |
| **Hold DOWN** | opens **Light color** |
| **Hold BACK** | turns on the **Flashlight** (while an alarm is snoozed, hold BACK still cancels the snooze) |
| **Hold DOWN + BACK** | opens **Update** (firmware update over Bluetooth). It also works when Bluetooth or Sync App is off, because the original firmware hides this menu item then |
| **Light** (short) | turns the backlight on, or off when it is already on. The light reacts when you release the button, so locking / unlocking does not light the display |
| **Hold Light** | locks / unlocks the buttons, with the spinning circle |

### Date with year

The date at the top shows a two-digit year, for example `THU 17.12.26` (or `12.17.26` in the M.D format).

### Bottom line views

DOWN cycles forwards and BACK cycles backwards through these views, in this order:

1. **Seconds**: they stay on all the time (the original turns them off after 2 minutes).
2. **Dual time**: shown as `13:00 D`.
3. **Zulu time**: `13:00 Z` (see Time-date > Zulu time).
4. **Sunrise / sunset**.
5. **Steps**.
6. **Moon phase**.
7. **Next alarm**: `ALARM 07:30`, the next alarm that will ring (Alarm 1–3 by their repeat days, or the Nap Alarm). It is hidden when no alarm is on.
8. **Countdown** and 9. **Stopwatch**: shown only while they run, as on the original. After the stopwatch or countdown is cleared, the bottom line returns to your last choice.
10. **Battery**: `Batt: 87%`.
11. **Date only**: the date on top and nothing below.
12. **Temperature**: `25.0°C` (with Temp offset applied).
13. **Pressure graph**: a minigraph of the sea-level pressure.
14. **Pressure**: sea-level pressure, `1013.2 hPa` or `29.92 inHg`.
15. **Altitude**: live altitude, `1234 m` or `4049 ft`. The watch measures fast (every second) only while this view is shown, so it costs battery only while you look at it.

### Seconds ring

Set in `Settings > General > Time-date > Seconds ring`:

| Option | Behaviour |
|---|---|
| Default | original behaviour: the ring runs for about 2 minutes |
| Off | the ring is never shown |
| Always | the ring is always on |
| 3 s / 5 s / 10 s | the ring shows for that long after a button press |
| Analog | the ring shows an hour hand (two marks) and a minute hand (one mark), redrawn once a minute, always on |

A short press of Light or any other button no longer makes the seconds hand blink.

### Indicator underline (barometer profile)

With `Alti-baro > Indicator` set to **Inline** (default), the watch face underlines **ALTI**, **BARO** or **DIVE** to show what the automatic Alti-baro profile is doing:

- **BARO**: the barometer is measuring the pressure trend (the storm alarm works only in this state).
- **ALTI**: the watch paused the trend because the altitude is changing.
- **DIVE**: water was detected.

On the ALTI, BARO, COMP and DIVE screens, Tools is underlined as well, so you always see that you are not on the watch face. See section 6 for the other options.

### Icons

- The **battery icon** blinks on every screen while the backlight is on or the compass is measuring (it can be turned off, see Drain ind.). It shows no segments when the battery is critically low (one segment when low). With `Batt. ind. = Only low` it is hidden until the battery is low.
- The **alarm icon** blinks on every screen while the stopwatch or countdown runs in the background (not while they are open) and while an alarm is snoozed. It can be turned off with Timer ind.

### Auto-lock

`Settings > General > Auto-lock` (Off, 5, 10, 15, 30, 60 s) locks the buttons after that much time without a press on the watch face. It is the same lock as holding Light, and you unlock it by holding Light. Alarms, the countdown Repeat? question and the altitude alarm can still be answered while the buttons are locked.

---

## 2. Tools

`Tools` (the original "Tool") contains Countdown, Stopwatch, Alarm, **Flashlight**, **Apps** and Settings. On the top level of Tools, NEXT or BACK returns to the watch face.

### Stopwatch

- **Before the start** (reset stopwatch), DOWN chooses what the bottom line does: **Time** (time of day), **Lap** or **Split**.
- **Started in Lap or Split**, the middle button (NEXT) stores a mark while the stopwatch keeps running. You can store up to 30 marks. DOWN browses them:
  - `L2 0:12.3` is the time of lap 2;
  - `S2 0:24.6` is the time from the start to mark 2.
- **BACK only leaves.** The stopwatch keeps running and all marks stay. When you come back, they are shown again.
- **Hold UP**: on a running stopwatch it stops it; on a stopped one it resets it together with all marks. The circle spins while you hold.

### Countdown

- **Repeat**: hold UP on a reset countdown to switch Repeat on or off. The title then shows `Repeat`.
- With Repeat on, the countdown rings at zero and starts again right away, and the watch asks **Repeat?**:
  - **DOWN = Yes** keeps it repeating;
  - **BACK = No** stops it.
  - It works with locked buttons too.
  - Without an answer it repeats at most as many times as Snooze rep. allows, then stops.
- **Pause stays**: BACK on a paused countdown only leaves. The remaining time stays paused for later.
- **Hold UP on a paused countdown** resets it to the set time. The circle spins while you hold.
- The alarm and countdown sounds always play; they cannot be muted.

### Alarm: three alarms and a Nap Alarm

`Tools > Alarm` opens **Alarm 1**, **Alarm 2**, **Alarm 3** and **Nap Alarm**.

- **Alarm 1–3** each have their own On / Off, time and repeat. Setting one goes like this:
  1. Choose On / Off.
  2. Set the hour, then the minutes.
  3. Choose the repeat: **Once**, **Everyday**, **Weekdays**, **Weekend** (Saturday + Sunday) or **Custom**.
  4. For Custom, turn each day Monday–Sunday on or off; the bottom shows the week, for example `MTWTF--`.
- A **Once** alarm turns itself off after it rings.
- The **Turn off?** screen (used when Snooze is Off) shows `Alarm 1/2/3` on top, the alarm time in the middle and `Turn off?` at the bottom.
- **Nap Alarm**: turn it On, pick 15, 30, 45, 60, 90, 120, 150 or 180 minutes and confirm. It rings once, like any other alarm, with `Nap Alarm` as the title, and then switches itself off. The last duration is remembered.
- Snooze, Snooze rep., Alarm light and Alarm tone (see below) apply to all alarms.

### Flashlight

`Tools > Flashlight`, or hold BACK on the watch face.

- The backlight turns green at full power for 5 minutes. A countdown `4:58` is shown.
- BACK or NEXT closes it.
- If the backlight was on before, it stays on after the flashlight closes. The original light color and brightness come back.

### Apps

`Tools > Apps`, or hold UP on the watch face.

- **Storm dist.**: press NEXT at the lightning flash and again when you hear the thunder. The watch shows the storm distance in km.
- **Tide wave**: high and low tides for one place.
  - Press NEXT and enter the date and time of one known high tide, from a local tide table. The watch then follows the 12 h 25 min tide cycle.
  - The middle shows the tide wave with a dot for now. The bottom shows the next tide (`High 22:25` / `Low 16:12`).
  - UP / DOWN browse the following tides, up to about a month ahead. When a tide is not today, its date is shown on top.
  - The wave is higher at spring tides and lower at neap tides, by the moon phase.
  - Accuracy is about 30–60 minutes. Local effects are not known to the watch.
- **Epoch Time**: the current time, with the Unix time (seconds since 1.1.1970 UTC) at the bottom. UTC comes from the Zulu time offset. Without Zulu time, local time counts as UTC.

---

## 3. Settings > Display

| Setting | Values | What it does |
|---|---|---|
| **Brightness** | 0–100 % in 5 % steps | backlight brightness, with a live preview |
| **Contrast** | 0–100 % (16 hardware steps) | LCD contrast, with a live preview |
| **Duration** | 1, 2, 3, 5, 10 s | backlight time on the watch face and with locked buttons |
| **App light** | 10, 30, 60, 120, 180, 240, 360 s (default 60 s) | backlight time in menus, modes and Tools. Every button press restarts it. In COMP mode the Compass Sleep time applies |
| **Fade** | On / Off | the backlight turns on and off smoothly |
| **Raise to wake** | Off / **On** / Custom | the new **On** keeps raise-to-wake active all the time (Custom = only between a start and end time, as on the original) |
| **Raise sens.** | High / Middle / Low | how much you must turn the wrist to wake the display. High is the original behaviour |

Other backlight fixes:
- Leaving Brightness keeps the backlight on if it was on before.
- The backlight no longer flickers brighter during key tones or the alarm.

---

## 4. Settings > General

### Time-date

| Setting | What it does |
|---|---|
| **Calibr. RTC** | corrects how fast the clock runs: −2.00 to +2.00 s per day in 0.05 s steps (+ for a watch that runs slow). The screen shows the correction in s/day and the crystal deviation in ppm (1.00 s/day ≈ 12 ppm). The correction is applied once a day at 03:00:30 |
| **TCXO RTC** | Off / On / Custom: corrects the clock for temperature. Details below |
| **Seconds ring** | Default / Off / Always / 3 s / 5 s / 10 s / Analog (see section 1) |
| **DST** | **Off / EU / USA / Australia**: automatic summer / winter time, each region with its own change dates. An old On setting becomes EU |
| **Snooze** | Off, 3, 5, 10, 15, 30, 45 min: snooze length. With Off there is no snooze, and the alarm asks `Turn off?` instead |
| **Snooze rep.** | 1x–12x: how many times a snoozed alarm rings again (12x is the original) |
| **Alarm light** | On / Off: whether the backlight is on while an alarm (or the altitude alarm) rings |
| **Dual time** | hours and minutes only (no seconds step) |
| **Zulu time** | offset of UTC from local time. It is shown on the bottom line as `13:00 Z` and used by Epoch Time. It sits right under Dual time |

**TCXO RTC in detail.** The watch crystal runs slower when it is warmer or colder than about 25 °C.

- The watch measures the temperature every 10 minutes and adds the lost time once a day, together with Calibr. RTC.
- **On** uses a typical crystal curve (−0.034 ppm/°C², 25 °C).
- **Custom** lets you pick one of five curves: FC-135, CM7V, Cold, Warm, Flat.
- The bottom line shows the current deviation and the daily correction, for example `-3.4ppm 0.3s`.

### Auto-lock

Off, 5, 10, 15, 30, 60 s. See section 1.

### Indicators

A submenu right under Auto-lock:

| Setting | Values | What it does |
|---|---|---|
| **Batt. ind.** | Always / Only low | battery icon always shown, or hidden until the battery is low |
| **Drain ind.** | On / Off | blinking of the battery icon while the backlight or compass is on |
| **Timer ind.** | On / Off | blinking of the alarm icon while the stopwatch or countdown runs |

### Batt counter

- Shows the months since the battery was changed. The bottom says `months (16)`: a battery lasts about 16 months.
- Press NEXT to set the change date (day, month, year).

### About

- The `Software` line shows the version, **Corium 1.4.2**.
- After the last About screen, DOWN opens a **Battery** screen with the battery level in % and its voltage in mV.

### Developer

The built-in factory test menu (sensor tests, display, buzzer, backlight, EEPROM, compass and more) and a Debug screen (barometer profile, BLE). It is meant for diagnostics, so do not change things there you do not understand.

---

## 5. Settings > Tones

| Setting | What it does |
|---|---|
| **Alerts** | a submenu that turns the **Storm alarm**, **Reference** ("set reference?") and **Step target** sounds on or off one by one. Alarms and the countdown always sound |
| **Hourly beep** | Off / Always / Custom. A short double beep on every full hour. Custom has a start and end hour (for example 7–22 h; the range may pass midnight). It plays even with button tones off, but never over a ringing alarm |
| **Alarm tone** | Default (original), Rising, Chirp, Double, Melody, Siren. Each tone plays once while you browse and stops when you leave. Used by Alarm 1–3 and the Nap Alarm |

The official watch has no low-battery beep, so there is no setting for it.

---

## 6. Settings > Alti-baro

In this order:

| Setting | What it does |
|---|---|
| **Reference** | the original reference menu. Its **Pressure** item (originally "Sea level") asks for a pressure, then whether it is **QNH** (already reduced to sea level, as before, default) or **Real** (the actual pressure at your place, as the sensor reads it, which the watch converts to sea level). BACK keeps the old reference. The altitude follows the new reference |
| **Storm alarm** | original |
| **Alt. alarm** | On / Off and a target altitude (−500 to 9000 m; hold UP / DOWN for 10 m steps). When you climb or descend past the target, the watch rings and shows `Alt. alarm`, the altitude and `Turn off?`. Any button closes it, even with locked buttons. The backlight follows Alarm light. It fires once and then switches itself off |
| **Abs. pres.** | shows the absolute (station) pressure in hPa |
| **Indicator** | **Inline** (default, see section 1), **Off** (original), **Trend** (original underline, but the trend indicator on the watch face and the ALTI screen shows only while the barometer profile is active), **Hidden** (no indication at all: no trend icon on the watch face and no underline) |
| **Save ref** | three stored altitudes **Custom 1, 2, 3**, each with **Set** (use it as the altitude reference), **Save** (store the current altitude) and **Edit** (hold UP / DOWN for 10 m steps). Values are kept in metres |
| **Temp offset** | −10 to +10 °C. Corrects the temperature shown everywhere, for body heat |
| **Sensitivity** | Default (5 m, original), 8, 10, 15, 20 m. How big an altitude change in about 80–160 s switches the automatic profile from barometer to altimeter. Higher values keep the barometer on during small movements, for example inside a building |

Extended ranges:
- The altimeter works below −500 m, down to about −5000 m, to the sensor limit of 2050 hPa.
- The maximum depth is no longer cut off at 12 m.
- The temperature display is not limited.

---

## 7. Settings > Compass

| Setting | What it does |
|---|---|
| **Sleep** | 10 s to 6 min (default 3 min): the compass sensor sleeps after this time. While calibrating, the sleep time is always 180 s, so a short Sleep does not cut the calibration short |
| **North** | True (with declination, original) or Magnetic north |
| **Mag. field** | shows the measured magnetic field strength in µT (the earth's field is about 25–65 µT). The sensor sleeps after the Sleep time (the bottom then shows `Compass off`); UP or DOWN wakes it. Leaving the screen always turns the sensor off |

The compass sensor never runs in the background. As soon as you leave COMP mode (or Mag. field), it goes to sleep the same way as when the Sleep time runs out. When you come back to COMP, the compass sleep screen is shown right away, and UP starts it.

---

## 8. Modes

- **BARO mode**: the middle shows a big pressure graph with twice the resolution of the original (0.5 hPa per pixel). The sea-level pressure is on the bottom line, which cycles with DOWN through altitude, temperature, countdown and stopwatch. The fine graph fills within about a day. Until then it uses the original 1 hPa samples. The small graph on the watch face stays. The graph is only another view: measuring, the storm alarm and the original minigraph work as before.
- **ALTI, BARO, COMP, DIVE**: the Indicator underline from section 1 applies here too.

---

## 9. What Corium does not change

- The bootloaders and the Bluetooth firmware stay the official ones.
- The firmware version word stays 1.14.2.
- Original settings keep their EEPROM places.
- Measuring intervals, the storm alarm logic and the step counter are the original ones.
