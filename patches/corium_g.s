@ Corium 1.7.2, second part (included from corium.s after corium_f.s):
@   - Settings > General > Hold time       length of a long press (stock 1.5 s) with the circle
@   - Settings > Alti-baro > Storm sens.   pressure drop in 3 h that starts the storm alarm (stock 4 hPa)
@   - Compass > Tilt 3D > Reset            forgets the learned z offset
@   - "Delete?" before a custom pressure, a custom azimuth or a log is deleted
@   - Apps > Position fix                  own position from the bearings to two landmarks A and B

@ ---- RAM: rest of the NX_RAM block (zeroed at every start by boot_f) ----
    .equ STM_IX,      NX_RAM+128      @ u8 Storm sens.: index into stTab (EE_STORMS)
    .equ HOLD_IX,     NX_RAM+129      @ u8 Hold time: index into hdTab (EE_HOLD)
    .equ PX_ST,       NX_RAM+130      @ u8 step: 0 aim at A, 1 aim at B, 2 bearing A -> B, 3 distance, 4 result A, 5 result B
    .equ PX_MAN,      NX_RAM+131      @ u8 1 = the bearing was set by hand (PX_ED), 0 = live from the compass
    .equ PX_ERR,      NX_RAM+132      @ u8 0 ok, 1 A and B nearly in line with us, 2 the bearings do not meet
    .equ PX_ED,       NX_RAM+134      @ u16 value of this step
    .equ PX_A,        NX_RAM+136      @ u16[3] bearings to A, to B, from A to B on the map
    .equ PX_D,        NX_RAM+142      @ u16 distance A - B, 0.1 km / mi
    .equ PX_R,        NX_RAM+144      @ s32[2] our distance from A and from B, 0.01
    .equ PX_T,        NX_RAM+152      @ u16 bearing for HEAD_NAME
    .equ PIN_ACT,     NX_RAM+154      @ u8 shown PIN: 0 Edit, 1 Delete
    .equ CF_KIND,     NX_RAM+155      @ u8 "Delete?": what (CF_*)
    .equ T3_PREV,     NX_RAM+157      @ u8 Tilt 3D before "Reset" was chosen
    .equ HM_N,        NX_RAM+158      @ u8 repeats of the held key so far
    .equ APP_SLP,     NX_RAM+159      @ u8 1 = the open app stopped measuring (no key for 5 minutes)
    .equ IDLE,        NX_RAM+160      @ u16 seconds since the last key
    .equ ALR_CNT,     NX_RAM+162      @ u8 altitude row: seconds to the next slow measurement
    .equ U_WIDE,      NX_RAM+163      @ u8 1 = the last altitude had 5 digits: no space before the unit
    .equ LR_ICI,      NX_RAM+164      @ u8 start / pause icon of the Log rows: select panel index
    .equ ALM_SELI,    NX_RAM+165      @ u8 next alarm row: select panel index (24 h / 12 h width)
    .equ CV_ON,       NX_RAM+166      @ u8 Tilt 3D: 1 = the watch is upright, heading of the viewing direction
    .equ LR_OWN,      NX_RAM+156      @ u8 1 = the running / last pressure measurement was asked for by the log only
    .equ CF_REF, 0                    @ Alti-baro custom pressure REF_SLOT
    .equ CF_AZ,  1                    @ Compass custom azimuth REF_SLOT
    .equ CF_LOG, 2                    @ the log chosen in the Logbook

    .thumb_func
boot_g:                          @ from boot_f, NX_RAM is zero
    push    {r4, lr}
    ldr     r0, =stmRec
    bl      persLoad
    ldr     r4, =STM_IX
    ldrb    r0, [r4]
    cmp     r0, #4
    bls     1f
    movs    r0, #2
    strb    r0, [r4]
1:  ldr     r0, =hdRec
    bl      persLoad
    ldrb    r0, [r4, #1]
    cmp     r0, #3
    bls     2f
    movs    r0, #1
    strb    r0, [r4, #1]
2:  ldr     r3, =TL_ON
    ldrb    r0, [r3]
    ldr     r3, =T3_PREV
    strb    r0, [r3]
    pop     {r4, pc}

@ ================= Alti-baro > Storm sens. =================

    .thumb_func
    .global storm_cmp
storm_cmp:                       @ replaces 'subs r0,r0,r1; cmp r0,#40' (drop in 0.1 hPa); flags for the blt; keeps r2
    subs    r0, r0, r1
    ldr     r3, =STM_IX
    ldrb    r3, [r3]
    adds    r3, r3, #2           @ 2..6 hPa
    movs    r1, #10
    muls    r1, r3
    cmp     r0, r1
    bx      lr

@ ================= General > Hold time =================
@ The key scanner runs every 0.1 s: 0x20000410 counts down to the long press, 0x20003A8D counts up while the key is held.

    .equ KEY_LEFT,  KEYSCAN_LEFT
    .equ KEY_CNT,   KEYSCAN_CNT
    .equ KEY_LONG,  KEYSCAN_LONG

    .thumb_func
hold_ix:                         @ -> r3 = index; also right before boot_g ran; uses r3 only
    ldr     r3, =HOLD_IX
    ldrb    r3, [r3]
    cmp     r3, #3
    bls     1f
    movs    r3, #1
1:  bx      lr

    .thumb_func
    .global hold_init1
hold_init1:                      @ replaces 'movs r0,#15; ldr r1,=KEY_LEFT'
    push    {r3, lr}
    movs    r0, #0               @ a key
    ldr     r3, =IDLE
    strh    r0, [r3]
    bl      hold_ix
    ldr     r0, =hdTab
    ldrb    r0, [r0, r3]
    ldr     r1, =KEY_LEFT
    pop     {r3, pc}

    .thumb_func
    .global hold_init2
hold_init2:                      @ replaces 'movs r1,#15; ldr r2,=KEY_LEFT'; keeps r0 (interrupts off)
    push    {r3, lr}
    bl      hold_ix
    ldr     r1, =hdTab
    ldrb    r1, [r1, r3]
    ldr     r2, =KEY_LEFT
    pop     {r3, pc}

    .thumb_func
    .global hold_left
hold_left:                       @ replaces 'ldr r5,=KEY_LEFT; ldrb r0,[r5]': the long press starts the repeat as with 1.5 s
    ldr     r5, =KEY_LEFT
    ldrb    r0, [r5]
    cmp     r0, #0
    bne     1f
    ldr     r3, =KEY_LONG
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     1f                   @ already repeating
    ldr     r3, =KEY_CNT
    movs    r1, #15
    strb    r1, [r3]
1:  bx      lr

    .thumb_func
    .global hold_gate
hold_gate:                       @ replaces 'ldrb r0,[r0]; cmp r0,#15': before the long press post every tick, later not (bge)
    ldr     r0, =KEY_LONG
    ldrb    r0, [r0]
    cmp     r0, #1
    bx      lr

    .thumb_func
    .global crown_step
crown_step:                      @ replaces 'ldrb r1,[r0]; adds r1,#11': the circle is full when the long press comes
    push    {r2, r3, lr}
    bl      hold_ix
    ldr     r2, =hdStep
    ldrb    r2, [r2, r3]
    ldrb    r1, [r0]
    adds    r1, r1, r2
    pop     {r2, r3, pc}

    .thumb_func
    .global hold_show
hold_show:                       @ -> r1 = progress at which the circle appears (after 2 ticks)
    push    {r3, lr}
    bl      hold_ix
    ldr     r1, =hdStep
    ldrb    r1, [r1, r3]
    lsls    r1, r1, #1
    pop     {r3, pc}

@ ================= No key for a while: apps stop measuring, the altitude row measures slowly =================

    .equ APP_IDLE, 300
    .equ ROW_IDLE, 60
    .equ ROW_PER,  10

    .thumb_func
hold_mul:                        @ r0 = step -> x10 after about 2 s of repeating; keeps r1, r2
    push    {r2, lr}
    ldr     r3, =KEY_LONG
    ldrb    r2, [r3]
    ldr     r3, =HM_N
    cmp     r2, #0
    beq     1f                   @ pressed: start again
    ldrb    r2, [r3]
    cmp     r2, #20
    bhs     2f
    adds    r2, r2, #1
1:  strb    r2, [r3]
    pop     {r2, pc}
2:  movs    r2, #10
    muls    r0, r2
    pop     {r2, pc}

    .thumb_func
app_awake:                       @ an app opens
    movs    r0, #0
    ldr     r3, =APP_SLP
    strb    r0, [r3]
    ldr     r3, =IDLE
    strh    r0, [r3]
    bx      lr

    .thumb_func
app_slp_txt:                     @ -> r0 = 1 and prints "Sleep" while the app does not measure, else 0
    push    {lr}
    ldr     r3, =APP_SLP
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    ldr     r0, =slpStr
    bl      ae_puts
    movs    r0, #1
1:  pop     {pc}

    .thumb_func
app_tick:                        @ 1 s, first in c_tick
    push    {r4, r5, r6, lr}
    ldr     r3, =IDLE
    ldrh    r0, [r3]
    adds    r0, r0, #1
    lsrs    r1, r0, #16
    bne     1f
    strh    r0, [r3]
1:  movs    r5, #0               @ r5 = 1: the app should sleep
    ldr     r1, =APP_IDLE
    cmp     r0, r1
    blo     2f
    movs    r5, #1
2:  movs    r6, #0               @ r6 = 1 altitude app, 2 Level
    ldr     r3, =NX_FLD
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     3f
    ldr     r3, =LV_ON
    ldrb    r6, [r3]
    cmp     r6, #0
    beq     9f
    b       4f
3:  movs    r6, #1
4:  ldr     r4, =APP_SLP
    ldrb    r0, [r4]
    cmp     r0, r5
    beq     9f
    strb    r5, [r4]
    cmp     r6, #2
    beq     6f
    cmp     r5, #0
    beq     5f
    bl      ALTI_OFF
    b       8f
5:  bl      ALTI_ON
    b       8f
6:  movs    r0, #1
    eors    r0, r5
    bl      lv_power
    cmp     r5, #0
    bne     8f
    bl      lv_run
8:  movs    r0, #FIELD
    bl      notify
9:  pop     {r4, r5, r6, pc}

    .thumb_func
row_slow:                        @ altitude row shown (r4 = ALR_ON): -> r0 = 1 while it measures slowly
    push    {lr}
    ldr     r3, =IDLE
    ldrh    r0, [r3]
    cmp     r0, #ROW_IDLE
    blo     8f
    ldrb    r0, [r4]
    cmp     r0, #2
    beq     1f
    movs    r0, #2               @ from every second to every 10 s
    strb    r0, [r4]
    ldr     r3, =ALR_CNT
    movs    r0, #ROW_PER
    strb    r0, [r3]
    bl      ALTI_OFF
    b       7f
1:  ldr     r3, =ALR_CNT
    ldrb    r0, [r3]
    subs    r0, r0, #1
    bne     2f
    movs    r0, #ROW_PER
2:  strb    r0, [r3]
    cmp     r0, #ROW_PER
    bne     7f
    ldr     r3, =PRES_BUSY
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     7f
    ldr     r0, =row_cb
    movs    r1, #5
    bl      PRES_REQ
7:  movs    r0, #1
    pop     {pc}
8:  ldrb    r0, [r4]
    cmp     r0, #2
    bne     9f
    movs    r0, #0               @ a key: fast again
    strb    r0, [r4]
9:  movs    r0, #0
    pop     {pc}

    .thumb_func
row_cb:                          @ measured: draw it
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #0               @ once
    pop     {pc}

    .align  2
    .ltorg

@ ================= Compass > Tilt 3D > Reset =================

    .thumb_func
    .global t3_changed
t3_changed:                      @ from ge_ok: "Reset" = forget the learned offset, On / Off stays
    push    {r4, lr}
    ldr     r4, =TL_ON
    ldrb    r0, [r4]
    ldr     r3, =T3_PREV
    cmp     r0, #2
    beq     1f
    strb    r0, [r3]
    b       9f
1:  ldrb    r0, [r3]             @ On / Off stays as it was
    strb    r0, [r4]
    movs    r0, #0
    strb    r0, [r4, #TL_N-TL_ON]
    ldr     r3, =TL_ZOK
    strh    r0, [r3]
    strh    r0, [r3, #2]
    movs    r1, #0x7f            @ nothing saved: the next learned offset is stored
    lsls    r1, r1, #8
    strh    r1, [r3, #4]
    ldr     r3, =TL_MU
    str     r0, [r3]
    str     r0, [r3, #4]
    str     r0, [r3, #8]
    str     r0, [r3, #12]
    ldr     r0, =t3Rec
    bl      persSave
    ldr     r0, =tlzRec
    bl      persSave
    bl      lr_beep
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Apps > Position fix =================
@ We stand at P and see A (bearing a) and B (bearing b); the map gives the bearing c and the distance d from A to B:
@ PA = d sin(c - b) / sin(b - a), PB = d sin(c - a) / sin(b - a). Any unit of distance works.

    .thumb_func
px_live:                         @ -> r0 = heading, or -1: 1 = asleep, 2 = not calibrated in r1
    ldr     r3, =CS_CALOK
    ldrb    r0, [r3]
    movs    r1, #2
    cmp     r0, #0
    beq     8f
    ldr     r3, =CS_CALST
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     8f
    movs    r1, #1
    ldr     r3, =CS_RUN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     8f
    ldr     r3, =HEADING
    ldrh    r0, [r3]
    ldr     r3, =360
    cmp     r0, r3
    blo     9f
8:  movs    r0, #0
    mvns    r0, r0
9:  bx      lr

    .thumb_func
px_val:                          @ -> r0 = value of this step, -1 none (r1 why)
    push    {lr}
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    cmp     r0, #2
    bhs     1f
    ldrb    r0, [r3, #PX_MAN-PX_ST]
    cmp     r0, #0
    bne     1f
    bl      px_live
    pop     {pc}
1:  ldr     r3, =PX_ED
    ldrh    r0, [r3]
    pop     {pc}

    .thumb_func
px_enter:                        @ also after an alarm: go on where we were
    push    {lr}
    movs    r0, #3
    ldr     r3, =NX_FLD
    strb    r0, [r3]
px_show:                         @ (lr on the stack) sensor, panels, blinking for this step
    bl      px_sens
    bl      px_sel
    movs    r0, #FLD_MINUTE
    bl      notify
    movs    r0, #FIELD
    bl      notify
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    ldrb    r1, [r3, #PX_MAN-PX_ST]
    cmp     r0, #4
    bhs     2f
    cmp     r0, #2
    bhs     1f
    cmp     r1, #0
    beq     2f
1:  movs    r0, #FIELD
    bl      blinkStart
    bl      blinkHold
    b       3f
2:  movs    r0, #FIELD
    bl      blinkStop
3:  movs    r0, #1
    pop     {pc}

    .thumb_func
px_sens:                         @ compass on while aiming only (as Mag. field, it sleeps after Compass > Sleep)
    push    {lr}
    ldr     r3, =MF_ON
    ldrb    r1, [r3]
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    cmp     r0, #2
    bhs     1f
    cmp     r1, #0
    bne     9f
    bl      mf_enter
    pop     {pc}
1:  cmp     r1, #0
    beq     9f
    bl      mf_exit
9:  pop     {pc}

    .thumb_func
px_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =NX_FLD
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStop
    ldr     r3, =MF_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      mf_exit
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
px_sel:                          @ number or text in the middle
    push    {lr}
    bl      px_val
    movs    r1, #1
    cmp     r0, #0
    blt     2f
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    cmp     r0, #4
    blo     1f
    ldrb    r0, [r3, #PX_ERR-PX_ST]
    cmp     r0, #0
    bne     2f
1:  movs    r1, #0
2:  ldr     r0, =pxSel
    bl      nx_sel
    pop     {pc}

    .thumb_func
px_load:                         @ r0 = step: open it
    ldr     r3, =PX_ST
    strb    r0, [r3]
    movs    r1, #0
    strb    r1, [r3, #PX_MAN-PX_ST]
    ldr     r3, =PX_A
    lsls    r0, r0, #1
    ldrh    r0, [r3, r0]         @ steps 2 / 3: bearing A -> B, distance (0, 1: not used)
    ldr     r3, =PX_ED
    strh    r0, [r3]
    bx      lr

    .thumb_func
px_next:
    push    {r4, r5, lr}
    ldr     r4, =PX_ST
    ldrb    r5, [r4]
    cmp     r5, #4
    bhs     4f
    bl      px_val
    cmp     r0, #0
    blt     9f                   @ no bearing yet
    ldr     r3, =PX_A
    lsls    r1, r5, #1
    strh    r0, [r3, r1]
    adds    r5, r5, #1
    cmp     r5, #3
    bne     1f
    ldr     r3, =PX_D
    ldrh    r0, [r3]
    cmp     r0, #0
    bne     1f
    movs    r0, #10              @ start at 1.0
    strh    r0, [r3]
1:  cmp     r5, #4
    bne     3f
    bl      px_calc
    movs    r0, #4
    strb    r0, [r4]
    b       8f
3:  mov     r0, r5
    bl      px_load
    b       8f
4:  bne     5f
    ldrb    r0, [r4, #PX_ERR-PX_ST]
    cmp     r0, #0
    bne     5f
    movs    r0, #5               @ A -> B
    strb    r0, [r4]
    b       8f
5:  movs    r0, #0               @ new measurement
    bl      px_load
8:  pop     {r4, r5}
    b       px_show              @ (lr on the stack)
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
px_back:                         @ BACK: previous step, at the first one leave
    push    {lr}
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    ldrb    r1, [r3, #PX_MAN-PX_ST]
    cmp     r0, #4
    blo     1f
    movs    r0, #4
1:  cmp     r0, #2
    bhs     2f
    cmp     r1, #0
    beq     2f
    bl      px_load              @ set by hand: back to the compass
    b       px_show
2:  subs    r0, r0, #1
    bmi     3f
    bl      px_load
    b       px_show
3:  bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
px_top:                          @ hold BACK: leave, the next start begins at A
    push    {r0, r1, lr}
    movs    r0, #0
    bl      px_load
    pop     {r0, r1, r3}
    mov     lr, r3
    ldr     r3, =cal_top
    bx      r3

    .thumb_func
px_up1:
    movs    r0, #1
    b       px_step
    .thumb_func
px_dn1:
    movs    r0, #1
    rsbs    r0, r0, #0
px_step:                         @ r0 = -1, 1
    push    {r4, r5, lr}
    mov     r5, r0
    ldr     r4, =PX_ST
    ldrb    r0, [r4]
    cmp     r0, #4
    bhs     6f
    cmp     r0, #3
    beq     4f
    cmp     r0, #2
    beq     2f
    ldrb    r0, [r4, #PX_MAN-PX_ST]
    cmp     r0, #0
    bne     2f
    bl      px_live
    cmp     r0, #0
    bge     1f
    cmp     r1, #1
    bne     11f
    bl      mf_wake              @ asleep: the first key wakes it
    b       8f
11: movs    r0, #0               @ not calibrated: by hand from 0
1:  ldr     r3, =PX_ED
    strh    r0, [r3]
    movs    r0, #1
    strb    r0, [r4, #PX_MAN-PX_ST]
2:  ldr     r3, =PX_ED
    ldrh    r0, [r3]
    ldr     r1, =360
    adds    r0, r0, r5
    bpl     3f
    adds    r0, r0, r1
3:  cmp     r0, r1
    blo     5f
    subs    r0, r0, r1
    b       5f
4:  mov     r0, r5
    bl      hold_mul
    mov     r5, r0
    ldr     r3, =PX_ED           @ 0.1 .. 99.9
    ldrh    r0, [r3]
    adds    r0, r0, r5
    bgt     41f
    movs    r0, #1
41: ldr     r1, =999
    cmp     r0, r1
    ble     5f
    mov     r0, r1
5:  strh    r0, [r3]
    b       8f
6:  ldrb    r1, [r4, #PX_ERR-PX_ST]
    cmp     r1, #0
    bne     9f
    movs    r1, #1               @ results: A <-> B
    eors    r0, r1
    strb    r0, [r4]
8:  pop     {r4, r5}
    b       px_show
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
px_calc:                         @ PX_R, PX_ERR
    push    {r4, r5, r6, r7, lr}
    ldr     r7, =PX_A
    ldrh    r0, [r7, #2]
    ldrh    r1, [r7]
    subs    r0, r0, r1
    lsls    r0, r0, #2
    bl      sin14
    mov     r6, r0               @ sin(b - a)
    movs    r5, #1
    cmp     r0, #0
    bpl     1f
    rsbs    r0, r0, #0
1:  ldr     r1, =2840            @ below 10 degrees between A and B a bearing error is far too large
    cmp     r0, r1
    blt     8f
    movs    r4, #0
    movs    r5, #0
2:  movs    r1, #2               @ for A the bearing of B, for B the one of A
    subs    r1, r1, r4
    ldrh    r1, [r7, r1]
    ldrh    r0, [r7, #4]
    subs    r0, r0, r1
    lsls    r0, r0, #2
    bl      sin14
    ldrh    r1, [r7, #6]
    muls    r0, r1
    movs    r1, #10
    muls    r0, r1               @ at most 9990 * 16384
    mov     r1, r6
    bl      IDIV
    cmp     r0, #0
    bgt     3f
    movs    r5, #2               @ behind us: a bearing or the map direction is wrong
3:  ldr     r3, =PX_R
    lsls    r1, r4, #1
    str     r0, [r3, r1]
    adds    r4, r4, #2
    cmp     r4, #4
    blo     2b
8:  ldr     r3, =PX_ERR
    strb    r5, [r3]
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
px_top_r:                        @ T_FN: title
    push    {lr}
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    lsls    r0, r0, #2
    ldr     r3, =pxTitles
    ldr     r0, [r3, r0]
    bl      ae_puts
    pop     {pc}

    .thumb_func
px_mid_r:                        @ T_FN: bearing / distance
    push    {lr}
    bl      px_val
    cmp     r0, #0
    blt     9f
    ldr     r3, =PX_ST
    ldrb    r1, [r3]
    cmp     r1, #3
    bhs     1f
    movs    r1, #1
    bl      pnum
    pop     {pc}
1:  bhi     2f
    movs    r1, #1
    bl      pdec
    pop     {pc}
2:  subs    r1, r1, #4
    lsls    r1, r1, #2
    ldr     r3, =PX_R
    ldr     r0, [r3, r1]
    movs    r1, #2
    ldr     r3, =10000
    cmp     r0, r3
    blo     3f
    movs    r1, #10              @ from 100: one decimal
    bl      divmod
    movs    r1, #1
3:  bl      pdec
9:  pop     {pc}

    .thumb_func
px_txt_r:                        @ T_FN: no number
    push    {lr}
    ldr     r3, =PX_ST
    ldrb    r0, [r3]
    cmp     r0, #4
    bhs     1f
    bl      px_val
    cmp     r0, #0
    bge     9f
    ldr     r0, =pxCalStr
    cmp     r1, #2
    beq     8f
    ldr     r0, =csOffStr
    b       8f
1:  ldrb    r1, [r3, #PX_ERR-PX_ST]
    ldr     r0, =pxAngStr
    cmp     r1, #1
    beq     8f
    ldr     r0, =pxNoStr
8:  bl      ae_puts
9:  pop     {pc}

    .thumb_func
    .global px_unit
px_unit:                         @ prints km / mi
    push    {lr}
    ldr     r0, =kmStr
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =pxMiStr
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
px_bot_r:                        @ T_FN: compass point / unit / unit and the bearing from there to us
    push    {r4, lr}
    ldr     r3, =PX_ST
    ldrb    r4, [r3]
    cmp     r4, #3
    bhi     2f
    beq     1f
    bl      px_val
    cmp     r0, #0
    blt     9f
    b       px_name
1:  bl      px_unit
    pop     {r4, pc}
2:  ldrb    r0, [r3, #PX_ERR-PX_ST]
    cmp     r0, #0
    bne     9f
    bl      px_unit
    movs    r0, #' '
    bl      putChar
    movs    r0, #' '
    bl      putChar
    subs    r4, r4, #4
    lsls    r4, r4, #1
    ldr     r3, =PX_A
    ldrh    r0, [r3, r4]
    movs    r1, #180
    adds    r0, r0, r1           @ from the landmark back to us
    ldr     r1, =360
    cmp     r0, r1
    blo     3f
    subs    r0, r0, r1
3:  push    {r0}
    movs    r1, #1
    bl      pnum
    movs    r0, #' '
    bl      putChar
    pop     {r0}
px_name:
    ldr     r3, =PX_T
    strh    r0, [r3]
    mov     r0, r3
    bl      HEAD_NAME
    bl      ae_puts
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= "Delete?" for the custom pressures, azimuths and logs =================

    .thumb_func
cf_open:                         @ r0 = CF_*: in place of the menu, BACK returns to the list
    push    {lr}
    ldr     r3, =CF_KIND
    strb    r0, [r3]
    ldr     r0, =cfView
    bl      REPLACE_VIEW
    pop     {pc}

    .thumb_func
cf_mid_r:                        @ T_FN: "Custom 1" / "23.12 09:41"
    ldr     r3, =CF_KIND
    ldrb    r0, [r3]
    cmp     r0, #CF_LOG
    beq     1f
    ldr     r3, =ref_title_r
    bx      r3
1:  ldr     r3, =lb_mid_r
    bx      r3

    .thumb_func
cf_ok:                           @ confirmed
    push    {r4, lr}
    ldr     r3, =CF_KIND
    ldrb    r4, [r3]
    cmp     r4, #CF_LOG
    beq     3f
    ldr     r3, =REF_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #1
    ldr     r1, =REF_NONE
    cmp     r4, #CF_AZ
    beq     1f
    ldr     r3, =REFS
    strh    r1, [r3, r0]
    bl      refs_save
    b       8f
1:  ldr     r3, =AZ
    strh    r1, [r3, r0]
    bl      az_save
    b       8f
3:  bl      lba_why              @ still allowed?
    cmp     r0, #0
    bne     8f
    bl      lb_hdr
    cmp     r0, #0
    beq     8f
    ldr     r3, =LR_ST
    ldrb    r2, [r3]
    cmp     r2, #0
    beq     4f
    ldr     r2, =LR_SLOT
    ldrb    r2, [r2]
    cmp     r1, r2
    bne     4f
    movs    r2, #0               @ stopped, not reset yet: the recorder is ready again
    strb    r2, [r3]
    ldr     r3, =LR_MSG
    strb    r2, [r3]
4:  movs    r1, #0
    movs    r2, #60
5:  str     r1, [r0, r2]
    subs    r2, r2, #4
    bpl     5b
    bl      lr_beep
8:  bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= data =================

stmRec:     .word 1, STM_IX, stmDefault, EE_STORMS
hdRec:      .word 1, HOLD_IX, hdDefault, EE_HOLD
stmDefault: .byte 2
hdDefault:  .byte 1
hdTab:      .byte 10, 15, 20, 25                    @ 0.1 s until the long press
hdStep:     .byte 24, 12, 8, 6                      @ circle positions per tick: 120 / (hdTab - 5)
    .align  2
    .thumb_func
goBackKey:
    push    {r3, lr}
    bl      goBack
    movs    r0, #1
    pop     {r3, pc}

    .thumb_func
    .global stm_open
stm_open:                        @ replaces 'bl STORM_OPEN': our screen without a timeout, never twice on the view stack
    push    {r4, lr}
    ldr     r3, =VIEW_SP
    ldrb    r4, [r3]
    ldr     r3, =VIEW_STACK
    ldr     r0, =stmAlView
    movs    r1, r4
1:  lsls    r2, r1, #2
    ldr     r2, [r3, r2]
    cmp     r2, r0
    beq     9f                   @ still waiting for its key
    subs    r1, r1, #1
    bpl     1b
    cmp     r4, #4               @ deep in a menu: the stock screen (closes after 25 s), an alarm must still fit above
    bhs     2f
    bl      openView
    b       9f
2:  bl      STORM_OPEN
9:  pop     {r4, pc}

    .align  2
    .ltorg

    .align  2
    .global stmWords, stmWordsI, hdWords, t3Words
stmWords:   .word stm2Str, stm3Str, stm4Str, stm5Str, stm6Str
stmWordsI:  .word sti2Str, sti3Str, sti4Str, sti5Str, sti6Str
hdWords:    .word hd10Str, hd15Str, hd20Str, hd25Str
t3Words:    .word offStr, onStr, t3RstStr

    .global stmView, hdView
    GE_VIEW stm, ge_enter_stm, STR_STORMS
stmPanel:   .word 2, nmstmView, stmPanelList, 2
stmPanelList: .word stmTitle, geWord
    GE_VIEW hd, ge_enter_hd, STR_HOLD
hdPanel:    .word 2, nmhdView, hdPanelList, 2
hdPanelList: .word hdTitle, geWord

cfView:     .word nmCfView, cfCh, 0x1e05
cfCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, cfPanel
    .word HND_KEYS,  0, cfKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
cfKeysRef:  .word cfKeys, 4
cfKeys:
    .word pl_enter, 0x01
    .word cf_ok,    0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
cfPanel:    .word 2, nmCfView, cfList, 2
cfList:     .word cfTop, cfMid
    TXTP cfTop, FIELD, STY_TPL_TOP, T_FN, pd_top_r
    TXTP cfMid, FIELD, nxStyMid, T_FN, cf_mid_r

    .global pxView
pxView:     .word nmPxView, pxCh, 7                 @ no automatic return
pxCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, pxPanel
    .word HND_KEYS,  0, pxKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
pxKeysRef:  .word pxKeys, 9
pxKeys:
    .word px_enter, 0x01
    .word px_exit,  0x04
    .word px_next,  0x51
    .word px_up1,   0x40
    .word px_up1,   0x45
    .word px_dn1,   0x48
    .word px_dn1,   0x4d
    .word px_back,  0x59
    .word px_top,   0x5c
pxPanel:    .word 2, nmPxView, pxList, 3
pxList:     .word pxTop, pxSel, pxBot
pxSel:      .word 3, nmPxView, pxSelL, 2, NX_SELI, NX_KIND
pxSelL:     .word pxMid, 0, pxTxt, 1
    TXTP pxTop, FLD_MINUTE, STY_TPL_TOP, T_FN, px_top_r
    TXTP pxMid, FIELD, STY_TPL_BIG_MID, T_FN, px_mid_r
    TXTP pxTxt, FIELD, nxStyMid, T_FN, px_txt_r
    TXTP pxBot, FIELD, STY_TPL_BOTTOM, T_FN, px_bot_r
@ ---- Storm alarm screen: like Turn off? of the alarm, stays until a key ----
    .global stmAlView
stmAlView:  .word nmStmAl, stmAlCh, 5            @ no timeout
stmAlCh:
    .word HND_PANEL, 0, stmAlPanel
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_D
    .word HND_KEYS,  0, stmAlKeysRef
    .word HND_PANEL, 0, PNL_SNZ_FRAME
stmAlKeysRef: .word stmAlKeys, 4
stmAlKeys:
    .word goBackKey, 0x49         @ DOWN
    .word goBackKey, 0x4d
    .word goBackKey, 0x59         @ BACK
    .word goBackKey, 0x51         @ NEXT
stmAlPanel: .word 2, nmStmAl, stmAlList, 3
stmAlList:  .word PNL_CLOCK_SEL, stmAlTop, offBottom
    TXTP stmAlTop, FLD_MINUTE, STY_TPL_TOP, T_STR, stmAlStr

pxTitles:   .word pxT0, pxT1, pxT2, pxT3, pxT4, pxT5

    .global stormSensStr, holdStr, posFixStr
stormSensStr: .asciz "Storm sens."
holdStr:    .asciz "Hold time"
posFixStr:  .asciz "Position fix"
stm2Str:    .asciz "2 hPa"
stm3Str:    .asciz "3 hPa"
stm4Str:    .asciz "4 hPa"
stm5Str:    .asciz "5 hPa"
stm6Str:    .asciz "6 hPa"
sti2Str:    .asciz "0.06 inHg"
sti3Str:    .asciz "0.09 inHg"
sti4Str:    .asciz "0.12 inHg"
sti5Str:    .asciz "0.15 inHg"
sti6Str:    .asciz "0.18 inHg"
hd10Str:    .asciz "1.0 s"
hd15Str:    .asciz "1.5 s"
hd20Str:    .asciz "2.0 s"
hd25Str:    .asciz "2.5 s"
t3RstStr:   .asciz "Reset"
slpStr:     .asciz "Sleep"
pxT0:       .asciz "Aim at A"
pxT1:       .asciz "Aim at B"
pxT2:       .asciz "Map A to B"
pxT3:       .asciz "Dist. A-B"
pxT4:       .asciz "From A"
pxT5:       .asciz "From B"
pxCalStr:   .asciz "Calibrate"
pxAngStr:   .asciz "Bad angle"
pxNoStr:    .asciz "No fix"
pxMiStr:    .asciz "mi"
nmstmView:  .asciz "appStormSensSettingView"
nmhdView:   .asciz "appHoldTimeSettingView"
nmCfView:   .asciz "appDeleteConfirmView"
stmAlStr:   .asciz "Storm alarm"
nmStmAl:    .asciz "appStormAlarmConfirmView"
nmPxView:   .asciz "appPositionFixView"
    .align  2
