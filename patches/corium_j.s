@ Folders of Settings and Apps. Each one is an ordinary menu; factory items are copied from the factory lists (gen/*.bin),
@ build_corium.py checks which item is where. Settings are deeper by one level: the view stack has VIEW_MAX places
@ (factory 7) and lives in the upper SRAM outside NX_RAM, because the root view is pushed before boot_f clears NX_RAM.

    .equ J_CUR,       NX_RAM+368      @ u8[2] x 17 menu cursor + scroll, ends +402
    .if J_CUR + 2*17 > NX_RAM+500
    .error "J_CUR"
    .endif

    .macro FOLDER v, idx, str, name
    .word \v\()Items, \v\()Count, \v\()Title        @ menu record (view - 12)
\v\()View: .word \v\()Nm, \v\()Ch, 0x1e05
\v\()Ch:   .word HND_MENU, 0, \v\()View-12
    .incbin "gen/menu_children.bin"
\v\()Count: .word (\v\()End - \v\()Items) / 12, J_CUR + 2*\idx
\v\()Title: .word HND_OPEN, \str, 0
\v\()Nm:   .asciz "\name"
    .align  2
\v\()Items:
    .endm

    .align  2
    FOLDER clk, 0, STR_CLOCKS, appClocksMenuView
    .word HND_OPEN, STR_EPOCH, epView
    .word HND_OPEN, STR_SWATCH, bmView
    .word HND_OPEN, STR_BINARY, bnView
    .word HND_OPEN, STR_SIDER, siView
    .word HND_OPEN, STR_DAYSU, duView
    .word HND_OPEN, STR_NAMEI, naView
clkEnd:

    FOLDER out, 1, STR_OUTDOOR, appOutdoorMenuView
    .word HND_OPEN, STR_SUNC, suView
    .word HND_OPEN, STR_POSFIX, pxView
    .word HND_OPEN, STR_TIDE, tdView
    .word HND_OPEN, STR_STORMD, sdView
outEnd:

    FOLDER sen, 2, STR_SENSORS, appSensorsMenuView
    .word HND_OPEN, STR_LEVEL, lvView
    .word HND_OPEN, STR_GMET, gmView
    .word HND_OPEN, STR_VARIO, vaView
    .word HND_OPEN, STR_O2, o2View
    .word HND_OPEN, STR_BOIL, bpAppView
senEnd:

    FOLDER cnt, 3, STR_COUNTERS, appCountersMenuView
    .word HND_OPEN, STR_POOL, poolView
    .word HND_OPEN, STR_TALLY, tlView
    .word HND_OPEN, STR_METRO, mtView
cntEnd:

    FOLDER utl, 4, STR_UTILITY, appUtilityMenuView
    .word HND_OPEN, STR_CONV, cvView
    .word HND_OPEN, STR_PIN, pinView
    .word HND_OPEN, STR_MORSE, mrView
    .word HND_OPEN, STR_AFAPP, acView
utlEnd:

    FOLDER but, 5, STR_BUTTONS, appButtonsMenuView
    .word HND_OPEN, STR_ALOCK, akView
    .word HND_OPEN, STR_HOLD, hdView
    .word HND_OPEN, STR_AEXIT, axView
butEnd:

    FOLDER bat, 6, STR_BATTERY, appBatteryMenuView
    .word HND_OPEN, STR_BATTC, bcView
    .word HND_OPEN, STR_INDS, indView
batEnd:

    FOLDER sys, 7, STR_SYSTEM, appSystemMenuView
    .incbin "gen/gen_items.bin", 84, 12                 @ Reset settings
    .word HND_OPEN, STR_DEVELOPER, devMenuView
sysEnd:

    FOLDER zon, 8, STR_ZONES, appZonesMenuView
    .incbin "gen/td_items.bin", 12, 12                 @ Dual time
    .word HND_OPEN, STR_ZULU, zuSetView
zonEnd:

    FOLDER alo, 9, STR_ALOPT, appAlarmOptMenuView
    .word HND_OPEN, STR_SNOOZE, snView
    .word HND_OPEN, STR_SNZC, scView
    .word HND_OPEN, STR_ALLIGHT, ltView
aloEnd:

    FOLDER acc, 10, STR_ACCURACY, appAccuracyMenuView
    .word HND_OPEN, STR_CALRTC, calView
    .word HND_OPEN, STR_TCXO, tcxView
accEnd:

    FOLDER lig, 11, STR_LIGHT, appLightMenuView
    .incbin "gen/disp_items.bin", 0, 12                @ Light button
    .incbin "gen/disp_items.bin", 24, 12               @ Light color
    .word HND_OPEN, STR_BRIGHTNESS, brView
    .word HND_OPEN, STR_DURATION, ldView
    .word HND_OPEN, STR_APPLIGHT, apView
    .word HND_OPEN, STR_FADE, fdView
ligEnd:

    FOLDER rwk, 12, STR_RWAKE, appRaiseWakeMenuView
    .incbin "gen/disp_items.bin", 12, 12               @ Raise to wake
    .word HND_OPEN, STR_RTWS, rsView
rwkEnd:

    FOLDER wfc, 13, STR_WFACE, appWatchFaceMenuView
    .word HND_OPEN, STR_TOPL, leTopView
    .word HND_OPEN, STR_VARL, leVarView
    .word HND_OPEN, STR_CYCSP, cycView
    .word HND_OPEN, STR_BOTR, rwView
    .word HND_OPEN, STR_NAMED, ndyView
wfcEnd:

    FOLDER abal, 14, STR_ALARMS, appAbAlarmsMenuView
    .incbin "gen/ab_items.bin", 12, 12                 @ Storm alarm
    .word HND_OPEN, STR_STORMS, stmView
    .word HND_OPEN, STR_AA, aaView
abalEnd:

    FOLDER absn, 15, STR_SENSOR, appAbSensorMenuView
    .word HND_OPEN, STR_ABSP, abpView
    .word HND_OPEN, STR_TOFF, toView
    .word HND_OPEN, STR_ABSENS, asView
absnEnd:

    FOLDER head, 16, STR_HEADING, appHeadingMenuView
    .word HND_OPEN, DECL_STR, dclView                  @ Manual opens the factory editor
    .word HND_OPEN, STR_NORTH, noView
    .word HND_OPEN, STR_TILT, t3View
headEnd:

clocksStr:   .asciz "Clocks"
outdoorStr:  .asciz "Outdoor"
sensorsStr:  .asciz "Sensors"
countersStr: .asciz "Counters"
utilityStr:  .asciz "Utility"
buttonsStr:  .asciz "Buttons"
systemStr:   .asciz "System"
zonesStr:    .asciz "Zones"
alOptStr:    .asciz "Alarm opt."
accuracyStr: .asciz "Accuracy"
lightFStr:   .asciz "Light"
rWakeStr:    .asciz "Raise wake"
wFaceStr:    .asciz "Watch face"
alarmsFStr:  .asciz "Alarms"
sensorStr:   .asciz "Sensor"
headingStr:  .asciz "Heading"
    .align  2
