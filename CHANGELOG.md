# Changelog

Release notes of every Corium version, newest first. Each version is built from the official Suunto Core 2 Application firmware 1.14.2.

## Corium 2.0.3 (26.12.2026)

Corium 2.0.3 is an update of Corium, an alternative firmware for the Suunto Core 2.
This release fixes the alarms and makes the compass more accurate while you walk. Everything from Corium 2.0.2 stays.

### Alarm

- Fixed: two or three alarms set to the same minute ring together and one confirmation closes them all. Before, a Once alarm could stay on and ring again the next day
- Fixed: an alarm that comes while another one is snoozed is no longer lost
- Fixed: an alarm keeps ringing when a countdown ends at the same time. Before, it went silent and stayed on the screen
- Fixed: when a second alarm or Nap alarm comes while the first one rings, one screen shows the new time and one key closes both
- Fixed: Alt. alarm waits until a ringing alarm is closed, before one silenced the other
- Fixed: when daylight saving starts, an alarm set inside the skipped hour rings at the new time, for example at 3:00
- Fixed: when daylight saving ends, an alarm set inside the repeated hour rings only once
- Fixed: Nap alarm rings after the chosen time also when the clock changes in the meantime, by daylight saving, by the phone or by hand
- Fixed: Sunrise al. rang under the title Nap alarm
- Fixed: with button tones Off, Alt. alarm kept sounding for a while after you closed it

### Compass

- Tilt 3D learns also from small tilts of about 20 degrees, usually in 10 to 30 seconds. Before it needed about 45 degrees
- Tilt 3D: walking with a swinging arm no longer spoils the automatic calibration of the watch. In a simulation the average error with a tilt of 15 degrees went down from 49 to 3 degrees
- With Tilt 3D Off the compass works as before
- Fixed: the Steps to go row was shown with the compass asleep also when Steps to go was Off

### Bottom row and Stealth

- The altitude row measures right after you switch to it and then every 10 seconds. Before it measured every second for the first minute and a half, which used more battery
- Stealth asks also before it turns off, Stealth off?, with UP + Light and in Settings > General > Stealth. DOWN or NEXT confirms, BACK changes nothing
- Fixed: with a hidden pressure trend the Stealth dot could stay on the watch face after Stealth was turned off

### Button tones

- Fixed: the Light button could beep shorter or longer depending on whether the backlight was lit. Every beep now has the same length as in the original firmware

### Backlight

- With Fade On and Brightness 100 % the processor rests while the light is on, as in the original firmware. Fading in and out stays the same

### Texts and screens

- Values in the Corium editors are at the same height as in the original ones
- Batt counter: NEXT: set instead of Set: NEXT, the same as in Morse
- Czech: corrected and unified names, for example Alarmy, Krokoměr and Cíl splněn

### After the update

- Turn Compass > Tilt 3D on if you want the more accurate heading while you walk, it is Off by default
- Known issue: rarely, Settings > Display may not open. Please go back and try again. The cause was not found, reports with the exact steps help

### Data sources

- Cities: GeoNames (geonames.org), CC BY 4.0
- Tides: TICON-4 (doi 10.17882/109129), CC BY 4.0
- Declination: World Magnetic Model 2025, NOAA NCEI and British Geological Survey, public domain
- Czech name days: Wikipedia, CC BY-SA 4.0

## Corium 2.0.2 (26.12.2026)

Corium 2.0.2 is an update of Corium, an alternative firmware for the Suunto Core 2.
This release brings the time zone of the watch by city with its own daylight saving, a choice of bottom rows, a cycle speed, a name day app and a siren. Everything from Corium 2.0.1 stays.

### Location

- Time: choose the time zone of the main clock by city, the same as City or Custom. Settings > General > Location > Time. It replaces Default TZ and DST in Time-date. The clock moves to the new zone at once
- Daylight saving of the main clock follows the rules of the chosen city and changes without the phone. A sync with the phone never adds the hour twice
- Sunrise and sunset are shown in the time of the watch, also for a city in another time zone

### Display

- Bottom rows: turn off the bottom rows you do not use, DOWN and BACK on the watch face skip them. Cycle is not affected. Settings > Display > Watch face > Bottom rows
- Cycle speed: 1 to 10 seconds for the top and the bottom line. Settings > Display > Watch face > Cycle speed

### Apps

- Name day: today's Czech holiday or name day, UP and DOWN show other days, NEXT returns to today. Apps > Clocks > Name day
- Alarm: a siren that warns the people around you. Random loud tones at full volume and a flashing red backlight. It asks first, DOWN starts it and BACK stops it. It has no time limit and it also sounds in Stealth. Apps > Utility > Alarm

### Other

- The alarm icon is shown only when an alarm rings later today or tomorrow. Sunrise alarm rings every day, so the icon stays on with it
- Fixed: some texts stayed in English in the Czech menus, for example Always in Seconds ring
- Fixed: Sunrise alarm and Sun compass were wrong with a city in another time zone than the watch
- Fixed: a newly chosen city was used for sunrise and sunset only from the next day after a sync with the phone

### After the update

- Your time zone stays as Custom. Choose Settings > General > Location > Time > By city to follow your city
- Please check your alarms if you update from Corium 1.6.1 to 1.7.3 or from an early 2.0.1
- Known issue: rarely, Settings > Display may not open. Please go back and try again. The cause was not found, reports with the exact steps help

### Data sources

- Cities: GeoNames (geonames.org), CC BY 4.0
- Tides: TICON-4 (doi 10.17882/109129), CC BY 4.0
- Declination: World Magnetic Model 2025, NOAA NCEI and British Geological Survey, public domain
- Czech name days: Wikipedia, CC BY-SA 4.0

## Corium 2.0.1 (25.12.2026)

Corium 2.0.1 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release brings a city database, automatic declination, a tide database, Czech holidays and name days, the Czech language, a locked bearing with Steps to go and a cycling top line.

### Location

- City database: Settings > General > Location > City offers about 1200 cities by continent and country. One choice sets sunrise, the moon, sidereal time and Home city in Dual time
- Sunrise, Moon and Sidereal can each use the city or their own location
- Dual time: choose a city, UTC or Custom. Daylight saving of the chosen city is applied automatically

### Compass

- Declination: Manual or Database. Database calculates the declination from the location and the date (World Magnetic Model 2025) and is valid to 2029
- Locked bearing: DOWN goes through the bearing, Steps to go, altitude, pressure, temperature and steps while the lock stays on
- The lock and the remaining distance are kept when you leave the compass. Steps to go counts only while the compass screen is open. Both are kept only until a restart
- Hold UP locks the current direction again and restarts Steps to go. UP unlocks
- Steps to go can now be set far beyond 2500 m, in kilometers or miles

### Tide wave

- Tides can be calculated from a database of 200 harbours. Hold NEXT in Tide wave to choose Manual or a harbour. For orientation only, not for navigation

### Display

- Czech holidays and name days: a bottom row of their own (DOWN on the watch face) and an item for Top line and Var. line, in every language. Settings > Display > Watch face > Name days turns them on
- Top line has Cycle: two or three items in turn, for example the date and the name day. The top and the bottom line change at the same moment, every 3 seconds
- Seconds in the top line are shown as a number only
- The bottom line no longer redraws every second when its content did not change

### System

- Czech language with accents: Settings > General > Language
- Stealth: hold UP and LIGHT now asks for confirmation
- Stealth: the backlight is red while it is on and your own color returns when it ends. Alarms and events do not turn on the backlight
- Stealth: Bluetooth update is blocked, both in the menu and with DOWN and BACK
- Stealth: all sounds are off and return exactly as they were

### Other

- Fixed: arrows in Mag. field and on other screens are shown only where the buttons work
- Fixed: alarms were saved to a wrong alarm (since 1.6.1). Weekend also hid the Zulu row until a restart and Custom could restart the watch. Please check your alarms after the update
- Fixed: Flashlight is always green, also with a red backlight and in Stealth
- Fixed: the word Calibration could appear in another language
- Texts and icons are drawn faster, Cycle and the steps row on the watch face take less battery
- Known issue: rarely, Settings > Display may not open. Please go back and try again. The cause was not found, reports with the exact steps help

### Data sources

- Cities: GeoNames (geonames.org), CC BY 4.0
- Tides: TICON-4 (doi 10.17882/109129), CC BY 4.0
- Declination: World Magnetic Model 2025, NOAA NCEI and British Geological Survey, public domain
- Czech name days: Wikipedia, CC BY-SA 4.0

## Corium 1.7.3 (24.12.2026)

Corium 1.7.3 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release brings Stealth mode, distance from steps, a changing line on the watch face, a battery change reminder, folders in Settings and Apps, and new apps for swimming, flying, astronomy, time and conversions.

### Display

- Var. line in Display > Watch face: a new bottom row that shows two or three chosen items in turn, 2 seconds each. The setting shows a preview of every item
- Top line in Display > Watch face: choose what is shown above the time instead of the date. The date then moves to the bottom rows

### Alti-baro

- The log counts steps. With Step length set, the steps row also shows the distance. The logbook has a page with steps and distance

### Compass

- Steps to go: enter a distance from 10 to 2500 m or yd and the compass shows how much is left. A tone sounds at the goal. Counted from steps and Step length, 75 cm when it is off. Expect an error of 5 to 10 %
- The Go row stays visible while the compass sleeps, the steps are still counted

### Apps

- Pool count: counts pool lengths with the compass and the motion sensor. Set the pool length, NEXT starts and stops, UP and DOWN correct the count. Shows distance, time and rest. The compass runs at a quarter of its usual rate to save power. Not tested in real swimming yet, please check the count
- G-meter: current, lowest and highest g. UP or DOWN resets them. Up to 8 g
- Variometer: climb and sink rate in m/s or ft/min. NEXT turns on beeps while climbing
- Sidereal: local sidereal time, NEXT shows the position of Polaris around the pole, its altitude and azimuth
- Sun compass is now Sun & moon: it also shows the height of the sun, NEXT switches to the moon
- Sidereal and Sun & moon need the location set for sunrise and the right time zone
- Swatch time: internet time in beats
- Binary time: hours, minutes and seconds in binary
- Metronome: UP and DOWN set beats per minute, NEXT starts and stops. Leaving the app stops it
- Days until: counts the days to a date, also as a bottom row
- Converter: length, weight, temperature, speed, pressure, volume, area, energy, power, force, time and angle. NEXT goes through quantity, units and digits, UP and DOWN change them
- G-meter, Variometer and Pool count use their sensors only while open. Leaving the app also ends the swim

### System

- Settings and Apps are sorted into folders, the menus are much shorter
- Apps: Clocks (Epoch time, Swatch time, Binary time, Sidereal, Days until), Outdoor (Sun & moon, Position fix, Tide wave, Storm dist.), Sensors (Level, G-meter, Variometer, Press O2, Boiling pt.), Counters (Pool count, Tally, Metronome), Utility (Converter, PIN memory, Morse)
- General: Buttons (Auto-lock, Hold time, Auto exit), Battery (Batt counter, Indicators), System (Reset settings, Developer)
- Time-date: Zones (Dual time, Default TZ, Zulu time, DST), Alarm opt. (Snooze, Snooze rep., Alarm light), Accuracy (Calibr. RTC, TCXO RTC)
- Display: Light (Light button, Light color, Brightness, Duration, App light, Fade), Raise wake (Raise to wake, Raise sens.), Watch face (Top line, Var. line)
- Alti-baro: Alarms (Storm alarm, Storm sens., Alt. alarm), Sensor (Abs. pres., Temp offset, Sensitivity)
- Compass: Heading (Declination, North, Tilt 3D)
- Alarms and the Storm alarm are also shown over the deepest menus
- Stealth: mutes everything, including alarms, the countdown and the Storm alarm. Hold UP and LIGHT on the watch face or use Settings > General > Stealth. The dot in the middle of the pressure trend icon blinks while it is on. It turns off after a restart. Sound settings stay as they were
- Step length: Settings > General > Step, used everywhere. Off or 30 to 150 cm
- With the step counter off, steps are counted only while a log records or the compass is open with Steps to go, then the counting stops to save power
- Batt counter, now in General > Battery: NEXT opens a menu with the date of the last battery change, the expected battery life and an alert that reminds you to replace the battery

### Other

- This build replaces both earlier 1.7.3 builds. Do not flash those, they can crash on the watch face
- Fixed: the watch crashed on the watch face when the date was shown in the top line
- Fixed: the watch could crash after flashing or after a restart, before the watch face appeared. This also affects 1.7.2
- If a watch ever keeps crashing: hold all five buttons for about 15 seconds until the update screen appears, then flash again. An old crash screen can stay visible after flashing until the watch restarts

## Corium 1.7.2 (23.12.2026)

Corium 1.7.2 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release brings the log and logbook of the first Suunto Core, tilt compensation and saved bearings for the compass, dive time and max depth, and four new apps.

### Clock

- Fixed: the long press circle always starts at 3 o'clock, in every mode
- Fixed: Dual time keeps the chosen country and the Custom time after a restart
- The altitude row measures every second. After a minute without a key it slows down to every 10 seconds to save power
- Countdown: Repeat? is confirmed with NEXT or DOWN
- Fixed: the countdown or stopwatch icon no longer covers the year in the date. The year is hidden while the icon is shown
- Fixed: BACK to the countdown or stopwatch row shows it and UP pauses it, the same as with DOWN
- Fixed: a quick tap on BACK also switches the bottom row
- Fixed: Sunrise al. calculates today's sunrise when opened and no longer shows 00:00
- Fixed: the next alarm row shows Sunrise al. also when Nap alarm is not running
- The next alarm row, Nap alarm, Sunrise al., Hourly beep and Tide wave follow Time format. Tide wave also follows Date format
- The bell icon also blinks while a log records. Turn it off with Timer ind.

### Alti-baro

- Log like on the first Suunto Core: the Log row in ALTI, BARO and DIVE. UP starts and stops, hold DOWN marks a lap, hold UP closes a stopped log
- An open log has its own bottom row on the watch face, like the stopwatch: UP pauses and continues, DOWN goes to the next row. BACK while paused closes the log, it stays in the Logbook
- The icon next to UP shows that UP controls the log: start, or pause while recording
- Fixed: the bottom row of BARO shows the pressure again instead of a second small graph
- While a log is open, ALTI and BARO also have rows with the height difference, ascent and descent
- Memory > Logbook: the last 10 logs with summaries, laps and a scrolling graph. Logs can be locked (up to 9) and deleted
- A log holds up to 64 laps, the next one shows Max 64 laps
- Memory > Rec interval: 1, 5, 10, 30 or 60 seconds. After the time shown below the log goes on at half the rate, it never stops by itself
- The log measures only when it stores a value. Storm alarm and the switching between altitude and pressure work as without a log
- Storm sens.: pressure drop in 3 hours that starts the Storm alarm, 2 to 6 hPa. The default stays 4 hPa
- The Storm alarm screen stays until you confirm it with DOWN, NEXT or BACK, also with locked buttons
- Save ref moved to Settings > Alti-baro > Reference
- Save ref: Delete empties a Custom slot after a confirmation
- Save ref and Alt. alarm use the chosen altitude unit. Holding UP or DOWN changes the value one step at a time, after about 2 more seconds ten times faster
- Fixed: an armed Alt. alarm no longer rings by mistake after a restart
- Altitudes above 10000 ft fit on every screen
- Abs. pres., Storm sens., Sensitivity, Temp offset, Boiling pt. and TCXO RTC follow the chosen units
- Memory > Alti-baro: UP goes to newer values, DOWN to older ones, the same as in the Logbook
- Logs and history survive a restart, but not a battery change or a firmware update

### Compass

- Fixed: Mag. field falls asleep after the Compass > Sleep time also after it was woken up. While asleep it shows UP: wake
- Memory: three Custom bearings with Set, Save, Edit and Delete. Set locks the bearing and opens the compass
- Tilt 3D: On corrects the heading when the watch is not held level. After turning it on, tilt the watch to the sides for a few seconds so it can learn. Uses more power while the compass runs. Reset forgets what it learned and leaves On or Off as it was
- Tilt 3D: hold the watch upright in front of you like a camera and the compass shows the direction you look in. It switches over at about 50 degrees
- Fixed: the compass no longer falls asleep during calibration, and the light follows the compass sleep time

### Dive

- Dive row: dive time, starts under water, stops at the surface and adds up
- Max row: deepest point. Both reset when you leave DIVE

### Apps

- Press O2: oxygen pressure at the current altitude in % of sea level
- Sun compass: point 12 at the sun, the wide mark on the circle is north
- Position fix: aim at two landmarks, enter the bearing and distance between them from the map, and read how far and in which direction from them you are
- Tide wave: NEXT switches between the wave and the water level in m or ft, now and at every high and low tide. Hold NEXT sets a known high tide, its level and the level of the low tide
- Fixed: the Tide wave graph no longer runs into the mode line at spring tides
- PIN memory: up to 10 PINs of up to 8 digits, with Edit and Delete. The list goes round. PINs are not encrypted, anyone holding the watch can read them
- Tally: hold UP to reset, the same as in the stopwatch. The count stays until you reset it or the watch restarts
- Press O2, Boiling pt. and Level show Sleep and stop measuring after 5 minutes without a key. UP or DOWN wakes them
- Level: NEXT switches X, Y and Z. Z shows the horizon with the watch held upright
- Fixed: an alarm no longer resets Storm dist., Morse and Level. The Storm dist. measurement goes on in the background
- Storm dist. shows miles when the altitude is in feet
- Tide wave, Storm dist., Level, Mag. field and Bluetooth? show an arrow next to every button that works

### System

- Hold time: length of a long press, 1.0, 1.5, 2.0 or 2.5 seconds. The circle follows it
- Repeat?, Delete? and Bluetooth? all use NEXT for yes and BACK for no. In Repeat? and Bluetooth? DOWN, the button next to Yes, works as well
- Settings survive switching the watch off, only the time and the current altitude or pressure need to be set again
- Reset settings now also clears everything added by Corium: settings, saved references and bearings, PINs, logs and history
- Renamed: Nap alarm, Epoch time, Sun compass and PIN memory, written like the original menus
- About: EEPROM and RAM usage below Battery. About stays open, it no longer returns to the watch face by itself
- Fixed: a button pressed in the last second before the backlight goes out now keeps it on
- Fixed: Tone guides now confirm a change in every setting added by Corium
- Sync App removed from Settings > General, Update stays

## Corium 1.6.1 (23.12.2026)

Corium 1.6.1 is a feature release of Corium, an alternative firmware for the Suunto Core 2.
This release adds the Memory known from the first Suunto Core (altitude history, log recorder, logbook), four new apps, volume, sunrise alarm, Dual time by city, a button lock that works in every mode, Auto exit and a one-step Zulu time.

### Display

- Watch face bottom line: Next alarm is now a bell icon and Battery a filled battery icon with the percentage, both centred under the time
- Fixed: the backlight no longer flickers in the rhythm of tones

### Clock

- Default TZ in Settings > General > Time-date: your home time zone, in steps of 15 minutes
- Dual time: choose a continent and a city, or Custom to set the time by hand. The city follows its own summer time when DST is on
- Zulu time is now only On or Off: UTC comes from the clock, Default TZ and DST. Please check Default TZ (default UTC+1) and DST. With DST Off the clock is taken as standard time
- Sunrise al. in Tools > Alarm: up to 60 minutes before or after sunrise
- Epoch uses the same UTC as Zulu time, also with Zulu time off
- Fixed: Epoch sometimes showed a number too low by 65536

### Alti-baro

- Memory in Settings > Alti-baro, with four parts:
- Memory > Alti-baro: 10 days of altitude or pressure, one sample every 30 minutes
- Memory > Log recorder: UP starts and pauses, DOWN marks a lap, NEXT on a paused log saves it. It keeps recording in the background
- Memory > Logbook: the last 10 logs with View, Lock and Delete. A new log replaces the oldest unlocked one
- Memory > Rec interval: 1, 5, 10, 30 or 60 seconds, with the remaining recording time
- Logs and history survive a restart, but not a battery change or a firmware update

### Sounds

- Volume in Settings > Tones: 1 to 10 with a preview beep. Alarms stay audible at 1

### Apps

- Tally: a counter, UP adds, DOWN subtracts, hold NEXT resets
- Boiling pt.: boiling point of water at the current altitude
- Level: spirit level, NEXT switches the axis
- Morse: Encode shows the code of a letter or digit (UP and DOWN browse), Decode reads UP (short press = dot, hold = dash) and DOWN clears. NEXT switches
- Flashlight and Apps stay open, they no longer return to the watch face by themselves. Flashlight still switches off after 5 minutes. Mag. field follows Auto exit to save the battery

### System

- Button lock: hold Light in TIME, ALTI, BARO, COMPASS, DIVE, Tools, Apps and while the stopwatch or countdown runs. The circle shows while holding and the padlock icon while locked. Menus and settings that return by themselves, and Flashlight, cannot be locked
- Auto exit in Settings > General: Off, 10, 30 (default) or 60 seconds until menus and settings return to the watch face
- Bluetooth? question before Sync and Update, also when opened by holding DOWN + BACK
- Fixed: the unit under the value is right immediately after opening Auto-lock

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
