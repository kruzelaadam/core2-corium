@ Corium 1.6.x additions (included from corium.s):
@   - Tones > Volume (1..10 hardware T16B PWM duty cycle for all sounds)
@   - OPSEC Bluetooth Confirm (Yes / No) before Sync, Update, and DOWN+BACK shortcut
@   - Global Button Lock (hold Lock anywhere with ring animation; Auto-lock TIME-only)
@   - Tools > Alarm > Sunrise al (sunrise time +/- 15/30/45/60 min)
@   - Dual-Time by Continent / City + Custom + Default TZ
@   - Apps > Tally counter, Boiling point, Spirit level, Morse coder/decoder

    .equ VOL,          FREE_RAM+561   @ u8 Tones > Volume: 0..9 = 1..10 (default 9 = 10 = stock 50% duty)
    .equ VOL_ED,       FREE_RAM+562   @ u8 Volume editor temp
    .equ BT_TGT,       FREE_RAM+563   @ u8 Bluetooth confirm target: 0 = VIEW_OTA, 1 = VIEW_SYNC
    .equ TALLY,        FREE_RAM+564   @ s32 Apps > Tally counter (RAM only, 0 after a restart)
    .equ SRA_ON,       FREE_RAM+568   @ u8 Sunrise al: 0 Off, 1 On            } saved together (EE_SRA)
    .equ SRA_OFF,      FREE_RAM+569   @ u8 Sunrise al: offset idx 0..8 (-60..+60 by 15m, 4 = 0) }
    .equ SRA_STEP,     FREE_RAM+570   @ u8 Sunrise al editor step: 0 On/Off, 1 offset
    .equ SRA_TON,      FREE_RAM+571   @ u8 Sunrise al editor temp On/Off
    .equ SRA_TOFF,     FREE_RAM+572   @ u8 Sunrise al editor temp offset idx
    .equ SRA_RANG,     FREE_RAM+573   @ u8 Sunrise al last-rang day (0xFF = none)
    .equ DEF_TZ,       FREE_RAM+574   @ s8 Default/Home TZ in 15-min units (default +4 = UTC+1) } saved (EE_TZ)
    .equ DT_CITY,      FREE_RAM+575   @ u8 Dual-Time city idx (0xFF = Custom, 0xFE none yet)    }
    .equ DT_CONT,      FREE_RAM+576   @ u8 Dual-Time continent idx
    .equ DT_CCUR,      FREE_RAM+577   @ u8 Dual-Time city cursor
    .equ DT_PICK,      FREE_RAM+578   @ u8 0 = Dual-Time pick, 1 = Default TZ pick
    .equ LV_ON,        FREE_RAM+579   @ u8 Spirit level / Morse soft timer active
    .equ LV_NODE,      FREE_RAM+580   @ u32[4] soft timer node of the Morse dash timer
    .equ LV_X,         FREE_RAM+596   @ s16 Spirit level pitch / X degrees (-90..+90)
    .equ LV_Y,         FREE_RAM+598   @ s16 Spirit level roll / Y degrees (-90..+90)
    .equ LV_UX,        FREE_RAM+636   @ s8 Level Z: "up" direction in the dial plane, x (3 o'clock) * 127
    .equ LV_UY,        FREE_RAM+637   @ s8 the same, y (12 o'clock) * 127
    .equ LV_PER,       3              @ Level sampling period, x 100 ms
    .equ LV_XC,        25             @ Level Z: centre column / row, half length, visible rows +-7
    .equ LV_YC,        16
    .equ MR_MODE,      FREE_RAM+600   @ u8 Morse: 0 Encode, 1 Decode
    .equ MR_IDX,       FREE_RAM+601   @ u8 Morse Encode char index 0..35 (A-Z, 0-9)
    .equ MR_LEN,       FREE_RAM+602   @ u8 Morse Decode symbol count 0..5
    .equ MR_BITS,      FREE_RAM+603   @ u8 Morse Decode bits (LSB-first: 0=dot, 1=dash)
    .equ MR_TICKS,     FREE_RAM+604   @ u8 Morse Decode dash timer running
    .equ MR_DOWN,      FREE_RAM+605   @ u8 Morse Decode UP held flag
    .equ GL_HOLD,      FREE_RAM+606   @ u8 hold circle of ours running: VIEW_SP + 1, else 0
    .equ GL_LEN,       FREE_RAM+607   @ u8 its positions drawn (= GL_HOLD + 1)
    .equ LKI_ON,       FREE_RAM+612   @ u8 padlock drawn by us
    .equ AX_IDX,       FREE_RAM+613   @ u8 General > Auto exit index into axTab (0 Off, 10 / 30 / 60 s)
    .equ DT_OFF,       FREE_RAM+632   @ u16 Dual time Custom: minutes ahead of the main clock (0..1439; saved, 0xFFFF never)
    .equ CS_WAS,       FREE_RAM+634   @ u8 compass was being calibrated a second ago
    .equ AX_REQ,       FREE_RAM+614   @ u8 automatic return of the view on top as the firmware asked for it, s (0 none)

    .equ RING_FROM,    30             @ every long-press circle starts here: right middle (3 o'clock; 120 positions, 0 = top)

    .thumb_func
    .global boot_d
boot_d:                          @ called from boot_c: zero 1.6.x RAM + load settings
    push    {r4, lr}
    @ Zero FREE_RAM+561 .. FREE_RAM+671 so no uninitialized RAM garbage ever causes OOB reads
    ldr     r3, =VOL
    movs    r0, #0
    movs    r1, #111
0:  strb    r0, [r3]
    adds    r3, r3, #1
    subs    r1, r1, #1
    bne     0b
    ldr     r0, =volRec
    bl      persLoad
    ldr     r3, =VOL
    ldrb    r0, [r3]
    cmp     r0, #9
    bls     1f
    movs    r0, #9
    strb    r0, [r3]
1:  movs    r0, #0
    ldr     r3, =BT_TGT
    strb    r0, [r3]
    ldr     r3, =GL_HOLD
    strb    r0, [r3]
    ldr     r3, =LV_ON
    strb    r0, [r3]
    ldr     r0, =sraRec
    bl      persLoad
    ldr     r3, =SRA_ON
    ldrb    r0, [r3]
    cmp     r0, #1
    bls     2f
    movs    r0, #0
    strb    r0, [r3]
2:  ldr     r3, =SRA_OFF
    ldrb    r0, [r3]
    cmp     r0, #8
    bls     3f
    movs    r0, #4
    strb    r0, [r3]
3:  ldr     r0, =tzRec
    bl      persLoad
    ldr     r3, =DEF_TZ
    ldrb    r0, [r3]
    sxtb    r0, r0
    movs    r1, #48
    rsbs    r1, r1, #0
    cmp     r0, r1
    blt     4f
    cmp     r0, #56
    ble     5f
4:  movs    r0, #4               @ default UTC+1 (4 x 15 min)
    strb    r0, [r3]
5:  ldr     r0, =dtoRec
    bl      persLoad
    ldr     r3, =TALLY
    movs    r0, #0
    str     r0, [r3]
    movs    r0, #0xff
    ldr     r3, =BATT_IC_POS
    strb    r0, [r3]
    ldr     r0, =axRec
    bl      persLoad
    ldr     r3, =AX_IDX
    ldrb    r0, [r3]
    cmp     r0, #3
    bls     7f
    movs    r0, #2               @ 30 s
    strb    r0, [r3]
7:  bl      boot_e
    pop     {r4, pc}

@ ================= Tones > Volume (1..10, T16B PWM duty cycle) =================

    .thumb_func
    .global bz_duty_hook, bz_set_hook
bz_duty_hook:                    @ replaces 'bl UDIV' ((period-1)/2) at BL_BZ_DUTY: r0 = period - 1
    push    {r4, lr}
    ldr     r3, =VOL
    ldrb    r1, [r3]
    cmp     r1, #9
    bls     1f
    movs    r1, #9
1:  ldr     r2, =volTab
    ldrb    r2, [r2, r1]         @ duty % (2..50)
    muls    r0, r2
    movs    r1, #100
    bl      divmod               @ r0 = (period - 1) * duty% / 100
    cmp     r0, #1
    bhs     2f
    movs    r0, #1               @ never 0 (always audible at level 1)
2:  pop     {r4, pc}

    .thumb_func
bz_set_hook:                     @ replaces 'bl BZ_SET' (r0 = period, r1 = period/2) on every buzzer note
    push    {r4, lr}
    mov     r4, r0               @ save period
    bl      bz_duty_hook         @ r0 = scaled duty for VOL (1..10)
    mov     r1, r0               @ r1 = duty
    mov     r0, r4               @ r0 = period
    ldr     r3, =BZ_SET + 1
    blx     r3
    pop     {r4, pc}

    .thumb_func
vol_enter:
    push    {lr}
    ldr     r3, =VOL
    ldrb    r0, [r3]
    ldr     r3, =VOL_ED
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_exit:
    push    {lr}
    movs    r0, #FIELD
    bl      blinkStop
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_up:                          @ wrap 10 -> 1 and play preview beep via SND_PLAY
    push    {lr}
    ldr     r3, =VOL
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #10
    blo     1f
    movs    r0, #0
1:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    ldr     r3, =SND_PLAY + 1
    blx     r3
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_dn:                          @ wrap 1 -> 10 and play preview beep via SND_PLAY
    push    {lr}
    ldr     r3, =VOL
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    movs    r0, #9
    b       2f
1:  subs    r0, r0, #1
2:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    ldr     r3, =SND_PLAY + 1
    blx     r3
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_ok:
    push    {lr}
    ldr     r0, =volRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_back:                        @ cancel: restore original VOL
    push    {lr}
    ldr     r3, =VOL_ED
    ldrb    r0, [r3]
    ldr     r3, =VOL
    strb    r0, [r3]
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_top:
    push    {lr}
    ldr     r3, =VOL_ED
    ldrb    r0, [r3]
    ldr     r3, =VOL
    strb    r0, [r3]
    bl      goTop
    movs    r0, #1
    pop     {pc}

    .thumb_func
vol_r:                           @ T_FN: "1".."10"
    push    {lr}
    ldr     r3, =VOL
    ldrb    r0, [r3]
    adds    r0, r0, #1
    movs    r1, #1
    bl      pnum
    pop     {pc}

@ ================= OPSEC Bluetooth Confirm (Yes / No) =================

    .thumb_func
bt_ota_ent:
    movs    r0, #0
    b       bt_ent_common
    .thumb_func
bt_sync_ent:
    movs    r0, #1
bt_ent_common:
    push    {lr}
    ldr     r3, =BT_TGT
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
bt_yes:                          @ NEXT (Yes): replace with the actual BT view
    push    {lr}
    ldr     r3, =BT_TGT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =VIEW_OTA
    b       2f
1:  ldr     r0, =VIEW_SYNC
2:  ldr     r3, =REPLACE_VIEW + 1
    blx     r3
    movs    r0, #1
    pop     {pc}

    .thumb_func
bt_mid_r:                        @ T_FN: "Update" or "Sync"
    push    {lr}
    ldr     r3, =BT_TGT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =btUpdStr
    b       2f
1:  ldr     r0, =btSyncStr
2:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

@ ---- Volume view & data ----
    .global volView
volView:    .word nmVolView, volChildren, 0x1e07
volChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, volPanel
    .word HND_KEYS,  0, volKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
volKeysRef: .word volKeys, 9
volKeys:
    .word vol_enter, 0x01
    .word vol_exit,  0x04
    .word vol_ok,    0x51
    .word vol_up,    0x40
    .word vol_up,    0x45
    .word vol_dn,    0x48
    .word vol_dn,    0x4d
    .word vol_back,  0x59
    .word vol_top,   0x5c
volPanel:   .word 2, nmVolView, volList, 2
volList:    .word volTitle, volVal
volTitle:   .word 4, nmVolView, STR_VOL, STY_LABEL_TOP
    TXTP volVal, FIELD, STY_TPL_BIG_MID, T_FN, vol_r
volRec:     .word 1, VOL, volDefault, EE_VOL
volDefault: .byte 9              @ default Volume 10 (stock 50% duty)
volTab:     .byte 2, 4, 7, 11, 16, 22, 29, 36, 43, 50
    .align  2

@ ---- Bluetooth OPSEC confirm views ----
    .global btOtaView, btSyncView
btOtaView:  .word nmBtView, btOtaCh, 0x1e07
btOtaCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, btPanel
    .word HND_PANEL, 0, PNL_SNZ_YESNO
    .word HND_KEYS,  0, btOtaKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
btSyncView: .word nmBtView, btSyncCh, 0x1e07
btSyncCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, btPanel
    .word HND_PANEL, 0, PNL_SNZ_YESNO
    .word HND_KEYS,  0, btSyncKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
btOtaKeysRef:  .word btOtaKeys, 5
btOtaKeys:
    .word bt_ota_ent, 0x01
    .word bt_yes,     0x51       @ NEXT = Yes
    .word bt_yes,     0x49       @ DOWN too: "Yes" is printed next to it
    .word cal_back,   0x59       @ BACK = No
    .word cal_top,    0x5c
btSyncKeysRef: .word btSyncKeys, 5
btSyncKeys:
    .word bt_sync_ent, 0x01
    .word bt_yes,      0x51      @ NEXT = Yes
    .word bt_yes,      0x49      @ DOWN too
    .word cal_back,    0x59      @ BACK = No
    .word cal_top,     0x5c
btPanel:    .word 2, nmBtView, btList, 2
btList:     .word btTitle, btMid
btTitle:    .word 4, nmBtView, STR_BTQ, STY_LABEL_TOP
    TXTP btMid, FIELD, STY_TPL_MID, T_FN, bt_mid_r

    .global volStr, btQStr, srAlStr
volStr:     .asciz "Volume"
btQStr:     .asciz "Bluetooth?"
srAlStr:    .asciz "Sunrise al."
btUpdStr:   .asciz "Update"
btSyncStr:  .asciz "Sync"
nmVolView:  .asciz "appVolumeSettingView"
nmBtView:   .asciz "appBtConfirmView"
nmSraView:  .asciz "appSunriseAlarmView"
    .align  2

@ ================= Global Button Lock (everywhere, hold Lock with bezel ring) =================

    .thumb_func
gl_on_time:                      @ -> r0 = 1 if on main watch face (TIME, VIEW_SP == 0)
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    ldr     r3, =modeIndex
    ldrb    r1, [r3]
    orrs    r0, r1
    bne     1f
    movs    r0, #1
    bx      lr
1:  movs    r0, #0
    bx      lr

@ ---- General > Auto exit: the stock 30 s of inactivity before a screen returns to the watch face ----

    .thumb_func
    .global auto_exit_hook
auto_exit_hook:                  @ replaces bl VIEW_TMO (r0 = seconds, 0 none) at its 4 callers
    push    {r4, lr}
    ldr     r3, =AX_REQ
    strb    r0, [r3]
    cmp     r0, #30
    bne     9f                   @ none, or a time of its own (warnings, reminders)
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    lsls    r1, r1, #2
    ldr     r3, =VIEW_STACK
    ldr     r1, [r3, r1]
    ldr     r3, =axExcl
1:  ldr     r2, [r3]
    cmp     r2, #0
    beq     2f
    cmp     r2, r1
    beq     9f                   @ alarm questions, Bluetooth, flashlight: always 30 s
    adds    r3, r3, #4
    b       1b
2:  ldr     r3, =AX_IDX
    ldrb    r1, [r3]
    cmp     r1, #3
    bhi     9f                   @ before the settings are loaded
    lsls    r1, r1, #1
    ldr     r3, =axTab
    ldrh    r0, [r3, r1]
9:  ldr     r3, =VIEW_TMO + 1
    blx     r3
    pop     {r4, pc}

    .thumb_func
gl_allowed:                      @ -> r0 = 1: this screen may lock the buttons (it stays on), or they are locked now
    ldr     r3, =KEYLOCK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f                   @ unlocking works everywhere
    ldr     r3, =FL_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f                   @ Flashlight closes by itself after 5 minutes
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f                   @ the mode screens stay
    ldr     r3, =AX_REQ          @ returns to the watch face by itself (whatever Auto exit says): no lock here
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
2:  movs    r0, #0
    bx      lr
1:  movs    r0, #1
    bx      lr

    .thumb_func
gl_start:                        @ start the hold circle for the view on top (GL_HOLD = VIEW_SP + 1)
    push    {lr}
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    adds    r0, r0, #1
    ldr     r3, =GL_HOLD
    strb    r0, [r3]
    movs    r0, #0
    strb    r0, [r3, #1]         @ GL_LEN: nothing drawn yet
    ldr     r3, =CPROG
    strb    r0, [r3]
    bl      crownStart
    pop     {pc}

    .thumb_func
gl_press:                        @ appRootView 0x60 (Light down): start bezel lock spinner outside TIME
    push    {r4, lr}
    bl      gl_on_time
    cmp     r0, #0
    bne     9f                   @ TIME uses lockKeys + PNL_RING_IND
    bl      gl_allowed
    cmp     r0, #0
    beq     9f
    ldr     r2, =DOWN_HOLD
    ldrb    r3, [r2]
    cmp     r3, #0
    bne     9f
    bl      held_mask
    cmp     r0, #HOLD_LIGHT
    bne     9f
    ldr     r2, =DOWN_HOLD
    movs    r3, #6
    strb    r3, [r2]
    bl      gl_start
9:  movs    r0, #0
    pop     {r4, pc}

@ Our circle is drawn by XOR and taken back by XOR over exactly the positions drawn (GL_LEN), so nothing
@ else on the bezel is lost and nothing stays lit. While it runs, field 0x77 reads 0 (ring_val): the stock
@ circle panel, present on some mode screens only, stays out of it.
    .thumb_func
gl_clear_ring:                   @ stop global lock spinner & take the bezel circle back
    push    {r4, r5, lr}
    ldr     r4, =GL_HOLD
    ldrb    r5, [r4]
    cmp     r5, #0
    beq     9f
    ldr     r2, =DOWN_HOLD
    ldrb    r0, [r2]
    cmp     r0, #6
    bne     1f
    movs    r0, #0
    strb    r0, [r2]
1:  bl      crownStop
    ldr     r2, =CPROG
    movs    r0, #0
    strb    r0, [r2]             @ the stock circle must not pick our progress up
    strb    r0, [r4]
    ldrb    r2, [r4, #1]
    strb    r0, [r4, #1]
    cmp     r2, #0
    beq     9f
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, r5
    bne     9f                   @ another view by now: its screen was drawn afresh
    ldr     r3, =glRingGeom
    ldr     r0, [r3]
    movs    r1, #RING_FROM
    movs    r3, #2               @ xor
    bl      RING_ARC
9:  pop     {r4, r5, pc}

    .thumb_func
gl_stop:                         @ appRootView 0x61 (Light short release): stop spinner, let light toggle run
    push    {r4, lr}
    bl      gl_clear_ring
    movs    r0, #0               @ do not consume 0x61 so child 0 toggles backlight
    pop     {r4, pc}

    .thumb_func
gl_toggle:                       @ appRootView 0x64 (Light long hold): toggle KEYLOCK outside TIME (TIME already toggles via lockKeys)
    push    {r4, lr}
    bl      gl_on_time
    cmp     r0, #0
    bne     9f
    bl      gl_clear_ring
    bl      gl_allowed
    cmp     r0, #0
    beq     9f
    ldr     r3, =LOCK_TOGGLE + 1
    blx     r3
    bl      lk_icon_tick
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global gl_spin_draw
gl_spin_draw:                    @ called from spin_tick_ntf: grow the bezel circle up to CPROG
    push    {r4, r5, lr}
    ldr     r4, =GL_HOLD
    ldrb    r0, [r4]
    cmp     r0, #0
    beq     9f
    ldr     r2, =VIEW_SP
    ldrb    r1, [r2]
    adds    r1, r1, #1
    cmp     r0, r1
    bne     9f
    ldr     r2, =CPROG
    ldrb    r5, [r2]
    bl      hold_show            @ same ~200 ms delay so short press never flashes ring
    cmp     r5, r1
    blo     9f
    cmp     r5, #120
    bls     1f
    movs    r5, #120
1:  ldrb    r1, [r4, #1]         @ from here
    subs    r2, r5, r1
    bls     9f
    strb    r5, [r4, #1]
    ldr     r3, =glRingGeom
    ldr     r0, [r3]
    adds    r1, r1, #RING_FROM
    movs    r3, #2               @ xor
    bl      RING_ARC
9:  pop     {r4, r5, pc}

    .thumb_func
    .global ring_val
ring_val:                        @ getter of field 0x77 (stock: ldrb r0,[r0]): 0 while our own circle runs
    ldrb    r0, [r0]
    ldr     r1, =GL_HOLD
    ldrb    r1, [r1]
    cmp     r1, #0
    beq     1f
    movs    r0, #0
1:  bx      lr

    .thumb_func
    .global lk_icon_tick
lk_icon_tick:                    @ padlock where the stock screen has none: BARO, DIVE, every menu and app
    push    {r4, r5, lr}
    ldr     r4, =LKI_ON
    ldr     r3, =KEYLOCK
    ldrb    r5, [r3]
    cmp     r5, #0
    beq     2f
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =modeIndex
    ldrb    r0, [r3]             @ 1 ALTI or DIVE, 2 BARO, 4 (setting it where the stock panel did too is harmless)
    cmp     r0, #1
    beq     1f
    cmp     r0, #2
    beq     1f
    cmp     r0, #4
    bne     2f
1:  movs    r3, #1
    strb    r3, [r4]
    movs    r3, #0               @ set
    b       3f
2:  ldrb    r0, [r4]
    movs    r3, #0
    strb    r3, [r4]
    cmp     r0, #0
    beq     9f
    cmp     r5, #0
    bne     9f                   @ still locked: the stock panel of this screen owns the icon
    movs    r3, #1               @ clear
3:  ldr     r0, =lkIcon
    movs    r1, #0
    movs    r2, #1
    bl      RING_ARC
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

    .global rootChildren, glRingGeom
    .global axRec
axRec:      .word 1, AX_IDX, axDefault, EE_AEXIT
axDefault:  .byte 2, 0, 0, 0
axExcl:     .word offView, aaAlView, cdRpView, btOtaView, btSyncView
    .incbin "gen/ax_excl.bin"    @ stock screens with a job of their own at the timeout, 0 ends the list
lkIcon:     .word 1, lkIconPt        @ padlock segment
lkIconPt:   .byte 31, 1, 0, 0
glRingGeom: .word 0              @ filled by build_corium.py from PNL_RING_IND geometry
rootChildren:
    .space  48                   @ stock 4 children of appRootView copied by build_corium.py
    .word   HND_KEYS, 0, rootLockKeysRef
rootLockKeysRef: .word rootLockKeys, 3
rootLockKeys:
    .word   gl_press,  0x60
    .word   gl_stop,   0x61
    .word   gl_toggle, 0x64

@ ================= Tools > Alarm > Sunrise al (sunrise +/- 15, 30, 45, 60 min) =================

    .thumb_func
    .global sra_target_min
sra_target_min:                  @ -> r0 = target minute of day (0..1439) for Sunrise al (using SRA_OFF)
    ldr     r3, =SRA_OFF
    ldrb    r0, [r3]
sra_target_for:                  @ r0 = offset index 0..8 -> r0 = minute of day 0..1439
    cmp     r0, #8
    bls     1f
    movs    r0, #4
1:  ldr     r2, =sraOffTab
    ldrsb   r2, [r2, r0]         @ signed offset in minutes (-60..+60)
    ldr     r3, =SR_HM
    ldrb    r0, [r3]             @ sunrise hour
    cmp     r0, #23
    bls     4f
    ldr     r0, =0x7fff          @ no sunrise (polar day / night, no location): never rings
    bx      lr
4:
    movs    r1, #60
    muls    r0, r1
    ldrb    r1, [r3, #1]         @ sunrise minute
    adds    r0, r0, r1
    adds    r0, r0, r2
    ldr     r1, =1440
    cmp     r0, #0
    bge     2f
    adds    r0, r0, r1
2:  cmp     r0, r1
    blt     3f
    subs    r0, r0, r1
3:  bx      lr

    .thumb_func
    .global sra_check_min
sra_check_min:                   @ r6 = hour, r7 = min -> r0 = 1 if Sunrise al should ring now
    push    {r4, lr}
    ldr     r3, =SRA_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    movs    r0, #0               @ first minute after a start, new date, midnight: today's sunrise
    bl      SUN_CALC
    bl      sra_target_min
    mov     r1, r6
    movs    r2, #60
    muls    r1, r2
    adds    r1, r1, r7
    cmp     r0, r1
    bne     9f
    movs    r0, #1
    pop     {r4, pc}
9:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
sra_enter:
    push    {lr}
    movs    r0, #1               @ today's sunrise now (stock computes it only when its bottom row is shown)
    bl      SUN_CALC
    movs    r0, #0
    ldr     r3, =SRA_STEP
    strb    r0, [r3]
    ldr     r3, =SRA_ON
    ldrb    r0, [r3]
    ldr     r3, =SRA_TON
    strb    r0, [r3]
    ldr     r3, =SRA_OFF
    ldrb    r0, [r3]
    ldr     r3, =SRA_TOFF
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
sra_exit:
    push    {lr}
    movs    r0, #FIELD
    bl      blinkStop
    movs    r0, #1
    pop     {pc}

    .thumb_func
sra_up:
    push    {lr}
    ldr     r3, =SRA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =SRA_TON
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    b       2f
1:  ldr     r3, =SRA_TOFF
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #8
    bls     3f
    movs    r0, #0               @ +60 -> -60
3:  strb    r0, [r3]
2:  movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
sra_dn:
    push    {lr}
    ldr     r3, =SRA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =SRA_TON
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    b       2f
1:  ldr     r3, =SRA_TOFF
    ldrb    r0, [r3]
    subs    r0, r0, #1
    bpl     3f
    movs    r0, #8               @ -60 -> +60
3:  strb    r0, [r3]
2:  movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
sra_ok:
    push    {lr}
    ldr     r3, =SRA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r2, =SRA_TON
    ldrb    r1, [r2]
    cmp     r1, #0
    beq     1f                   @ Off -> save and exit right away
    movs    r0, #1
    strb    r0, [r3]             @ On -> advance to offset step
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}
1:  ldr     r3, =SRA_TON
    ldrb    r0, [r3]
    ldr     r3, =SRA_ON
    strb    r0, [r3]
    ldr     r3, =SRA_TOFF
    ldrb    r0, [r3]
    ldr     r3, =SRA_OFF
    strb    r0, [r3]
    ldr     r0, =sraRec
    bl      persSave
    bl      al_sync
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
sra_mid_r:                       @ T_FN: Step 0 "On"/"Off", Step 1 "-60m".."0m".."+60m"
    push    {r4, lr}
    ldr     r3, =SRA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =SRA_TON
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     11f
    ldr     r0, =offStr
    b       12f
11: ldr     r0, =onStr
12: bl      ae_puts
    pop     {r4, pc}
1:  ldr     r3, =SRA_TOFF
    ldrb    r0, [r3]
    cmp     r0, #8
    bls     2f
    movs    r0, #4
2:  ldr     r2, =sraOffTab
    ldrsb   r4, [r2, r0]
    cmp     r4, #0
    beq     3f
    blt     21f
    movs    r0, #'+'
    bl      putChar
    b       3f
21: movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
3:  mov     r0, r4
    movs    r1, #1
    bl      pnum
    ldr     r0, =sraMinStr
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
sra_bot_r:                       @ T_FN: resulting wake time "06:15" in bottom band
    push    {r4, lr}
    ldr     r3, =SRA_TOFF
    ldrb    r0, [r3]
    bl      sra_target_for
    ldr     r1, =1440
    cmp     r0, r1
    blo     1f
    ldr     r0, =sraNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  movs    r1, #60
    bl      divmod
    bl      clk_hm
    pop     {r4, pc}

    .align  2
    .ltorg

    .global sraView
sraView:    .word nmSraView, sraChildren, 0x1e07
sraChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, sraPanel
    .word HND_KEYS,  0, sraKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
sraKeysRef: .word sraKeys, 9
sraKeys:
    .word sra_enter, 0x01
    .word sra_exit,  0x04
    .word sra_ok,    0x51
    .word sra_up,    0x40
    .word sra_up,    0x45
    .word sra_dn,    0x48
    .word sra_dn,    0x4d
    .word cal_back,  0x59
    .word cal_top,   0x5c
sraPanel:   .word 2, nmSraView, sraList, 3
sraList:    .word sraTitle, sraMid, sraBot
sraTitle:   .word 4, nmSraView, STR_SRAL, STY_LABEL_TOP
    TXTP sraMid, FIELD, STY_TPL_MID, T_FN, sra_mid_r
    TXTP sraBot, FIELD, STY_TPL_BOTTOM, T_FN, sra_bot_r
sraRec:     .word 2, SRA_ON, sraDefault, EE_SRA
sraDefault: .byte 0, 4           @ Off, 0 min offset
sraOffTab:  .byte -60, -45, -30, -15, 0, 15, 30, 45, 60
sraMinStr:  .asciz " min"
sraNoStr:   .asciz "--:--"
    .align  2

@ ================= Time-date > Dual time (Continent -> City / Custom) + Default TZ =================
@ TZ offsets are signed 8-bit in 15-minute units (-48 = UTC-12:00 .. +56 = UTC+14:00; +4 = UTC+1:00).

    .thumb_func
dt_now:                          @ -> r0 = minute of the day of the main clock
    ldr     r3, =TIME
    ldrb    r1, [r3, #4]         @ hour
    movs    r0, #60
    muls    r0, r1
    ldrb    r1, [r3, #5]         @ minute
    adds    r0, r0, r1
    bx      lr

    .thumb_func
dt_mod:                          @ r0 = minutes (s32) -> r0 = 0..1439
    ldr     r1, =1440
1:  cmp     r0, #0
    bge     2f
    adds    r0, r0, r1
    b       1b
2:  cmp     r0, r1
    blt     3f
    subs    r0, r0, r1
    b       2b
3:  bx      lr

    .thumb_func
dt_target:                       @ r0 = city entry* -> r0 = its minute of the day now
    push    {r4, lr}
    bl      dt_delta
    movs    r1, #15
    muls    r0, r1
    mov     r4, r0
    bl      dt_now
    adds    r0, r0, r4
    bl      dt_mod
    pop     {r4, pc}

    .thumb_func
dt_put:                          @ r0 = minute of the day -> Dual time (the stock clock then keeps counting)
    push    {r4, lr}
    movs    r1, #60
    bl      divmod               @ r0 = hour, r1 = min
    ldr     r4, =DT_HM
    strb    r0, [r4]
    strb    r1, [r4, #1]
    mov     r0, r4
    bl      AMPM_SEL
    ldr     r3, =DT_AMPM
    strb    r0, [r3]
    movs    r0, #0x19
    bl      notify
    movs    r0, #0x1a
    bl      notify
    pop     {r4, pc}

    .thumb_func
dt_apply_tz:                     @ r0 = city entry*: Dual time := its time, saved
    push    {lr}
    bl      dt_target
    bl      dt_put
    ldr     r3, =DT_SAVE + 1
    blx     r3
    pop     {pc}

    .thumb_func
dst_region:                      @ r0 = region 0 none, 1 EU, 2 USA, 3 Australia -> r0 = 1 while its summer time is on (home date)
    push    {r4, r7, lr}
    sub     sp, #4
    cmp     r0, #0
    beq     1f
    mov     r7, sp
    movs    r1, #0
    str     r1, [r7]             @ the repeated autumn hour counts as winter
    bl      dst_want_r
1:  add     sp, #4
    pop     {r4, r7, pc}

    .thumb_func
dt_delta:                        @ r0 = city entry* -> r0 = city minus home offset in 15-min units, both with their summer time
    push    {r4, r5, lr}
    movs    r1, #4
    ldrsb   r4, [r0, r1]         @ city standard offset
    ldrb    r5, [r0, #5]         @ city DST region
    ldr     r3, =DEF_TZ
    ldrb    r1, [r3]
    sxtb    r1, r1
    subs    r4, r4, r1
    ldr     r3, =DSTZ            @ DST Off at home: the user keeps standard offsets, compare those only
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    cmp     r0, #3
    bhi     9f
    ldr     r3, =DST_ST
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    subs    r4, r4, #4           @ home clock runs on summer time
1:  mov     r0, r5
    bl      dst_region
    lsls    r0, r0, #2
    adds    r4, r4, r0
9:  mov     r0, r4
    pop     {r4, r5, pc}

    .thumb_func
    .global dt_dst_tick
dt_dst_tick:                     @ 1 s (c_tick). A city follows the main clock (summer time, a restart, a corrected clock);
    push    {r4, r5, r6, lr}     @ Custom counts on its own, its distance from the main clock is saved for the next start
    ldr     r6, =DT_LAST
    ldrb    r5, [r6]             @ 127: first second after a start
    cmp     r5, #127
    beq     1f
    ldr     r3, =TIME
    ldrb    r0, [r3, #6]
    cmp     r0, #30              @ once a minute, away from the minute change
    bne     9f
1:  ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    cmp     r0, #0               @ not while an editor may be open
    bne     9f
    strb    r0, [r6]
    ldr     r3, =DT_CITY
    ldrb    r0, [r3]
    cmp     r0, #DT_CITY_N
    bhs     5f
    lsls    r0, r0, #3
    ldr     r1, =dtCities
    adds    r0, r0, r1
    bl      dt_target
    b       6f
5:  ldr     r4, =DT_OFF          @ Custom
    cmp     r5, #127
    bne     7f
    ldrh    r5, [r4]
    ldr     r0, =1440
    cmp     r5, r0
    bhs     9f                   @ never saved
    bl      dt_now
    adds    r0, r0, r5
    bl      dt_mod
6:  mov     r4, r0
    bl      dt_hm
    cmp     r0, r4
    beq     9f
    mov     r0, r4
    bl      dt_put
    b       9f
7:  bl      dt_now
    mov     r5, r0
    bl      dt_hm
    subs    r0, r0, r5
    bl      dt_mod
    ldrh    r1, [r4]
    cmp     r0, r1
    beq     9f
    strh    r0, [r4]
    ldr     r0, =dtoRec
    bl      persSave
9:  pop     {r4, r5, r6, pc}

    .thumb_func
dt_hm:                           @ -> r0 = Dual time as a minute of the day
    ldr     r3, =DT_HM
    ldrb    r1, [r3]
    movs    r0, #60
    muls    r0, r1
    ldrb    r1, [r3, #1]
    adds    r0, r0, r1
    bx      lr

    .thumb_func
dt_fmt_utc:                      @ r0 = tz (s8, 15-min units): print "UTC+1" / "UTC+5:30" / "UTC-5"
    push    {r4, r5, lr}
    mov     r4, r0
    ldr     r0, =utcPfxStr
    bl      ae_puts
    cmp     r4, #0
    beq     9f
    bgt     1f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
    b       2f
1:  movs    r0, #'+'
    bl      putChar
2:  mov     r0, r4
    lsrs    r0, r0, #2           @ hours = |tz| / 4
    movs    r1, #1
    bl      pnum
    movs    r0, #3
    ands    r4, r0               @ quarter-hours remainder (0..3)
    beq     9f
    movs    r0, #':'
    bl      putChar
    movs    r0, #15
    muls    r0, r4
    movs    r1, #2
    bl      pnum
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ---- Default TZ editor (UTC-12:00 .. UTC+14:00 in 15-min steps, default UTC+1) ----
    .thumb_func
dtz_enter:
    push    {lr}
    ldr     r3, =DEF_TZ
    ldrb    r0, [r3]
    ldr     r3, =DT_CCUR         @ reuse as temp s8
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtz_exit:
    push    {lr}
    movs    r0, #FIELD
    bl      blinkStop
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtz_up:
    push    {lr}
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    sxtb    r0, r0
    adds    r0, r0, #1
    cmp     r0, #56              @ UTC+14:00, then around to UTC-12:00
    ble     1f
    movs    r0, #48
    rsbs    r0, r0, #0
1:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtz_dn:
    push    {lr}
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    sxtb    r0, r0
    movs    r1, #48
    rsbs    r1, r1, #0
    subs    r0, r0, #1
    cmp     r0, r1               @ UTC-12:00, then around to UTC+14:00
    bge     1f
    movs    r0, #56
1:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtz_ok:
    push    {lr}
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    ldr     r3, =DEF_TZ
    strb    r0, [r3]
    ldr     r0, =tzRec
    bl      persSave
    ldr     r3, =DT_CITY         @ if a city was chosen for Dual time, update Dual time for new home TZ
    ldrb    r0, [r3]
    cmp     r0, #DT_CITY_N
    bhs     1f
    lsls    r0, r0, #3           @ 8 bytes per city entry {str*, s8 tz, u8 cont, u16 pad}
    ldr     r2, =dtCities
    adds    r0, r2, r0
    bl      dt_apply_tz
1:  ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtz_mid_r:
    push    {lr}
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    sxtb    r0, r0
    bl      dt_fmt_utc
    pop     {pc}

@ ---- Dual-Time Location browser: Step 0 = Custom + 6 Continents, Step 1 = Cities in continent ----
    .thumb_func
dtl_enter:                       @ opens on the saved choice
    push    {lr}
    movs    r0, #0
    ldr     r3, =DT_PICK         @ step: 0 continent/Custom, 1 city
    strb    r0, [r3]
    bl      dtl_saved
    ldr     r3, =DT_CONT         @ 0 Custom, 1 Europe, 2 Americas, 3 Asia, 4 Africa, 5 Oceania, 6 UTC
    strb    r0, [r3]
    ldr     r3, =DT_CCUR
    strb    r1, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtl_saved:                       @ -> r0 = continent of the saved city (0 Custom, 1 when nothing was chosen yet), r1 = its place there
    push    {r4, r5, lr}
    movs    r4, #0
    ldr     r3, =DT_CITY
    ldrb    r5, [r3]
    movs    r1, #0
    cmp     r5, #0xff
    beq     9f
    movs    r4, #1
    cmp     r5, #DT_CITY_N
    bhs     9f
1:  mov     r0, r4
    bl      dtl_cont_info        @ r0 = start, r1 = count
    adds    r1, r1, r0
    cmp     r5, r1
    blo     2f
    adds    r4, r4, #1
    b       1b                   @ the last span ends at DT_CITY_N
2:  subs    r1, r5, r0
9:  mov     r0, r4
    pop     {r4, r5, pc}

    .thumb_func
dtl_cont_info:                   @ r0 = continent idx 1..6 -> r0 = start city idx, r1 = count
    subs    r0, r0, #1
    lsls    r0, r0, #1
    ldr     r2, =dtContSpan
    ldrb    r1, [r2, r0]         @ start
    adds    r0, r0, #1
    ldrb    r2, [r2, r0]         @ count
    mov     r0, r1
    mov     r1, r2
    bx      lr

    .thumb_func
dtl_up:
    push    {lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     11f
    movs    r0, #6
    b       12f
11: subs    r0, r0, #1
12: strb    r0, [r3]
    b       9f
1:  ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    bl      dtl_cont_info        @ r1 = count
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     21f
    subs    r0, r1, #1
    b       22f
21: subs    r0, r0, #1
22: strb    r0, [r3]
9:  movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtl_dn:
    push    {lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #7
    blo     12f
    movs    r0, #0
12: strb    r0, [r3]
    b       9f
1:  ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    bl      dtl_cont_info        @ r1 = count
    ldr     r3, =DT_CCUR
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, r1
    blo     22f
    movs    r0, #0
22: strb    r0, [r3]
9:  movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtl_ok:
    push    {r4, lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r2, =DT_CONT
    ldrb    r1, [r2]
    cmp     r1, #0
    bne     11f                  @ Custom -> clear city idx, open stock manual HH:MM editor
    movs    r0, #0xff
    ldr     r3, =DT_CITY
    strb    r0, [r3]
    ldr     r0, =tzRec
    bl      persSave
    ldr     r0, =VIEW_DT_SET
    ldr     r3, =REPLACE_VIEW + 1
    blx     r3
    movs    r0, #1
    pop     {r4, pc}
11: movs    r0, #1               @ Continent -> enter city list, on the saved city if it is there
    strb    r0, [r3]
    bl      dtl_saved
    ldr     r3, =DT_CONT
    ldrb    r2, [r3]
    cmp     r0, r2
    beq     12f
    movs    r1, #0
12: ldr     r3, =DT_CCUR
    strb    r1, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {r4, pc}
1:  ldr     r3, =DT_CONT         @ City selected -> apply TZ!
    ldrb    r0, [r3]
    bl      dtl_cont_info        @ r0 = start
    ldr     r3, =DT_CCUR
    ldrb    r1, [r3]
    adds    r4, r0, r1           @ r4 = global city idx
    ldr     r3, =DT_CITY
    strb    r4, [r3]
    ldr     r0, =tzRec
    bl      persSave
    lsls    r0, r4, #3
    ldr     r2, =dtCities
    adds    r0, r2, r0
    bl      dt_apply_tz
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
dtl_back:
    push    {lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #0
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}
1:  bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
dtl_top_r:                       @ top band: "Dual time" in step 0, continent name in step 1
    push    {lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =dtLocStr
    b       2f
1:  ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    cmp     r0, #7
    blo     11f
    movs    r0, #0
11: lsls    r0, r0, #2
    ldr     r2, =dtContNames
    ldr     r0, [r2, r0]
2:  bl      ae_puts
    pop     {pc}

    .thumb_func
dtl_mid_r:                       @ middle band: continent/Custom in step 0, city name in step 1
    push    {lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    cmp     r0, #7
    blo     11f
    movs    r0, #0
11: lsls    r0, r0, #2
    ldr     r2, =dtContNames
    ldr     r0, [r2, r0]
    b       2f
1:  ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    cmp     r0, #1
    blo     12f
    cmp     r0, #6
    bls     13f
12: movs    r0, #1
13: bl      dtl_cont_info
    ldr     r3, =DT_CCUR
    ldrb    r1, [r3]
    adds    r0, r0, r1
    cmp     r0, #DT_CITY_N
    blo     14f
    movs    r0, #0
14: lsls    r0, r0, #3
    ldr     r2, =dtCities
    ldr     r0, [r2, r0]
2:  bl      ae_puts
    pop     {pc}

    .thumb_func
dtl_bot_r:                       @ bottom band: in step 1 show "UTC+9 19:30", in step 0 show "Manual" or count
    push    {r4, r5, lr}
    ldr     r3, =DT_PICK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r0, =dtManStr
    bl      ae_puts
    pop     {r4, r5, pc}
1:  ldr     r3, =DT_CONT
    ldrb    r0, [r3]
    bl      dtl_cont_info
    ldr     r3, =DT_CCUR
    ldrb    r1, [r3]
    adds    r0, r0, r1
    lsls    r0, r0, #3
    ldr     r2, =dtCities
    adds    r2, r2, r0
    mov     r4, r2
    ldrb    r0, [r4, #4]         @ city TZ (15-min units), standard time
    sxtb    r0, r0
    bl      dt_fmt_utc
    movs    r0, #' '
    bl      putChar
    mov     r0, r4
    bl      dt_delta
    movs    r1, #15
    muls    r0, r1
    ldr     r3, =TIME
    ldrb    r1, [r3, #4]
    movs    r2, #60
    muls    r1, r2
    ldrb    r2, [r3, #5]
    adds    r1, r1, r2
    adds    r0, r0, r1
    ldr     r1, =1440
2:  cmp     r0, #0
    bge     3f
    adds    r0, r0, r1
    b       2b
3:  cmp     r0, r1
    blt     4f
    subs    r0, r0, r1
    b       3b
4:  movs    r1, #60
    bl      divmod
    mov     r5, r1
    movs    r1, #2
    bl      pnum
    movs    r0, #':'
    bl      putChar
    mov     r0, r5
    movs    r1, #2
    bl      pnum
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

    .global defTzView, dtLocView, defTzStr, dtLocStr
defTzView:  .word nmDefTzView, defTzCh, 0x1e07
defTzCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, defTzPanel
    .word HND_KEYS,  0, defTzKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
defTzKeysRef: .word defTzKeys, 9
defTzKeys:
    .word dtz_enter, 0x01
    .word dtz_exit,  0x04
    .word dtz_ok,    0x51
    .word dtz_up,    0x40
    .word dtz_up,    0x45
    .word dtz_dn,    0x48
    .word dtz_dn,    0x4d
    .word cal_back,  0x59
    .word cal_top,   0x5c
defTzPanel: .word 2, nmDefTzView, defTzList, 2
defTzList:  .word defTzTitle, defTzMid
defTzTitle: .word 4, nmDefTzView, STR_DEFTZ, STY_LABEL_TOP
    TXTP defTzMid, FIELD, STY_TPL_MID, T_FN, dtz_mid_r

dtLocView:  .word nmDtLocView, dtLocCh, 0x1e07
dtLocCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, dtLocPanel
    .word HND_KEYS,  0, dtLocKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
dtLocKeysRef: .word dtLocKeys, 8
dtLocKeys:
    .word dtl_enter, 0x01
    .word dtl_ok,    0x51
    .word dtl_up,    0x40
    .word dtl_up,    0x45
    .word dtl_dn,    0x48
    .word dtl_dn,    0x4d
    .word dtl_back,  0x59
    .word cal_top,   0x5c
dtLocPanel: .word 2, nmDtLocView, dtLocList, 3
dtLocList:  .word dtLocTop, dtLocMid, dtLocBot
    TXTP dtLocTop, FIELD, STY_TPL_TOP, T_FN, dtl_top_r
    TXTP dtLocMid, FIELD, STY_TPL_MID, T_FN, dtl_mid_r
    TXTP dtLocBot, FIELD, STY_TPL_BOTTOM, T_FN, dtl_bot_r

tzRec:      .word 2, DEF_TZ, tzDefault, EE_TZ
dtoRec:     .word 2, DT_OFF, dtoDefault, EE_DTOFF
tzDefault:  .byte 4, 0xfe        @ default UTC+1, nothing chosen (0xFF = Custom)
dtoDefault: .byte 0xff, 0xff
    .align  2                    @ Cortex-M0+: an unaligned pointer table is a HardFault

dtContNames:
    .word dtCustStr, dtEuStr, dtAmStr, dtAsStr, dtAfStr, dtOcStr, dtUtcStr
dtContSpan:                      @ {start_idx, count} for continents 1..6
    .byte 0, 12                  @ Europe (12)
    .byte 12, 10                 @ Americas (10)
    .byte 22, 10                 @ Asia (10)
    .byte 32, 5                  @ Africa (5)
    .byte 37, 4                  @ Oceania (4)
    .byte 41, 1                  @ UTC (1)
    .align  2
    .equ DT_CITY_N, 42
dtCities:                        @ 8 bytes each: {name*, s8 standard offset in 15 min, u8 DST region (1 EU, 2 USA, 3 Australia), 0, 0}
    @ Europe (0..11)
    .word cLonStr; .byte   0, 1, 0, 0
    .word cLisStr; .byte   0, 1, 0, 0
    .word cPrgStr; .byte   4, 1, 0, 0
    .word cBerStr; .byte   4, 1, 0, 0
    .word cParStr; .byte   4, 1, 0, 0
    .word cRomStr; .byte   4, 1, 0, 0
    .word cMadStr; .byte   4, 1, 0, 0
    .word cWarStr; .byte   4, 1, 0, 0
    .word cAthStr; .byte   8, 1, 0, 0
    .word cHelStr; .byte   8, 1, 0, 0
    .word cKyiStr; .byte   8, 1, 0, 0
    .word cIstStr; .byte  12, 0, 0, 0
    @ Americas (12..21)
    .word cHonStr; .byte -40, 0, 0, 0
    .word cAncStr; .byte -36, 2, 0, 0
    .word cLaxStr; .byte -32, 2, 0, 0
    .word cDenStr; .byte -28, 2, 0, 0
    .word cChiStr; .byte -24, 2, 0, 0
    .word cMexStr; .byte -24, 0, 0, 0
    .word cNycStr; .byte -20, 2, 0, 0
    .word cTorStr; .byte -20, 2, 0, 0
    .word cSaoStr; .byte -12, 0, 0, 0
    .word cBueStr; .byte -12, 0, 0, 0
    @ Asia (22..31)
    .word cDxbStr; .byte  16, 0, 0, 0
    .word cKhiStr; .byte  20, 0, 0, 0
    .word cBomStr; .byte  22, 0, 0, 0
    .word cKtmStr; .byte  23, 0, 0, 0
    .word cBkkStr; .byte  28, 0, 0, 0
    .word cSinStr; .byte  32, 0, 0, 0
    .word cPekStr; .byte  32, 0, 0, 0
    .word cHkgStr; .byte  32, 0, 0, 0
    .word cTyoStr; .byte  36, 0, 0, 0
    .word cSelStr; .byte  36, 0, 0, 0
    @ Africa (32..36)
    .word cCasStr; .byte   0, 0, 0, 0
    .word cLagStr; .byte   4, 0, 0, 0
    .word cCaiStr; .byte   8, 0, 0, 0
    .word cJhbStr; .byte   8, 0, 0, 0
    .word cNboStr; .byte  12, 0, 0, 0
    @ Oceania (37..40)
    .word cPerStr; .byte  32, 0, 0, 0
    .word cAdlStr; .byte  38, 3, 0, 0
    .word cSydStr; .byte  40, 3, 0, 0
    .word cAklStr; .byte  48, 0, 0, 0
    @ UTC (41)
    .word dtUtcStr; .byte  0, 0, 0, 0

defTzStr:   .asciz "Default TZ"
dtLocStr:   .asciz "Dual time"
dtCustStr:  .asciz "Custom"
dtManStr:   .asciz "Manual"
dtEuStr:    .asciz "Europe"
dtAmStr:    .asciz "Americas"
dtAsStr:    .asciz "Asia"
dtAfStr:    .asciz "Africa"
dtOcStr:    .asciz "Oceania"
dtUtcStr:   .asciz "UTC"
utcPfxStr:  .asciz "UTC"
cLonStr:    .asciz "London"
cLisStr:    .asciz "Lisbon"
cPrgStr:    .asciz "Prague"
cBerStr:    .asciz "Berlin"
cParStr:    .asciz "Paris"
cRomStr:    .asciz "Rome"
cMadStr:    .asciz "Madrid"
cWarStr:    .asciz "Warsaw"
cAthStr:    .asciz "Athens"
cHelStr:    .asciz "Helsinki"
cKyiStr:    .asciz "Kyiv"
cIstStr:    .asciz "Istanbul"
cHonStr:    .asciz "Honolulu"
cAncStr:    .asciz "Anchorage"
cLaxStr:    .asciz "Los Angeles"
cDenStr:    .asciz "Denver"
cChiStr:    .asciz "Chicago"
cMexStr:    .asciz "Mexico"
cNycStr:    .asciz "New York"
cTorStr:    .asciz "Toronto"
cSaoStr:    .asciz "Sao Paulo"
cBueStr:    .asciz "Buenos Aires"
cDxbStr:    .asciz "Dubai"
cKhiStr:    .asciz "Karachi"
cBomStr:    .asciz "Mumbai"
cKtmStr:    .asciz "Kathmandu"
cBkkStr:    .asciz "Bangkok"
cSinStr:    .asciz "Singapore"
cPekStr:    .asciz "Beijing"
cHkgStr:    .asciz "Hong Kong"
cTyoStr:    .asciz "Tokyo"
cSelStr:    .asciz "Seoul"
cCasStr:    .asciz "Casablanca"
cLagStr:    .asciz "Lagos"
cCaiStr:    .asciz "Cairo"
cJhbStr:    .asciz "Johannesb."
cNboStr:    .asciz "Nairobi"
cPerStr:    .asciz "Perth"
cAdlStr:    .asciz "Adelaide"
cSydStr:    .asciz "Sydney"
cAklStr:    .asciz "Auckland"
nmDefTzView: .asciz "appDefaultTzSettingView"
nmDtLocView: .asciz "appDualTimeLocationView"
    .align  2

@ ================= Apps > Tally counter (UP +1, DOWN -1, hold UP reset, kept in RAM) =================

    .thumb_func
tl_enter:
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
tl_exit:
    push    {lr}
    bl      lr_hold_end
    bl      gl_clear_ring
    movs    r0, #1
    pop     {pc}

    .thumb_func
tl_up:
    push    {lr}
    ldr     r3, =TALLY
    ldr     r0, [r3]
    ldr     r1, =99999
    cmp     r0, r1
    bge     1f
    adds    r0, r0, #1
    str     r0, [r3]
    movs    r0, #FIELD
    bl      notify
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
tl_dn:
    push    {lr}
    ldr     r3, =TALLY
    ldr     r0, [r3]
    cmp     r0, #0
    ble     1f
    subs    r0, r0, #1
    str     r0, [r3]
    movs    r0, #FIELD
    bl      notify
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
tl_up_press:                     @ UP down (0x40): circle for the reset, as in the stopwatch and the log
    push    {lr}
    ldr     r3, =DOWN_HOLD
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    bl      held_mask
    cmp     r0, #HOLD_UP
    bne     9f
    ldr     r3, =DOWN_HOLD
    movs    r0, #5
    strb    r0, [r3]
    bl      gl_start
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
tl_up_rel:                       @ UP short release (0x41): +1
    push    {lr}
    bl      lr_hold_end
    pop     {r3}
    mov     lr, r3
    b       tl_up

    .thumb_func
tl_reset:                        @ hold UP (0x44): back to 0
    push    {lr}
    bl      lr_hold_end
    movs    r0, #0
    ldr     r3, =TALLY
    str     r0, [r3]
    movs    r0, #FIELD
    bl      notify
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    movs    r0, #1
    pop     {pc}

    .thumb_func
tl_mid_r:
    push    {lr}
    ldr     r3, =TALLY
    ldr     r0, [r3]
    movs    r1, #1
    bl      pnum
    pop     {pc}

    .thumb_func
tl_bot_r:
    push    {lr}
    ldr     r0, =tlHintStr
    bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

    .global tlView, tallyStr
tlView:     .word nmTlView, tlCh, 6                 @ no automatic return
tlCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, tlPanel
    .word HND_KEYS,  0, tlKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_D
tlKeysRef:  .word tlKeys, 9
tlKeys:
    .word tl_enter,    0x01
    .word tl_exit,     0x04
    .word tl_up_press, 0x40
    .word tl_up_rel,   0x41
    .word tl_reset,    0x44
    .word tl_dn,       0x48
    .word tl_dn,       0x4d
    .word cal_back,    0x59
    .word cal_top,     0x5c
tlPanel:    .word 2, nmTlView, tlList, 3
tlList:     .word tlTitle, tlMid, tlBot
tlTitle:    .word 4, nmTlView, STR_TALLY, STY_LABEL_TOP
    TXTP tlMid, FIELD, STY_TPL_BIG_MID, T_FN, tl_mid_r
    TXTP tlBot, FIELD, STY_TPL_BOTTOM, T_FN, tl_bot_r
tallyStr:   .asciz "Tally"
tlHintStr:  .asciz "Hold UP: 0"
nmTlView:   .asciz "appTallyCounterView"
    .align  2

@ ================= Apps > Boiling point (water boiling temp from current altitude) =================

    .thumb_func
    .global lv_bpa_tick
lv_bpa_tick:                     @ called every 1 s from c_tick: auto-refresh Boiling pt (LV_ON=1)
    push    {lr}
    ldr     r3, =LV_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    cmp     r0, #2               @ Level has its own faster timer
    beq     9f
    movs    r0, #FIELD
    bl      notify
9:  pop     {pc}

    .thumb_func
bpa_enter:
    push    {lr}
    bl      app_awake
    bl      ALTI_ON
    movs    r0, #1
    ldr     r3, =LV_ON
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
bpa_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =LV_ON
    strb    r0, [r3]
    bl      ALTI_OFF
    movs    r0, #1
    pop     {pc}

    .thumb_func
bpa_mid_r:                       @ T_FN: boiling point "96.7" / "206.1" (0.1 C from altitude: 1000 - h*328/1000)
    push    {r4, lr}
    bl      ALT_GET
    sxth    r4, r0
    ldr     r0, =-32768
    cmp     r4, r0
    bne     1f
    ldr     r0, =bpaNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  ldr     r1, =328
    muls    r4, r1               @ h * 328
    ldr     r1, =10005000       @ 100.0 C - 3.28 C per km (x 10000, rounded); below sea level it is over 100
    subs    r0, r1, r4
    bpl     4f
    movs    r0, #0
4:  ldr     r3, =TEMP_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     5f
    movs    r1, #9               @ F = C x 9 / 5 + 32 (the rounding half grew by 4000)
    muls    r0, r1
    movs    r1, #5
    bl      divmod
    ldr     r1, =3196000
    adds    r0, r0, r1
5:  ldr     r1, =10000
    bl      divmod               @ T_b in 0.1 C (967 = 96.7 C); divmod clobbers r2, r3
  movs    r1, #10
    bl      divmod               @ r0 = whole C, r1 = tenths
    mov     r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    pop     {r4, pc}

    .thumb_func
bpa_bot_r:                       @ T_FN: "°C  1000 m" / "°F  3281 ft"
    push    {r4, lr}
    bl      app_slp_txt
    cmp     r0, #0
    bne     9f
    ldr     r0, =bpaDegCStr
    ldr     r3, =TEMP_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =bpaDegFStr
1:
    bl      ae_puts
    bl      alt_r                @ altitude in the chosen unit
9:  pop     {r4, pc}

    .align  2
    .ltorg

    .global bpAppView, boilStr
bpAppView:  .word nmBpApp, bpaCh, 4                 @ no automatic return
bpaCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, bpaPanel
    .word HND_KEYS,  0, bpaKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
bpaKeysRef: .word bpaKeys, 4
bpaKeys:
    .word bpa_enter, 0x01
    .word bpa_exit,  0x04
    .word cal_back,  0x59
    .word cal_top,   0x5c
bpaPanel:   .word 2, nmBpApp, bpaList, 3
bpaList:    .word bpaTitle, bpaMid, bpaBot
bpaTitle:   .word 4, nmBpApp, STR_BOIL, STY_LABEL_TOP
    TXTP bpaMid, FIELD, STY_TPL_BIG_MID, T_FN, bpa_mid_r
    TXTP bpaBot, FIELD, STY_TPL_BOTTOM, T_FN, bpa_bot_r
boilStr:    .asciz "Boiling pt."
bpaNoStr:   .asciz "--.-"
bpaDegCStr: .byte 0x81, 'C', ' ', ' ', 0
bpaDegFStr: .byte 0x81, 'F', ' ', ' ', 0
bpaMStr:    .asciz " m"
nmBpApp:    .asciz "appBoilingPointView"
    .align  2

@ ================= Apps > Level (Spirit level / Inclinometer from BMI2 accelerometer) =================

    .thumb_func
lv_atan:                         @ r0 = signed a, r1 = signed b -> r0 = approx atan2(a, |b|) in degrees (-90..+90)
    push    {r4, r5, lr}
    movs    r4, #0               @ sign
    cmp     r0, #0
    bge     1f
    rsbs    r0, r0, #0
    movs    r4, #1
1:  cmp     r1, #0
    bge     2f
    rsbs    r1, r1, #0
2:  mov     r2, r0
    orrs    r2, r1
    bne     3f
    movs    r0, #0
    pop     {r4, r5, pc}
3:  movs    r5, #0
    cmp     r0, r1
    ble     4f
    mov     r2, r0               @ |a| > |b|: 90 - atan(|b| / |a|)
    mov     r0, r1
    mov     r1, r2
    movs    r5, #1
4:  lsls    r0, r0, #8
    bl      divmod               @ x = 0..256 (1.0)
    ldr     r1, =256
    subs    r1, r1, r0
    ldr     r2, =4004            @ atan(x) = x * (45 + 15.64 * (1 - x)) degrees, within 0.3
    muls    r1, r2
    lsrs    r1, r1, #8
    ldr     r2, =11520
    adds    r1, r1, r2
    muls    r0, r1
    ldr     r1, =32768
    adds    r0, r0, r1
    lsrs    r0, r0, #16
    cmp     r5, #0
    beq     5f
    movs    r1, #90
    subs    r0, r1, r0
5:  cmp     r4, #0
    beq     6f
    rsbs    r0, r0, #0
6:  pop     {r4, r5, pc}

    .thumb_func
lv_sample:                       @ read BMI2 accel (ax, ay, az) -> store degrees in LV_X, LV_Y
    push    {r4, r5, r6, lr}
    sub     sp, #40
    mov     r0, sp
    movs    r1, #0
    movs    r2, #0
1:  str     r1, [r0, r2]
    adds    r2, r2, #4
    cmp     r2, #40
    blo     1b
    ldr     r3, =IMU_READY
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    mov     r0, sp
    ldr     r1, =IMU_DEV
    ldr     r3, =IMU_READ + 1
    blx     r3
    mov     r0, sp
    movs    r1, #0
    ldrsh   r4, [r0, r1]         @ ax
    movs    r1, #2
    ldrsh   r5, [r0, r1]         @ ay
    movs    r1, #4
    ldrsh   r6, [r0, r1]         @ az
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #2
    beq     lv_smp_z
    mov     r0, r4
    mov     r1, r6
    bl      lv_atan
    ldr     r3, =LV_X
    strh    r0, [r3]
    mov     r0, r5
    mov     r1, r6
    bl      lv_atan
    ldr     r3, =LV_Y
    strh    r0, [r3]
9:  add     sp, #40
    pop     {r4, r5, r6, pc}
lv_smp_z:                        @ Z: rotation in the dial plane (LV_X), dial tilt to the horizon (LV_Y), up direction
    mov     r0, r4
    muls    r0, r4, r0
    mov     r1, r5
    muls    r1, r5, r1
    adds    r0, r0, r1
    bl      lv_isqrt
    str     r0, [sp, #36]        @ h = length of the up vector in the dial plane
    mov     r1, r0
    mov     r0, r6
    bl      lv_atan
    ldr     r3, =LV_Y
    strh    r0, [r3]
    mov     r0, r4               @ mod 180: 6 o'clock up reads the same as 12 o'clock up
    cmp     r5, #0
    bge     1f
    rsbs    r0, r0, #0
1:  mov     r1, r5
    bl      lv_atan
    ldr     r3, =LV_X
    strh    r0, [r3]
    mov     r0, r4
    ldr     r1, [sp, #36]
    bl      lv_unit
    ldr     r3, =LV_UX
    strb    r0, [r3]
    mov     r0, r5
    ldr     r1, [sp, #36]
    bl      lv_unit
    ldr     r3, =LV_UY
    strb    r0, [r3]
    b       9b

    .thumb_func
lv_unit:                         @ r0 = component (signed), r1 = length -> r0 = component * 127 / length, 0 for no length
    push    {r4, lr}
    asrs    r4, r0, #31
    eors    r0, r4
    subs    r0, r0, r4           @ |r0|
    cmp     r1, #0
    beq     2f
    cmp     r0, r1
    bls     1f
    mov     r0, r1
1:  lsls    r2, r0, #7
    subs    r0, r2, r0
    bl      divmod
    eors    r0, r4
    subs    r0, r0, r4
    pop     {r4, pc}
2:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
lv_isqrt:                        @ r0 = u32 -> r0 = floor(sqrt)
    movs    r1, #0
    movs    r2, #1
    lsls    r2, r2, #30
1:  adds    r3, r1, r2
    lsrs    r1, r1, #1
    cmp     r0, r3
    blo     2f
    subs    r0, r0, r3
    adds    r1, r1, r2
2:  lsrs    r2, r2, #2
    bne     1b
    mov     r0, r1
    bx      lr

    .align  2
    .ltorg

    .thumb_func
lv_tmr_cb:                       @ soft timer, 0.3 s: new sample + redraw; returns the next period, 0 stops
    push    {lr}
    ldr     r3, =LV_ON
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     9f
    ldr     r3, =APP_SLP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    bl      lv_sample
    movs    r0, #FIELD
    bl      notify
    movs    r0, #LV_PER
    pop     {pc}
9:  movs    r0, #0
    pop     {pc}

    .thumb_func
lv_wipe:                         @ clear the horizon points (Tide wave's buffer) and park them in the centre
    push    {r4, lr}
    ldr     r0, =tdRing
    movs    r1, #0
    movs    r2, #TD_NP
    movs    r3, #1
    bl      RING_ARC
    ldr     r3, =TD_PTS
    movs    r1, #TD_NP
1:  movs    r0, #LV_XC
    strb    r0, [r3]
    movs    r0, #LV_YC
    strb    r0, [r3, #1]
    adds    r3, r3, #2
    subs    r1, r1, #1
    bne     1b
    pop     {r4, pc}

    .global lv_draw
    .thumb_func
lv_draw:                         @ from ring_draw_hook, Z only: artificial horizon = 45 line points, 3 below its centre (ground), 5 fixed (watch)
    push    {r4, r5, r6, r7, lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     9f
    bl      lv_wipe
    ldr     r5, =TD_PTS
    ldr     r3, =LV_Y
    movs    r1, #0
    ldrsh   r7, [r3, r1]
    asrs    r7, r7, #2           @ 1 pixel per 4 degrees, towards "up" when the dial leans back
    movs    r4, #22
    rsbs    r4, r4, #0           @ t = -22..+22 along the horizon
1:  mov     r0, r7
    mov     r1, r4
    bl      lv_pt
    adds    r4, r4, #1
    cmp     r4, #22
    ble     1b
    movs    r4, #1               @ ground side
2:  subs    r0, r7, r4
    movs    r1, #0
    bl      lv_pt
    adds    r4, r4, #1
    cmp     r4, #3
    ble     2b
    ldr     r6, =lvMark
    movs    r4, #10
3:  ldrb    r0, [r6]
    strb    r0, [r5]
    adds    r6, r6, #1
    adds    r5, r5, #1
    subs    r4, r4, #1
    bne     3b
    ldr     r0, =tdRing
    movs    r1, #0
    movs    r2, #TD_NP
    movs    r3, #0
    bl      RING_ARC
9:  pop     {r4, r5, r6, r7, pc}

    .thumb_func
lv_pt:                           @ r0 = s along up, r1 = t along the horizon -> stores the point at r5 (+2); outside the window = centre
    push    {r4, r6, r7, lr}
    ldr     r3, =LV_UX
    movs    r2, #0
    ldrsb   r4, [r3, r2]         @ ux
    ldr     r3, =LV_UY
    ldrsb   r6, [r3, r2]         @ uy
    mov     r2, r0
    muls    r2, r4, r2
    mov     r3, r1
    muls    r3, r6, r3
    adds    r2, r2, r3           @ x * 127 = s * ux + t * uy
    muls    r0, r6, r0
    muls    r1, r4, r1
    subs    r0, r1, r0           @ row * 127 = t * ux - s * uy (rows grow downwards)
    ldr     r3, =(64 << 7) + 64
    adds    r2, r2, r3
    adds    r0, r0, r3
    asrs    r2, r2, #7           @ + 64, rounded (127 ~ 128: under half a pixel at 22)
    asrs    r0, r0, #7
    subs    r2, #64
    subs    r0, #64
    mov     r3, r2
    adds    r3, #22
    cmp     r3, #44
    bhi     1f
    mov     r3, r0
    adds    r3, #7
    cmp     r3, #14
    bls     2f
1:  movs    r2, #0
    movs    r0, #0
2:  adds    r2, #LV_XC
    adds    r0, #LV_YC
    strb    r2, [r5]
    strb    r0, [r5, #1]
    adds    r5, r5, #2
    pop     {r4, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
lv_enter:
    push    {lr}
    bl      app_awake
    movs    r0, #0
    ldr     r3, =LV_X
    strh    r0, [r3]
    ldr     r3, =LV_Y
    strh    r0, [r3]
    movs    r0, #1               @ become a client of the motion sensor: without the pedometer / raise to wake it is powered off
    bl      lv_power
    movs    r0, #2
    ldr     r3, =LV_ON
    strb    r0, [r3]
    bl      lv_sample
    bl      lv_wipe
    bl      lv_run
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
lv_open:                         @ 0x05 opened: axis X (0x01 comes also after an alarm screen on top: keep the axis)
    movs    r0, #0
    ldr     r3, =MR_MODE         @ reuse MR_MODE as axis selector (0 = X, 1 = Y, 2 = Z with the horizon)
    strb    r0, [r3]
    movs    r0, #1
    bx      lr

    .thumb_func
lv_run:                          @ start the sampling timer
    push    {lr}
    ldr     r0, =LV_NODE         @ timer node {name, u16 due, callback, next}
    ldr     r1, =nmLvView
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    ldr     r1, =lv_tmr_cb
    str     r1, [r0, #8]
    movs    r1, #LV_PER
    bl      TMR_START
    pop     {pc}

    .thumb_func
lv_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =LV_ON
    strb    r0, [r3]
    ldr     r0, =LV_NODE
    bl      TMR_STOP
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     1f
    bl      lv_wipe              @ the menu draws only its own boxes
1:  movs    r0, #0
    bl      lv_power             @ the sensor goes off again unless someone else needs it
    movs    r0, #1
    pop     {pc}

    .thumb_func
lv_power:                        @ r0 = 1 / 0: Level needs the motion sensor (the stock client flags power it up / down)
    push    {r3, lr}
    ldr     r3, =ACC_CL_RAW
    strb    r0, [r3]
    bl      ACC_UPDATE
    pop     {r3, pc}

    .thumb_func
lv_toggle:                       @ NEXT: axis X -> Y -> Z
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #2
    bls     1f
    bl      lv_wipe
    movs    r0, #0
1:  ldr     r3, =MR_MODE
    strb    r0, [r3]
    bl      lv_sample
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
lv_mid_r:                        @ big middle: "+0" / "-12" degrees, nothing in Z (the horizon is there)
    push    {r4, lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     1f
    pop     {r4, pc}
1:  bl      lv_ang
    pop     {r4, pc}

    .thumb_func
lv_ang:                          @ signed degrees of the selected axis
    push    {r4, lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     1f
    ldr     r3, =LV_X
    b       2f
1:  ldr     r3, =LV_Y
2:  movs    r1, #0
    ldrsh   r4, [r3, r1]
    cmp     r4, #0
    beq     3f
    blt     21f
    movs    r0, #'+'
    bl      putChar
    b       3f
21: movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
3:  mov     r0, r4
    movs    r1, #1
    bl      pnum
    pop     {r4, pc}

    .thumb_func
lv_bot_r:                        @ bottom: bubble "[--O--] Y°", Z: "Z +12°", dial too flat for it: "Upright"
    push    {r4, r5, lr}
    bl      app_slp_txt
    cmp     r0, #0
    beq     7f
    pop     {r4, r5, pc}
7:  ldr     r3, =MR_MODE
    ldrb    r5, [r3]
    cmp     r5, #2
    bne     5f
    ldr     r3, =LV_Y
    movs    r1, #0
    ldrsh   r0, [r3, r1]
    adds    r0, #60
    cmp     r0, #120
    bls     6f
    ldr     r0, =lvUpStr
    bl      ae_puts
    pop     {r4, r5, pc}
6:  movs    r0, #'Z'
    bl      putChar
    movs    r0, #' '
    bl      putChar
    bl      lv_ang
    movs    r0, #0x81
    bl      putChar
    pop     {r4, r5, pc}
5:
    cmp     r5, #0
    bne     1f
    ldr     r3, =LV_X
    b       2f
1:  ldr     r3, =LV_Y
2:  movs    r1, #0
    ldrsh   r4, [r3, r1]         @ primary angle (-90..+90)
    @ map angle to bubble pos 0..6 (3 = center)
    mov     r0, r4
    adds    r0, #35              @ -35..+35 -> 0..70
    cmp     r0, #0
    bge     21f
    movs    r0, #0
21: cmp     r0, #69
    ble     22f
    movs    r0, #69
22: movs    r1, #10
    bl      divmod               @ r0 = 0..6
    mov     r4, r0
    movs    r0, #'['
    bl      putChar
    movs    r5, #0
3:  cmp     r5, r4
    bne     31f
    movs    r0, #'O'
    b       32f
31: movs    r0, #'-'
32: bl      putChar
    adds    r5, r5, #1
    cmp     r5, #7
    blo     3b
    movs    r0, #']'
    bl      putChar
    movs    r0, #' '
    bl      putChar
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     4f
    movs    r0, #'X'
    b       41f
4:  movs    r0, #'Y'
41: bl      putChar
    movs    r0, #0x81            @ degree sign
    bl      putChar
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .global lvView, levelStr
lvView:     .word nmLvView, lvCh, 5                 @ no automatic return
lvCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lvPanel
    .word HND_KEYS,  0, lvKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
lvKeysRef:  .word lvKeys, 6
lvKeys:
    .word lv_open,   0x05
    .word lv_enter,  0x01
    .word lv_exit,   0x04
    .word lv_toggle, 0x51
    .word cal_back,  0x59
    .word cal_top,   0x5c
lvPanel:    .word 2, nmLvView, lvList, 4
lvList:     .word lvTitle, lvMid, lvGraph, lvBot
lvGraph:    .word 0, nmLvView, FIELD, lvGData
    .global lvGData
lvGData:    .word 8, tdRing, TD_NP << 8, TD_POS      @ shares Tide wave's points
lvMark:     .byte 25,16, 18,16, 19,16, 31,16, 32,16  @ the watch: centre and wings
lvUpStr:    .asciz "Upright"
    .align  2
lvTitle:    .word 4, nmLvView, STR_LEVEL, STY_LABEL_TOP
    TXTP lvMid, FIELD, STY_TPL_BIG_MID, T_FN, lv_mid_r
    TXTP lvBot, FIELD, STY_TPL_BOTTOM, T_FN, lv_bot_r
levelStr:   .asciz "Level"
nmLvView:   .asciz "appSpiritLevelView"
    .align  2

@ ================= Apps > Morse (Encode A-Z/0-9 <-> Decode UP short='.' long='-') =================

    .thumb_func
mr_open:                         @ 0x05 opened (0x01 comes also after an alarm screen on top: keep the text)
    movs    r0, #0
    ldr     r3, =MR_MODE         @ start in Encode mode
    strb    r0, [r3]
    ldr     r3, =MR_IDX
    strb    r0, [r3]
    ldr     r3, =MR_LEN
    strb    r0, [r3]
    ldr     r3, =MR_BITS
    strb    r0, [r3]
    movs    r0, #1
    bx      lr

    .thumb_func
mr_enter:
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
mr_mode_tog:                     @ NEXT: toggle Encode (0) <-> Decode (1)
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    movs    r0, #0
    ldr     r3, =MR_LEN
    strb    r0, [r3]
    ldr     r3, =MR_BITS
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .equ MR_DASH, 3                  @ UP held for 3 x 100 ms = dash

    .thumb_func
mr_up_down:                      @ UP press-down (0x40): Decode: start the dash timer
    push    {lr}
    bl      mr_tstop
    movs    r0, #0
    ldr     r3, =MR_DOWN
    strb    r0, [r3]
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r0, =LV_NODE         @ timer node {name, u16 due, callback, next}
    ldr     r1, =nmMrView
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    ldr     r1, =mr_tmr_cb
    str     r1, [r0, #8]
    movs    r1, #1
    ldr     r3, =MR_TICKS
    strb    r1, [r3]
    movs    r1, #MR_DASH
    bl      TMR_START
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
mr_tmr_cb:                       @ the dash time is over: UP still down -> dash (shown at once), returns 0 = one shot
    push    {lr}
    ldr     r3, =MR_TICKS
    movs    r0, #0
    strb    r0, [r3]
    bl      held_mask
    cmp     r0, #HOLD_UP
    bne     9f
    bl      mr_up_long
9:  movs    r0, #0
    pop     {pc}

    .thumb_func
mr_tstop:                        @ stop the dash timer
    push    {lr}
    ldr     r3, =MR_TICKS
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    movs    r0, #0
    strb    r0, [r3]
    ldr     r0, =LV_NODE
    bl      TMR_STOP
9:  pop     {pc}

    .thumb_func
mr_exit:
    push    {lr}
    bl      mr_tstop
    movs    r0, #1
    pop     {pc}

    .thumb_func
mr_up_short:                     @ UP short release (0x41): Encode prev char; Decode append dot '.'
    push    {lr}
    bl      mr_tstop
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =MR_IDX
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     11f
    movs    r0, #35
    b       12f
11: subs    r0, r0, #1
12: strb    r0, [r3]
    b       9f
1:  ldr     r3, =MR_DOWN         @ if dash already emitted on hold, ignore release
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     8f
    movs    r0, #0               @ dot
    bl      mr_push_bit
9:  movs    r0, #FIELD
    bl      notify
8:  movs    r0, #1
    pop     {pc}

    .thumb_func
mr_up_long:                      @ UP hold/repeat (0x45 / 0x44): Decode append dash '-' once per press
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r3, =MR_DOWN
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    movs    r0, #1
    strb    r0, [r3]
    bl      mr_push_bit
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
mr_push_bit:                     @ r0 = 0 (dot) / 1 (dash)
    ldr     r3, =MR_LEN
    ldrb    r1, [r3]
    cmp     r1, #5
    blo     1f
    movs    r1, #0               @ auto-clear after 5 symbols
    ldr     r2, =MR_BITS
    strb    r1, [r2]
1:  adds    r1, r1, #1
    strb    r1, [r3]
    ldr     r2, =MR_BITS
    ldrb    r1, [r2]
    lsls    r1, r1, #1
    orrs    r1, r0
    strb    r1, [r2]
    bx      lr

    .thumb_func
mr_dn:                           @ DOWN (0x48 / 0x4d): Encode next char; Decode clear
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =MR_IDX
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #36
    blo     12f
    movs    r0, #0
12: strb    r0, [r3]
    b       9f
1:  movs    r0, #0
    ldr     r3, =MR_LEN
    strb    r0, [r3]
    ldr     r3, =MR_BITS
    strb    r0, [r3]
9:  movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
mr_put_code:                     @ r0 = encoded byte (len<<5 | bits): print '.' and '-'
    push    {r4, r5, lr}
    mov     r4, r0
    lsrs    r5, r4, #5           @ len (1..5)
    cmp     r5, #0
    beq     9f
1:  subs    r5, r5, #1
    mov     r0, r4
    lsrs    r0, r0, r5
    movs    r1, #1
    ands    r0, r1
    bne     2f
    movs    r0, #'.'
    b       3f
2:  movs    r0, #'-'
3:  bl      putChar
    cmp     r5, #0
    bne     1b
9:  pop     {r4, r5, pc}

    .thumb_func
mr_top_r:
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =mrEncStr
    b       2f
1:  ldr     r0, =mrDecStr
2:  bl      ae_puts
    pop     {pc}

    .thumb_func
mr_mid_r:                        @ Encode: "C  -.-." ; Decode: "-.-. = C"
    push    {r4, r5, lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =MR_IDX
    ldrb    r4, [r3]
    cmp     r4, #26
    bhs     11f
    mov     r0, r4
    adds    r0, #'A'
    b       12f
11: mov     r0, r4
    subs    r0, #26
    adds    r0, #'0'
12: bl      putChar
    movs    r0, #' '
    bl      putChar
    movs    r0, #' '
    bl      putChar
    ldr     r2, =morseTab
    ldrb    r0, [r2, r4]
    bl      mr_put_code
    pop     {r4, r5, pc}
1:  ldr     r3, =MR_LEN          @ Decode mode
    ldrb    r4, [r3]
    cmp     r4, #0
    bne     2f
    ldr     r0, =mrTapStr
    bl      ae_puts
    pop     {r4, r5, pc}
2:  ldr     r3, =MR_BITS
    ldrb    r5, [r3]
    lsls    r4, r4, #5
    orrs    r4, r5               @ r4 = (len << 5) | bits
    mov     r0, r4
    bl      mr_put_code
    movs    r0, #' '
    bl      putChar
    movs    r0, #'='
    bl      putChar
    movs    r0, #' '
    bl      putChar
    ldr     r2, =morseTab
    movs    r3, #0
3:  ldrb    r0, [r2, r3]
    cmp     r0, r4
    beq     4f
    adds    r3, r3, #1
    cmp     r3, #36
    blo     3b
    movs    r0, #'?'
    b       5f
4:  cmp     r3, #26
    bhs     41f
    mov     r0, r3
    adds    r0, #'A'
    b       5f
41: mov     r0, r3
    subs    r0, #26
    adds    r0, #'0'
5:  bl      putChar
    pop     {r4, r5, pc}

    .thumb_func
mr_bot_r:
    push    {lr}
    ldr     r3, =MR_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =mrBotEncStr
    b       2f
1:  ldr     r0, =mrBotDecStr
2:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

    .global mrView, morseStr
mrView:     .word nmMrView, mrCh, 7                 @ no automatic return
mrCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, mrPanel
    .word HND_KEYS,  0, mrKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
mrKeysRef:  .word mrKeys, 12
mrKeys:
    .word mr_open,     0x05
    .word mr_enter,    0x01
    .word mr_exit,     0x04
    .word mr_mode_tog, 0x51
    .word mr_up_down,  0x40
    .word mr_up_short, 0x41
    .word mr_up_long,  0x44
    .word mr_up_long,  0x45
    .word mr_dn,       0x48
    .word mr_dn,       0x4d
    .word cal_back,    0x59
    .word cal_top,     0x5c
mrPanel:    .word 2, nmMrView, mrList, 3
mrList:     .word mrTop, mrMid, mrBot
    TXTP mrTop, FIELD, STY_TPL_TOP, T_FN, mr_top_r
    TXTP mrMid, FIELD, STY_TPL_MID, T_FN, mr_mid_r
    TXTP mrBot, FIELD, STY_TPL_BOTTOM, T_FN, mr_bot_r

morseTab:                        @ 36 bytes: A..Z (0..25), 0..9 (26..35), (len<<5)|bits (0='.', 1='-')
    .byte 0x41, 0x88, 0x8A, 0x64, 0x20, 0x82, 0x66, 0x80, 0x40, 0x87, 0x65, 0x84, 0x43
    .byte 0x42, 0x67, 0x86, 0x8D, 0x62, 0x60, 0x21, 0x61, 0x81, 0x63, 0x89, 0x8B, 0x8C
    .byte 0xBF, 0xAF, 0xA7, 0xA3, 0xA1, 0xA0, 0xB0, 0xB8, 0xBC, 0xBE

morseStr:    .asciz "Morse"
mrEncStr:    .asciz "Encode"
mrDecStr:    .asciz "Decode"
mrTapStr:    .asciz "UP: . / -"
mrBotEncStr: .asciz "NEXT: decode"
mrBotDecStr: .asciz "DOWN: clear"
nmMrView:    .asciz "appMorseView"
    .align  2
