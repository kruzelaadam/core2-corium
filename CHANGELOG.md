# Changelog

Release notes of every Corium version, newest first. Each version is built from the official Suunto Core 2 Application firmware 1.14.2.

## Corium 1.4.2 (22.12.2026)

Corium 1.4.2 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release adds a big barometer graph, stopwatch splits, a repeating countdown, DST regions, selectable alarm tones, a battery age counter, a QNH / Real reference pressure, next alarm, pressure and altitude on the watch face bottom line, and fixes the Epoch Time display.

### Display

- Seconds ring Analog: the hands are now redrawn once a minute; hour hand two marks, minute hand one mark
- Seconds ring: a short press of Light (or another button) no longer makes the seconds hand blink; the long-press circle appears only after a moment of holding
- Indicator in Settings > Alti-baro: new Hidden option turns off every indication (trend icon on the watch face and the underline)
- Watch face bottom line (DOWN): new views Next alarm (ALARM 07:30, shown only while an alarm is on), sea level pressure and live altitude. The altitude is measured every second only while it is shown. Order: seconds, dual time, Zulu, sunrise / sunset, steps, moon, next alarm, countdown, stopwatch, battery, date, temperature, graph, pressure, altitude

### Clock

- DST in Settings > General > Time-date is now Off, EU, USA or Australia (each with its own change dates); an old On becomes EU
- Stopwatch: before starting, DOWN cycles the bottom line between Time, Lap and Split. Started in Lap or Split, the middle button stores a mark (up to 30) and DOWN browses them (L2 0:12.3 = lap time, S2 0:24.6 = time since start). BACK only leaves, the stopwatch keeps running and the values stay. Hold UP stops a running stopwatch, and resets a stopped one with all marks; the long-press circle shows while holding
- Countdown Repeat: hold UP in the countdown setting to switch Repeat on or off (the title shows Repeat, the long-press circle shows while holding). At zero the countdown rings, starts again and asks Repeat? with No / Yes like Snooze: Yes (DOWN) keeps it going, No (BACK) stops it, also with locked buttons. Without an answer it repeats up to the Snooze rep. count
- Countdown: BACK on a paused countdown only leaves, the time left stays for later. Hold UP on a paused countdown resets it to the set time (the long-press circle shows while holding); on a reset countdown hold UP still switches Repeat
- Stopwatch: no leftover piece of the long-press circle after a reset and a new start
- Epoch Time: fixed, the time no longer overflows (big hours and minutes, small seconds)

### Barometer

- BARO mode: the middle now shows a big pressure graph with twice the resolution (0.5 hPa per pixel); the sea level pressure moved to the bottom line and cycles with the other bottom views (DOWN). The small graph on the watch face stays. The fine graph fills within about a day, until then it uses the original 1 hPa samples
- Reference > Pressure (was Sea level): enter the pressure, then choose QNH (default, the pressure is already reduced to sea level, as before) or Real (the actual pressure at your place, as the sensor reads it; the watch converts it to sea level). BACK keeps the old reference. The altitude follows the new reference as before

### Sounds

- Alarm tone in Settings > Tones: Default, Rising, Chirp, Double, Melody, Siren; each tone plays once while browsing and stops when you leave. Used by the alarms and the Nap Alarm

### Compass

- Leaving COMP mode puts the compass to sleep the same way as the Sleep timer, so going back to COMP no longer shows a blank screen for a moment; press UP to start it again

### System

- Settings > General: Batt. ind., Drain ind. and Timer ind. moved into a new Indicators menu under Auto-lock
- Settings > Alti-baro: Alt. alarm moved right under Storm alarm
- Apps > Tide wave: no leftover pieces of the tide graph under the menu after leaving
- Batt counter in Settings > General: months since the battery was changed (a battery lasts about 16 months); press the middle button to set the change date (day, month, year)

## Corium 1.2.4 (21.12.2026)

Corium 1.2.4 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release adds a temperature compensated clock (TCXO RTC), stopwatch laps, two new Apps (Tide wave and Epoch Time), a Raise to wake sensitivity, an Alti-baro switching sensitivity and an Analog seconds ring, and fixes the long press animation and the compass sleep.

### Display

- Seconds ring: new Analog option in Settings > General > Time-date > Seconds ring; the ring shows an hour hand (two marks) and a minute hand (one mark) and stays on all the time
- Raise sens. in Settings > Display (High, Middle, Low): how much you have to turn the wrist to wake the display with Raise to wake; High is the original behaviour
- Fixed: the spinning circle of every long press now runs a full circle before the function starts

### Clock

- Calibration in Settings > General > Time-date is renamed to Calibr. RTC
- TCXO RTC in Settings > General > Time-date (Off, On, Custom): corrects the clock for temperature. The watch crystal runs slower when it is warmer or colder than about 25 °C; the watch measures the temperature every 10 minutes and adds the lost time once a day at 03:00:30 together with Calibr. RTC. On uses a typical crystal curve (-0.034 ppm/°C², 25 °C), Custom lets you pick one of five crystal curves (FC-135, CM7V, Cold, Warm, Flat). The bottom line shows the current deviation and the daily correction, for example -3.4ppm 0.3s
- Dual time: set only hours and minutes (no seconds step any more)
- Zulu time moved right under Dual time in Settings > General > Time-date
- Stopwatch laps: the middle button stores a lap while the stopwatch runs (it keeps running), DOWN cycles the stored laps 1:, 2:, 3: on the bottom line (lap time, for example 2: 0:12.3); until the first lap the bottom line shows the time of day; BACK or leaving the stopwatch clears all laps (up to 30 laps)

### System

- Compass: the compass sensor now always sleeps as soon as you leave the compass (COMP mode and Mag. field)
- Compass calibration: while the compass is calibrating the sleep time is 180 s, so the calibration is not cut short by a short Compass Sleep setting
- Sensitivity in Settings > Alti-baro (Default, 8 m, 10 m, 15 m, 20 m): how big an altitude change within about 80 to 160 s switches the automatic profile from barometer to altimeter; Default is the original 5 m, higher values keep the barometer on during small movements (for example in a building)

### Apps (hold UP on the watch face)

- Tide wave: high and low tides for one place. Press the middle button and set the date and time of a known high tide (from a local tide table); the watch then follows the 12 h 25 min tide cycle. The middle shows the tide wave with a dot for now, the bottom the next tide (High 22:25 or Low 16:12); UP and DOWN browse the following tides up to about a month ahead and the top line shows their date when it is not today. The wave is higher at spring tides and lower at neap tides by the moon phase. Accuracy is about 30 to 60 minutes, local effects are not known
- Epoch Time: shows the current time and the Unix time (seconds since 1.1.1970 UTC) at the bottom; UTC is taken from the Zulu time offset, without Zulu time set the local time counts as UTC

## Corium 1.2.3 (20.12.2026)

Corium 1.2.3 is a feature and bug fix release of Corium, an alternative firmware for the Suunto Core 2.
This release adds a Nap Alarm, an altitude alarm, an hourly beep, a temperature offset and more alarm and indicator settings, fixes the alarm icon blinking and the backlight brightness during tones, and improves the lock animation, the calibration screen and the magnetic field screen.

### Display

- Fixed: the alarm icon now blinks on every screen (watch face, modes, Tools and menus) while the stopwatch or countdown runs, no matter what the bottom display line shows (it still does not blink while the stopwatch or countdown is open)
- Fixed: the backlight no longer flickers to a brighter level during key tones or the alarm and keeps the set brightness
- Inline indicator: the ALTI, BARO, COMP and DIVE screens now underline the current mode together with the last position (Tools); the main watch face still underlines ALTI, BARO or DIVE by the barometer profile
- Timer ind. in Settings > General (On/Off): choose whether the alarm icon blinks while the stopwatch or countdown runs

### Clock

- Nap Alarm in Tools > Alarm (after Alarm 1, 2 and 3): turn it On, pick 15, 30, 45, 60, 90, 120, 150 or 180 minutes and confirm to start it; it rings once like any other alarm (same snooze and alarm light rules) with Nap Alarm as the title, then switches itself off; the last duration is remembered
- Calibration screen now shows the correction in seconds per day in the middle and the RTC crystal deviation in ppm at the bottom (1.00 s per day is about 12 ppm)
- Hourly beep in Settings > Tones: Off, Always, or Custom with a start and end hour (for example 7:00 to 22:00, the range may pass midnight); a short double beep on every full hour that plays even with button tones off and never over a ringing alarm
- Snooze rep. in Settings > General > Time-date (1x to 12x): how many times a snoozed alarm rings again (12x is the original behaviour)

### System

- Mag. field: the compass sensor now goes to sleep after the Compass Sleep time, the bottom line then shows Compass off, and UP or DOWN wakes it up again; leaving the screen now always switches the compass sensor off (it used to keep running until the Compass Sleep time)
- Alt. alarm in Settings > Alti-baro: turn it On and set a target altitude; when you climb or descend past it the watch rings and shows Alt. alarm with the altitude and Turn off?, any button closes it; the backlight follows Time-date > Alarm light; the alarm fires once and then switches itself off, and Off disables it completely
- Temp offset in Settings > Alti-baro (-10 to +10 °C): corrects the temperature shown everywhere for body heat

### Other

- Holding Light to lock or unlock the buttons now shows the same spinning circle around the display as the other long presses

## Corium 1.2.2 (20.12.2026)

Corium 1.2.2 is a feature and bug fix release of Corium, an alternative firmware for the Suunto Core 2.
This release adds new bottom display line views, saved altitude references, a storm distance app, a flashlight and new battery and indicator options.

### Display

- Temperature view on the bottom display line (date on top, temperature below)
- Barometer minigraph view on the bottom display line
- Dual time on the bottom display line now shows as 13:00 D, so it is easy to tell apart from Zulu time (13:00 Z)
- BACK on the unlocked main watch face cycles the bottom display line backwards (DOWN still cycles forwards); Dual time and Zulu time are now next to each other
- Battery icon shows no segments when the battery is critically low (one segment when low)
- Batt. ind. setting to General settings: Always, or Only low (battery icon is hidden until the battery is low)
- Drain ind. setting to General settings turns the battery icon blinking on or off
- Battery icon blinks on every screen (watch face, modes, Tools and menus) while the backlight is on or the compass is measuring
- Alarm icon now blinks only while the stopwatch or countdown runs in the background (not for the compass, and not while the stopwatch or countdown is open)
- Fixed: in menus every button press now keeps the backlight on for the App light time (it used to switch off a fixed time after it was turned on)
- Indicator setting to Alti-baro settings: Inline (default), Off (original behaviour) or Trend
- Inline: the main watch face underlines ALTI, BARO or DIVE by the barometer profile, and the ALTI, BARO, COMP and DIVE screens always underline the last position (Tools), so it is clear you are not on the main watch face
- Trend: original underline, and the barometer trend indicator on the watch face and the ALTI screen is shown only while the barometer profile is active

### Clock

- Alarm Turn off? screen (Snooze Off) now shows Alarm 1, 2 or 3 on top, the time in the middle and Turn off? at the bottom
- Fixed: with locked buttons (Auto-lock or Light hold) the Turn off? screen could not be dismissed in Corium 1.2.0 and closed only after about 2 minutes
- Auto-lock setting to General settings (locks the buttons after 5, 10, 15, 30 or 60 s on the main watch face)
- Fixed: the alarm icon now keeps blinking while the alarm is snoozed

### System

- Battery screen at the end of General > About (DOWN from the last screen), showing battery % and mV
- Mag. field setting to the Compass menu shows the measured magnetic field strength in µT (the earth's field is about 25 to 65 µT)
- North setting to the Compass menu (True or Magnetic north)
- Abs. pres. setting to the Alti-baro menu shows the absolute (station) pressure in hPa
- Save ref setting to the Alti-baro menu: Custom 1, 2 and 3, each with Set (use as altitude reference), Save (store the current altitude) and Edit (hold UP or DOWN for steps of 10 m)

### Other

- Tools > Flashlight (green backlight at full power for 5 minutes), also by holding BACK on the main watch face; if the backlight was on before, it stays on after the flashlight closes
- Tools > Apps, also by holding UP on the main watch face
- Apps > Storm dist.: press NEXT at the lightning flash and again at the thunder to get the storm distance in km
- The watch has no low battery beep, so there is no sound setting for it

## Corium 1.2.0 (19.12.2026)

Corium 1.2.0 is the third feature release of Corium, an alternative firmware for the Suunto Core 2.
This release adds three alarms, automatic daylight saving time, Zulu time and many new display and sound options.

### Display

- Fade setting to the Display menu (backlight turns on and off smoothly)
- App light setting to the Display menu (backlight time in menus and modes, 10 s to 6 min)
- Battery icon blinks while the backlight is on
- Alarm icon blinks while the compass or the countdown is running
- Main watch face underlines ALTI, BARO or DIVE to show whether the barometer trend is being measured

### Clock

- Three alarms in Tools > Alarm, each with Once, Everyday, Weekdays, Weekend or Custom days
- DST setting to Time-date settings (automatic summer and winter time, EU rules)
- Snooze setting to Time-date settings (Off, 3, 5, 10, 15, 30 or 45 min)
- Alarm light setting to Time-date settings (backlight on or off while the alarm rings)
- Zulu time setting to Time-date settings, shown on the bottom display line as 13:00 Z
- Bottom display line returns to your last choice after the stopwatch or countdown is cleared
- Seconds ring setting now shows its values correctly on the watch

### System

- Developer menu at the bottom of General settings (built-in sensor tests and debug screens)
- Compass Sleep setting to the Compass menu (10 s to 6 min)

### Other

- Alerts menu in Tones settings turns Storm alarm, Reference and Step target sounds on or off one by one
- Altimeter now works below -500 m, maximum depth is no longer limited to 12 m and the temperature display is unlimited

## Corium 1.1.0 (19.12.2026)

Corium 1.1.0 is the second feature release of Corium, an alternative firmware for the Suunto Core 2.
This release adds new display, clock and button features and polishes how the settings behave.

### Display

- Contrast setting to the Display menu
- Backlight duration setting (1, 2, 3, 5 or 10 s) to the Display menu
- Backlight stays on for 60 s while browsing menus
- Light button now turns the backlight off when it is already on
- Backlight turns on when the Light button is released, so locking and unlocking no longer lights it
- Leaving Brightness keeps the backlight on if it was on before
- Raise to wake has a new On option (always active) next to Off and Custom

### Clock

- Seconds ring setting to Time-date settings (Default, Off, Always, 3, 5 or 10 s)
- Seconds on the bottom display line no longer turn off after 2 minutes
- New bottom display line option with only the date on top

### System

- Holding Down on the main watch face opens Light color
- Holding Down and Back on the main watch face opens Update
- Up button on the main watch face pauses and resumes a running stopwatch or countdown
- Values in Corium settings now wrap around from maximum to minimum and back

## Corium 1.0.x

The first releases, without separate release notes (see docs/Patches.md, sections 3.1 to 3.10):

- Tool renamed to Tools
- the About screen shows the Corium version instead of Software
- two-digit year in the date on the main watch face (THU 17.12.26)
- RTC calibration in Settings > General > Time-date (-2.00 to +2.00 s per day)
- battery in percent on the bottom display line (Batt: 87%)
- Brightness setting in the Display menu (0 to 100 %, live preview)
- UP on the main watch face opens Tools, NEXT or BACK on the top level of Tools returns to the watch face
- Contrast and Duration settings, Light button toggle (also part of 1.1.0)
