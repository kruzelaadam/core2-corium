# Glossary

[← README](../README.md)

## Pressure and altitude

| Term | Meaning |
|---|---|
| **Absolute pressure** | what the sensor measures at your place. It falls as you climb |
| **Sea-level pressure** | the same pressure converted to sea level, so that places at different altitudes can be compared. Weather forecasts use it |
| **QNH** | the aviation name for sea-level pressure used to set an altimeter |
| **hPa, inHg** | units of pressure. 1013 hPa = 29.92 inHg is the average at sea level |
| **Reference** | an altitude or sea-level pressure you know and enter, from which the watch calculates the rest |
| **Alti-baro profile** | the decision of the watch whether a change of pressure means climbing or weather |
| **Trend** | rising, steady or falling pressure, shown by an icon |
| **Storm alarm** | a warning of a fast pressure drop, 4 hPa in 3 hours in the original |
| **Variometer** | shows how fast you climb or sink |
| **Ascent, descent** | all climbing, or all descending, added together |

## Compass and position

| Term | Meaning |
|---|---|
| **Bearing, azimuth** | direction in degrees: 0 north, 90 east, 180 south, 270 west |
| **Magnetic north** | where a compass needle points |
| **True north** | the direction to the North Pole, as on maps |
| **Declination** | the angle between the two. It depends on the place and slowly changes |
| **World Magnetic Model (WMM)** | the public model from which declination is calculated |
| **Calibration** | teaching the compass to ignore the magnetism of the watch itself |
| **µT, microtesla** | strength of a magnetic field. The Earth has about 25 to 65 µT |
| **Tilt compensation** | correcting the bearing when the watch is not level. Called Tilt 3D here |

## Time

| Term | Meaning |
|---|---|
| **UTC** | the world time from which time zones are counted |
| **Zulu time** | another name for UTC, used in aviation. The Z in `13:00 Z` |
| **DST** | daylight saving time, summer time |
| **RTC** | real-time clock, the part of the chip that measures time |
| **ppm** | parts per million. 1 ppm is an error of 0.086 s a day |
| **TCXO** | an oscillator corrected for temperature. The watch does not have one, `TCXO RTC` does the correction in software |
| **Unix time, epoch** | seconds since 1 January 1970 UTC |
| **Swatch time, beats** | a day divided into 1000 parts, the same everywhere |
| **Sidereal time** | time measured by the stars. A sidereal day is about 4 minutes shorter |

## Tide

| Term | Meaning |
|---|---|
| **High and low tide** | the highest and lowest water level |
| **Spring and neap tide** | the largest difference around a new and full moon, and the smallest around the quarters |
| **Harmonic constituents** | regular waves that add up to the tide of a harbour |

## Watch and firmware

| Term | Meaning |
|---|---|
| **Firmware** | the program in the watch |
| **Application** | the main part of the firmware, the only one Corium changes |
| **Bootloader** | a small program that writes an update. The watch has two copies |
| **OTA** | over the air, an update sent wirelessly |
| **BLE** | Bluetooth Low Energy |
| **Image** | a file with firmware as it is written to the chip |
| **Sealed image** | an image with a correct checksum at its end |
| **CRC-32** | a checksum that reveals a damaged file. It is not a signature |
| **Signature** | proof that a file comes from its maker. The Bluetooth firmware has one |
| **Flash** | memory for the program. It keeps its contents without a battery |
| **EEPROM** | memory for settings. It also keeps them without a battery |
| **RAM** | working memory, lost without a battery. Logs are here |
| **Patch** | a change to existing firmware |
| **Code cave** | the space after the original program where the new code goes |
| **Port, porting** | moving the patches to another version of the firmware |
| **HardFault** | the processor met something it cannot carry out. The watch shows `PC` and `LR` |
| **PC, LR** | where the program was when it crashed, and where it had been called from |
| **Watchdog** | restarts the watch when the program stops responding |
| **PWM** | fast switching on and off. It sets brightness and volume |
| **SVD** | supply voltage detector, measures the battery |
| **Emulator** | a program that pretends to be the watch on a computer |

The parts of the watch are explained in [core2-hardware](https://github.com/kruzelaadam/core2-hardware).
