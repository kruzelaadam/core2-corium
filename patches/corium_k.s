@ Corium 2.0.1 (included from corium.s after corium_j.s): screens and hooks of corium_k.c
@   - Settings > General > Location: City, Coordinates, and what follows the city (Sunrise, Moon, Sidereal); Language
@   - Settings > Compass > Heading > Declination: Manual / Database
@   - Settings > Display > Watch face > Name days; Top line / Var. line "Name day"
@   - Dual time and Tide wave from the database
@   - COMP: with a locked azimuth DOWN changes only the bottom row, hold UP locks again

@ ---- RAM: upper SRAM behind the view stack, cleared by early_init; layout = K_ in corium_k.c ----
    .equ KR,          0x2001DC80
    .equ KR_SIZE,     0x100
    .equ K_SRCS,      KR+6
    .equ K_SRCM,      KR+7
    .equ K_SRCI,      KR+8
    .equ K_DECL,      KR+9
    .equ K_NAMES,     KR+10
    .equ K_LANG,      KR+11
    .equ K_TSRC,      KR+12
    .equ K_BGO,       KR+13
    .equ K_GO,        KR+14
    .equ LOC_SUN,     KR+16
    .equ LOC_MOON,    KR+24
    .equ LOC_SID,     KR+32
    .equ K_DT,        KR+40
    .equ K_SEL,       KR+63
    .equ K_CUR,       KR+194
    .equ K_MASK,      KR+220
    .equ K_CYC,       KR+226
    .equ GE_K,        27                @ first descriptor of ours in geDesc
    .if VIEW_STACK+4*VIEW_MAX > KR
    .error "KR"
    .endif
    .if (KR + KR_SIZE) > 0x2001E000
    .error "KR end"
    .endif

    .equ EE_K,        0x2D6             @ 13 B + sum
    .equ EE_X,        0x2E8             @ 7 B + sum

    .macro EXP n
    .global x_\n
    .equ x_\n, \n
    .endm
    EXP STL
    EXP GE_ID
    EXP GE_EDIT
    EXP TX_NAR
    EXP NE_ID
    EXP DT_CITY
    EXP NORTH
    EXP CG_ON
    EXP CG_DONE
    EXP CG_SUM
    EXP CG_PREV
    EXP DEF_TZ
    EXP DSTZ
    EXP DST_ST
    EXP DT_CCUR
    EXP AL_SLOTS
    EXP AL_FIRE
    EXP NAP_ON
    EXP NAP_REM
    EXP NAP_S
    EXP NAP_STEP
    EXP NAP_TON
    EXP NAP_TIDX
    .global sra_check_min, persSave, almRec, napTab, napAtStr
    .global ae_puts, pnum, pdec, beep_ok, hb_redraw, ph2, hold_mul, sinT, cosT, now2k, ne_put, steps_now
    .global dt_apply_tz, dt_fmt_utc, st_power, clk_hm, li_alt, li_pres, li_temp, li_steps, lr_hold_end
    .global dtEuStr, dtAsStr, dtAfStr, dtOcStr, dtCustStr, dtUtcStr, dtManStr, offStr, dtLocStr, nAmStr, sAmStr, homeCStr
    .global cityStr, tideStr, notSetStr, regionStr, to2029Str, gFriStr, eMonStr, cgGoStr, cgHereStr, spMStr, spYdStr, spKmStr, spMiStr
    .global tdEdView, cgPat, persK, tzRec, brgSel, brgCh, brgKeysRef, brgCont
    .global persX, dzRec, defTzView, lrowOrd, byCityStr, rowNames, dayNames, onStr, lrow_fix
    .global hk_sun_loc, hk_sun_dst, hk_str

    .text
    .align  2
    .thumb_func
beep_ok:
    push    {lr}
    bl      lr_beep
    pop     {pc}

@ ---- the sunrise calculation takes our location; the stock one stays the custom one ----

    .thumb_func
hk_sun_loc:                      @ replaces 'ldr r5,=location; movs r0,#2'
    ldr     r5, =LOC_SUN
    movs    r0, #2
    bx      lr

    .thumb_func
hk_sun_dst:                      @ replaces 'ldr r1,=location; ldrb r1,[r1,#7]'
    ldr     r1, =LOC_SUN
    ldrb    r1, [r1, #7]
    bx      lr

    .thumb_func
    .global hk_sun_hm
hk_sun_hm:                       @ replaces bl SUN_HM (r0 = minute of the day or -1, r1 = {h, m}, r2 = date): with the clock of another
    push    {r1, r2, lr}         @ zone it may be before or after the day
    adds    r1, r0, #1
    beq     1f
    bl      dt_mod
1:  pop     {r1, r2, r3}
    mov     lr, r3
    ldr     r3, =SUN_HM+1
    bx      r3

@ ---- texts: every factory string on its way to the screen ----

    .thumb_func
hk_str:                          @ r0 = string number -> r0 = text
    push    {lr}
    ldr     r3, =GET_STR+1
    blx     r3
    bl      cz_map
    pop     {pc}

@ ---- picker ----

    .thumb_func
pk_enter0:
    movs    r0, #0
    b       1f
    .thumb_func
pk_enter1:
    movs    r0, #1
    b       1f
    .thumb_func
pk_enter3:
    movs    r0, #3
    b       1f
    .thumb_func
pk_enter2:
    movs    r0, #2
1:  push    {lr}
    bl      k_pk_enter
    movs    r0, #FIELD
    bl      blinkStart
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
pk_up:                           @ the one before, as in the menus
    push    {lr}
    movs    r0, #0
    mvns    r0, r0
    b       1f
    .thumb_func
pk_down:
    push    {lr}
    movs    r0, #1
1:  bl      k_pk_step
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
go_up:
    movs    r0, #1
    b       1f
    .thumb_func
go_down:
    movs    r0, #0
    mvns    r0, r0
1:  ldr     r3, =k_go_step
    bx      r3

    .thumb_func
rw_up:
    movs    r0, #0
    mvns    r0, r0
    b       1f
    .thumb_func
rw_down:
    movs    r0, #1
1:  ldr     r3, =k_rw_step
    bx      r3

    .thumb_func
na_up:
    movs    r0, #1
    b       1f
    .thumb_func
na_down:
    movs    r0, #0
1:  ldr     r3, =k_na_step
    bx      r3
    .thumb_func
na_top:
    movs    r0, #0
    b       1f
    .thumb_func
na_mid:
    movs    r0, #1
    b       1f
    .thumb_func
na_bot:
    movs    r0, #2
1:  ldr     r3, =k_na_r
    bx      r3
    .thumb_func
na_exit:
    movs    r0, #1
    bx      lr

    .thumb_func
    .global sync_hook
sync_hook:                       @ replaces bl TIME_SYNC (UTC seconds, zone in minutes, summer time, name) of the Bluetooth command
    push    {r0, r1, r2, r4, r5, lr}
    bl      TIME_SYNC
    pop     {r0, r1, r2}
    bl      k_sync
    pop     {r4, r5, pc}

@ ---- option screens ----

    .thumb_func
ge_enter_k0:
    movs    r0, #GE_K
    b       1f
    .thumb_func
ge_enter_k1:
    movs    r0, #GE_K+1
    b       1f
    .thumb_func
ge_enter_k2:
    movs    r0, #GE_K+2
    b       1f
    .thumb_func
ge_enter_k3:
    movs    r0, #GE_K+3
    b       1f
    .thumb_func
ge_enter_k4:
    movs    r0, #GE_K+4
    b       1f
    .thumb_func
ge_enter_k5:
    movs    r0, #GE_K+5
    b       1f
    .thumb_func
ge_enter_k6:
    movs    r0, #GE_K+6
1:  ldr     r3, =ge_enter+1
    bx      r3

    .thumb_func
k_ge_tick:                       @ 1 s: screens with texts that take turns
    push    {r4, r5, lr}
    ldr     r4, =kSecViews
1:  ldr     r0, [r4]
    cmp     r0, #0
    beq     9f
    bl      top_is
    cmp     r0, #0
    beq     2f
    movs    r0, #FLD_MINUTE
    bl      notify
2:  adds    r4, r4, #4
    b       1b
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

kSecViews:  .word pkHView, pkDView, pkZView, dclView, lsuView, lmoView, lsiView, 0

    HVIEW pkHView, nmPkView, pkPanel, pk_enter0, nap_exit, k_pk_next, pk_up, pk_down, k_pk_back, 0x1e07
    HVIEW pkDView, nmPkView, pkPanel, pk_enter1, nap_exit, k_pk_next, pk_up, pk_down, k_pk_back, 0x1e07
    HVIEW pkZView, nmPkView, pkPanel, pk_enter3, nap_exit, k_pk_next, pk_up, pk_down, k_pk_back, 0x1e07
    HVIEW pkTView, nmPkView, pkPanel, pk_enter2, nap_exit, k_pk_next, pk_up, pk_down, k_pk_back, 0x1e07
pkPanel:    .word 2, nmPkView, pkList, 3
pkList:     .word pkTopP, pkMidP, pkBotP
    TXTP pkTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, k_pk_top
    TXTP pkMidP, FIELD, nxStyMid, T_FN, k_pk_mid
    TXTP pkBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, k_pk_bot

    HVIEW rwView, nmRwView, rwPanel, k_rw_enter, k_rw_exit, k_rw_ok, rw_up, rw_down, cal_back, 0x1e07
rwPanel:    .word 2, nmRwView, rwList, 3
rwList:     .word rwTopP, rwMidP, rwBotP
    TXTP rwTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, k_rw_top
    TXTP rwMidP, FIELD, nxStyMid, T_FN, k_rw_mid
    TXTP rwBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, k_rw_bot
    HVIEW naView, nmNaView, naPanel, k_na_enter, na_exit, k_na_enter, na_up, na_down, cal_back, 7
naPanel:    .word 2, nmNaView, naList, 3
naList:     .word naTopP, naMidP, naBotP
    TXTP naTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, na_top
    TXTP naMidP, FIELD, nxStyMid, T_FN, na_mid
    TXTP naBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, na_bot

    HVIEW neGoView, nmNeView, nePanel, k_go_enter, nap_exit, k_go_ok, go_up, go_down, cal_back, 0x1e07

    TXTP kBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, k_ge_bot
    GE_VIEW lsu, ge_enter_k0, STR_LSUN
lsuPanel:   .word 2, nmlsuView, lsuList, 3
lsuList:    .word lsuTitle, geWord, kBotP
    GE_VIEW lmo, ge_enter_k1, STR_LMOON
lmoPanel:   .word 2, nmlmoView, lmoList, 3
lmoList:    .word lmoTitle, geWord, kBotP
    GE_VIEW lsi, ge_enter_k2, STR_SIDER
lsiPanel:   .word 2, nmlsiView, lsiList, 3
lsiList:    .word lsiTitle, geWord, kBotP
    GE_VIEW ndy, ge_enter_k3, STR_NAMED
ndyPanel:   .word 2, nmndyView, ndyList, 3
ndyList:    .word ndyTitle, geWord, kBotP
    GE_VIEW lng, ge_enter_k4, LANG_STR
lngPanel:   .word 2, nmlngView, lngList, 2
lngList:    .word lngTitle, geWord
    GE_VIEW dcl, ge_enter_k5, DECL_STR
dclPanel:   .word 2, nmdclView, dclList, 3
dclList:    .word dclTitle, geWord, kBotP

    GE_VIEW cyc, ge_enter_k6, STR_CYCSP
cycPanel:   .word 2, nmcycView, cycList, 3
cycList:    .word cycTitle, geNum, geUnit

    FOLDER loc, (K_CUR-J_CUR)/2, STR_LOCAT, appLocationMenuView
    .word HND_OPEN, STR_CITY, pkHView
    .word HND_OPEN, STR_TIME, pkZView
    .word HND_OPEN, STR_COORD, SUNL_VIEW
    .word HND_OPEN, STR_LSUN, lsuView
    .word HND_OPEN, STR_LMOON, lmoView
    .word HND_OPEN, STR_SIDER, lsiView
locEnd:

persK:      .word 13, KR, persKD, EE_K
persKD:     .hword 0xFFFF, 0xFFFC, 0xFFFF
            .byte 0, 0, 0, 0, 0, 0, 0
    .align  2
persX:      .word 7, K_MASK, persXD, EE_X
persXD:     .word 0
            .hword 0xFFFF
            .byte 2
    .align  2
cycTab:     .hword 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
rowNames:   .word liSecStr, liDualStr, liSunrStr, liStepsStr, lMoonStr, STR_COUNTDOWN, STR_STOPW, batteryStr, emptyStr, zuluStr
            .word liTempStr, trendStr, liAlmStr, prStr, liAltStr, lrLgStr, varLineStr, liDateStr, daysUStr, nameIStr
rowNamesEnd:
    .if LROW_N - 20
    .error "LROW_N of corium_k.c (build_corium.py)"
    .endif
    .if (rowNamesEnd - rowNames) / 4 - LROW_N
    .error "rowNames does not list every bottom-row view"
    .endif
lsWords:    .word cityStr, dtCustStr
dcWords:    .word dtManStr, dataStr
laWords:    .word englStr, cestStr

@ ---- COMP with a locked azimuth: own children of the stock view ----
brgCh:      .space 108                  @ the 9 stock children, copied and changed by build_corium.py
            .word HND_PANEL, 0, brgArr
brgKeysRef: .word brgKeys, 7
brgKeys:
    .word tl_up_press,   0x40
    .word k_brg_up,      0x41
    .word k_brg_restart, 0x44
    .word k_brg_down,    0x49
brgKeysS:   .space 24                   @ BACK, hold BACK, NEXT as they are
brgCont:    .word 2, nmBrg, brgL, 4
brgL:       .space 12                   @ current heading, its unit, cardinal point
            .word brgSel
brgSel:     .word 3, nmBrg, brgSelL, 6, K_SEL, K_BGO
brgSelL:    .word brgLock, 0, brgTxt, 1, brgTxt, 2, brgTxt, 3, brgTxt, 4, brgTxt, 5
brgLock:    .word 2, nmBrg, brgLockL, 3
brgLockL:   .space 12                   @ the locked heading, its unit, cardinal point
    TXTP brgTxt, FIELD, STY_TPL_BOTTOM, T_FN, k_brg_r
brgArr:     .word 3, nmBrg, brgArL, 2, KR+68, K_BGO     @ hold UP restarts what these two show
brgArL:     .word PNL_ARROW_U, 0, PNL_ARROW_U, 1

nmPkView:   .asciz "appLocationPickerView"
nmlsuView:  .asciz "appSunSourceView"
nmlmoView:  .asciz "appMoonSourceView"
nmlsiView:  .asciz "appSiderealSourceView"
nmndyView:  .asciz "appNameDaysView"
nmlngView:  .asciz "appCoriumLanguageView"
nmdclView:  .asciz "appDeclinationSourceView"
nmRwView:   .asciz "appBottomRowsView"
nmNaView:   .asciz "appNameDayView"
nmcycView:  .asciz "appCycleSpeedView"
cycSpStr:   .asciz "Cycle speed"
botRowStr:  .asciz "Bottom rows"
byCityStr:  .asciz "By city"
locatStr:   .asciz "Location"
cityStr:    .asciz "City"
coordStr:   .asciz "Coordinat."
nameDStr:   .asciz "Name days"
nameIStr:   .asciz "Name day"
nAmStr:     .asciz "N. America"
sAmStr:     .asciz "S. America"
homeCStr:   .asciz "Home city"
regionStr:  .asciz "Region"
dataStr:    .asciz "Database"
to2029Str:  .asciz "to 2029"
englStr:    .asciz "English"
    .include "gen/czstr.inc"
    .align  2

@ ---- the same text under another name ----
    .equ slpStr, sleepStr
    .equ nmAeSel, nmOffTitle
    .equ nmAeBox, nmOffTitle
    .equ nmAeTitle, nmOffTitle
    .equ nmAeValue, nmOffTitle
    .equ nmAeMode, nmOffTitle
    .equ nmAeDays, nmOffTitle
    .equ nmGeSel, nmOffTitle
    .equ nmZuPanel, nmOffTitle
    .equ nmAbSel, nmOffTitle
    .equ nmGeValue, nmOffTitle
    .equ nmSrPanel, nmOffTitle
    .equ nmSrSel, nmOffTitle
    .equ nmSrTitle, nmOffTitle
    .equ nmSrValue, nmOffTitle
    .equ nmLdPanel, nmOffTitle
    .equ nmLdTitle, nmOffTitle
    .equ nmLdValue, nmOffTitle
    .equ nmCtPanel, nmOffTitle
    .equ nmCtTitle, nmOffTitle
    .equ nmCtValue, nmOffTitle
    .equ nmBrPanel, nmOffTitle
    .equ nmBrTitle, nmOffTitle
    .equ nmBrValue, nmOffTitle
    .equ nmBattPanel, nmOffTitle
    .equ nmPanel, nmOffTitle
    .equ nmTitle, nmOffTitle
    .equ nmValue, nmOffTitle
    .equ nmUnit, nmOffTitle
    .equ nmMfSel, nmOffTitle
    .equ nmSdTimer, nmOffTitle
    .equ nmAaSel, nmOffTitle
    .equ nmSwLower, nmOffTitle
    .equ nmSwSel, nmOffTitle
    .equ nmTdGraph, nmOffTitle
    .equ nmBgMid, nmOffTitle
    .equ nmAlmSel, nmOffTitle
    .equ nmAlmBell, nmOffTitle
    .equ nmSpc, nmOffTitle
    .equ nmLrIcon, nmOffTitle
    .equ nmDvTime, nmOffTitle
    .equ nmDvMax, nmOffTitle
    .equ nmBrg, nmOffTitle
    .equ cdRepeatStr, repeatStr
    .equ srOpt1, offStr
    .equ almOffStr, offStr
    .equ atW0, srOpt0
    .equ alwaysStr, srOpt2
    .equ hbAlwaysStr, srOpt2
    .equ pinSaveStr, saveStr
    .equ battFStr, batteryStr
    .equ sraMinStr, napMinStr
    .equ riMStr, napMinStr
    .equ dtCustStr, hbCustomStr
    .equ riHStr, hbHStr
    .equ changedStr, bcChStr
    .equ memNoStr, bcNoStr
    .equ spMStr, altMStr
    .equ liDualStr, dtLocStr
    .equ utcPfxStr, dtUtcStr
    .equ nmLrRow, nmLogF
    .equ lrLgStr, logRecStr
    .equ dvMaxStr, lbMaxdStr
    .equ liRiseStr, suRiseStr
afStr:      .asciz "Alarm"
    .align  2
    .equ lSunStr, liSunrStr
    .equ lMoonStr, moonStrT
