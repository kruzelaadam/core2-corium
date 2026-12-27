@ Corium 1.7.3, second part (included from corium.s after corium_h.s):
@   - Stealth: hold UP + LIGHT on the watch face, every sound off until the next hold; dot in the middle of the trend icon
@   - Apps > Pool counter, G-meter, Variometer, Sidereal (+ Polaris)
@   - Apps > Sun & moon (the Sun Compass with a moon page)
@   - Settings > Compass > Steps to go: steps count down to a distance in the COMP mode

@ ---- RAM: second half of the NX_RAM block (zeroed at every start by boot_f) ----
    .equ IR,          NX_RAM+512
    .equ ST_ON,       IR+0            @ u8 1 = Stealth
    .equ ST_GRD,      IR+1            @ u8 1 = UP and LIGHT were held together: their long presses do nothing else
    .equ ST_DOT,      IR+2            @ u8 1 = the dot is drawn
    .equ PL_ODR,      IR+3            @ u8 stock measuring rate of the magnetometer while the pool counter runs, 0 = not changed
    .equ CG_SET,      IR+4            @ u8 AF_RING, not used by Steps to go
    .equ CG_ON,       IR+5            @ u8 1 = counting (COMP is open)
    .equ CG_PWR,      IR+6            @ u8 1 = the step counter runs only for the compass or a log
    .equ CG_DONE,     IR+7            @ u8 1 = the target was reached
    .equ CG_SUM,      IR+8            @ u32 steps since COMP was opened
    .equ CG_PREV,     IR+12           @ u32 step counter a second ago
    .equ PL_LEN,      IR+16           @ u8 Pool counter: length of the pool, m / yd (EE_POOL)
    .equ PL_ST,       IR+17           @ u8 0 no session yet, 1 running, 2 finished
    .equ PL_PG,       IR+18           @ u8 1 = setup (length of the pool)
    .equ PL_SW,       IR+19           @ u8 1 = swimming, 0 = resting
    .equ PL_C,        IR+20           @ u8 samples in the other direction
    .equ PL_IDL,      IR+21           @ u8 samples without a movement
    .equ PL_ACT,      IR+22           @ u8 samples with a movement in a row
    .equ PL_SAV,      IR+23           @ u8 length of the pool as saved
    .equ PL_N,        IR+24           @ u16 lengths
    .equ PL_T,        IR+26           @ u16 half seconds in this length
    .equ PL_THR,      IR+28           @ u16 field difference of a turn, 0.1 uT
    .equ PL_RN,       IR+30           @ u16 samples in the reference of this length
    .equ PL_BEG,      IR+32           @ u32 start, Unix time
    .equ PL_BHM,      IR+36           @ u8[2] start, hour and minute
    .equ PL_EHM,      IR+38           @ u8[2] end
    .equ PL_SEC,      IR+40           @ u32 duration of a finished session
    .equ PL_RST,      IR+44           @ u32 rest since, Unix time
    .equ PL_S,        IR+220          @ s32[6] * 16: smoothed field and smoothed (up x field)
    .equ PL_R,        IR+244          @ s32[6] the same, reference of this length
    .equ PL_M,        IR+268          @ s32[6] reference of the length before
    .equ PL_PA,       IR+84           @ s16[3] last acceleration, 4096 = 1 g
    .equ PL_MV,       IR+92           @ u16 samples with a movement in this length
    .equ PL_NODE,     IR+96           @ u32[4] soft timer node
    .equ I_NODE,      IR+112          @ u32[4] soft timer node: G-meter / Variometer
    .equ GM_CUR,      IR+128          @ u16 0.01 g
    .equ GM_MIN,      IR+130
    .equ GM_MAX,      IR+132
    .equ GM_DIV,      IR+134          @ u8 redraw divider
    .equ GM_ON,       IR+135          @ u8 1 = G-meter open, 2 = Variometer open
    .equ VA_BUF,      IR+136          @ u32[8] last pressures, 0.01 Pa, oldest first
    .equ VA_N,        IR+168          @ u8 how many
    .equ VA_SND,      IR+169          @ u8 1 = beeps when climbing
    .equ VA_CNT,      IR+170          @ u8 beep divider
    .equ SD_PG,       IR+171          @ u8 Sidereal: 0 time, 1 Polaris
    .equ VA_V,        IR+172          @ s32 vertical speed, mm/s
    .equ MO_PG,       IR+177          @ u8 Sun & moon: 0 sun, 1 moon
    .equ MO_OK,       IR+176          @ u8 1 moon up, 0 below, 2 no date
    .equ MO_AZ,       IR+178          @ u16 degrees
    .equ MO_ALT,      IR+180          @ s16 0.1 degree
    .equ SU_ALT,      IR+182          @ s16 0.1 degree
    .equ AS_D,        IR+184          @ u32 days since 2000-01-01, UTC } together
    .equ AS_S,        IR+188          @ u32 second of the day          }
    .equ AS_V,        IR+192          @ u32[4] moon: D, M, M', F (2^32 = a full turn)
    .equ AS_LST,      IR+208          @ u32 local sidereal time (2^32 = 24 h)
    .equ AS_H,        IR+212          @ u32 hour angle of Polaris
    .equ PO_IDX,      IR+216          @ u8 Polaris on the circle, 0..119

    .equ GO_IDX,      6               @ COMP bottom row: Steps to go
    .equ GOS_IDX,     5               @ the same, compass asleep
    .equ PL_MIN,      10
    .equ PL_MAX,      200
    .equ PL_TMIN,     20              @ half seconds: no length is shorter
    .equ PL_IDLN,     16              @ half seconds without a movement = resting
    .equ PL_SH,       3               @ smoothing: 2^3 samples = 4 s
    .equ MAG_ODR_LOW, 8               @ BMM350: 6.25 Hz, a quarter of the stock 25 Hz
    .equ PL_CN,       6               @ half seconds in the other direction = a turn
    .equ G_LSB,       4096            @ motion sensor at 8 g
    .equ VA_NS,       8

    .text
    .align  2
    .thumb_func
boot_i:                          @ from boot_h, NX_RAM is zero
    push    {r4, lr}
    bl      k_boot
    ldr     r0, =plRec
    bl      persLoad
    ldr     r3, =PL_LEN
    ldrb    r0, [r3]
    mov     r1, r0
    subs    r1, #PL_MIN
    cmp     r1, #PL_MAX-PL_MIN
    bls     2f
    movs    r0, #25
    strb    r0, [r3]
2:  strb    r0, [r3, #PL_SAV-PL_LEN]
    pop     {r4, pc}

    .thumb_func
i_tick:                          @ 1 s, from dst_main (main context)
    push    {r4, lr}
    bl      st_poll
    bl      st_tick
    bl      k_tick
    bl      k_ge_tick
    ldr     r0, =suView
    bl      top_is
    cmp     r0, #0
    beq     1f
    bl      hb_redraw
1:  ldr     r0, =stCfView        @ its two texts take turns
    bl      top_is
    cmp     r0, #0
    beq     3f
    bl      hb_redraw
3:  ldr     r0, =siView
    bl      top_is
    cmp     r0, #0
    beq     2f
    bl      si_calc
    bl      hb_redraw
2:  pop     {r4, pc}

@ ================= Apps > Alarm =================
@ A siren for the people around: random tones near the loudest frequency of the buzzer at full volume, also in Stealth, and the red
@ backlight at full, 2.5 flashes a second. Asks first, runs until the view is left. An alarm on top pauses it.

    .equ AF_RING,     IR+4            @ u8 not 0: an alarm rang since the siren started (al_light)
    .equ AF_SEED,     VA_BUF          @ u32 } shared with the Variometer
    .equ AF_CNT,      VA_BUF+4        @ u8  } 0.1 s
    .equ AF_VOL,      VA_BUF+5        @ u8  } Volume and Fade as set
    .equ AF_FADE,     VA_BUF+6        @ u8  }

    .thumb_func
af_cb:                           @ soft timer, every 0.1 s
    push    {r4, r5, lr}
    ldr     r4, =AF_SEED
    ldr     r5, [r4]
    ldr     r0, =1664525
    muls    r5, r0
    adds    r5, r5, #1
    str     r5, [r4]
    ldrb    r0, [r4, #AF_CNT-AF_SEED]
    adds    r0, r0, #1
    strb    r0, [r4, #AF_CNT-AF_SEED]
    lsls    r0, r0, #30
    bmi     1f
    bl      lightOn
    b       2f
1:  bl      lightOff
2:  ldr     r3, =BZ_ON
    ldrb    r0, [r3, #SND_BUSY-BZ_ON]   @ a key tone
    cmp     r0, #0
    bne     9f
    lsls    r0, r5, #1
    lsrs    r0, r0, #21          @ 0..2047 -> 2496..4543 Hz, the low bits of the generator are poor
    movs    r1, #156
    lsls    r1, r1, #4
    adds    r0, r0, r1
    bl      BZ_TONE
    ldr     r3, =BZ_ON           @ BZ_START of a running buzzer switches off its supply (P54..P56): silence
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    bl      BZ_START
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
af_enter:                        @ confirmed, or the alarm on top was closed
    push    {r4, lr}
    ldr     r3, =GM_ON
    ldrb    r0, [r3]
    cmp     r0, #3
    beq     9f
    movs    r0, #3
    strb    r0, [r3]
    ldr     r3, =AF_RING
    movs    r0, #0
    strb    r0, [r3]
    ldr     r4, =AF_SEED         @ the generator goes on from whatever is there
    ldr     r3, =VOL
    ldrb    r0, [r3]
    strb    r0, [r4, #AF_VOL-AF_SEED]
    movs    r0, #9
    strb    r0, [r3]
    ldr     r3, =FADE
    ldrb    r0, [r3]
    strb    r0, [r4, #AF_FADE-AF_SEED]
    movs    r0, #1
    strb    r0, [r3]
    bl      tone_cal_hook
    ldr     r3, =IOSC_HZ
    str     r0, [r3]
    bl      fl_full
    movs    r0, #1
    bl      COLOR_APPLY
    ldr     r1, =af_cb
    movs    r2, #1
    bl      i_timer
9:  bl      hb_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
af_exit:
    push    {r4, lr}
    ldr     r4, =GM_ON
    ldrb    r0, [r4]
    cmp     r0, #3
    bne     9f
    movs    r0, #0
    strb    r0, [r4]
    ldr     r0, =I_NODE
    bl      TMR_STOP
    ldr     r3, =BZ_ON
    ldrb    r0, [r3, #SND_BUSY-BZ_ON]
    cmp     r0, #0
    bne     1f
    bl      BZ_STOP
1:  bl      fl_full
    movs    r0, #0
    ldr     r3, =FL_LIT
    strb    r0, [r3]
    ldr     r3, =FL_ON
    strb    r3, [r3]             @ not 0
    bl      fl_off               @ dark, the set level and colour
    ldr     r4, =AF_SEED
    ldrb    r0, [r4, #AF_VOL-AF_SEED]
    ldr     r3, =VOL
    strb    r0, [r3]
    ldrb    r0, [r4, #AF_FADE-AF_SEED]
    ldr     r3, =FADE
    strb    r0, [r3]
    ldr     r3, =AF_RING         @ an alarm on top: it was lit before its screen opened, light again
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      al_light
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
af_mid_r:                        @ T_FN: "Start?" / "WARNING"
    push    {lr}
    ldr     r3, =GM_ON
    ldrb    r3, [r3]
    ldr     r0, =acStr
    cmp     r3, #3
    bne     1f
    ldr     r0, =afWarnStr
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
af_yes:
    push    {lr}
    ldr     r0, =afView
    bl      REPLACE_VIEW
    movs    r0, #1
    pop     {pc}

    .align  2
    .ltorg

@ ================= Stealth =================
@ UP and LIGHT held together on the watch face: DOWN_HOLD state 7 with the usual circle; full = on / off.
@ Every sound goes through the buzzer start of the player (st_bz) or the metronome; the sound settings stay as they are.

    .thumb_func
st_both:                         @ -> r0 = 1: UP and LIGHT are held on the watch face, buttons not locked
    push    {lr}
    bl      face_on
    cmp     r0, #0
    beq     1f
    ldr     r3, =KEYLOCK
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    bl      held_mask
    subs    r0, #HOLD_UP+HOLD_LIGHT
    rsbs    r1, r0, #0
    adcs    r0, r1
1:  pop     {pc}
2:  movs    r0, #0
    pop     {pc}

    .thumb_func
st_begin:                        @ start the circle, or restart the one of UP / LIGHT alone
    push    {r4, lr}
    ldr     r4, =DOWN_HOLD
    ldrb    r1, [r4]
    cmp     r1, #7
    beq     9f
    cmp     r1, #0
    beq     1f
    cmp     r1, #5
    blo     9f                   @ another hold is running
1:  movs    r0, #1
    ldr     r3, =ST_GRD
    strb    r0, [r3]
    movs    r0, #0
    ldr     r3, =CPROG
    strb    r0, [r3]
    movs    r0, #7
    strb    r0, [r4]
    cmp     r1, #0
    bne     9f
    bl      crownStart
9:  pop     {r4, pc}

    .thumb_func
st_poll:                         @ 1 s: both pressed within the same scan give no key event at all
    push    {r4, lr}
    ldr     r4, =ST_GRD
    ldrb    r0, [r4]
    cmp     r0, #0
    bne     1f
    bl      st_both
    cmp     r0, #0
    beq     9f
    bl      st_begin
    b       9f
1:  bl      held_mask            @ released: forget them a second later, after their release events
    cmp     r0, #0
    bne     9f
    ldrb    r0, [r4]
    adds    r0, r0, #1
    cmp     r0, #3
    blo     2f
    movs    r0, #0
2:  strb    r0, [r4]
9:  pop     {r4, pc}

    .thumb_func
st_key:                          @ from cave, r0 = key -> r0 = 1: the key belongs to Stealth
    push    {r4, lr}
    mov     r4, r0
    subs    r0, #0x40
    cmp     r0, #5
    bhi     8f
    cmp     r0, #0
    bne     2f
    bl      st_both              @ UP pressed
    cmp     r0, #0
    beq     1f
    bl      st_begin
    b       7f
1:  ldr     r3, =ST_GRD
    strb    r0, [r3]
    b       8f
2:  ldr     r3, =ST_GRD          @ UP released, held
    ldrb    r0, [r3]
    pop     {r4, pc}
7:  movs    r0, #1
    pop     {r4, pc}
8:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
    .global st_lock
st_lock:                         @ first entry of lockKeys (0x64): the stock lock, unless UP was held too
    ldr     r3, =ST_GRD
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     1f
    ldr     r3, =LOCK_TOGGLE+1
    bx      r3
1:  movs    r0, #1
    bx      lr

    .thumb_func
st_done:                         @ the circle is full: ask, both for on and off, as in the settings
    push    {r4, lr}
    movs    r3, #1               @ with a hidden trend nothing would wipe the dot under the question
    bl      st_put
    ldr     r0, =stCfView
    bl      openView
    pop     {r4, pc}

    .thumb_func
st_flip:                         @ on <-> off
    push    {r4, lr}
    ldr     r3, =ST_ON
    ldrb    r4, [r3]
    movs    r0, #1
    eors    r4, r0
    strb    r4, [r3]
    cmp     r4, #0
    beq     1f
    bl      snd_stop
    b       9f
1:  bl      lr_beep
9:  ldr     r3, =LCOLOR_SET
    ldrb    r0, [r3]
    bl      st_col               @ red while it is on, then the set colour again
    pop     {r4, pc}

    .thumb_func
    .global st_col
st_col:                          @ replaces bl COLOR_APPLY(r0 = 1 red, 0 green): Stealth is always red, the setting stays as it is
    ldr     r3, =ST_ON
    ldrb    r3, [r3]
    cmp     r3, #0
    beq     1f
    movs    r0, #1
1:  ldr     r3, =COLOR_APPLY+1
    bx      r3

    .thumb_func
ge_enter_stl:                    @ Settings > General > Stealth
    movs    r0, #26
    ldr     r3, =ge_enter+1
    bx      r3

    .thumb_func
st_ge_ok:                        @ NEXT in Settings > General > Stealth: a change asks first
    push    {lr}
    ldr     r3, =GE_EDIT
    ldrb    r0, [r3]
    ldr     r3, =ST_ON
    ldrb    r1, [r3]
    cmp     r0, r1
    beq     2f
    ldr     r0, =stCfView
    bl      REPLACE_VIEW
    pop     {pc}
    .thumb_func
st_cf_ok:                        @ confirmed
    push    {lr}
    bl      st_flip
2:  bl      goBack
    bl      st_tick              @ on the face again: the dot comes or goes at once
    movs    r0, #1
    pop     {pc}

    .thumb_func
st_cf_ent:
    movs    r0, #FIELD
    push    {lr}
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
st_cf_t:                         @ T_FN: title, "Stealth on?" / "Stealth off?"
    push    {lr}
    ldr     r3, =ST_ON
    ldrb    r0, [r3]
    ldr     r1, =stCfStr
    cmp     r0, #0
    beq     1f
    ldr     r1, =stOfStr
    b       1f
    .thumb_func
st_cf_r:                         @ T_FN: "No sounds" / "No alarms" take turns, "Sounds on" before it goes off
    push    {lr}
    bl      ph2
    ldr     r3, =ST_ON
    ldrb    r3, [r3]
    ldr     r1, =stSnStr
    cmp     r3, #0
    bne     1f
    ldr     r1, =stNoSStr
    cmp     r0, #0
    beq     1f
    ldr     r1, =stNoAStr
1:  mov     r0, r1
    bl      ae_puts
    pop     {pc}

    .thumb_func
st_tick:                         @ dot in the middle of the trend icon, blinking every second
    push    {r4, lr}
    bl      face_on
    ldr     r4, =ST_DOT
    cmp     r0, #0
    beq     9f                   @ ST_DOT stays: back on the face the dot is cleared if Stealth went off meanwhile
    ldr     r3, =ST_ON
    ldrb    r0, [r3]
    ldrb    r1, [r4]
    cmp     r0, #0
    bne     2f
    cmp     r1, #0
    beq     9f
    strb    r0, [r4]
    movs    r3, #1               @ off: clear it, the trend icon comes back
    bl      st_put
    ldr     r0, =trSel
    movs    r1, #1
    bl      panelSet
    pop     {r4, pc}
2:  movs    r0, #1
    strb    r0, [r4]
    ldr     r3, =TIME
    ldrb    r3, [r3, #6]
    ands    r3, r0
    bl      st_put
9:  pop     {r4, pc}

    .thumb_func
st_put:                          @ r3 = 0 set, 1 clear
    push    {lr}
    ldr     r0, =stDot
    movs    r1, #0
    movs    r2, #1
    bl      RING_ARC
    pop     {pc}

    .thumb_func
    .global st_light
st_light:                        @ the light of an event (raise to wake, the end of an alert): none in Stealth. Buttons light it as usual
    ldr     r3, =ST_ON
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     1f
    ldr     r3, =LIGHT_ON_TMR+1
    bx      r3
1:  bx      lr

    .thumb_func
    .global st_bz
st_bz:                           @ replaces bl BZ_START in the sound player
    ldr     r3, =ST_ON
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     1f
    ldr     r3, =BZ_START+1
    bx      r3
1:  bx      lr

    .align  2
    .ltorg
stDot:      .word 1, stDotPt
stDotPt:    .byte 20, 1, 0, 0

@ ================= Compass > Steps to go =================
@ corium_k.c. Counts while the COMP mode is open, also asleep and under a pop-up. Without the user's own step counter the motion sensor's
@ counter is switched on for that time only (st_power); a recording altitude log does the same.

    .thumb_func
st_power:                        @ step counter off: the sensor counts only while an altitude log records or COMP counts to a target
    push    {r4, r5, lr}
    ldr     r4, =CG_SET
    ldr     r3, =STEPS_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #0               @ the user's own counter: it stays on
    strb    r0, [r4, #CG_PWR-CG_SET]
    b       9f
1:  ldrb    r5, [r4, #CG_ON-CG_SET]
    ldr     r3, =LR_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     2f
    bl      lr_hdr
    ldrb    r0, [r0, #LH_FL]
    lsls    r0, r0, #28
    bmi     2f                   @ depth log: no steps
    movs    r5, #1
2:  cmp     r5, #0
    beq     3f
    ldr     r3, =STEP_CL_ON
    ldrb    r0, [r3]
    strb    r5, [r4, #CG_PWR-CG_SET]
    cmp     r0, #0
    bne     9f
    b       4f
3:  ldrb    r0, [r4, #CG_PWR-CG_SET]
    cmp     r0, #0
    beq     9f
    strb    r5, [r4, #CG_PWR-CG_SET]
4:  mov     r0, r5
    bl      STEP_CL
9:  pop     {r4, r5, pc}

    .thumb_func
    .global cs_rows_hook
cs_rows_hook:                    @ replaces bl CS_ROWS_INIT: one more row
    push    {r4, lr}
    bl      CS_ROWS_INIT
    ldr     r3, =ROWS_OBJ
    ldr     r1, =K_GO            @ the last row only with Steps to go on: the stock cycler asks no filter here
    ldrh    r1, [r1]
    movs    r0, #GOS_IDX
    cmp     r1, #0
    beq     1f
    adds    r0, #1
1:  strb    r0, [r3, #7]
    pop     {r4, pc}

    .thumb_func
m_yd:                            @ prints " m" / " yd"
    push    {lr}
    ldr     r0, =spMStr
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =spYdStr
1:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

@ ================= Apps > Pool counter =================
@ Twice a second: the magnetic field in the watch's own axes, smoothed over the strokes, against the same average earlier in
@ this length. The other direction in the pool turns the horizontal part round, so the difference jumps after a turn. When the
@ arm goes all the way round, the part along the lane averages out; the vector product with the acceleration (up) keeps it.
@ Fixed offsets of the compass cancel out: no calibration needed. The motion sensor tells swimming from resting at the wall.

    .thumb_func
pl_min:                          @ -> r0 = shortest length in half seconds: 2 m/s, at least 10 s
    ldr     r3, =PL_LEN
    ldrb    r0, [r3]
    cmp     r0, #PL_TMIN
    bhs     1f
    movs    r0, #PL_TMIN
1:  bx      lr

    .thumb_func
pl_full:                         @ r0 = half seconds -> r0 = 1: long enough for a length, and swum at least half of the time
    push    {r4, lr}
    mov     r4, r0
    bl      pl_min
    cmp     r4, r0
    blt     1f
    ldr     r3, =PL_MV
    ldrh    r0, [r3]
    lsls    r0, r0, #1
    cmp     r0, r4
    blt     1f
    movs    r0, #1
    pop     {r4, pc}
1:  movs    r0, #0
    pop     {r4, pc}

    .global pool_step
    .thumb_func
pool_step:                       @ r0 = &s16 field[3] (0.1 uT), r1 = 1 when the arm moved -> r0 = 1: a length was added
    push    {r4, r5, r6, r7, lr}
    mov     r5, r0
    mov     r6, r1
    ldr     r4, =PL_LEN
    movs    r7, #0               @ result
    ldrh    r0, [r4, #PL_T-PL_LEN]
    adds    r0, r0, #1
    lsrs    r1, r0, #16
    bne     1f
    strh    r0, [r4, #PL_T-PL_LEN]
1:  ldrb    r0, [r4, #PL_SW-PL_LEN]
    cmp     r0, #0
    bne     3f
    movs    r0, #0               @ ---- resting: 2 s of movement start a length ----
    cmp     r6, #0
    beq     2f
    ldrb    r0, [r4, #PL_ACT-PL_LEN]
    adds    r0, r0, #1
2:  strb    r0, [r4, #PL_ACT-PL_LEN]
    cmp     r0, #4
    blo     20f
    strh    r0, [r4, #PL_T-PL_LEN]
    ldr     r3, =PL_MV
    strh    r0, [r3]
    movs    r0, #1
    strb    r0, [r4, #PL_SW-PL_LEN]
    movs    r0, #0
    strb    r0, [r4, #PL_IDL-PL_LEN]
    strb    r0, [r4, #PL_C-PL_LEN]
    strb    r0, [r4, #PL_ACT-PL_LEN]
    strh    r0, [r4, #PL_RN-PL_LEN]
    ldr     r3, =PL_M            @ after a rest the direction is not known
    str     r0, [r3]
    str     r0, [r3, #4]
    str     r0, [r3, #8]
20: b       9f
3:  movs    r0, #0               @ ---- swimming ----
    cmp     r6, #0
    beq     30f
    ldr     r3, =PL_MV
    ldrh    r1, [r3]
    adds    r1, r1, #1
    strh    r1, [r3]
    ldrb    r0, [r4, #PL_IDL-PL_LEN]
    subs    r0, r0, #2           @ a single movement at the wall does not end the rest
    bpl     4f
    movs    r0, #0
    b       4f
30: ldrb    r0, [r4, #PL_IDL-PL_LEN]
    adds    r0, r0, #1
4:  strb    r0, [r4, #PL_IDL-PL_LEN]
    cmp     r0, #PL_IDLN
    blo     5f
    movs    r0, #0               @ at the wall: that was the end of a length, unless it was only just counted as a turn
    strb    r0, [r4, #PL_SW-PL_LEN]
    strb    r0, [r4, #PL_ACT-PL_LEN]
    ldrh    r0, [r4, #PL_T-PL_LEN]
    subs    r0, #PL_IDLN
    bl      pl_full
    cmp     r0, #0
    beq     40f
    bl      pl_inc
    movs    r7, #1
40: b       9f
5:  ldrh    r6, [r4, #PL_RN-PL_LEN]
    adds    r0, r6, #1           @ r6 = samples before this one
    lsrs    r1, r0, #16
    bne     6f
    strh    r0, [r4, #PL_RN-PL_LEN]
6:  mov     r0, r5
    mov     r1, r6
    bl      pl_mean
    cmp     r6, #10              @ 5 s: the average has settled, it is the reference now
    blo     9f
    bhi     10f
    bl      pl_ref
    b       9f
10: ldr     r0, =PL_R
    bl      pl_dist
    ldrh    r1, [r4, #PL_THR-PL_LEN]
    cmp     r0, r1
    bhi     12f
    movs    r0, #0               @ the same direction: the reference follows slowly
    strb    r0, [r4, #PL_C-PL_LEN]
    ldr     r3, =PL_S
    movs    r2, #6
11: ldr     r0, [r3]
    ldr     r1, [r3, #24]        @ PL_R
    subs    r0, r0, r1
    asrs    r0, r0, #5
    adds    r0, r0, r1
    str     r0, [r3, #24]
    adds    r3, r3, #4
    subs    r2, r2, #1
    bne     11b
    cmp     r6, #26              @ size of the last turn: half of it is the limit from now on
    bne     9f
    bl      pl_learn
    b       9f
12: ldrb    r0, [r4, #PL_C-PL_LEN]
    adds    r0, r0, #1
    cmp     r0, #250
    bhs     13f
    strb    r0, [r4, #PL_C-PL_LEN]
13: cmp     r0, #PL_CN
    blo     9f
    ldrh    r0, [r4, #PL_T-PL_LEN]
    bl      pl_full
    cmp     r0, #0
    beq     9f
    ldr     r3, =PL_R            @ ---- turn ----
    movs    r2, #6
14: ldr     r0, [r3]
    str     r0, [r3, #24]        @ PL_M
    adds    r3, r3, #4
    subs    r2, r2, #1
    bne     14b
    ldrb    r0, [r4, #PL_C-PL_LEN]
    strh    r0, [r4, #PL_T-PL_LEN]
    ldr     r3, =PL_MV
    strh    r0, [r3]
    movs    r0, #0
    strb    r0, [r4, #PL_C-PL_LEN]
    movs    r0, #4               @ 3 s more before the average counts as the new direction
    strh    r0, [r4, #PL_RN-PL_LEN]
    bl      pl_inc
    movs    r7, #1
9:  mov     r0, r7
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
pl_inc:                          @ one more length
    ldr     r3, =PL_N
    ldrh    r0, [r3]
    ldr     r1, =9999
    cmp     r0, r1
    bhs     1f
    adds    r0, r0, #1
    strh    r0, [r3]
1:  bx      lr

    .thumb_func
pl_ref:                          @ R = S
    push    {r4, lr}
    ldr     r3, =PL_S
    mov     r4, r3
    adds    r4, #24
    ldmia   r3!, {r0, r1, r2}
    stmia   r4!, {r0, r1, r2}
    ldmia   r3!, {r0, r1, r2}
    stmia   r4!, {r0, r1, r2}
    pop     {r4, pc}

    .thumb_func
pl_mean:                         @ r0 = &field, r1 = samples before: S += (new - S) / 8, the first sample as it is
    push    {r4, r5, r6, r7, lr}
    sub     sp, #12
    str     r1, [sp]
    mov     r4, r0
    ldr     r5, =PL_PA
    ldr     r6, =PL_S
    movs    r7, #0
1:  ldrsh   r0, [r4, r7]
    lsls    r0, r0, #4
    bl      pl_ema
    adds    r7, r7, #2
    cmp     r7, #6
    blo     1b
    movs    r7, #0               @ k = 0, 2, 4: a[k+1] * b[k+2] - a[k+2] * b[k+1]
2:  mov     r2, r7
    adds    r2, r2, #2
    cmp     r2, #6
    blo     3f
    movs    r2, #0
3:  mov     r3, r2
    adds    r3, r3, #2
    cmp     r3, #6
    blo     4f
    movs    r3, #0
4:  ldrsh   r0, [r5, r2]
    ldrsh   r1, [r4, r3]
    muls    r0, r1
    str     r0, [sp, #4]
    ldrsh   r0, [r5, r3]
    ldrsh   r1, [r4, r2]
    muls    r1, r0
    ldr     r0, [sp, #4]
    subs    r0, r0, r1
    asrs    r0, r0, #8           @ / 4096 * 16
    bl      pl_ema
    adds    r7, r7, #2
    cmp     r7, #6
    blo     2b
    add     sp, #12
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
pl_ema:                          @ r0 = new value, r6 = &S (moves on), [sp] = samples before
    ldr     r1, [r6]
    ldr     r2, [sp]
    cmp     r2, #0
    beq     1f
    subs    r0, r0, r1
    asrs    r0, r0, #PL_SH
    adds    r0, r0, r1
1:  stmia   r6!, {r0}
    bx      lr

    .thumb_func
pl_dist:                         @ r0 = &vector * 16 -> r0 = |S - vector|, 0.1 uT
    push    {r4, r5, lr}
    ldr     r3, =PL_S
    movs    r4, #6
    movs    r5, #0
1:  ldr     r1, [r3]
    ldr     r2, [r0]
    subs    r1, r1, r2
    asrs    r1, r1, #4
    muls    r1, r1
    adds    r5, r5, r1
    adds    r3, r3, #4
    adds    r0, r0, #4
    subs    r4, r4, #1
    bne     1b
    mov     r0, r5
    bl      lv_isqrt
    pop     {r4, r5, pc}

    .thumb_func
pl_learn:                        @ limit = half of the difference between the two directions, 12 .. 25 uT
    push    {lr}
    ldr     r3, =PL_M
    ldr     r0, [r3]
    ldr     r1, [r3, #4]
    orrs    r0, r1
    ldr     r1, [r3, #8]
    orrs    r0, r1
    beq     9f                   @ no length before this one
    ldr     r0, =PL_M
    bl      pl_dist
    lsrs    r0, r0, #1
    cmp     r0, #120
    bhs     1f
    movs    r0, #120
1:  cmp     r0, #250
    bls     2f
    movs    r0, #250
2:  ldr     r3, =PL_THR
    strh    r0, [r3]
9:  pop     {pc}

    .align  2
    .ltorg

    .thumb_func
in_stack:                        @ r0 = view -> r0 = 1 while it is open, also under another one
    push    {r4, lr}
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    sxtb    r1, r1
    ldr     r3, =VIEW_STACK
1:  cmp     r1, #0
    blt     8f
    lsls    r2, r1, #2
    ldr     r4, [r3, r2]
    cmp     r4, r0
    beq     7f
    subs    r1, r1, #1
    b       1b
7:  movs    r0, #1
    pop     {r4, pc}
8:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
acc_read:                        @ r0 = &40 B buffer: zeroed, acceleration s16[3] at its start -> r0 = 1, 0 when the sensor is not ready
    push    {r4, lr}
    mov     r4, r0
    ldr     r3, =IMU_READY
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    movs    r1, #0
    movs    r2, #36
1:  str     r1, [r4, r2]
    subs    r2, r2, #4
    bpl     1b
    mov     r0, r4
    ldr     r1, =IMU_DEV
    ldr     r3, =IMU_READ + 1
    blx     r3
    movs    r0, #1
9:  pop     {r4, pc}

    .thumb_func
pool_cb:                         @ soft timer, 0.5 s; returns the next period, 0 stops
    push    {r4, r5, r6, lr}
    sub     sp, #40
    ldr     r4, =PL_LEN
    ldrb    r0, [r4, #PL_ST-PL_LEN]
    cmp     r0, #1
    bne     8f
    ldr     r0, =poolView
    bl      in_stack
    cmp     r0, #0
    bne     1f
    bl      pool_end             @ the app was left: the session ends
    b       8f
1:  ldr     r3, =CS_CTR          @ the compass sensor must not fall asleep
    movs    r0, #0
    str     r0, [r3]
    ldr     r3, =CS_RUN
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    bl      mf_wake
2:  movs    r5, #1               @ r5 = moved
    mov     r0, sp
    bl      acc_read
    cmp     r0, #0
    beq     4f
    movs    r5, #0
    movs    r6, #0
    ldr     r3, =PL_PA
    mov     r2, sp
3:  ldrh    r0, [r2]
    ldrh    r1, [r3]
    strh    r0, [r3]
    sxth    r0, r0
    sxth    r1, r1
    subs    r0, r0, r1
    bpl     31f
    rsbs    r0, r0, #0
31: adds    r5, r5, r0
    adds    r3, r3, #2
    adds    r2, r2, #2
    adds    r6, r6, #1
    cmp     r6, #3
    blo     3b
    ldr     r0, =G_LSB/8
    subs    r0, r0, r5           @ over 1/8 g of change: moved
    lsrs    r5, r0, #31
4:  ldrb    r6, [r4, #PL_SW-PL_LEN]
    ldr     r0, =MAG_XYZ
    mov     r1, r5
    bl      pool_step
    ldrb    r1, [r4, #PL_SW-PL_LEN]
    cmp     r1, r6
    beq     5f
    push    {r1}
    bl      ep_calc              @ rest began PL_IDLN samples ago
    subs    r0, #PL_IDLN/2
    ldr     r3, =PL_RST
    str     r0, [r3]
    pop     {r1}
5:  ldr     r0, =poolView
    bl      top_is
    cmp     r0, #0
    beq     6f
    bl      hb_redraw
6:  movs    r0, #5
    add     sp, #40
    pop     {r4, r5, r6, pc}
8:  movs    r0, #0
    add     sp, #40
    pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

    .thumb_func
pool_start:
    push    {r4, lr}
    ldr     r4, =PL_LEN
    ldrb    r0, [r4]             @ remember the pool
    ldrb    r1, [r4, #PL_SAV-PL_LEN]
    cmp     r0, r1
    beq     1f
    strb    r0, [r4, #PL_SAV-PL_LEN]
    ldr     r0, =plRec
    bl      persSave
1:  movs    r0, #0
    ldr     r3, =PL_SW
    movs    r2, #0
2:  strb    r0, [r3, r2]         @ PL_SW .. PL_ACT
    adds    r2, r2, #1
    cmp     r2, #4
    blo     2b
    ldr     r3, =PL_N
    strh    r0, [r3]
    strh    r0, [r3, #PL_T-PL_N]
    strh    r0, [r3, #PL_RN-PL_N]
    ldr     r3, =PL_M
    str     r0, [r3]
    str     r0, [r3, #4]
    str     r0, [r3, #8]
    strb    r0, [r4, #PL_PG-PL_LEN]
    movs    r0, #160
    ldr     r3, =PL_THR
    strh    r0, [r3]
    movs    r0, #1
    strb    r0, [r4, #PL_ST-PL_LEN]
    bl      ep_calc
    ldr     r3, =PL_BEG
    str     r0, [r3]
    str     r0, [r3, #PL_RST-PL_BEG]
    ldr     r3, =PL_BHM
    bl      pl_now
    movs    r0, #1
    bl      lv_power
    ldr     r3, =CS_RUN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      CS_STOP              @ it may still run for something else, with the stock rate
1:  movs    r0, #1
    bl      mag_rate
    bl      mf_enter             @ compass sensor on, as Mag. field does
    ldr     r0, =PL_NODE
    ldr     r1, =nmPoolView
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    ldr     r1, =pool_cb
    str     r1, [r0, #8]
    movs    r1, #5
    bl      TMR_START
    pop     {r4, pc}

    .thumb_func
pl_now:                          @ r3 = &u8[2]: hour and minute
    ldr     r2, =TIME
    ldrb    r0, [r2, #4]
    strb    r0, [r3]
    ldrb    r0, [r2, #5]
    strb    r0, [r3, #1]
    bx      lr

    .thumb_func
pool_end:                        @ stop: the length being swum counts when it is long enough
    push    {r4, lr}
    ldr     r4, =PL_LEN
    ldrb    r0, [r4, #PL_ST-PL_LEN]
    cmp     r0, #1
    bne     9f
    movs    r0, #2
    strb    r0, [r4, #PL_ST-PL_LEN]
    ldrb    r0, [r4, #PL_SW-PL_LEN]
    cmp     r0, #0
    beq     1f
    ldrh    r0, [r4, #PL_T-PL_LEN]
    bl      pl_full
    cmp     r0, #0
    beq     1f
    bl      pl_inc
1:  bl      pl_secs
    ldr     r3, =PL_SEC
    str     r0, [r3]
    ldr     r3, =PL_EHM
    bl      pl_now
    ldr     r0, =PL_NODE
    bl      TMR_STOP
    bl      mf_exit
    movs    r0, #0
    bl      mag_rate
    movs    r0, #0
    bl      lv_power
9:  pop     {r4, pc}

    .thumb_func
mag_rate:                        @ r0 = 1 / 0: slow measuring for the pool, from the next start of the sensor on
    ldr     r3, =MAG_CFG
    ldr     r2, =PL_ODR
    cmp     r0, #0
    beq     1f
    ldrb    r1, [r3]
    movs    r0, #MAG_ODR_LOW
    cmp     r1, r0
    bhs     2f                   @ it is as slow already
    strb    r1, [r2]
    strb    r0, [r3]
    bx      lr
1:  ldrb    r1, [r2]
    strb    r0, [r2]
    cmp     r1, #0
    beq     2f
    strb    r1, [r3]
2:  bx      lr

    .thumb_func
pl_secs:                         @ -> r0 = seconds since the start
    push    {lr}
    bl      ep_calc
    ldr     r3, =PL_BEG
    ldr     r1, [r3]
    subs    r0, r0, r1
    bpl     1f
    movs    r0, #0               @ the clock was set back
1:  pop     {pc}

    .align  2
    .ltorg

    .thumb_func
pool_enter:                      @ 0x05 opened
    push    {lr}
    ldr     r3, =PL_LEN
    ldrb    r1, [r3, #PL_ST-PL_LEN]
    movs    r0, #0
    cmp     r1, #0
    bne     1f
    movs    r0, #1
1:  strb    r0, [r3, #PL_PG-PL_LEN]
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
pool_next:                       @ start / stop; a finished session: to the setup
    push    {r4, lr}
    ldr     r4, =PL_LEN
    ldrb    r0, [r4, #PL_ST-PL_LEN]
    cmp     r0, #1
    bne     1f
    bl      pool_end
    b       9f
1:  ldrb    r0, [r4, #PL_PG-PL_LEN]
    cmp     r0, #0
    bne     2f
    movs    r0, #1
    strb    r0, [r4, #PL_PG-PL_LEN]
    b       9f
2:  bl      pool_start
9:  bl      hb_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pool_back:
    push    {lr}
    ldr     r3, =PL_LEN
    ldrb    r0, [r3, #PL_PG-PL_LEN]
    ldrb    r1, [r3, #PL_ST-PL_LEN]
    cmp     r0, #0
    beq     1f
    cmp     r1, #2               @ from the setup back to the last session
    bne     1f
    movs    r0, #0
    strb    r0, [r3, #PL_PG-PL_LEN]
    bl      hb_redraw
    b       9f
1:  bl      pool_end
    bl      goBack
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
pool_top:
    push    {lr}
    bl      pool_end
    bl      goTop
    movs    r0, #1
    pop     {pc}

    .thumb_func
pool_up:                         @ pressed
    movs    r0, #1
    movs    r1, #0
    b       pool_ud
    .thumb_func
pool_up_r:                       @ held
    movs    r0, #1
    movs    r1, #1
    b       pool_ud
    .thumb_func
pool_dn:
    movs    r0, #0
    mvns    r0, r0
    movs    r1, #0
    b       pool_ud
    .thumb_func
pool_dn_r:
    movs    r0, #0
    mvns    r0, r0
    movs    r1, #1
pool_ud:
    push    {r4, lr}
    ldr     r4, =PL_LEN
    ldrb    r2, [r4, #PL_PG-PL_LEN]
    cmp     r2, #0
    bne     2f
    cmp     r1, #0               @ correction of the count: one press, one length
    bne     9f
    ldr     r3, =PL_N
    ldrh    r1, [r3]
    adds    r0, r0, r1
    bmi     9f
    ldr     r1, =9999
    cmp     r0, r1
    bhi     9f
    strh    r0, [r3]
    b       8f
2:  ldrb    r1, [r4]
    adds    r0, r0, r1
    cmp     r0, #PL_MIN
    bge     3f
    movs    r0, #PL_MAX
3:  cmp     r0, #PL_MAX
    ble     4f
    movs    r0, #PL_MIN
4:  strb    r0, [r4]
8:  bl      hb_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
pool_mid_r:
    push    {lr}
    ldr     r3, =PL_LEN
    ldrb    r0, [r3]
    ldrb    r1, [r3, #PL_PG-PL_LEN]
    cmp     r1, #0
    bne     1f
    ldr     r3, =PL_N
    ldrh    r0, [r3]
1:  movs    r1, #1
    bl      pnum
    pop     {pc}

    .thumb_func
pool_top_r:                      @ setup: "Pool"; running: time; finished: "Pool 25 m"
    push    {lr}
    ldr     r3, =PL_LEN
    ldrb    r0, [r3, #PL_PG-PL_LEN]
    cmp     r0, #0
    bne     1f
    ldrb    r0, [r3, #PL_ST-PL_LEN]
    cmp     r0, #1
    bne     2f
    bl      pl_secs
    bl      dur_txt
    pop     {pc}
1:  ldr     r0, =poolLenStr
    bl      ae_puts
    pop     {pc}
2:  ldr     r0, =poolSpStr
    bl      ae_puts
    ldr     r3, =PL_LEN
    ldrb    r0, [r3]
    movs    r1, #1
    bl      pnum
    bl      m_yd
    pop     {pc}

    .thumb_func
dur_txt:                         @ r0 = seconds: "4:05" / "1:04:05"
    push    {r4, r5, lr}
    movs    r1, #60
    bl      divmod
    mov     r5, r1
    movs    r1, #60
    bl      divmod
    mov     r4, r1
    cmp     r0, #0
    beq     1f
    movs    r1, #1
    bl      pnum
    movs    r0, #':'
    bl      putChar
    mov     r0, r4
    movs    r1, #2
    b       2f
1:  mov     r0, r4
    movs    r1, #1
2:  bl      pnum
    movs    r0, #':'
    bl      putChar
    mov     r0, r5
    movs    r1, #2
    bl      pnum
    pop     {r4, r5, pc}

    .thumb_func
pool_bot_r:                      @ setup: "m  Start"; running: distance / rest; finished: distance, duration, from - to
    push    {r4, lr}
    ldr     r4, =PL_LEN
    ldrb    r0, [r4, #PL_PG-PL_LEN]
    cmp     r0, #0
    beq     1f
    bl      m_yd
    ldr     r0, =poolStStr
    bl      ae_puts
    pop     {r4, pc}
1:  ldr     r3, =TIME
    ldrb    r0, [r3, #6]
    lsrs    r0, r0, #1           @ changes every 2 s
    ldrb    r1, [r4, #PL_ST-PL_LEN]
    cmp     r1, #2
    beq     3f
    ldrb    r1, [r4, #PL_SW-PL_LEN]
    cmp     r1, #0
    bne     5f
    movs    r1, #1
    tst     r0, r1
    beq     5f
    ldr     r0, =poolRestStr     @ "Rest 0:42"
    bl      ae_puts
    bl      ep_calc
    ldr     r3, =PL_RST
    ldr     r1, [r3]
    subs    r0, r0, r1
    bpl     2f
    movs    r0, #0
2:  bl      dur_txt
    pop     {r4, pc}
3:  movs    r1, #3
    bl      divmod
    cmp     r1, #1
    beq     4f
    bhi     6f
5:  ldr     r3, =PL_N            @ distance
    ldrh    r0, [r3]
    ldrb    r1, [r4]
    muls    r0, r1
    bl      pnum32
    bl      m_yd
    pop     {r4, pc}
4:  ldr     r3, =PL_SEC
    ldr     r0, [r3]
    bl      dur_txt
    pop     {r4, pc}
6:  ldr     r4, =PL_BHM          @ "10:05-10:42"
    mov     r0, r4
    bl      hm_plain
    movs    r0, #'-'
    bl      putChar
    adds    r0, r4, #2
    bl      hm_plain
    pop     {r4, pc}

    .thumb_func
hm_plain:                        @ r0 = &u8[2]: "10:05", 12 h clock without am / pm
    push    {r4, lr}
    mov     r4, r0
    ldrb    r0, [r4]
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     2f
    cmp     r0, #12
    blo     1f
    subs    r0, #12
1:  cmp     r0, #0
    bne     2f
    movs    r0, #12
2:  movs    r1, #1
    bl      pnum
    movs    r0, #':'
    bl      putChar
    ldrb    r0, [r4, #1]
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Apps > G-meter =================
@ Length of the acceleration, 10 times a second; smallest and largest value until UP or DOWN.

    .thumb_func
i_timer:                         @ r1 = callback, r2 = period
    push    {lr}
    ldr     r0, =I_NODE
    ldr     r3, =nmGmView
    str     r3, [r0]
    movs    r3, #0
    str     r3, [r0, #4]
    str     r3, [r0, #12]
    str     r1, [r0, #8]
    mov     r1, r2
    bl      TMR_START
    pop     {pc}

    .thumb_func
gm_enter:
    push    {lr}
    movs    r0, #1
    ldr     r3, =GM_ON
    strb    r0, [r3]
    bl      lv_power
    ldr     r1, =gm_cb
    movs    r2, #1
    bl      i_timer
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
gm_open:                         @ 0x05: only when really opened, not after an alarm on top
    .thumb_func
gm_reset:
    push    {lr}
    movs    r0, #0
    ldr     r3, =GM_CUR
    strh    r0, [r3]
    strh    r0, [r3, #GM_MIN-GM_CUR]
    strh    r0, [r3, #GM_MAX-GM_CUR]
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
gm_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =GM_ON
    strb    r0, [r3]
    ldr     r0, =I_NODE
    bl      TMR_STOP
    movs    r0, #0
    bl      lv_power
    movs    r0, #1
    pop     {pc}

    .thumb_func
gm_cb:
    push    {r4, r5, lr}
    sub     sp, #40
    ldr     r4, =GM_CUR
    ldrb    r0, [r4, #GM_ON-GM_CUR]
    cmp     r0, #1
    bne     8f
    mov     r0, sp
    bl      acc_read
    cmp     r0, #0
    beq     7f
    movs    r2, #0
    movs    r1, #0
    mov     r3, sp
1:  ldrsh   r0, [r3, r2]
    asrs    r0, r0, #1           @ 3 x 32768^2 would not fit
    muls    r0, r0
    adds    r1, r1, r0
    adds    r2, r2, #2
    cmp     r2, #6
    blo     1b
    mov     r0, r1
    bl      lv_isqrt
    cmp     r0, #32
    blo     7f                   @ no data yet
    movs    r1, #100
    muls    r0, r1
    movs    r1, #1
    lsls    r1, r1, #10
    adds    r0, r0, r1
    lsrs    r0, r0, #11          @ 0.01 g (2048 = 1 g after the halving)
    strh    r0, [r4]
    ldrh    r1, [r4, #GM_MAX-GM_CUR]
    cmp     r1, #0
    bne     2f
    strh    r0, [r4, #GM_MIN-GM_CUR]
2:  cmp     r0, r1
    bls     3f
    strh    r0, [r4, #GM_MAX-GM_CUR]
3:  ldrh    r1, [r4, #GM_MIN-GM_CUR]
    cmp     r0, r1
    bhs     4f
    strh    r0, [r4, #GM_MIN-GM_CUR]
4:  ldrb    r0, [r4, #GM_DIV-GM_CUR]
    adds    r0, r0, #1
    cmp     r0, #3
    blo     5f
    ldr     r0, =gmView
    bl      top_is
    cmp     r0, #0
    beq     6f
    movs    r0, #FIELD
    bl      notify
6:  movs    r0, #0
5:  strb    r0, [r4, #GM_DIV-GM_CUR]
7:  movs    r0, #1
    add     sp, #40
    pop     {r4, r5, pc}
8:  movs    r0, #0
    add     sp, #40
    pop     {r4, r5, pc}

    .thumb_func
gm_mid_r:                        @ "1.02"
    push    {lr}
    ldr     r3, =GM_CUR
    ldrh    r0, [r3]
    movs    r1, #2
    bl      pdec
    pop     {pc}

    .thumb_func
gm_bot_r:                        @ "0.4 - 2.3 g"
    push    {lr}
    ldr     r3, =GM_MIN
    ldrh    r0, [r3]
    bl      gm_1
    ldr     r0, =dashStr
    bl      ae_puts
    ldr     r3, =GM_MAX
    ldrh    r0, [r3]
    bl      gm_1
    ldr     r0, =spGStr
    bl      ae_puts
    pop     {pc}

    .thumb_func
gm_1:                            @ r0 = 0.01 g: one decimal
    push    {lr}
    adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    movs    r1, #1
    bl      pdec
    pop     {pc}

@ ================= Apps > Variometer =================
@ Twice a second a pressure measurement of its own, marked like the ones of the log (LR_OWN): the storm alarm and the
@ Altimeter / Barometer switching do not see it. Speed = slope of a straight line through the last 8 values (3.5 s).

    .align  2
    .ltorg

    .thumb_func
va_open:                         @ 0x05
    push    {lr}
    movs    r0, #0
    ldr     r3, =VA_SND
    strb    r0, [r3]
    bl      va_clear
    movs    r0, #1
    pop     {pc}

    .thumb_func
va_clear:
    movs    r0, #0
    ldr     r3, =VA_N
    strb    r0, [r3]
    ldr     r3, =VA_V
    str     r0, [r3]
    bx      lr

    .thumb_func
va_enter:
    push    {lr}
    bl      va_clear
    movs    r0, #2
    ldr     r3, =GM_ON
    strb    r0, [r3]
    ldr     r1, =va_cb
    movs    r2, #5
    bl      i_timer
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
va_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =GM_ON
    strb    r0, [r3]
    ldr     r0, =I_NODE
    bl      TMR_STOP
    movs    r0, #1
    pop     {pc}

    .thumb_func
va_cb:                           @ soft timer: ask for a measurement
    push    {r4, lr}
    ldr     r3, =GM_ON
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     8f
    ldr     r3, =PRES_BUSY
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     7f                   @ somebody measures: next time
    ldr     r4, =LR_OWN
    movs    r0, #1
    strb    r0, [r4]
    ldr     r0, =va_meas
    movs    r1, #0
    bl      PRES_REQ
    cmp     r0, #0
    bne     7f
    strb    r0, [r4]
7:  movs    r0, #5
    pop     {r4, pc}
8:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
va_meas:                         @ measured
    push    {r4, lr}
    ldr     r3, =LR_OWN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f                   @ somebody else asked meanwhile: the value is theirs too
    ldr     r3, =PRES_AGE
    movs    r0, #60              @ too old for everybody else
    strb    r0, [r3]
1:  ldr     r3, =GM_ON
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     9f
    ldr     r3, =PRES_DRV
    ldr     r3, [r3, #4]
    ldr     r0, [r3]
    bl      va_step
    bl      va_beep
    ldr     r0, =vaView
    bl      top_is
    cmp     r0, #0
    beq     9f
    bl      hb_redraw
9:  movs    r0, #0               @ once
    pop     {r4, pc}

    .global va_step
    .thumb_func
va_step:                         @ r0 = pressure, 0.01 Pa -> VA_V
    push    {r4, r5, r6, r7, lr}
    mov     r6, r0
    ldr     r4, =VA_BUF
    ldr     r3, =VA_N
    ldrb    r5, [r3]
    cmp     r5, #VA_NS
    blo     2f
    movs    r2, #0
1:  adds    r3, r4, r2
    ldr     r0, [r3, #4]
    str     r0, [r3]
    adds    r2, r2, #4
    cmp     r2, #(VA_NS-1)*4
    blo     1b
    movs    r5, #VA_NS-1
2:  lsls    r2, r5, #2
    str     r6, [r4, r2]
    adds    r5, r5, #1
    ldr     r3, =VA_N
    strb    r5, [r3]
    cmp     r5, #VA_NS
    blo     9f
    movs    r7, #0               @ sum of (2 i - 7) * p, p against the newest one
    movs    r5, #7
    rsbs    r5, r5, #0
    movs    r2, #0
3:  ldr     r0, [r4, r2]
    subs    r0, r0, r6
    muls    r0, r5
    adds    r7, r7, r0
    adds    r5, r5, #2
    adds    r2, r2, #4
    cmp     r2, #VA_NS*4
    blo     3b
    rsbs    r0, r7, #0           @ / 42 = 0.01 Pa per second, falling pressure = climbing
    movs    r1, #42
    bl      IDIV
    ldr     r1, =100000          @ no nonsense after a knock on the sensor
    cmp     r0, r1
    ble     4f
    mov     r0, r1
4:  rsbs    r1, r1, #0
    cmp     r0, r1
    bge     5f
    mov     r0, r1
5:  mov     r7, r0
    mov     r0, r6               @ mm per 0.01 Pa * 1024 = 6834176 / p (0.1 hPa) + 178
    ldr     r1, =1000
    bl      divmod
    mov     r1, r0
    ldr     r0, =2000
    cmp     r1, r0
    bhs     6f
    mov     r1, r0
6:  ldr     r0, =6834176
    bl      divmod
    adds    r0, #178
    muls    r0, r7
    asrs    r0, r0, #10
    ldr     r3, =VA_V
    str     r0, [r3]
9:  pop     {r4, r5, r6, r7, pc}

    .thumb_func
va_beep:                         @ climbing over 0.3 m/s: a tone every second, over 1.5 m/s twice as often
    push    {r4, lr}
    ldr     r4, =VA_SND
    ldrb    r0, [r4]
    cmp     r0, #0
    beq     9f
    ldr     r3, =VA_V
    ldr     r0, [r3]
    ldr     r1, =300
    cmp     r0, r1
    blt     9f
    ldr     r1, =1500
    cmp     r0, r1
    bge     1f
    ldrb    r1, [r4, #VA_CNT-VA_SND]
    movs    r2, #1
    eors    r1, r2
    strb    r1, [r4, #VA_CNT-VA_SND]
    beq     9f
1:  ldr     r0, =vaPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
9:  pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
va_next:                         @ NEXT: beeps on / off
    push    {lr}
    ldr     r3, =VA_SND
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
va_top_r:                        @ "Variometer" / "Vario beep"
    push    {lr}
    ldr     r3, =VA_SND
    ldrb    r1, [r3]
    ldr     r0, =varioStr
    cmp     r1, #0
    beq     1f
    ldr     r0, =varioBStr
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
va_mid_r:                        @ "+1.2" m/s, "+240" ft/min
    push    {r4, r5, lr}
    ldr     r3, =VA_V
    ldr     r4, [r3]
    ldr     r3, =ALT_UNIT
    ldrb    r5, [r3]
    movs    r0, #0
    cmp     r4, #0
    bge     1f
    rsbs    r4, r4, #0
    movs    r0, #1
1:  push    {r0}
    cmp     r5, #1
    beq     2f
    mov     r0, r4               @ 0.1 m/s
    adds    r0, #50
    movs    r1, #100
    bl      divmod
    ldr     r1, =999
    b       3f
2:  movs    r0, #197             @ 10 ft/min = 50.8 mm/s
    muls    r0, r4
    ldr     r1, =5000
    adds    r0, r0, r1
    ldr     r1, =10000
    bl      divmod
    ldr     r1, =999
3:  cmp     r0, r1
    bls     4f
    mov     r0, r1
4:  mov     r4, r0
    pop     {r1}
    cmp     r4, #0
    beq     6f
    movs    r0, #'+'
    cmp     r1, #0
    beq     5f
    movs    r0, #'-'
5:  bl      putChar
6:  mov     r0, r4
    cmp     r5, #1
    beq     7f
    movs    r1, #1
    bl      pdec
    pop     {r4, r5, pc}
7:  movs    r1, #10
    muls    r0, r1
    movs    r1, #1
    bl      pnum
    pop     {r4, r5, pc}

    .thumb_func
va_bot_r:                        @ "m/s  1234 m" / "fpm 12345 ft"
    push    {r4, lr}
    ldr     r0, =vaMsStr
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =vaFpmStr
1:  bl      ae_puts
    bl      alt_iso_r
    pop     {r4, pc}

    .thumb_func
alt_iso_r:                       @ as alt_r, without a trace in the smoothed altitude
    push    {r4, r5, r6, lr}
    ldr     r4, =ALT_CALC
    ldr     r5, [r4]
    ldrh    r6, [r4, #4]
    bl      alt_r
    str     r5, [r4]
    strh    r6, [r4, #4]
    pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

@ ================= sky =================
@ Angles are 32 bit, 2^32 = a full turn; sines * 16384. Constants: gen/astro.inc (build_corium.py), days from 2000-01-01 0 h UTC.

    .global sinT
    .thumb_func
sinT:                            @ r0 = angle -> r0 = sin * 16384
    push    {r4, lr}
    lsrs    r4, r0, #31
    lsls    r0, r0, #1
    lsrs    r0, r0, #17
    movs    r1, #1
    lsls    r1, r1, #14
    cmp     r0, r1
    bls     1f
    lsls    r2, r1, #1
    subs    r0, r2, r0
1:  movs    r1, #18              @ quarter = 18 steps of 5 degrees, straight line between
    muls    r0, r1
    lsrs    r1, r0, #14
    lsls    r0, r0, #18
    lsrs    r0, r0, #18
    ldr     r3, =sinTab5
    lsls    r1, r1, #1
    adds    r3, r3, r1
    ldrh    r1, [r3]
    ldrh    r2, [r3, #2]
    subs    r2, r2, r1
    muls    r0, r2
    lsrs    r0, r0, #14
    adds    r0, r0, r1
    cmp     r4, #0
    beq     2f
    rsbs    r0, r0, #0
2:  pop     {r4, pc}

    .thumb_func
cosT:
    movs    r1, #1
    lsls    r1, r1, #30
    adds    r0, r0, r1
    b       sinT

    .thumb_func
as_now:                          @ AS_D, AS_S = now -> r0 = 0 without a date
    push    {lr}
    bl      ep_calc
    ldr     r1, =946684800
    subs    r0, r0, r1
    bls     8f
    ldr     r1, =86400
    bl      divmod
    ldr     r3, =AS_D
    str     r0, [r3]
    str     r1, [r3, #4]
    movs    r0, #1
    pop     {pc}
8:  movs    r0, #0
    pop     {pc}

    .thumb_func
as_ang:                          @ r0 = &{angle at the epoch, per day, per second} -> r0 = angle now
    push    {r4, lr}
    ldr     r3, =AS_D
    ldr     r1, [r3]
    ldr     r2, [r0, #4]
    muls    r1, r2
    ldr     r3, [r3, #4]
    ldr     r2, [r0, #8]
    muls    r3, r2
    ldr     r0, [r0]
    adds    r0, r0, r1
    adds    r0, r0, r3
    pop     {r4, pc}

    .thumb_func
loc_ang:                         @ r0 = &s16 0.01 degree -> r0 = angle
    movs    r1, #0
    ldrsh   r0, [r0, r1]
    ldr     r1, =119305
    muls    r0, r1
    bx      lr

    .thumb_func
as_lst:                          @ r0 = location -> r0 = AS_LST = its local sidereal time
    push    {r4, r5, lr}
    mov     r5, r0
    ldr     r0, =asGmst
    bl      as_ang
    mov     r4, r0
    adds    r0, r5, #4
    bl      loc_ang
    adds    r0, r0, r4
    ldr     r3, =AS_LST
    str     r0, [r3]
    pop     {r4, r5, pc}

    .thumb_func
as_sum:                          @ r0 = &{s32 size, s8 D, M, M', F}[], r1 = how many -> r0 = sum of size * sin(..)
    push    {r4, r5, r6, r7, lr}
    mov     r4, r0
    mov     r5, r1
    movs    r7, #0
1:  movs    r6, #0
    movs    r1, #0
    ldr     r3, =AS_V
2:  adds    r2, r4, r1
    ldrb    r0, [r2, #4]
    sxtb    r0, r0
    lsls    r2, r1, #2
    ldr     r2, [r3, r2]
    muls    r0, r2
    adds    r6, r6, r0
    adds    r1, r1, #1
    cmp     r1, #4
    blo     2b
    mov     r0, r6
    bl      sinT
    ldr     r1, [r4]
    muls    r0, r1
    adds    r7, r7, r0
    adds    r4, #8
    subs    r5, r5, #1
    bne     1b
    mov     r0, r7
    pop     {r4, r5, r6, r7, pc}

    .equ KF_SB, 0                     @ frame of sk_pos
    .equ KF_X,  4
    .equ KF_Y,  8
    .equ KF_Z,  12
    .equ KF_A,  16
    .equ KF_B,  20
    .equ KF_SA, 24
    .equ KF_N,  28

    .global sk_pos
    .thumb_func
sk_pos:                          @ r0 = ecliptic longitude, r1 = latitude, AS_LST -> r0 = azimuth 0..3599, r1 = height, 0.1 degree
    push    {r4, r5, r6, r7, lr}
    sub     sp, #36
    mov     r4, r0
    mov     r5, r1
    mov     r0, r5
    bl      sinT
    str     r0, [sp, #KF_SB]
    mov     r0, r5
    bl      cosT
    mov     r6, r0
    mov     r0, r4
    bl      cosT
    mov     r1, r6
    bl      tl_mul
    str     r0, [sp, #KF_X]
    mov     r0, r4
    bl      sinT
    mov     r1, r6
    bl      tl_mul
    mov     r4, r0               @ cos b sin l
    ldr     r1, =AS_CE
    bl      tl_mul
    mov     r5, r0
    ldr     r0, [sp, #KF_SB]
    ldr     r1, =AS_SE
    bl      tl_mul
    subs    r5, r5, r0
    str     r5, [sp, #KF_Y]
    mov     r0, r4
    ldr     r1, =AS_SE
    bl      tl_mul
    mov     r5, r0
    ldr     r0, [sp, #KF_SB]
    ldr     r1, =AS_CE
    bl      tl_mul
    adds    r5, r5, r0
    str     r5, [sp, #KF_Z]      @ sin of the declination
    ldr     r3, =AS_LST
    ldr     r0, [r3]
    bl      cosT
    mov     r6, r0
    ldr     r3, =AS_LST
    ldr     r0, [r3]
    bl      sinT
    mov     r7, r0
    ldr     r1, [sp, #KF_X]      @ A = x cos t + y sin t
    mov     r0, r6
    bl      tl_mul
    mov     r4, r0
    ldr     r1, [sp, #KF_Y]
    mov     r0, r7
    bl      tl_mul
    adds    r4, r4, r0
    str     r4, [sp, #KF_A]
    ldr     r1, [sp, #KF_X]      @ B = x sin t - y cos t
    mov     r0, r7
    bl      tl_mul
    mov     r4, r0
    ldr     r1, [sp, #KF_Y]
    mov     r0, r6
    bl      tl_mul
    subs    r4, r4, r0
    str     r4, [sp, #KF_B]
    ldr     r0, =LOC_MOON+2
    bl      loc_ang
    mov     r5, r0
    bl      sinT
    mov     r6, r0
    mov     r0, r5
    bl      cosT
    mov     r7, r0
    ldr     r1, [sp, #KF_Z]      @ sin h = z sin f + A cos f
    mov     r0, r6
    bl      tl_mul
    mov     r4, r0
    ldr     r1, [sp, #KF_A]
    mov     r0, r7
    bl      tl_mul
    adds    r4, r4, r0
    str     r4, [sp, #KF_SA]
    ldr     r1, [sp, #KF_Z]      @ north = z cos f - A sin f
    mov     r0, r7
    bl      tl_mul
    mov     r4, r0
    ldr     r1, [sp, #KF_A]
    mov     r0, r6
    bl      tl_mul
    subs    r4, r4, r0
    str     r4, [sp, #KF_N]
    ldr     r5, [sp, #KF_B]      @ east = -B
    rsbs    r5, r5, #0
    mov     r0, r4
    muls    r0, r0
    mov     r1, r5
    muls    r1, r1
    adds    r0, r0, r1
    bl      lv_isqrt
    mov     r1, r0
    ldr     r0, [sp, #KF_SA]
    bl      ATAN2_10
    mov     r6, r0
    mov     r0, r5
    ldr     r1, [sp, #KF_N]
    bl      ATAN2_10
    cmp     r0, #0
    bge     1f
    ldr     r1, =3600
    adds    r0, r0, r1
1:  mov     r1, r6
    add     sp, #36
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
mo_calc:                         @ moon now: MO_AZ, MO_ALT, MO_OK
    push    {r4, r5, r6, lr}
    bl      as_now
    ldr     r6, =MO_OK
    cmp     r0, #0
    bne     1f
    movs    r0, #2
    strb    r0, [r6]
    pop     {r4, r5, r6, pc}
1:  ldr     r0, =LOC_MOON
    bl      as_lst
    movs    r5, #0
2:  movs    r0, #12
    muls    r0, r5
    ldr     r1, =asMoon
    adds    r0, r0, r1
    bl      as_ang
    lsls    r1, r5, #2
    ldr     r3, =AS_V
    str     r0, [r3, r1]
    adds    r5, r5, #1
    cmp     r5, #4
    blo     2b
    ldr     r0, =asMoonL
    bl      as_ang
    mov     r4, r0
    ldr     r0, =asLon
    movs    r1, #AS_NLON
    bl      as_sum
    adds    r4, r4, r0
    ldr     r0, =asLat
    movs    r1, #AS_NLAT
    bl      as_sum
    mov     r1, r0
    mov     r0, r4
    bl      sk_pos
    mov     r4, r1
    adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    ldr     r1, =360
    cmp     r0, r1
    blo     3f
    movs    r0, #0
3:  strh    r0, [r6, #MO_AZ-MO_OK]
    ldr     r1, =1193046         @ the moon is near: seen from the surface it stands up to 0.95 degree lower
    mov     r0, r4
    muls    r0, r1
    bl      cosT
    movs    r1, #19
    muls    r0, r1
    asrs    r0, r0, #15          @ 9.5 * cos
    subs    r4, r4, r0
    strh    r4, [r6, #MO_ALT-MO_OK]
    movs    r0, #0
    movs    r1, #8               @ rises when 0.8 degree below (refraction, half of the disc)
    rsbs    r1, r1, #0
    cmp     r4, r1
    blt     4f
    movs    r0, #1
4:  strb    r0, [r6]
    pop     {r4, r5, r6, pc}

    .thumb_func
su_height:                       @ r0 = sin of the sun's height -> SU_ALT
    push    {r4, lr}
    mov     r4, r0
    muls    r0, r0
    ldr     r1, =1 << 28
    subs    r0, r1, r0
    bpl     1f
    movs    r0, #0
1:  bl      lv_isqrt
    mov     r1, r0
    mov     r0, r4
    bl      ATAN2_10
    ldr     r3, =SU_ALT
    strh    r0, [r3]
    pop     {r4, pc}

    .thumb_func
sm_get:                          @ the page shown -> r0 = azimuth, r1 = 1 up / 0 below / 2 none, r2 = height, r3 = 1 moon
    ldr     r3, =MO_PG
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     1f
    ldr     r2, =SU_OK
    ldrb    r1, [r2]
    ldr     r2, =SU_AZ
    ldrh    r0, [r2]
    ldr     r2, =SU_ALT
    b       2f
1:  ldr     r2, =MO_OK
    ldrb    r1, [r2]
    ldrh    r0, [r2, #MO_AZ-MO_OK]
    ldr     r2, =MO_ALT
2:  push    {r4}
    movs    r4, #0
    ldrsh   r2, [r2, r4]
    pop     {r4}
    bx      lr

    .thumb_func
sm_next:                         @ NEXT: sun <-> moon
    push    {lr}
    ldr     r3, =MO_PG
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    bl      mo_calc
    bl      su_sel
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
sm_open:                         @ 0x05
    movs    r0, #0
    ldr     r3, =MO_PG
    strb    r0, [r3]
    movs    r0, #1
    bx      lr

    .thumb_func
sm_top_r:
    push    {lr}
    ldr     r3, =MO_PG
    ldrb    r1, [r3]
    ldr     r0, =sunStrT
    cmp     r1, #0
    beq     1f
    ldr     r0, =moonStrT
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
deg_txt:                         @ r0 = 0.1 degree, signed: "-12" and the degree sign
    push    {r4, lr}
    mov     r4, r0
    cmp     r0, #0
    bge     1f
    rsbs    r0, r0, #0
1:  adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    cmp     r4, #0
    bge     2f
    rsbs    r0, r0, #0
2:  bl      pint
    movs    r0, #0x81
    bl      putChar
    pop     {r4, pc}

@ ---- Apps > Sidereal: local sidereal time; NEXT: Polaris ----

    .thumb_func
si_open:
    push    {lr}
    movs    r0, #0
    ldr     r3, =SD_PG
    strb    r0, [r3]
    bl      si_calc
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
si_next:
    push    {lr}
    ldr     r3, =SD_PG
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    bne     1f
    bl      su_wipe
1:  bl      si_calc
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
si_exit:
    push    {lr}
    ldr     r3, =SD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      su_wipe
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
si_calc:
    push    {r4, lr}
    bl      as_now
    cmp     r0, #0
    beq     9f
    ldr     r0, =LOC_SID
    bl      as_lst
    mov     r4, r0
    ldr     r0, =asPolRa
    bl      as_ang
    subs    r0, r4, r0
    ldr     r3, =AS_H
    str     r0, [r3]
    lsrs    r0, r0, #16          @ culminating = at 12 o'clock, then against the clock as the sky turns
    movs    r1, #120
    muls    r0, r1
    movs    r1, #1
    lsls    r1, r1, #15
    adds    r0, r0, r1
    lsrs    r0, r0, #16
    movs    r1, #120
    subs    r0, r1, r0
    cmp     r0, #120
    blo     1f
    movs    r0, #0
1:  strb    r0, [r3, #PO_IDX-AS_H]
9:  pop     {r4, pc}

    .global si_draw
    .thumb_func
si_draw:                         @ from ring_draw_hook: Polaris 5 positions wide, the pole's four directions one each
    push    {r4, r5, lr}
    ldr     r3, =SD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      su_wipe
    movs    r5, #0
1:  mov     r1, r5
    movs    r2, #1
    movs    r3, #0
    bl      su_arc
    adds    r5, #30
    cmp     r5, #120
    blo     1b
    ldr     r3, =PO_IDX
    ldrb    r4, [r3]
    movs    r5, #5
    adds    r4, #118
2:  mov     r1, r4
    cmp     r1, #120
    blo     3f
    subs    r1, #120
3:  movs    r2, #1
    movs    r3, #0
    bl      su_arc
    adds    r4, r4, #1
    subs    r5, r5, #1
    bne     2b
9:  pop     {r4, r5, pc}

    .thumb_func
turn_hms:                        @ r0 = angle -> r0 = second of the 24 hours
    lsrs    r0, r0, #12
    ldr     r1, =5400            @ 86400 / 16
    push    {r4, lr}
    mov     r4, r0
    lsrs    r0, r0, #10          @ 20 bits * 5400 / 2^16: in two halves
    muls    r0, r1
    lsls    r4, r4, #22
    lsrs    r4, r4, #22
    muls    r4, r1
    lsrs    r4, r4, #10
    adds    r0, r0, r4
    lsrs    r0, r0, #6
    pop     {r4, pc}

    .thumb_func
si_val:                          @ -> r0 = second of the shown value
    push    {lr}
    ldr     r3, =SD_PG
    ldrb    r1, [r3]
    ldr     r3, =AS_LST
    cmp     r1, #0
    beq     1f
    ldr     r3, =AS_H
1:  ldr     r0, [r3]
    bl      turn_hms
    pop     {pc}

    .thumb_func
si_mid_r:                        @ "14:05"
    push    {r4, lr}
    bl      si_val
    movs    r1, #60
    bl      divmod
    movs    r1, #60
    bl      divmod
    mov     r4, r1
    movs    r1, #2
    bl      pnum
    movs    r0, #':'
    bl      putChar
    mov     r0, r4
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
si_sec_r:
    push    {lr}
    bl      si_val
    movs    r1, #60
    bl      divmod
    mov     r0, r1
    movs    r1, #2
    bl      pnum
    pop     {pc}

    .thumb_func
si_top_r:
    push    {lr}
    ldr     r3, =SD_PG
    ldrb    r1, [r3]
    ldr     r0, =siderStr
    cmp     r1, #0
    beq     1f
    ldr     r0, =polarStr
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
si_bot_r:                        @ time: longitude; Polaris: "Az -0.7" / "Alt 50.4" taking turns
    push    {r4, r5, lr}
    ldr     r3, =SD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     3f
    ldr     r3, =LOC_SID+4
    movs    r0, #0
    ldrsh   r4, [r3, r0]
    ldr     r0, =siLonStr
    bl      ae_puts
    movs    r5, #'E'
    cmp     r4, #0
    bge     1f
    rsbs    r4, r4, #0
    movs    r5, #'W'
1:  mov     r0, r4
    movs    r1, #2
    bl      pdec
    mov     r0, r5
    bl      putChar
    pop     {r4, r5, pc}
3:  ldr     r0, =LOC_SID+2
    movs    r1, #0
    ldrsh   r4, [r0, r1]         @ 0.01 degree
    cmp     r4, #0
    bgt     4f
    ldr     r0, =siBelowStr      @ southern hemisphere
    bl      ae_puts
    pop     {r4, r5, pc}
4:  bl      ph2
    cmp     r0, #0
    bne     5f
    ldr     r0, =siAltStr
    bl      ae_puts
    ldr     r3, =AS_H
    ldr     r0, [r3]
    bl      cosT
    ldr     r1, =AS_POLP         @ distance from the pole, 0.01 degree
    muls    r0, r1
    asrs    r0, r0, #14
    adds    r0, r0, r4
    b       7f
5:  ldr     r0, =azSpStr
    bl      ae_puts
    ldr     r3, =AS_H
    ldr     r0, [r3]
    bl      sinT
    ldr     r1, =AS_POLP
    muls    r0, r1
    rsbs    r5, r0, #0           @ hour angle grows to the west
    ldr     r0, =LOC_SID+2
    bl      loc_ang
    bl      cosT
    cmp     r0, #143             @ over 89.5 degrees: no sense
    bge     6f
    movs    r0, #143
6:  mov     r1, r0
    mov     r0, r5
    bl      IDIV
    cmp     r0, #0
    blt     7f
    push    {r0}
    movs    r0, #'+'
    bl      putChar
    pop     {r0}
7:  mov     r4, r0               @ signed 0.01 degree -> one decimal
    cmp     r0, #0
    bge     8f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
8:  mov     r0, r4
    adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    movs    r1, #1
    bl      pdec
    movs    r0, #0x81
    bl      putChar
    pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ================= data =================

    .macro IVIEW name, nm, panel, arrows, keys
    .align  2
\name:      .word \nm, \name\()_c, 4 + \arrows
\name\()_c:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, \panel
    .word HND_KEYS,  0, \name\()_kr
    .word HND_PANEL, 0, PNL_ARROW_L
    .endm

    IVIEW poolView, nmPoolView, poolPanel, 3
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_D
poolView_kr: .word poolView_k, 9
poolView_k:
    .word pool_enter, 0x05
    .word pl_enter,   0x01
    .word pool_next,  0x51
    .word pool_up,    0x40
    .word pool_up_r,  0x45
    .word pool_dn,    0x48
    .word pool_dn_r,  0x4d
    .word pool_back,  0x59
    .word pool_top,   0x5c
poolPanel:  .word 2, nmPoolView, poolList, 3
poolList:   .word poolTopP, poolMidP, poolBotP
    TXTP poolTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, pool_top_r
    TXTP poolMidP, FIELD, STY_TPL_BIG_MID, T_FN, pool_mid_r
    TXTP poolBotP, FIELD, STY_TPL_BOTTOM, T_FN, pool_bot_r

    IVIEW gmView, nmGmView, gmPanel, 2
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_D
gmView_kr:  .word gmView_k, 7
gmView_k:
    .word gm_open,    0x05
    .word gm_enter,   0x01
    .word gm_exit,    0x04
    .word gm_reset,   0x40
    .word gm_reset,   0x48
    .word cal_back,   0x59
    .word cal_top,    0x5c
gmPanel:    .word 2, nmGmView, gmList, 3
gmList:     .word gmTitleP, gmMidP, gmBotP
gmTitleP:   .word 4, nmGmView, STR_GMET, STY_LABEL_TOP
    TXTP gmMidP, FIELD, STY_TPL_BIG_MID, T_FN, gm_mid_r
    TXTP gmBotP, FIELD, STY_TPL_BOTTOM, T_FN, gm_bot_r

    IVIEW vaView, nmVaView, vaPanel, 1
    .word HND_PANEL, 0, PNL_ARROW_R
vaView_kr:  .word vaView_k, 6
vaView_k:
    .word va_open,    0x05
    .word va_enter,   0x01
    .word va_exit,    0x04
    .word va_next,    0x51
    .word cal_back,   0x59
    .word cal_top,    0x5c
vaPanel:    .word 2, nmVaView, vaList, 3
vaList:     .word vaTopP, vaMidP, vaBotP
    TXTP vaTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, va_top_r
    TXTP vaMidP, FIELD, STY_TPL_BIG_MID, T_FN, va_mid_r
    TXTP vaBotP, FIELD, STY_TPL_BOTTOM, T_FN, va_bot_r

    IVIEW siView, nmSiView, siPanel, 1
    .word HND_PANEL, 0, PNL_ARROW_R
siView_kr:  .word siView_k, 6
siView_k:
    .word si_open,    0x05
    .word pl_enter,   0x01
    .word si_exit,    0x04
    .word si_next,    0x51
    .word cal_back,   0x59
    .word cal_top,    0x5c
siPanel:    .word 2, nmSiView, siList, 5
siList:     .word siTopP, siMidP, siSecP, siBotP, siGraph
    TXTP siTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, si_top_r
    TXTP siMidP, FIELD, epStyBig, T_FN, si_mid_r
    TXTP siSecP, FIELD, tdStyUnit, T_FN, si_sec_r
    TXTP siBotP, FIELD, STY_TPL_BOTTOM, T_FN, si_bot_r
siGraph:    .word 0, nmSiView, FIELD, siGData
    .global siGData
siGData:    .word 8, tdRing, 120 << 8, TD_POS


    .global cgList                @ COMP bottom rows: the stock ones, then ours
cgList:     .space 24             @ copied by build_corium.py
            .word cgView
    .global csList                @ compass asleep
csList:     .space 20
            .word cgView
cgView:     .word nmCgView, cgCh, 1
cgCh:       .word HND_PANEL, 0, cgP
    TXTP cgP, FIELD, STY_TPL_BOTTOM, T_FN, k_go_row

plRec:      .word 1, PL_LEN, plDef, EE_POOL
plDef:      .byte 25
cgPat:      .asciz "11 33 55 "
vaPat:      .asciz "5 "
    .align  2
    .include "gen/astro.inc"

    .global stlView
    GE_VIEW stl, ge_enter_stl, STR_STEALTH
stlPanel:   .word 2, nmstlView, stlList, 2
stlList:    .word stlTitle, geWord
stCfView:   .word nmStCf, stCfCh, 0x1e07         @ like Bluetooth?: DOWN / NEXT = Yes, BACK = No
stCfCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, stCfPanel
    .word HND_PANEL, 0, PNL_SNZ_YESNO
    .word HND_KEYS,  0, stCfKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
stCfKeysRef: .word stCfKeys, 5
stCfKeys:
    .word st_cf_ent,  0x01
    .word st_cf_ok,   0x51
    .word st_cf_ok,   0x49
    .word cal_back,   0x59
    .word cal_top,    0x5c
stCfPanel:  .word 2, nmStCf, stCfList, 2
stCfList:   .word stCfTop, stCfMid
    TXTP stCfTop, FLD_MINUTE, STY_TPL_TOP, T_FN, st_cf_t
    TXTP stCfMid, FIELD, nxStyMid, T_FN, st_cf_r

acView:     .word nmAfView, acCh, 0x1e06         @ Yes only with DOWN: a double press of NEXT in the menu must not start it
acCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, afPanel
    .word HND_PANEL, 0, PNL_SNZ_YESNO
    .word HND_KEYS,  0, acKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_D
acKeysRef:  .word acKeys, 4
acKeys:
    .word st_cf_ent,  0x01
    .word af_yes,     0x49
    .word cal_back,   0x59
    .word cal_top,    0x5c
afView:     .word nmAfView, afCh, 4              @ no automatic return
afCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, afPanel
    .word HND_KEYS,  0, afKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
afKeysRef:  .word afKeys, 4
afKeys:
    .word af_enter,   0x01
    .word af_exit,    0x04
    .word cal_back,   0x59
    .word cal_top,    0x5c
afPanel:    .word 2, nmAfView, afList, 2
afList:     .word afTop, afMid
    TXTP afTop, FLD_MINUTE, STY_TPL_TOP, T_STR, afStr
    TXTP afMid, FIELD, nxStyMid, T_FN, af_mid_r
acStr:      .asciz "Start?"
afWarnStr:  .asciz "WARNING"
nmAfView:   .asciz "appSiren"
stealthStr: .asciz "Stealth"
stCfStr:    .asciz "Stealth on?"
stOfStr:    .asciz "Stealth off?"
stSnStr:    .asciz "Sounds on"
stNoBtStr:  .asciz "BT is off"
stNoSStr:   .asciz "No sounds"
stNoAStr:   .asciz "No alarms"
nmstlView:  .asciz "appStealthSettingView"
nmStCf:     .asciz "appStealthConfirmView"
poolStr:    .asciz "Pool count"
gmetStr:    .asciz "G-meter"
varioStr:   .asciz "Variometer"
varioBStr:  .asciz "Vario beep"
siderStr:   .asciz "Sidereal"
polarStr:   .asciz "Polaris"
stepsGoStr: .asciz "Steps to go"
sunStrT:    .asciz "Sun compass"
moonStrT:   .asciz "Moon"
moDownStr:  .asciz "Moon down"
heightStr:  .asciz "Height "
azSpStr:    .asciz "Az "
siAltStr:   .asciz "Alt "
siLonStr:   .asciz "Lon "
siBelowStr: .asciz "Below"
cgGoStr:    .asciz "Go "
cgHereStr:  .asciz "done"
spYdStr:    .asciz " yd"
poolLenStr: .asciz "Pool length"
poolSpStr:  .asciz "Pool "
poolStStr:  .asciz "  Start"
poolRestStr: .asciz "Rest "
dashStr:    .asciz " - "
spGStr:     .asciz " g"
vaMsStr:    .asciz "m/s "
vaFpmStr:   .asciz "fpm "
nmPoolView: .asciz "appPoolCounterView"
nmGmView:   .asciz "appGMeterView"
nmVaView:   .asciz "appVariometerView"
nmSiView:   .asciz "appSiderealView"
nmCgView:   .asciz "appStepsToGoLowerView"
    .align  2
