# Questions and answers

[← README](../README.md)

## Before installing

**Can I download Corium ready to use?**
No. A finished image contains Suunto's code, so it must not be shared. You build it from your own copy of the official firmware, see [INSTALL.md](INSTALL.md).

**Can it damage the watch?**
Yes, that risk cannot be ruled out, and it is yours. Corium does not change the bootloaders or the Bluetooth firmware, and the update screen can be opened even when the watch keeps crashing. What has been tried on a real watch is in [TESTED.md](TESTED.md).

**Can I go back to the official firmware?**
Yes, with *Flash original firmware* in the flasher. It has been tried on a real watch.

**Which firmware do I need?**
The patches fit only the official 1.14.2. For a newer one they have to be ported first, see [BUILDING.md](BUILDING.md).

**What if Suunto releases an update?**
The official update would replace Corium. Wait until Corium is ported if you want to keep it.

## What stays and what gets lost

| | Restart | Corium update | Battery change |
|---|---|---|---|
| Settings, alarms, saved references and bearings, PINs | stay | stay | stay |
| Logs and the 10-day history | stay | **lost** | **lost** |
| Time | check it | check it | **has to be set again** |
| Stealth, tally, tempo of the metronome | back to default | back to default | back to default |

`Settings > General > System > Reset settings` clears everything, including PINs and logs.

## Everyday use

**Does the Suunto app still work?**
Yes, the time and steps are still synchronised. Corium does not touch the Bluetooth firmware. Only for flashing the app has to be blocked for a while, see [INSTALL.md](INSTALL.md). It cannot read the Corium logs.

**Why does the watch still say 1.14.2 somewhere?**
On purpose. The number belongs to the original firmware and flashing depends on it. `Settings > General > About` shows the version of Corium.

**Why is there no sound?**
Look for a red backlight and a blinking dot in the trend icon: that is Stealth. It mutes the alarms as well. Hold UP + LIGHT on the watch face to turn it off.

**Why is the bell not shown although an alarm is on?**
It is shown only when an alarm rings later today or tomorrow.

**Why is ALTI or BARO underlined on the watch face?**
It shows what the watch is measuring now. The Storm alarm works only while BARO is underlined. `Settings > Alti-baro > Indicator` turns it off.

**The altitude is wrong.**
The watch calculates it from air pressure, so weather moves it. Set the altitude or the sea-level pressure in `Settings > Alti-baro > Reference` at a place you know. On a trip repeat it now and then.

**The temperature is too high.**
The wrist warms the watch. Take it off for 15 to 30 minutes, or set `Alti-baro > Sensor > Temp offset`.

**The compass points the wrong way.**
Calibrate it in `Settings > Compass > Calibration`, away from metal, magnets and electronics. Check `Heading > Declination` and `North`. If you do not hold the watch level, turn on `Tilt 3D`.

**The clock runs fast or slow.**
Compare it with an exact time after a week or more and enter the difference per day in `Time-date > Accuracy > Calibr. RTC`. `TCXO RTC` corrects the influence of temperature.

**How do I save the battery?**
The backlight takes the most: a shorter time and 25 % brightness help. After that come the compass and a log with a short interval. Estimates are in [FIRMWARE.md](FIRMWARE.md#11-battery).

**Are my PINs safe?**
No. They are not encrypted and anyone holding the watch can read them.

## Problems

**The watch keeps crashing.**
Hold all five buttons for about 15 seconds until the update screen appears and flash again.

**I still see a crash screen after flashing.**
It may be an old one, it survives an update. Hold all five buttons for about 30 seconds.

**The flasher says Not confirmed.**
Look into `Settings > General > About`. If it shows the new version of Corium, the update worked.

Other problems with flashing are in [INSTALL.md](INSTALL.md#when-something-goes-wrong), known faults in the [README](../README.md#known-limits).
