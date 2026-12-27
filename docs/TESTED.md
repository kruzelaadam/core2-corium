# What has been tested

[← README](../README.md)

As of 28 December 2026, Corium 2.0.3.

- **On a watch** means that the author used it on their own Core 2 and it worked. It is one person and one watch, **not a laboratory measurement**.
- **In the emulator** means that the program does what it should with simulated data. The emulator has no light, sound or real sensors.
- Where a row names more things, not every one of them has to have been tried separately.

| Function | On a watch | In the emulator | Note |
|---|:---:|:---:|---|
| Flashing with Flasher II, everyday wear | ✅ | – | |
| Return to the official firmware | ✅ | – | |
| Settings and alarms after an update | ✅ | ✅ | |
| Suunto app: time, steps | ✅ | – | the time message was also simulated |
| Alarm 1 to 3, snooze | ✅ | ✅ | |
| Nap alarm, Sunrise al. | ✅ | ✅ | |
| Alarms over a change to summer or winter time | not yet | ✅ | against an independent model |
| Stopwatch, countdown, Repeat | ✅ | ✅ | |
| Stealth | ✅ | ✅ | |
| Log and Logbook | ✅ | ✅ | |
| Pressure graph, pressure and altitude rows | ✅ | ✅ | |
| Storm alarm | ✅ | ✅ | |
| Alt. alarm | not yet | ✅ | |
| Compass held level | ✅ | – | |
| Tilt 3D | ✅ | ✅ | accuracy in degrees was only simulated |
| Locked bearing, Steps to go | ✅ | ✅ | |
| Sun & moon, Position fix | not yet | ✅ | the calculation of the sun and moon was compared with an astronomical library |
| Level, G-meter, Variometer, Press O2, Boiling pt. | ✅ | ✅ | |
| Tide wave, Storm dist. | ✅ | ✅ | |
| Siren | ✅ | ✅ | loud and continuous, the loudness was not measured |
| Converter, Tally, Metronome, Morse, PIN memory, clocks | ✅ | ✅ | |
| **Pool count** | not yet | ✅ | expect errors, only simulated swimming |
| **DIVE: dive time and Max** | not yet | ✅ | never tried in water with Corium |
| Backlight, Fade, Flashlight | ✅ | partly | |
| Raise to wake, Raise sens. | ✅ | partly | |
| Volume, length of beeps | ✅ | partly | |
| Keeping time | ✅ | ✅ | no exact figure was recorded |
| Cities, sunrise, Czech, name days | ✅ | ✅ | |
| **Battery life** | not yet | – | only [estimates](FIRMWARE.md#11-battery) |

Did you try something that is marked *not yet*? Write in an issue what you did, what the watch showed and the version from `Settings > General > About`. Please do not attach firmware or built images.
