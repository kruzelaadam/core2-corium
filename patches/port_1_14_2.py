# Port map for the Corium patches: Suunto Core 2 Application 1.14.2 (load 0x12000).
# Every firmware address the patches depend on lives here. To port to a new
# official firmware, copy this file to port_<version>.py and re-find each entry
# (Patches.md says how). Addresses are virtual addresses (file offset + 0x12000).

FW_VERSION_WORD = 0x010E0002          # header @0x34, must stay unchanged

# ---- firmware functions called from the cave (Thumb code, even address) ----
FUNC = {
    "STEP_CL":     0x236A2,  # (r0 = 1 / 0) step counter: client of the motion sensor
    "CS_ROWS_INIT": 0x2E2A8, # COMP bottom rows with the compass asleep: cycler set-up
    "STEPS_GET":   0x237C4,  # (u32*) steps of today
    "RTC_ISR":     0x29154,  # RTC interrupt (NVIC 4): 1/10 s soft timers, seconds
    "BZ_TONE":     0x2A89A,  # (Hz) buzzer period from IOSC_HZ, without measuring the clock
    "BZ_START":    0x2A72C,  # buzzer on
    "BZ_STOP":     0x2A7AC,  # buzzer off
    "MODE_FWD":    0x2C2C8,  # appModeView Rec1 wildcard: forward key (obj,key) to current mode frame
    "MODE_NEXT":   0x2C23A,  # appModeView Rec0: NEXT handler (obj,key)
    "TOOL_SUB":    0x2C11C,  # Tools sub-state, returns 0 at Tools top level
    "PUT_CHAR":    0x3F2EE,  # formatter: append one char (r0)
    "PRINT_NUM":   0x42B80,  # formatter: print number (value, minDigits, 0xFF)
    "ABS16":       0x2CEE4,  # r0 = |r0|
    "IMU_WWU_CFG": 0x3A568,  # IMU (Bosch BMI2) feature setup: accel cfg, APS off, pages 6..7 incl. wrist wear wake-up params
    "IMU_APS":     0x1434E,  # bmi2 set advanced power save (r0 = enable, r1 = dev)
    "RING_ARC":    0x2C548,  # draw arc on the bezel ring (ring, start, len, op 0 set / 1 clear / 2 xor), 120 positions
    "DIVMOD":      0x15F20,  # unsigned r0/r1 -> r0 quotient, r1 remainder
    "NOTIFY":      0x1E344,  # (fieldId) mark field dirty -> panels redraw
    "BLINK_START": 0x265A8,  # (fieldId) start edit blink
    "BLINK_STOP":  0x265E0,  # (fieldId) stop edit blink
    "BLINK_HOLD":  0x265D8,  # keep blinking value visible after a change
    "GO_BACK":     0x26500,  # leave current view (one level up)
    "GO_TOP":      0x26702,  # leave settings completely
    "BEEP":        0x256FA,  # (pattern, 1, 0) confirmation tone
    "PERS_LOAD":   0x1C5C6,  # (persObj*) EEPROM -> RAM, default on bad checksum
    "PERS_SAVE":   0x1C61C,  # (persObj*) RAM -> EEPROM
    "SEC_TICK":    0x291CC,  # RTC 1 s ISR helper: raw seconds++
    "LIGHT_APPLY": 0x2C8F0,  # (level 0..100) -> PWM duty 0..20, re-applied if lit
    "LIGHT_ON":    0x2C8B8,
    "COLOR_APPLY": 0x2C95C,  # (1 red, 0 green) backlight colour now
    "LIGHT_OFF":   0x2C8CC,
    "CONTRAST_SET":   0x27C0C,  # (level 0..15) -> LCD32BPWR (0x40000808) LC[3:0]
    "CONTRAST_APPLY": 0x2A5F8,  # apply RAM CONTRAST to LCD32BPWR + NOTIFY(0x83)
    "LIGHT_RELOAD":   0x269C6,  # reload backlight countdown from LIGHT_TIMEOUT if lit
    "LIGHT_ON_TMR":   0x269E4,  # turn backlight on + start 1 s countdown timer
    "LIGHT_SET_TIMEOUT": 0x269D8,  # store LIGHT_TIMEOUT + reload the countdown (BL_LIGHT_DUR inside)
    "LIGHT_IS_LONG":  0x2A69C,  # 1 when the requested backlight mode is the long (120 s menu) one
    "TIMER_STOP":     0x21C30,  # unregister 1 s timer callback
    "OPEN_VIEW":      0x26462,  # push view onto UI stack
    "CROWN_START":    0x2CB94,  # start circular bezel hold-progress spinner
    "CROWN_STOP":     0x2CBC4,  # stop circular bezel hold-progress spinner
    "CROWN_CHK":      0x2CAF4,  # original check: returns 1 if only NEXT is held
    "BTN_RAW1":       0x2D374,  # raw button state 1 (active low)
    "BTN_RAW2":       0x2D3BE,  # raw button state 2 (active high mask)
    "OPT_EDIT":       0x26B34,  # generic option editor handler (used by Light color)
    "RING_START_1S":  0x2C406,  # start 1 s bezel seconds ring redraw timer
    "RING_STOP_1S":   0x2C41C,  # stop 1 s bezel seconds ring redraw timer
    "RTW_ACTIVE":     0x2B684,  # raise to wake: 1 if enabled and now inside the start..end window
    "RTW_NEXT":       0x2B84C,  # appRaiseToWakeMenuView NEXT handler (save / open start-time view)
    "RTW_APPLY":      0x2B6F2,  # enable/disable the IMU raise gesture from RTW_EN
    "RTW_SAVE":       0x25ED4,  # persist the raise-to-wake block (enable + window) to EEPROM
    "PANEL_SET":      0x30D80,  # (selectPanel*, value) switch a select panel and redraw it
    "SND_PLAY":       0x2B5B8,
    "SND_RESET":      0x2B600,  # sound player: empty pattern, no repeats (the running tick then ends by itself)
    "SND_STOP":       0x2B59A,  # stop the sound player  # sound player (pattern, repeat, ...)
    "COMPASS_ACTIVE": 0x282B8,  # 1 while the compass runs and the 2 Hz inactivity counter is below the limit
    "AL_MIN_OBS":     0x279AA,  # alarm clock minute observer (callback 0x279AB on clockMinObs): on && hh:mm match -> AL_CHECK
    "AL_CHECK":       0x2D220,  # alarm day check (freq 2 = weekdays skips Sat/Sun) -> ring
    "AL_RING_BUSY":   0x27F6C,  # 1 while an alert screen is up
    "AL_RING_END":    0x27F1A,  # close the alert screen
    "AL_RING_START":  0x27A52,  # start ringing (snooze counters 5 min x 12, alert view)
    "AL_OFF":         0x279DC,  # alarm off: unsubscribe the minute observer, AL_ON = 0
    "AL_TOGGLE":      0x32090,  # alarm on/off toggle (subscribes / unsubscribes the minute observer)
    "AL_SHOW":        0x2D2EC,  # (kind) alarm alert: light on, tone, open the Snooze? view
    "AL_DISMISS_KEY": 0x320EE,  # appClockSnoozeView BACK handler: dismiss (stop, Once off) + go back
    "AL_AMPM":        0x277AC,  # (u8 hm[2]) -> 0 AM, 1 PM, 2 24h: value of the alarm time select panel
    "LIGHT_UPD":      0x2C70C,  # apply the backlight state (LREQ, LEN, LDUTY): pin full on / software PWM / off
    "PWM_START":      0x2C6B6,  # start the backlight PWM timer (returns at once when it runs)
    "PWM_ISR":        0x2C624,  # T16 interrupt: software PWM phase 0..19, LED on while phase < LDUTY
    "T16_CLR":        0x290A0,  # (T16 base) clear the underflow interrupt flag
    "AB_SET":         0x2BC7C,  # (v) barometer profile := v (< 3, else 0); no notify
    "GET_U8":         0x15DE6,  # field getter: *(u8*)arg != 0
    "BLINK_IS":       0x2662A,  # (fieldId) -> 1 if the field is in the blink set
    "TIME_DISPATCH":  0x22BFC,  # (flags 0x10 minute, 0x40 day) run the time-change callback lists
    "LROW_HIDE":      0x2D6F2,  # (bottom-row index) -> 1 hidden (dual time off, steps off)
    "BRG_UPDATE":     0x2EF82,  # (u16* heading) direction to the locked bearing
    "CS_CALASK":         0x31CF0,  # (start, end) calibration check, then the compass
    "BRG_LOCK_NOW":   0x2EFA6,  # lock the bearing the watch points to
    "BRG_UP":         0x3E224,  # bearing screen: UP (unlock)
    "BRG_DOWN":       0x3E2DE,  # bearing screen: DOWN (on to the next bottom row, still locked)
    "COMP_HIDDEN":    0x2E948,  # (row) -> 1 = the COMP bottom row is left out now
    "ALT_LIVE_ON":    0x2A3C0,  # altitude row of COMP: measure
    "ALT_LIVE_OFF":   0x2A3E0,
    "TIME_SYNC":      0x1DF34,  # (UTC seconds, s16 zone minutes, u8 summer time, name) the phone sets the clock
    "DATE_SET":       0x22B48,  # ({u16 year, u8 month, u8 day}) date + weekday
    "TIME_SET_POST":  0x22DCA,  # after the clock was set: alarms, 12 h panels, sunrise fields
    "DAY_CHECK":      0x23804,  # after the clock was set: steps of the day
    "SUN_HM":         0x224E2,  # (minute of the day or -1, {u8 h, u8 m}, date) sunrise or sunset for the screen
    "SUN_PHONE_CLR":  0x242E0,  # forget the sunrise and sunset sent by the phone
    "GET_STR":        0x28004,  # (string number) -> text
    "CS_WAKE1":       0x2847C,  # the steps UP takes on "Start compass", then CS_START
    "CS_WAKE2":       0x2822C,
    "IDIV":           0x15F1A,  # signed r0/r1 -> r0 quotient, r1 remainder
    "HEAD_CALC":      0x33894,  # (x, y, &field length) flat heading 0.1 deg: atan2(off x - x, y - off y)
    "MAG_SOFT":       0x337DE,  # (&x, &y, x, y) stock soft iron correction (plain copy when it is off)
    "ATAN2_10":       0x2D048,  # (a, b) s16 -> atan2(a, b) in 0.1 deg, -1800..1800
    "HEAD_NAME":      0x2F012,  # (u16* degrees) -> "N", "NE" .. string
    "MAG_START":      0x2EDE2,  # start a magnetometer measurement (callback 0x2ECF5 computes the heading)
    "REPLACE_VIEW":   0x2646E,  # (view) replace the top view (About chain)
    "SUN_CALC":       0x24356,  # (force) sunrise / sunset of today -> SR_HM; force 0 = only on a new date or at midnight
    "TMR_START":      0x1E9FE,  # (node {name, u16 due, cb, next}, period) soft timer; cb returns the next period, 0 stops
    "SEL_EVT":        0x2C2C8,  # (select {list, n, idx, shown}, event) send an event to the current row view: 4 leave, 1 enter
    "ALTI_SEL_INIT":  0x3F0D8,  # fill ALTI_CYC (row cycler of the ALTI mode); called on every enter
    "BARO_SEL_INIT":  0x3E9B8,  # the same for the BARO mode
    "DIVE_SEL_INIT":  0x3F6E0,  # the same for the DIVE mode
    "EE_WRITE":       0x1ACAA,  # (addr, buf, len 1..255) -> I2C EEPROM
    "EE_READ":        0x1AC94,  # (addr, buf, len 1..255) -> 1 = read from the I2C EEPROM
    "TMR_STOP":       0x1EA0C,  # (node) remove a soft timer
    "ALT_GET":        0x28A28,  # -> s16 current altitude (m)
    "VIEW_TMO":       0x26382,  # (seconds, 0 = none) restart the inactivity timer of the view on top
    "ALTI_ON":        0x2A3C0,  # want fast altitude sampling (ALTI / BARO mode enter): 1 s pressure + temperature
    "PRES_REQ":       0x28D84,  # r0 = callback, r1 = max. age s: pressure value, measured unless the last one is younger
    "ALTI_OFF":       0x2A3E0,  # stop the fast altitude sampling (ALTI / BARO mode exit)
    "ALT_SET":        0x28A3A,  # (m) set the reference altitude (sea-level pressure from the current pressure)
    "SLP_GET":        0x28A52,  # -> u16 sea-level pressure
    "BG_SHIFT":       0x30830,  # baro mini graph log: drop the oldest sample, append the current sea-level pressure
    "BG_ADJ":         0x30878,  # baro mini graph log: (d sea-level 0.1 hPa) shift all samples after a reference change
    "SLP_SET":        0x28A78,  # (0.1 hPa) set the sea-level reference pressure
    "SL_ED_ENTER":    0x464EC,  # appSealevelSettingView enter (0x01)
    "SL_ED_EXIT":     0x2BD8E,  # appSealevelSettingView exit (0x04): applies a confirmed pressure
    "ED_CONFIRMED":   0x26AE6,  # step editor: -> 1 when left with NEXT (value confirmed)
    "REF_ADJ":        0x2BC88,  # (d altitude, d sea-level pressure) shift logs / graph after a reference change
    "CS_START":       0x28262,  # start the compass sensor (subscribe, CS_RUN = 1)
    "CS_STOP":        0x28292,  # stop the compass sensor
    "TEMP_MEAS":      0x2F8D6,
    "LROW_NEXT":      0x2D878,  # (bottom-row index) -> next shown index (timer / stopwatch / LROW_HIDE rules)
    "STORM_OPEN":     0x30760,  # OPEN_VIEW(appStormAlarmView), stock screen closes itself after 25 s
    "LROW_OBJ_INIT":  0x3294C,  # (LROW_OBJ) watch face shown: row of a running countdown / stopwatch, icon at UP
    "LROW_POST":      0x2D990,  # watch-face DOWN handler after the row switch: icon at UP, upper select, ring activity
    "LROW_PRE":       0x2D940,  # watch-face DOWN pre-handler: ring activity, upper select for the next view  # start a temperature sample, callback notifies fields 0x34..0x36
    "CD_STOP":        0x305DE,  # countdown: clear the running bit + CD_RUN
    "CD_RELOAD":      0x30558,  # countdown: state 4, time left = set time, display redraw
    "CD_TICK":        0x305FA,  # countdown 1 s tick (its address | 1 is the timer id)
    "IOSC_OFF":       0x2135C,  # disable IOSC (2 MHz) oscillator
    "UDIV":           0x15F1A,  # unsigned integer divide r0/r1 -> r0
    "LOCK_TOGGLE":    0x4A060,  # toggle KEYLOCK + NOTIFY(4)
    "DT_APPLY":       0x32F0E,  # commits an edit of the main clock (not used)
    "AMPM_SEL":       0x277AC,  # (u8 *hour) -> 2 = 24 h format, else 0 AM / 1 PM
    "DT_SAVE":        0x25EC4,  # persist Dual-Time to EEPROM
    "IOSC_CAL":       0x2494C,  # -> IOSC frequency in Hz, measured against OSC1 (busy wait ~10 ms)
    "ACC_CLIENT":     0x24234,  # (on, client flag*) tail: strb r0,[r1]; power the motion sensor up / down for its clients (pops r1, pc)
    "ACC_UPDATE":     0x23190,  # power the motion sensor up / down from the client flags
    "IMU_READ":       0x147FC,  # bmi2_get_sensor_data(bmi2_sens_data* 40B, bmi2_dev*)
    "IMU_SENS_EN":    0x1454E,  # bmi2_sensor_enable(u8* sens_list, u8 n_sens, bmi2_dev*)
    "BLIT":           0x27D0A,  # (x, y, src, columns, bits, op) copy into the display RAM
    "CLK_REQ":        0x20E34,  # ask for the fast clock (counted), switches SYSCLK to IOSC at once
    "CLK_REL":        0x20E68,  # give it back, the idle loop then returns to OSC1
    "WDT_KICK":       0x21C98,  # restart the watchdog (8 s, then NMI)
    "FAST_OFF":       0x24914,  # switch SYSCLK to OSC1 + directly clear CLGOSC.IOSCEN
    "BZ_SET":         0x2A81C,  # T16B0_SET(period, duty) called on every buzzer note
}

# ---- UI framework handlers / objects in flash (used as data, Thumb bit as stored) ----
DATA = {
    "VIEW_STEP":       0x530CC,  # appStepCountView (watch-face bottom row 3)
    "ALTI_ROWS":       0x4EB0C,  # bottom row select of the ALTI mode {list, n, idx, shown}
    "BARO_ROWS":       0x4F0AC,  # BARO mode
    "DIVE_ROWS":       0x5070C,  # DIVE mode
    "HND_PANEL":       0x2CAB1,  # view child kind: draw panel
    "HND_KEYS":        0x2CA7F,  # view child kind: key table
    "HND_OPEN":        0x24535,  # menu item handler: open view
    "VIEW_SW":         0x53288,  # appStopWatchView
    "VIEW_TIMER":      0x53A5C,  # appTimerView (countdown)
    "MODE_SEL":        0x5001C,  # mode select {list, n, &mode, ..}
    "PRES_DRV":        0x553AC,  # pressure driver {fn, u32 *value (0.01 Pa), ..}
    "SEC_CIRCLE_DATA": 0x5041C,  # appTimeSecondCirclePanel data {8, ring, 0x77/2, &pos}
    "VIEW_DT_SET":     0x526C4,  # appDualTimeSettingView (step-edit child: hour, minute, second)
    "VIEW_BEARING":    0x521F0,  # appCompassBearingView {name, children, 9}
    "VIEW_TIMER_SET":  0x539E4,  # appTimerSettingView (countdown setting)
    "BEEP_PAT":        0x54C4C,  # confirm tone pattern ("  1 1")
    "PNL_FRAME":       0x53AC8,  # appToolModeFramePanel (settings frame)
    "PNL_ARROW_L":     0x53AF8,
    "PNL_ARROW_R":     0x53B04,
    "PNL_ARROW_U":     0x53B10,
    "PNL_ARROW_D":     0x53B1C,
    "PNL_DATE_TOP":    0x4B0DC,  # appClockUpperDatePanel (select, date in top band)
    "STY_LABEL_TOP":   0x5516C,  # label style, top band
    "STY_TPL_MID":     0x53B94,  # template style, small text font, middle band (like stock option editors)
    "STY_TPL_BIG_MID": 0x53BC4,  # template style, big digit font, middle band (+ - . digits only)
    "STY_TPL_BOTTOM":  0x53BA0,  # template style, small font, bottom band
    "STY_TPL_TOP":     0x53B88,  # template style, small font, top band
    "ARG_MONTH":       0x5452C,  # home date arg: month number
    "ARG_DAY":         0x54524,  # home date arg: day number
    "LIGHT_TICK_CB":   0x269AB,  # 1 s backlight countdown timer callback (Thumb bit set)
    "VIEW_LIGHT_COLOR": 0x517B8, # appLightColorSettingView
    "DATA_LIGHT_COLOR": 0x542FC, # appLightColorSettingView child[0] descriptor
    "PNL_SEC_EMPTY":   0x51EF0,  # appClockSecEmptyPanel (blank bottom band of the seconds view)
    "VIEW_OTA":        0x51C2C,  # appBtOtaConnectView (General > Update, OTA flashing; enables BLE on enter)
    "VIEW_SYNC":       0x51D88,  # appBtSyncSyncView (General > Sync; enables BLE on enter)
    "AX_EXCL":         [0x51C50, 0x51C5C, 0x51C68, 0x51C74, 0x51D88, 0x51D94, 0x51DA0, 0x51DC4, 0x51DD0, 0x51DDC, 0x51DE8, 0x51E24, 0x51E30, 0x51E3C, 0x51E48, 0x53C0C],  # 30 s views acting on the timeout themselves (Snooze?, Bluetooth): not under General > Auto exit
    "VIEW_ROOT":       0x52A24,  # appRootView (root key handlers, 4 children)
    "PNL_CLOCK_SEL":   0x4B124,  # appClockSelectPanel (current time, middle; used by the Snooze? view)
    "PNL_SNZ_FRAME":   0x53AD4,  # frame panel of appClockSnoozeView
    "PNL_ALTI_FRAME":  0x53AA4,  # appAltiModeFramePanel (ALTI underline)
    "PNL_BARO_FRAME":  0x53AB0,  # appBaroModeFramePanel (BARO underline)
    "PNL_DIVE_FRAME":  0x53ABC,  # appDiveModeFramePanel (DIVE underline)
    "PNL_TIME_FRAME":  0x53AE0,  # appTimeModeFramePanel (watch face, no underline)
    "VIEW_DEBUG":      0x5258C,  # appDebugMainView (pressure profile, BLE; stock: About > Anatel key 0x4F)
    "T16_PWM":         0x40000680,  # hardware: T16 channel of the backlight PWM
    "LED_PORT":        0x40000200,
    "CLG_IOSC":        0x40000044,  # hardware: CLGIOSC (IOSCFQ[2:0]: 1 = 2 MHz as set by the app, 7 = 20 MHz)  # hardware: P0 output data (backlight LED = bit 10)
    "PNL_AL_24H":      0x4F21C,  # appClockAlm24hPanel (alarm hh:mm 24h, entry 2 of PNL_AL_TIME)
    "FIELD_TAB":       0x393BC,  # field getter table, 12 B per field {1, getter, arg} (pointer kept in RAM 0x20000000)
    "PNL_COMP_FRAME":  0x523F4,  # appCompassModeFramePanel (COMP underline)
    "PNL_BARO_TREND":  0x4A944,  # appBaroTrendPanel {3, name, list, 3, idx, AB_STATE}: trend icons, entries 0/1 shown, 2 none
    "PNL_BATT_LOW":    0x4F12C,  # appBatteryLowPanel {0, name, FLD_BATT, bitmap}: last battery segment
    "PNL_TEMP":        0x4F0FC,  # appTemperaturePanel (container: temperature + unit, bottom band)
    "PNL_RING_IND":    0x5048C,  # appSettingsMenuIndPanel (long-press circle, field 0x77)
    "AT_STOCK":        0x51584,  # alarm clock melody "002244    " (alert table 0x442DC entry 0 +8)
    "VIEW_SL_ED":      0x52CC4,  # appSealevelSettingView (Reference > Sea level, Corium: Pressure)
    "SL_ED_KEYS":      0x54ADC,  # its key child data {table 0x5040C, 2}
    "PNL_BARO_MID":    0x4F05C,  # appBarometerViewPanel (sea-level pressure + unit, middle band of Baro mode)
    "LV_BGRAPH":       0x519BC,  # appBaroGraphLowerView (first entry of the Baro mode bottom row list)
    "PNL_BGRAPH":      0x4F06C,  # appBaroGraphPanel (barometer mini graph, bottom band)
    "PNL_DT":          0x4FD3C,  # appDTPanel {0, name, 0x1A, data}: dual time in the bottom row, data = {10, obj, style}
    "VIEW_ANATEL":     0x53FA8,  # appAboutAnatelView (last About screen)
    "VIEW_SNOOZE":     0x53C0C,  # appClockSnoozeView (the only view the key lock lets keys through to)
    "PNL_AL_TIME":     0x4AE9C,  # appClockAlmSelectPanel {3, name, list, 3, idx, AL_AMPM_SEL}: alarm hh:mm (24h / AM / PM), middle
    "PNL_SNZ_YESNO":   0x5115C,  # appClockSnoozeYesNoPanel ("No" left, "Yes" right, bottom band)
    "PNL_CD_UPPER":    0x50E5C,  # appTimerSettingUpperContainerPanel (title, start/pause icon, arrow)
    "PNL_CD_TITLE":    0x538C4,  # appTimerSettingUpperLabelPanel ("Countdown")
}

# ---- RAM ----
RAM = {
    "STEPS_ON":    0x200039F8,  # u8 step count on (bottom row 3 hidden without it)
    "STEP_CL_ON":  0x200038BA,  # u8 motion sensor client: step counter
    "DUAL_ON":     0x2000399E,  # u8 Dual time on (field 0x1C)
    "BZ_ON":       0x20003A9F,  # u8 1 = the buzzer runs (BZ_START / BZ_STOP)
    "SND_BUSY":    0x20003AA9,  # u8 1 = the sound player is running
    "ALTI_CYC":    0x20002F38,  # row cycler {select, +4 timer row, +5 stopwatch row, +6 first, +7 count, ..., +12 hidden(row) callback}
    "BARO_CYC":    0x20002F60,
    "DIVE_CYC":    0x20003028,
    "DEPTH":       0x20003870,  # u16 current depth, 0.1 m
    "MODE_INDEX":  0x200039BA,  # 0 TIME,1 ALTI,2 BARO,3 COMP,4 DIVE,5 Tools
    "PREV_MODE":   0x200039B8,
    "TIME":        0x2000016C,  # u16 year, month, day, hour(24h), min, sec
    "RAWSEC":      0x20003A87,  # raw seconds incremented by RTC ISR
    "BATT_MV":     0x20003830,  # u16 battery mV (SVD level -> table)
    "LIGHT_LEVEL": 0x200003D7,  # backlight level 0..100 (field 0xA6)
    "CONTRAST":    0x2000398D,  # LCD contrast level 0..15 (default 8, field 0x83)
    "LIGHT_TIMEOUT": 0x2000040B,  # active backlight auto-off timeout in seconds (default 5)
    "LIGHT_CNT":   0x20003A71,  # remaining backlight countdown seconds (0 = off)
    "KEYLOCK":     0x20003A31,  # 1 when buttons are locked, 0 when unlocked
    "VIEW_SP":     0x2000040D,  # UI view stack depth (0 = appModeView / watch face)
    "RING_MIN_CNT": 0x200039D4, # bezel seconds ring minute countdown (stock 2 min)
    "RING_HIDDEN": 0x200039D6,  # 0 = bezel seconds ring visible, 1 = hidden
    "UP_ICON":     0x2000394E,  # watch-face icon at UP (appClockUpperRightIconSelectPanel): 0 none, 1/2 countdown play/pause, 3/4 stopwatch play/pause
    "UP_ICON_SEL": 0x20003948,  # source of UP_ICON, set by the key handlers before the panels redraw (select panel +20)
    "CROWN_PROG":  0x200039DC,  # crown spinner progress (+11 per tick; stock long press fires at 110)
    "RTW_EN":      0x200038ED,  # raise to wake 0 Off, 1 Custom (Corium: 2 On); persisted raw (4-byte block, no validator)
    "RTW_OLD":     0x200038FA,  # RTW_EN copy taken when the Raise to wake view opens
    "RTW_DONE":    0x200038F8,  # 1 = view closed by NEXT (exit handler keeps the edit)
    "FREE_RAM":    0x20003AE0,
    "CS_STATE":    0x20003955,  # u8 compass state: 1/2 awake (sleeps at the limit), 3 asleep (stock CS_START keeps 1/2/3)
    "CS_UI":       0x200003E8,  # u8 COMP mode screen state (the stock sleep at the limit sets 4)
    "IMU_DEV":     0x20002AF0,  # bmi2 device struct
    "IOSC_HZ":     0x20000350,  # u32 last IOSC frequency used for the tone periods
    "ACC_CL_RAW":  0x200038B9,  # u8 motion sensor client: raw polling (unused by the stock app)
    "IMU_READY":   0x20003A39,  # u8 IMU init done
    "IMU_CFG":     0x20000394,  # IMU settings block (+10 = advanced power save off flag)
    "CS_CAL":      0x20003959,  # u8 compass calibration running (2 Hz tick then never stops the sensor, only notifies 0x5C at the limit)
    "CS_CALOK":    0x20003958,  # u8 compass was calibrated at least once
    "CS_CALST":    0x20000405,  # u8 compass calibration: 0 calibrated, 2 running
    "KEYSCAN_LEFT": 0x20000410, # u8 scanner ticks (0.1 s) until the long press / next repeat
    "KEYSCAN_CNT":  0x20003A8D, # u8 ticks the keys are held
    "KEYSCAN_LONG": 0x20003A90, # u8 keys whose long press was sent
    "CS_OFFS":     0x2000335D,  # s16 x, s16 y magnetometer offsets (unaligned), u16 field length
    "HEADING":     0x200003BE,  # u16 heading, degrees, 0xFFFF none
    "CS_FLG":      0x20003964,  # u8[4] COMP: lock row on, bearing screen on return, next row, asleep on return
    "CS_WAKE":     0x20003982,  # u8 key that woke the compass: 1..3
    "CS_BRGV":     0x2000397E,  # u8 bearing screen open; +2 left by NEXT, +3 left by DOWN
    "CS_ALT":      0x2000397B,  # u8 the altitude row of COMP is measuring
    "HEADING":     0x200003BE,  # u16 heading, degrees, 0xFFFF unknown
    "DECL_CFG":    0x2000335C,  # compass settings: +15 s8 sign, +16 u16 declination 0.1 degree
    "TXT_PTR":     0x20003788,  # text formatter: next free place in TXT_BUF
    "TXT_BUF":     0x20002D70,
    "SUN_LOC":     0x20003514,  # sunrise location {2 B, s16 lat, s16 lon 0.01 degree, s8 zone 15 min, u8 summer time}
    "BRG_LOCK":    0x2000383A,  # u16 locked bearing, degrees
    "BRG_ON":      0x2000395F,  # u8 bearing locked
    "BRG_ST":      0x2000395D,  # u8 0 just locked, 1 none, 2 tracking
    "BRG_DIR":     0x2000395E,  # u8 0 left, 1 on course, 2 right
    "SUN_LAT":     0x20003516,  # s16 latitude of the sunrise location, 0.01 deg (+2 longitude, +4 zone)
    "CS_RUN":      0x20003956,  # u8 compass running
    "CS_CTR":      0x20003658,  # u32 compass inactivity counter, +1 per 2 Hz tick (stock sleep at 360 = 3 min)
    "AL_ON":       0x20003A56,  # u8 alarm clock on (fields 0x0C/0x0D, bell icon); Corium: any of the 3 alarms on
    "AL_HM":       0x2000389E,  # u8 hour, u8 minute of the alarm (fields 0x0E/0x0F); Corium: editor temp / ringing alarm
    "AL_FREQ":     0x200038C3,  # u8 alarm repeat (field 0x10): 0 Once, 1 Everyday, 2 Weekdays; not persisted by stock
    "AL_AMPM_SEL": 0x200038C4,  # u8 value of the alarm time select panel (AL_AMPM)
    "WEEKDAY":     0x20003A4D,
    "SNZ_CNT":     0x20003A67,  # u8 minutes left to the next snooze ring (stock reload 5)  # u8 day of week 0 Mon .. 6 Sun
    "LREQ":        0x20003A60,  # u8 backlight requested on (LIGHT_ON 1 / LIGHT_OFF 0)
    "PWM_RUN":     0x20003A62,  # u8 software PWM running
    "PWM_PHASE":   0x20003A63,  # u8 software PWM phase 0..19
    "LLIT":        0x20003A64,  # u8 bit 0 = backlight lit
    "LEN":         0x20000406,  # u8 backlight enabled
    "LDUTY":       0x20000407,  # u8 PWM duty 0..20 (20 = pin full on), from LIGHT_LEVEL
    "COMP_ROW":    0x2000398A,  # u8 COMP: bottom row (0 timer .. 5 lock direction)
    "COMP_ROW_S":  0x2000398B,  # u8 the same, compass asleep
    "ROWS_OBJ":    0x20002FB0,  # bottom row cycler {select, .., +7 count, +12 filter}
    "PRES_AGE":    0x20000404,  # u8 seconds since the last pressure measurement (< 60, else 255)
    "PRES_BUSY":   0x20003A4C,  # u8 != 0 = measuring
    "ALT_CALC":    0x20003554,  # u16[3] smoothed pressure, altitude (standard atmosphere), sea-level pressure
    "ALTI_FAST":   0x200038D9,  # u8 1 = somebody wants the fast sampling (ALTI_ON)
    "AB_STATE":    0x200038C5,  # u8 barometer profile (field 0x45): 0 altitude changing (Altimeter), 1 stable (Barometer, trend), 2 in water (Depth)
    "LROW_IDX":    0x2000394F,  # u8 watch-face bottom-row index
    "LCOLOR_SET":  0x200038F9,  # u8 Light color as set (saved): 1 red, 0 green
    "LCOLOR":      0x20003A61,  # u8 backlight colour actually used by LIGHT_UPD: 1 Red (P0 bit 9), 0 Green
    "SW_STATE":    0x20003A53,  # u8 stopwatch state, bit 7 = running
    "CD_RUN":      0x20003A16,  # u8 countdown running (!= 0)
    "VIEW_STACK":  0x20003260,  # view* [], top = [VIEW_STACK + 4 * VIEW_SP]; the build moves it (VIEW_STACK_NEW)
    "SNZ_REP":     0x20003A68,  # u8 alarm re-rings left (stock 12 at ring start)
    "TEMP_VAL":    0x2000389C,  # s16 temperature in 0.1 C (sample stored at 0x2F77A)
    "SNZ_IDLE":    0x20000408,  # u8 1 idle (boot), 0 while an alarm rings / snoozes (ring start 0x27A52, cancel 0x27A7A)
    "BG_STOCK":    0x20002DE0,  # u8[49] baro mini graph log: hPa - 920 per sample (0x5D fill = 1013)
    "SL_OLD":      0x2000380A,  # u16 sea-level pressure saved by the pressure editor's enter (0.1 hPa)
    "ALT_UNIT":    0x200038D3,  # u8 altitude unit (0 m, 1 ft; var of appAltitudePanel)
    "SND_PAT":     0x200037B8,  # sound player: current pattern pointer
    "SL_EDV":      0x20003810,  # u16 pressure edited in the pressure editor (hPa)
    "TIME_FMT":    0x20003A55,  # u8 1 = 24 h, else 12 h
    "DATE_FMT":    0x20003940,  # u8 0 = D.M, 1 = M.D (var of appClockUpperDatePanel)
    "TEMP_UNIT":   0x20003A14,  # u8 temperature unit (0 C, 1 F; FIELD_TAB[0x35].arg)
    "PUNIT":       0x200039CA,  # pressure unit (0 hPa, 1 inHg)
    "ABSP":        0x200003BC,  # u16 absolute (station) pressure in 0.1 hPa (field 0x37), sampled in the background
    "BATT_LOW":    0x20003911,  # u8 low battery (SVD below 2700 mV, back at 2800), arg of fields 0x81 / 0x82
    "SW_TIME":     0x20003744,  # u8[4] stopwatch time: hours, minutes, seconds, tenths
    "TEMP_ST":     0x20003A54,  # u8 temperature sample state: 0 idle, 1 measuring, 2 cached
    "MAG_XYZ":     0x200035A4,  # s16[3] magnetometer x, y, z in 0.1 uT (compensated), while the compass sensor runs
    "MAG_CFG":     0x200003AC,  # u8 rate (6 = 25 Hz stock, 8 = 6.25 Hz), u8 averaging of the BMM350, written at its first measurement after power on
    "LROW_OBJ":    0x20002F88,  # bottom row state: +4 timer idx, +5 stopwatch idx, +6 fallback idx after they clear  # bottom of CSTACK (bss ends 0x20003AC4, crash record to 0x20003ADF)
    "CD_SET":      0x20003888,  # u8 minutes, u8 seconds: countdown set time
    "CD_REM":      0x2000388A,  # u8 minutes, u8 seconds: countdown time left
    "CD_EDIT":     0x20003A1A,  # u8 countdown screen: custom time being edited
    "CD_PAUSE":    0x20003A23,  # u8 countdown paused with time left (stock BACK resets it then)
    "ALERT_RUN":   0x20003A5E,  # u8 alert manager runs; its last 1 s tick clears the sound of anybody
    "CD_LEAVE":    0x20003A1F,  # u8 set by the stock countdown BACK before it leaves the view
    "SR_HM":       0x2000387C,  # u8 sunrise hour, u8 sunrise minute (fields 0x1D/0x1E)
    "DT_AMPM":     0x2000399C,  # u8 AM / PM panel of Dual time (AMPM_SEL)
    "DT_HM":       0x200003B4,  # u8 dual-time hour, u8 minute (fields 0x19/0x1A)
}

# ---- ids ----
IDS = {
    "FLD_STEPS":       0x29,    # steps of today
    "EE_STEPL":        0x2BE,    # General > Step > Step length (cm, 0 = Off) + checksum = 0x2BE..0x2BF
    "EE_BATCF":        0x2C0,    # Batt counter: alarm month, maximum, last confirmed month + checksum = 0x2C0..0x2C3
    "EE_VARL":         0x2C4,    # Display > Var. line: 3 items + checksum = 0x2C4..0x2C7
    "EE_TOPL":         0x2C8,    # Display > Top line: the first item + checksum = 0x2C8..0x2C9
    "EE_TOPX":         0x2E4,    # Display > Top line: items 2 and 3 + checksum = 0x2E4..0x2E6
    "EE_GO":           0x2D0,    # Compass > Steps to go: tens of m / yd + checksum = 0x2D0..0x2D1
    "EE_POOL":         0x2D2,    # Apps > Pool counter: length of the pool + checksum = 0x2D2..0x2D3
    "EE_DAYS":         0x2CA,    # Apps > Days until: on, day, month, year - 2000 + checksum = 0x2CA..0x2CE
    "STR_CALIBRATION": 189,
    "STR_TPL_ARG0":    246,      # "%0"
    "STR_SOFTWARE":    179,      # About label replaced by the Corium version
    "FLD_EDIT":        46,       # step-target field, reused for edit blink/redraw
    "FLD_HOUR":        6,        # watch-face 12 h hour field
    "FLD_MINUTE":      7,
    "FLD_LIGHT":       0xA6,
    "FLD_CONTRAST":    0x83,
    "FLD_RTW":         0x8C,     # Raise to wake option field
    "STR_ON":          0x62,
    "STR_OFF":         0x63,
    "STR_CUSTOM":      0x7A,
    "EE_CAL":          0x1E0,    # free EEPROM bytes (settings end at 0x1A1)
    "EE_LIGHT":        0x1E2,
    "EE_CONTRAST":     0x1E4,
    "EE_LIGHT_DUR":    0x1E6,
    "EE_SECRING":      0x1E8,
    "EE_ALERTS":       0x1EA,
    "EE_APPL":         0x1EC,
    "EE_CSLEEP":       0x1EE,
    "EE_ALARMS":       0x1F0,
    "EE_ALLIGHT":      0x202,    # Alarm light (0 On, 1 Off)
    "EE_FADE":         0x204,    # Fade (0 On, 1 Off)
    "EE_ZULU":         0x206,    # Zulu on + u16 offset + checksum = 0x206..0x209
    "EE_ALREF":        0x20A,    # Alerts > Reference reminder (0 On, 1 Off)
    "EE_ALSTEP":       0x20C,    # Alerts > Step target (0 On, 1 Off)
    "EE_DST":          0x20E,    # Time-date > DST (0 On, 1 Off)
    "EE_NORTH":        0x210,    # Compass > North (0 True, 1 Magnetic)
    "EE_ALOCK":        0x212,    # General > Auto-lock (index 0 Off, 5/10/15/30/60 s)
    "EE_DRAIN":        0x214,    # General > Drain ind. (0 On, 1 Off)
    "EE_BIND":         0x216,    # General > Batt. ind. (0 Always, 1 Only low)
    "EE_IND":          0x218,    # Alti-baro > Indicator (0 Inline, 1 Off, 2 Trend)
    "EE_TIND":         0x224,
    "EE_TIDE":         0x23D,    # Apps > Tide wave: u32 high tide (minutes since 2000) + checksum = 0x23D..0x241
    "EE_TCXO":         0x23A,    # Time-date > TCXO RTC: mode (0 Off, 1 On, 2 Custom), preset + checksum = 0x23A..0x23C
    "EE_ABSENS":       0x238,    # Alti-baro > Sensitivity (0 Default 5 m, 8, 10, 15, 20 m) + checksum = 0x238..0x239
    "EE_RTWS":         0x236,    # Display > Raise sens. (0 High, 1 Middle, 2 Low) + checksum = 0x236..0x237
    "EE_HB":           0x232,    # Tones > Hourly beep: mode (0 Off, 1 Always, 2 Custom), start, end hour + checksum = 0x232..0x235
    "EE_SNZC":         0x228,    # Time-date > Snooze rep. (index 0..11 = 1..12)
    "EE_TOFF":         0x22A,    # Alti-baro > Temp offset (index 0..20 = -10..+10 C)
    "EE_AALT":         0x22C,    # Alti-baro > Alt. alarm: on, side, s16 altitude + checksum = 0x22C..0x230    # General > Timer ind. (0 On, 1 Off)
    "EE_NAP":          0x222,    # Tools > Alarm > Nap Alarm duration index (0..7 = 15..180 min)
    "EE_REFS":         0x21A,    # Alti-baro > Save ref: 3 x s16 + checksum = 0x21A..0x220
    "FLD_CRIT":        0x9C,     # unused field (no panel, never notified) -> last battery segment
    "LED_BIT":         0x400,    # backlight LED bit in LED_PORT
    "EE_SNOOZE":       0x200,    # snooze option index (0 Off, 3, 5, 10, 15 min)    # 3 alarms x 5 bytes + checksum = 0x1F0..0x1FF
    "FLD_BATT":        0x81,     # battery board + low-battery icon field
    "FLD_BATT_V":      0x82,     # battery level segments field
    "FLD_AL_ON":       0x0C,     # alarm on/off field (bell)
    "FLD_AL_BELL":     0x0D,
    "FLD_AL_HOUR":     0x0E,
    "FLD_AL_MIN":      0x0F,
    "FLD_AL_FREQ":     0x10,
    "STR_ALARM":       0x36,
    "STR_REPEAT":      0x9A,
    "STR_ONCE":        0x8C,
    "STR_EVERYDAY":    0x7F,
    "STR_WEEKDAYS":    0xB0,
    "STR_STORM":       0x21,     # "Storm alarm"
    "STR_REFERENCE":   0x22,     # "Reference"
    "STR_STEPTARGET":  0xA0,     # "Step target"
    "STR_AIRP":        0x57,     # "Air pressure"
    "STR_SEALEVEL":    0x23,     # "Sea level"
    "STR_TIME":        0x37,     # "Time"
    "STR_STOPW":       0xA2,     # "Stopwatch"
    "STR_COUNTDOWN":   0x35,     # "Countdown"
    "EE_ATONE":        0x24C,    # Tones > Alarm tone + checksum = 0x24C..0x24D
    "EE_VOL":          0x24E,    # Tones > Volume (0..9 = 1..10) + checksum = 0x24E..0x24F
    "EE_TALLY":        0x250,    # Apps > Tally counter (s32) + checksum = 0x250..0x254
    "EE_SRA":          0x256,    # Tools > Alarm > Sunrise al (on, offset idx) + checksum = 0x256..0x258
    "EE_TZ":           0x25A,    # Time-date > Dual time (default TZ, city idx) + checksum = 0x25A..0x25C
    "EE_RECIV":        0x25E,    # Memory > Rec interval (0..4 = 1/5/10/30/60 s) + checksum = 0x25E..0x25F
    "EE_AZ":           0x268,    # Compass > Memory: u16[3] azimuths + checksum
    "EE_TILT":         0x270,    # Compass > Tilt 3D (0 Off, 1 On) + checksum
    "EE_TILTZ":        0x272,    # Tilt 3D: u16 known, s16 z offset 0.1 uT + checksum
    "EE_PIN":          0x280,    # PIN Memory: 10 x {length, 4 BCD} + checksum (0x280..0x2B2)
    "EE_STORMS":       0x2B4,    # Storm sens. index + checksum
    "EE_HOLD":         0x2B6,    # Hold time index + checksum
    "EE_TIDEH":        0x2B8,    # Tide wave: s16[2] high / low water of the reference tide, cm + checksum (0x2B8..0x2BC)
    "EE_DTOFF":        0x262,    # Dual time Custom: u16 minutes ahead of the main clock + checksum = 0x262..0x264
    "EE_AEXIT":        0x260,    # General > Auto exit (0 Off, 10, 30, 60 s) + checksum = 0x260..0x261
    "EE_PMODE":        0x24A,    # Reference > Altitude QNH / Real + checksum = 0x24A..0x24B
    "EE_BATTC":        0x246,    # General > Batt counter: day, month, year - 2000 + checksum = 0x246..0x249
    "EE_DSTZ":         0x244,    # Time-date > DST region (0 Off, 1 EU, 2 USA, 3 Australia) + checksum = 0x244..0x245
    "EE_CDRPT":        0x242,    # Tools > Countdown Repeat (0 Off, 1 On) + checksum = 0x242..0x243
}

# ---- patch sites ----
SITE = {
    "STEP_VIEW":      0x530F0, # appStepSettingView (General > Step; items at -12, count ref at -8)
    "STEP_VIEW_LITS": [0x2D874, 0x2DA54], # watch face: literals comparing the bottom-row view with appStepCountView
    "RTC_VEC":        0x12050, # vector table: RTC interrupt
    "PRES_REQ_IN":    0x2F600, # pressure request: 'movs r6,r0; movs r4,r1' -> pres_req_hook
    "PROF_IN":        0x2A2FC, # Altimeter / Barometer switching, after every measurement: 'ldr r4,=AB_STATE; ldrb r0,[r4]' -> prof_gate
    "HOLD_INIT1":     0x32152, # key scanner start: 'movs r0,#15; ldr r1,=KEYSCAN_LEFT' (long press after 15 x 0.1 s) -> hold_init1
    "HOLD_INIT2":     0x3229E, # keys changed: 'movs r1,#15; ldr r2,=KEYSCAN_LEFT' -> hold_init2
    "HOLD_LEFT":      0x322AE, # key held: 'ldr r5,=KEYSCAN_LEFT; ldrb r0,[r5]' -> hold_left
    "HOLD_GATE":      0x321E6, # scanner tick: 'ldrb r0,[r0]; cmp r0,#15' -> hold_gate
    "BL_STORM_OPEN":  0x2A190, # storm check: 'bl STORM_OPEN' -> stm_open (stays until confirmed)
    "STORM_CMP":      0x2A178, # storm check: 'subs r0,r0,r1; cmp r0,#40' (drop in 3 h, 0.1 hPa) -> storm_cmp
    "BL_HEAD_CALC":   0x33532, # heading: bl HEAD_CALC -> tilt_hook
    "BL_MAG_START":   0x28194, # 2 Hz compass tick: bl MAG_START -> tilt_pre
    "MAG_ACAL":       0x33618, # running auto calibration: 'ldrb r0,[r4,#0x1a]; cmp r0,#0' -> bl tilt_acal
    "BL_ROWS_INIT":   [0x3F194, 0x3EA0A, 0x3F732], # ALTI / BARO / DIVE enter: 'bl *_SEL_INIT' -> *_rows_init
    "SNZ_REP_ARM":    0x27A6C, # ring start: 'movs r0,#12; ldr r1,=SNZ_REP' -> bl snzc_arm
    "TEMP_STORE":     0x2F776, # temperature sample: 'ldrh r0,[r0]; ldr r1,=TEMP_VAL' -> bl temp_off
    "LOCK_KEYS_REF":  0x5456C, # {key table*, count 4} whose first entry is (lock toggle, 0x64) -> lockKeys
    "AB_MOVE_ABS":    0x28AE4, # profile check: bl ABS(alt - alt 80..160 s ago); cmp r0,#5 (moving -> altimeter) -> bl ab_sens_abs
    "RTW_PARAM":      0x3A6A6, # IMU init: add r0,sp,#16; b.n copy (wrist wear params built) -> bl rtw_param_hook
    "RING_DRAW":      0x43864, # type 8 ring renderer: ldr r0,[r0,#4]; bl RING_ARC -> movs r4,r0; bl ring_draw_hook
    "CROWN_STEP":     0x2CB80, # crown spinner tick: 'ldrb r1,[r0]; adds r1,#11' (from -2) -> crown_step, the ring is full (120) when the long press fires
    "IRQ_PWM_PRIO":   0x2B2A6, # NVIC run-time priorities (0x2B274; 0x2B1B8 is the power-off set): movs r1,#2 before movs r0,#13 (backlight PWM) -> #0
    "BL_IOSC_CAL":    0x2A86A, # every note: 'bl IOSC_CAL' (~10 ms busy wait) -> tone_cal_hook (the clock measured at boot)
    "TOOL_STR":     0x54F94,  # "Tool\0" menu label (+4 is the terminator)
    "REC0":         0x4BC1C,  # appModeView record 0 handler word (= MODE_NEXT|1)
    "REC1":         0x4BC28,  # appModeView record 1 handler word (= MODE_FWD|1)
    "TYPES_LIT":    0x3F3D8,  # formatter: literal -> arg type table
    "TYPECNT_LIT":  0x3F3D4,  # formatter: literal -> byte with type count
    "DATE_DM_ARG2": 0x52000,  # home date D.M object, arg[2] pointer (= ARG_MONTH)
    "DATE_MD_ARG2": 0x52018,  # home date M.D object, arg[2] pointer (= ARG_DAY)
    "STR_LIT":      0x280A0,  # getString: literal -> string table
    "STR_BOUND":    0x28006,  # getString: 'adds r2,#imm' (bound = 255 + imm)
    "TD_VIEW":      0x52D84,  # appTimeDateSettingsMenuView (items at -12, count ref at -8)
    "DISP_VIEW":    0x517DC,  # appDisplaySettingView (items at -12, count ref at -8)
    "LOWER_PANEL":  0x4F4EC,  # watch-face bottom row select: {list, n, var}
    "LOWER_LITS":   [0x2D8E8, 0x2DA4C],          # literals -> bottom row list
    "LOWER_N_IMMS": [0x2D724, 0x2D87C, 0x2D884], # Thumb imm8 instrs holding the row count
    "BL_LOAD":      0x25DEE,  # settings init: 'bl PERS_LOAD' (hooked)
    "BL_TICK":      0x2918E,  # RTC 1 s ISR: 'bl SEC_TICK' (hooked)
    "BL_CONTRAST":  0x2A626,  # CONTRAST_LOAD: 'bl CONTRAST_APPLY' (hooked)
    "BL_LIGHT_DUR": 0x269DE,  # LIGHT_SET_TIMEOUT: 'bl LIGHT_RELOAD' (hooked)
    "BL_KEY_LIGHT": 0x3560C,  # key filter: 'bl LIGHT_IS_LONG' before 'bl LIGHT_RELOAD' (keys extend the light everywhere)
    "BL_LIGHT_BTN": 0x2A666,  # LIGHT_TRIGGER (key 0x60): 'bl LIGHT_ON_TMR' (hooked for toggle)
    "BL_CROWN_CHK1": 0x2CB56, # crown spinner tick: 'bl CROWN_CHK' (hooked for DOWN hold)
    "BL_CROWN_CHK2": 0x2CB96, # crown spinner start: 'bl CROWN_CHK' (hooked for DOWN hold)
    "VS_LITS":        [0x26538, 0x35624, 0x3CF48],  # all literals with VIEW_STACK
    "VS_MAX_LITS":    [0x26534, 0x35620],  # all literals with the address of the u8 depth limit (7)
    "BL_VIEW_TMO":    [0x2637C, 0x29E20, 0x3565C, 0x35BE6],  # all callers of VIEW_TMO
    "ROOT_LIGHT_KEY": 0x459AC, # appRootView child 0 keycode word (0x60 -> 0x61 short release)
    "TOOL_LIGHT_KEY": 0x42648, # appToolMenuView child 0 keycode word (0x60 -> 0xFF disable dup)
    "BL_RING_TICK":   0x2C3FE, # 1 s ring tick callback: 'bl NOTIFY' (hooked)
    "BL_CROWN_NTF":   0x2CB8C, # crown spinner tick: 'bl NOTIFY' (0x77) after the progress step (hooked)
    "SEL_SPIN_FN":    0x39948, # field selector 0x76 {1, fn, &spinner flag}: fn word (ring area -> spinner)
    "BL_RING_START1": 0x2C466, # ring view enter: 'bl RING_START_1S' (hooked)
    "BL_RING_START2": 0x2C496, # RING_ACTIVATE: 'bl RING_START_1S' (hooked)
    "BL_RING_START3": 0x2C4C4, # RING_ACTIVATE2: 'bl RING_START_1S' (hooked)
    "SECV_EXPIRE":    0x41674, # appClockSecondsView minute callback: 'bne' (counter left) -> 'b' to the keep path
    "BL_RTW_ACTIVE":  0x2B6DA, # raise event handler: 'bl RTW_ACTIVE' (hooked for On)
    "RTW_KEYS":       0x43A70, # appRaiseToWakeMenuView key table {fn, code} x 9
    "RTW_OPT_PANEL":  0x4EDDC, # appRaiseToWakeOptionPanel {0, name, FLD_RTW, data}; data = {0x207, list, ...}
    "TONES_VIEW":     0x52DF0, # appTonesSettingsMenuView (items at -12, count ref at -8)
    "CMP_VIEW":       0x522A4, # appCompassSettingsMenuView (items at -12, count ref at -8)
    "LIGHT_TICK_LIT": 0x26A1C, # LIGHT_ON_TMR literal = LIGHT_TICK_CB (1 s backlight timer registration)
    "BL_ALERT_PLAY":  0x349EE, # alert manager start: 'bl SND_PLAY' (r5 = alert index; hooked for Alerts off)
    "CS_LIM1":        0x28132, # compass 2 Hz tick: 'movs r1,#180; lsls r1,#1' (sleep limit)
    "CS_LIM2":        0x28146, # compass 2 Hz tick: 'movs r2,#180; lsls r2,#1' (sleep limit)
    "ALT_RANGE_LIT":  0x2F4C8, # altitude from pressure: literal 8300 = valid (P-2500) span in 0.1 hPa
    "ALT_TAB_LIT":    0x2F4CC, # altitude from pressure: literal -> 16 x {u8 slope, u8, u16 base}
    "ALT_IDX_CMP":    0x2F3BE, # altitude segment clamp 'cmp r1,#16'
    "ALT_IDX_MAX":    0x2F3C2, # altitude segment clamp 'movs r0,#15'
    "LROW_FB_RESET":  0x2D722, # bottom row init on TIME enter: 'strb r1,[r0,#6]' (fallback := 0 seconds) -> nop
    "ALT_DISP_MIN":   [0x51694, 0x51730, 0x5173C, 0x51748], # altitude m number formats: s16 min -500, s16 max 10363 (outside -> dashes)
    "ALT_DISP_MIN_FT": [0x4EB44, 0x4EBF4, 0x4EC14, 0x4EC34], # altitude ft number formats: s32 min -1640, s32 max 33988
    "DEPTH_MAX_BLT":  0x29C4C, # max depth: 'blt' (depth < 12.1 m) -> 'b' (no 0xFFFF cap)
    "TOOLS_ALARM":    0x44EA8, # Tools menu item {HND_OPEN, STR_ALARM, appClockAlarmSettingView} -> 3-alarm menu
    "AL_FREQ_PANEL":  0x4F2CC, # appAlarmFrequencyValuePanel {0, name, FLD_AL_FREQ, data}; data = {0x307, list, style...}
    "AL_DISMISS_BNE": 0x2D2B0, # alarm dismiss: 'bne' (repeat != Once) -> nop, al_dismiss decides per alarm
    "BL_AL_OFF":      0x2D2B2, # alarm dismiss: 'bl AL_OFF' (hooked)
    "SNZ_ARM":        0x27A66, # ring start: 'movs r0,#5; ldr r1,=SNZ_CNT' -> bl snz_arm (r0 minutes, r1 SNZ_CNT)
    "BL_SNZ_RING":    0x27A2C, # snooze minute tick: 'bl AL_SHOW' (re-ring) -> snz_ring returns minutes
    "SNZ_RELOAD":     0x27A30, # snooze minute tick: 'movs r0,#5' -> nop (r0 from snz_ring)
    "BL_COLOR":       [0x2B75C, 0x2B780], # Light color changed / loaded: 'bl COLOR_APPLY' (hooked for Stealth)
    "BL_RTW_LIGHT":   0x2B6E2, # raise to wake: 'bl LIGHT_ON_TMR' (hooked for Stealth)
    "BL_AL_LIGHT":    0x2D2EE, # AL_SHOW: 'bl LIGHT_ON' (hooked for Alarm light Off)
    "BL_LIGHT_UPD":   [0x2C8C0, 0x2C8D4, 0x2C940], # LIGHT_ON / LIGHT_OFF / LIGHT_APPLY: 'bl LIGHT_UPD' (hooked for Fade)
    "PWM_VEC":        0x12074, # vector table: IRQ 13 (T16 PWM) = PWM_ISR|1 -> fade_isr
    "BL_LROW_HIDE":   0x2D8D6, # bottom-row next-visible: 'bl LROW_HIDE' (hooked for Zulu)
    "CLOCK_FRAME":    0x3FDAC, # appClockView child 6 panel word (= PNL_TIME_FRAME) -> ALTI/BARO/DIVE select
    "BL_STATUS_BATT": [0x2C222, 0x2C22A, 0x2C232], # menu status icons: 'bl PANEL_SET(battery panel, 1)' -> blink-aware draw
    "BL_AB_WATER":    [0x2AC3A, 0x2AC6C], # water detected / left: 'bl AB_SET' (hooked to redraw the underline)
    "BL_TIME_DISPATCH": 0x2797E, # 1 s time update 0x27934: 'bl TIME_DISPATCH(flags)' (hooked for DST)
    "BL_AB_NOTIFY":   0x2A2F4, # profile change: 'bl NOTIFY(0x45)' (hooked to redraw the underline)
    "GEN_VIEW":       0x52E44, # appGeneralSettingsMenuView (items at -12, count ref at -8)
    "GENA_VIEW":      0x52E5C, # appGeneralSettingsMenuWithAppView (items at -12, count ref at -8)
    "TEST_VIEW":      0x533F0, # appTestMenuView (factory test menu; items at -12)
    "AB_VIEW":        0x52DCC, # appAltiBaroSettingsMenuView (items at -12, count ref at -8)
    "ABOUT_VIEWS":    [0x53E28, 0x53E34, 0x53E58, 0x53EA0, 0x53F00, 0x53F24, 0x53F48, 0x53F6C, 0x53FA8],
                              # appAbout Sw, Serial, Model, Hw, Bt, Cmiit, Fcc, Ic, Anatel View (timeout byte at +9)
    "REF_VIEW":       0x52DA8, # appReferenceSettingsMenuView (items at -12, count ref at -8)
    "TOOLS_VIEW":     0x53A8C, # appToolMenuView (items at -12: Tool, Countdown, Stopwatch, Alarm, Settings)
    "DECL_SIGN":      0x335BA, # heading: 'movs r0,#15; ldrsb r0,[r6,r0]' (declination sign, r6 = settings 0x2000335C) -> bl decl_sign
    "MODE_FRAMES":    [0x41278, 0x4105C, 0x41B1C, 0x40EA8], # alti / baro / compass / dive mode view frame child words -> Indicator selects
    "LOCK_VIEW_CMP":  0x35578, # key-lock filter: 'ldr r1,=appClockSnoozeView; cmp r0,r1' (top view) -> bl lock_view_cmp
    "BATT_LOW_LIT":   0x2C2B4, # status-icon redraw (PANEL_SET list): literal appBatteryLowPanel
    "UP_ICON_PNL":    0x4B0C4, # appClockUpperRightIconSelectPanel
    "BACK_ARR_PNL":   0x4B064, # appClockBackArrowSelectPanel (arrow at BACK of the countdown / stopwatch rows)
    "BL_SUN_HM":      [0x225A8, 0x225B4], # sunrise, sunset: 'bl SUN_HM' -> hk_sun_hm
    "BL_TIME_SYNC":   0x1A16E, # Bluetooth command 0: 'bl TIME_SYNC' -> sync_hook
    "BL_LROW_INIT":   0x2D76E, # watch face shown: 'bl LROW_OBJ_INIT' (hooked for the log row)
    "LROW_ICON_CLR":  0x32BA8, # bottom row without a timer: 'strb r0,[r4,#28]; movs r1,#2' (icon at UP := none)
    "UP_ICON_LIST":   0x4603C, # list of appClockUpperRightIconSelectPanel, entry 0 {empty panel, 0} -> upClrP
    "BL_LROW_NEXT":   [0x2D91A, 0x2D94A], # watch-face DOWN handlers: 'bl LROW_NEXT' -> lrow_next (own order)
    "ALTI_TREND":     0x4476C, # appAltimeterView child 3 panel word (= PNL_BARO_TREND) -> trend select on TR_V (ALTI mode)
    "CLOCK_TREND":    0x3FD94, # appClockView child 4 panel word (= PNL_BARO_TREND) -> trend select on TR_V
    "BATT_LOW_REFS":  [0x3FDD0, 0x41254, 0x40FFC, 0x41B04, 0x40E3C], # clock / alti / baro / compass / dive: appBatteryLowPanel child words
    "BL_RESET_YES":   0x40F2C, # General > Reset settings, "Yes": 'bl REPLACE_VIEW' (the watch restarts about 5 s later)
    "BL_SNZ_OPEN":    0x3210A, # alert: 'bl OPEN_VIEW' (Snooze? view) -> snz_open (Off -> Turn off? view)
    "BL_CD_TSTOP":    0x30614, # countdown at zero: 'bl TIMER_STOP' -> cd_zero
    "BL_CD_STOP":     0x30618, # countdown at zero: 'bl CD_STOP' (skipped by cd_zero)
    "BL_CD_RELOAD":   0x3061C, # countdown at zero: 'bl CD_RELOAD' (skipped by cd_zero)
    "BL_BG_SHIFT":    0x30864, # baro log shift loop: 'bl BG_SHIFT' -> bg_shift_hook (own 0.1 hPa log)
    "BL_BG_ADJ":      0x2BCAA, # REF_ADJ: 'bl BG_ADJ' -> bg_adj_hook
    "REF_SL_ITEM":    0x4C188, # Reference menu item Sea level: view word -> pmView (string word at -4 -> Pressure)
    "BARO_MID_CHILD": 0x41020, # appBarometerView child 12 data: PNL_BARO_MID -> bgMidPanel
    "BARO_LOWER_LIST": 0x4D32C, # Baro mode bottom row list entry 0: LV_BGRAPH -> bpLowView
    "SL_ED_KEYS_CHILD": 0x4C0D4, # appSealevelSettingView key child data: SL_ED_KEYS -> pmEdKeysRef
    "CD_KEYS_REF":    0x5511C, # appTimerSettingView keys child data {table, 9}
    "BL_IOSC_OFF":    0x21116, # CLK_OFF(0): 'bl IOSC_OFF' -> iosc_off_hook (keep IOSC alive while backlight PWM runs)
    "TOOL_FRAME_CHK": 0x320D2, # appToolModeFramePanel (kind 6): 'bne 0x320e6' (modeIndex != 5 clears MENU underline) -> nop
    "BL_BZ_DUTY":     0x2A704, # buzzer T16B duty: 'bl UDIV' ((period-1)/2) -> bz_duty_hook (Volume 1..10)
    "BL_BZ_SET":      [0x2A894, 0x2A8C2], # buzzer note play: 'bl BZ_SET' (period, period/2) -> bz_set_hook (Volume 1..10)
    "SYNC_ITEMS":     [0x42B04, 0x42FB0], # menu items pointing to VIEW_SYNC -> btSyncView (OPSEC confirm)
    "BL_SND_BZ":      0x2B544, # sound player: 'bl BZ_START' -> st_bz (Stealth)
    "COMP_ROWS":      0x4F9FC, # COMP bottom rows {list, 6, COMP_ROW} -> cgList
    "SUN_LOC_LD":     0x22564, # sunrise calculation: 'ldr r5,=location; movs r0,#2'
    "SUN_DST_LD":     0x22502, # 'ldr r1,=location; ldrb r1,[r1,#7]'
    "BL_BLIT":        [0x27CB0, 0x27CD8, 0x27D04], # all bl BLIT
    "BL_GET_STR":     [0x2809A, 0x28068], # bl GET_STR in the text lookup
    "STOCK_LANG":     0x28078, # text lookup: 'ldrb r5,[r0]' = the stock language
    "LANG_GET":       0x50DCC, # string getter of language 0
    "BRG_KEYS":       0x545BC, # bearing screen: keys {table, 5}
    "BRG_CONT_LIT":   0x3E310, # bearing screen, enter event: its literal
    "BRG_CONT":       0x4F65C, # bearing screen: headings {2, name, list, 6}
    "FONT0_PTR":      0x41EF0, # 7 px font: pointer to its glyphs
    "FONT0":          0x3CF84,
    "COMP_ROWS_N":    0x2E35E, # their count in the cycler set-up: 'movs r2,#6'
    "COMP_ROWS_HIDE": 0x2E604, # literal: row filter of that cycler (stock: none hidden) -> cg_hide
    "COMPS_ROWS":     0x4FA0C, # the same with the compass asleep {list, 5, COMP_ROW_S} -> csList
    "BL_CS_ROWS":     [0x2E2F6, 0x2E5B2, 0x2E722], # bl CS_ROWS_INIT
    "DT_SET_LIT":     0x3FC44, # Dual-time On -> OPEN_VIEW(VIEW_DT_SET) literal -> dtLocView
    "BL_FAST_OFF":    [0x25306, 0x29768, 0x2A504, 0x446EE], # all 'bl FAST_OFF' -> fast_off_hook (keep IOSC while PWM runs)
}
