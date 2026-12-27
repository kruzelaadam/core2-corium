@ Corium 1.7.2 features (included from corium.s):
@   - Compass > Tilt 3D      tilt compensated heading from the accelerometer (stock: flat 2D heading)
@   - Compass > Memory       Custom 1..3 azimuths: Set (bearing lock) / Save / Edit / Delete
@   - DIVE bottom rows       dive time (runs under water, adds up) and max depth, both reset on leaving DIVE
@   - Apps > Sun Compass, Press O2, PIN Memory

@ ---- RAM: upper SRAM above the logs (zeroed at every start by boot_f) ----
    .equ NX_RAM,      0x2001D900
    .equ NX_SIZE,     0x340
    .equ PIN_TAB,     NX_RAM+0        @ 10 x {u8 digits 0..8, u8 bcd[4]}
    .equ PIN_ED,      NX_RAM+52       @ u8[8] digits of the editor
    .equ PIN_LEN,     NX_RAM+60       @ u8 digits entered
    .equ PIN_WH,      NX_RAM+61       @ u8 value under the cursor: 0..9, 10 = Save
    .equ PIN_SLOT,    NX_RAM+62       @ u8 PIN shown / edited (0..9)
    .equ PIN_POS,     NX_RAM+63       @ u8 list position: 0 = first entry
    .equ AZ,          NX_RAM+64       @ u16[3] saved azimuths, REF_NONE = empty (EE_AZ)
    .equ AZ_EDIT,     NX_RAM+70       @ u16 azimuth editor
    .equ TL_ON,       NX_RAM+72       @ u8 Compass > Tilt 3D: 0 Off, 1 On (EE_TILT)
    .equ TL_PWR,      NX_RAM+73       @ u8 accelerometer powered for the compass
    .equ TL_VAL,      NX_RAM+74       @ u8 TL_U: 0 none, 1 steady, 2 the watch is turning (no offset fit)
    .equ TL_N,        NX_RAM+75       @ u8 samples in the z offset fit
    .equ TL_U,        NX_RAM+76       @ s16[3] up vector * 16384 (x 3 o'clock, y 12 o'clock, z out of the dial)
    .equ TL_ZOK,      NX_RAM+82       @ u16 TL_OZ: 0 unknown, 1 good, 2 rough        } saved together (EE_TILTZ)
    .equ TL_OZ,       NX_RAM+84       @ s16 magnetometer z offset, 0.1 uT }
    .equ TL_ZSAV,     NX_RAM+86       @ s16 the saved one
    .equ TL_G,        NX_RAM+88       @ u32 running length of the acceleration
    .equ TL_MU,       NX_RAM+92       @ s32 mean up z
    .equ TL_MY,       NX_RAM+96       @ s32 mean vertical field * 16
    .equ TL_W,        NX_RAM+100      @ s32 variance of up z
    .equ TL_C,        NX_RAM+104      @ s32 covariance
    .equ TL_LAST,     NX_RAM+108      @ s16 last compensated heading (dial upright: held)
    .equ DV_SEC,      NX_RAM+112      @ u32 seconds under water since DIVE was opened
    .equ DV_MAX,      NX_RAM+116      @ u16 deepest, 0.1 m
    .equ DV_ON,       NX_RAM+118      @ u8 1 = under water
    .equ SU_AZ,       NX_RAM+120      @ u16 azimuth of the sun, degrees
    .equ SU_T,        NX_RAM+122      @ u16 minute it was computed for, 0xFFFF = again
    .equ NX_FLD,      NX_RAM+124      @ u8 open app: 1 Press O2 (redraw every second), 2 Sun Compass (every minute), 3 Position fix
    .equ SU_OK,       NX_RAM+125      @ u8 Sun Compass: 1 sun up, 0 sun down, 2 no data

    .equ NX_SELI,     NX_RAM+126      @ u8 select panel: entry shown
    .equ NX_KIND,     NX_RAM+127      @ u8 select panel: 0 big number, 1 text

    .equ PIN_N,       10
    .equ PIN_DIG,     8
    .equ PIN_SAVE,    10

@ Runs instead of the factory SystemInit call in the reset code, before anything can draw or tick: the RAM keeps
@ whatever the bootloader or a crash left there and the face is opened before the boot_* functions run.
    .equ FR_SIZE,     672             @ FREE_RAM block (ends with LB_NODE at +663)

    .thumb_func
    .global early_init
early_init:
    push    {r4, lr}
    ldr     r3, =SYS_INIT
    blx     r3
    movs    r0, #0
    ldr     r3, =FREE_RAM
    ldr     r1, =FR_SIZE
1:  subs    r1, r1, #4
    str     r0, [r3, r1]
    bne     1b
    ldr     r3, =NX_RAM
    ldr     r1, =NX_SIZE + 4*VIEW_MAX @ with the view stack behind it
2:  subs    r1, r1, #4
    str     r0, [r3, r1]
    bne     2b
    ldr     r3, =KR              @ corium_k.c
    ldr     r1, =KR_SIZE
3:  subs    r1, r1, #4
    str     r0, [r3, r1]
    bne     3b
    pop     {r4, pc}

    .thumb_func
    .global boot_f
boot_f:                          @ from boot_e
    push    {r4, lr}
    ldr     r3, =NX_RAM
    ldr     r1, =NX_SIZE
    movs    r0, #0
1:  subs    r1, r1, #4
    str     r0, [r3, r1]
    bne     1b
    ldr     r0, =azRec
    bl      persLoad
    ldr     r4, =AZ
    movs    r2, #3
2:  ldrh    r0, [r4]
    ldr     r1, =360
    cmp     r0, r1
    blo     3f
    ldr     r0, =REF_NONE
    strh    r0, [r4]
3:  adds    r4, r4, #2
    subs    r2, r2, #1
    bne     2b
    ldr     r0, =t3Rec
    bl      persLoad
    ldr     r3, =TL_ON
    ldrb    r0, [r3]
    cmp     r0, #1
    bls     4f
    movs    r0, #0
    strb    r0, [r3]
4:  ldr     r0, =tlzRec
    bl      persLoad
    ldr     r3, =TL_ZOK
    ldrh    r0, [r3]
    movs    r1, #2
    ldrsh   r1, [r3, r1]
    cmp     r0, #1
    bne     5f
    ldr     r2, =TL_OZMAX
    adds    r1, r1, r2
    lsls    r2, r2, #1
    cmp     r1, r2
    bls     6f
5:  movs    r0, #0
    strh    r0, [r3]
    strh    r0, [r3, #2]
6:  ldrh    r0, [r3, #2]
    strh    r0, [r3, #4]
    ldr     r0, =pinRec
    bl      persLoad
    movs    r4, #0
7:  mov     r0, r4
    bl      pin_ptr
    bl      pin_check
    adds    r4, r4, #1
    cmp     r4, #PIN_N
    blo     7b
    bl      boot_g
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= 1 s tick =================

    .thumb_func
    .global nx_tick
nx_tick:
    push    {r4, r5, lr}
    bl      tilt_tick
    ldr     r3, =NX_FLD
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    cmp     r0, #3
    beq     12f
    cmp     r0, #2
    bne     11f
    ldr     r4, =SU_T
    ldrh    r5, [r4]
    bl      su_calc
    ldrh    r0, [r4]
    cmp     r0, r5
    beq     1f
    bl      mo_calc
    bl      su_sel
    b       11f
12: bl      px_sel
11: movs    r0, #FIELD
    bl      notify
1:  ldr     r3, =modeIndex       @ ---- dive time / max depth ----
    ldrb    r0, [r3]
    ldr     r4, =DV_SEC
    cmp     r0, #4
    beq     2f
    movs    r0, #0               @ DIVE left: both start again
    str     r0, [r4]
    strh    r0, [r4, #DV_MAX-DV_SEC]
    strb    r0, [r4, #DV_ON-DV_SEC]
    pop     {r4, r5, pc}
2:  movs    r5, #0
    ldr     r3, =AB_STATE        @ depth counts only with the depth profile on
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     3f
    ldr     r3, =DEPTH
    ldrh    r5, [r3]
    ldr     r0, =5000            @ no value yet
    cmp     r5, r0
    blo     3f
    movs    r5, #0
3:  ldrh    r0, [r4, #DV_MAX-DV_SEC]
    cmp     r5, r0
    bls     4f
    strh    r5, [r4, #DV_MAX-DV_SEC]
4:  movs    r1, #DV_START        @ hysteresis against waves
    ldrb    r0, [r4, #DV_ON-DV_SEC]
    cmp     r0, #0
    beq     5f
    movs    r1, #DV_STOP
5:  movs    r0, #0
    cmp     r5, r1
    blo     6f
    movs    r0, #1
6:  strb    r0, [r4, #DV_ON-DV_SEC]
    ldr     r1, [r4]
    adds    r1, r1, r0
    str     r1, [r4]
    movs    r0, #FIELD
    bl      notify
    pop     {r4, r5, pc}
    .equ DV_START, 6                  @ 0.1 m: the dive starts at 0.6 m, ends above 0.4 m
    .equ DV_STOP,  4

    .thumb_func
dv_time_r:                       @ T_FN: "Dive 0:12'30"
    push    {lr}
    ldr     r0, =dvDiveStr
    bl      ae_puts
    ldr     r3, =DV_SEC
    ldr     r0, [r3]
    movs    r1, #1
    bl      mem_hms
    pop     {pc}

    .thumb_func
dv_max_r:                        @ T_FN: "Max 12.3 m"
    push    {lr}
    ldr     r0, =dvMaxStr
    bl      ae_puts
    ldr     r3, =DV_MAX
    ldrh    r0, [r3]
    rsbs    r0, r0, #0
    movs    r1, #8
    bl      mem_val
    pop     {pc}

    .align  2
    .ltorg

@ ================= Compass > Tilt 3D =================

    .equ TL_OZMAX,  4000              @ 400 uT
    .equ TL_NMAX,   32
    .equ TL_TURN,   1700              @ about 6 degrees between two samples
    .equ TL_WMIN,   300               @ spread of up z (tilts of about 20 degrees) needed for a first, rough z offset
    .equ TL_WFINE,  1500              @ about 30 degrees: a good one, it replaces the rough one
    .equ TL_LEVEL,  16322             @ up z of 5 degrees

    .thumb_func
tilt_tick:                       @ 1 s: accelerometer power follows the compass; a new z offset is saved when it stops
    push    {r4, lr}
    ldr     r4, =TL_ON
    ldrb    r0, [r4]
    ldr     r3, =CS_RUN
    ldrb    r1, [r3]
    ands    r0, r1
    ldrb    r1, [r4, #TL_PWR-TL_ON]
    cmp     r0, r1
    beq     9f
    ldr     r3, =LV_ON           @ Level owns the sensor
    ldrb    r3, [r3]
    cmp     r3, #2
    beq     9f
    strb    r0, [r4, #TL_PWR-TL_ON]
    movs    r1, #0
    strb    r1, [r4, #TL_VAL-TL_ON]
    cmp     r0, #0
    bne     1f
    ldr     r3, =TL_ZOK
    ldrh    r1, [r3]
    cmp     r1, #0
    beq     1f
    movs    r1, #2
    ldrsh   r1, [r3, r1]
    movs    r2, #4
    ldrsh   r2, [r3, r2]
    subs    r2, r1, r2
    adds    r2, #15
    cmp     r2, #30              @ within 1.5 uT: not worth an EEPROM write
    bls     1f
    strh    r1, [r3, #4]
    push    {r0}
    ldr     r0, =tlzRec
    bl      persSave
    pop     {r0}
1:  bl      lv_power
9:  pop     {r4, pc}

    .thumb_func
    .global tilt_pre
tilt_pre:                        @ replaces bl MAG_START in the 2 Hz compass tick: the acceleration of the same moment first
    push    {r4, r5, r6, r7, lr}
    sub     sp, #44
    ldr     r3, =TL_PWR
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r3, =IMU_READY
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    mov     r0, sp
    movs    r1, #0
    movs    r2, #36
1:  str     r1, [r0, r2]
    subs    r2, r2, #4
    bpl     1b
    ldr     r1, =IMU_DEV
    ldr     r3, =IMU_READ + 1
    blx     r3
    mov     r7, sp
    movs    r0, #0
    ldrsh   r4, [r7, r0]
    movs    r0, #2
    ldrsh   r5, [r7, r0]
    movs    r0, #4
    ldrsh   r6, [r7, r0]
    mov     r0, r4
    muls    r0, r4, r0
    mov     r1, r5
    muls    r1, r5, r1
    adds    r0, r0, r1
    mov     r1, r6
    muls    r1, r6, r1
    adds    r0, r0, r1
    bl      lv_isqrt
    ldr     r1, =256
    cmp     r0, r1
    blo     9f                   @ no data yet
    str     r0, [sp, #40]
    ldr     r3, =TL_G
    ldr     r1, [r3]
    cmp     r1, #0
    bne     2f
    mov     r1, r0
2:  lsls    r2, r1, #3           @ running length = (7 * old + new) / 8
    subs    r2, r2, r1
    adds    r2, r2, r0
    lsrs    r2, r2, #3
    str     r2, [r3]
    subs    r2, r0, r1
    bpl     3f
    rsbs    r2, r2, #0
3:  lsls    r2, r2, #3
    cmp     r2, r1
    bls     4f
    ldr     r3, =TL_VAL          @ the arm is moving (over 1/8 g off): keep the last direction
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    movs    r0, #2
    strb    r0, [r3]
    b       9f
4:  ldr     r7, =TL_U
    movs    r0, #1
    str     r0, [sp, #36]
    mov     r0, r4
    bl      tl_u1
    mov     r0, r5
    bl      tl_u1
    mov     r0, r6
    bl      tl_u1
    ldr     r3, =TL_VAL
    ldr     r0, [sp, #36]
    strb    r0, [r3]
9:  bl      MAG_START
    add     sp, #44
    pop     {r4, r5, r6, r7, pc}

tl_u1:                           @ r0 = component, r7 = &TL_U[i] (+2), [sp, #40] = length, [sp, #36] = state for TL_VAL
    push    {r0, lr}             @ (8 bytes)
    lsls    r0, r0, #14
    ldr     r1, [sp, #48]
    bl      IDIV
    ldr     r3, =TL_VAL
    ldrb    r3, [r3]
    cmp     r3, #0
    beq     1f
    movs    r1, #0
    ldrsh   r1, [r7, r1]
    subs    r2, r0, r1
    ldr     r3, =TL_TURN
    adds    r2, r2, r3
    lsls    r3, r3, #1
    cmp     r2, r3
    bhi     2f
    adds    r0, r0, r1           @ steady: average with the last sample
    asrs    r0, r0, #1
1:  strh    r0, [r7]
    adds    r7, r7, #2
    pop     {r1, pc}
2:  movs    r1, #2               @ turned: take it as it is
    str     r1, [sp, #44]
    b       1b

    .thumb_func
tl_mul:                          @ (r0 * r1) >> 14, rounded
    muls    r0, r1
    movs    r1, #1
    lsls    r1, r1, #13
    adds    r0, r0, r1
    asrs    r0, r0, #14
    bx      lr

    .align  2
    .ltorg

    @ stack frame of tilt_hook
    .equ TH_X, 0                      @ s16 x, s16 y without the offsets (as the stock corrects them)
    .equ TH_Z, 4
    .equ TH_EX, 8
    .equ TH_EY, 12
    .equ TH_EZ, 16
    .equ TH_NY, 20
    .equ TH_FLAT, 24
    .equ TH_H, 28

    .thumb_func
    .global tilt_hook
tilt_hook:                       @ replaces bl HEAD_CALC: r0 = x, r1 = y (raw), r2 = &field length -> r0 = heading 0.1 deg
    push    {r4, r5, r6, r7, lr}
    sub     sp, #36
    str     r2, [sp, #TH_H]
    mov     r4, r0
    mov     r5, r1
    bl      HEAD_CALC
    str     r0, [sp, #TH_FLAT]
    ldr     r3, =TL_ON
    ldrb    r0, [r3]
    ldrb    r1, [r3, #TL_VAL-TL_ON]
    cmp     r0, #0
    beq     7f
    cmp     r1, #0
    bne     71f
    b       7f
71:
    ldr     r3, =CS_CALST        @ calibration: hold the watch flat, stock heading
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     72f
7:  b       8f
72:
    add     r0, sp, #TH_X
    adds    r1, r0, #2
    mov     r2, r4
    mov     r3, r5
    bl      MAG_SOFT
    ldr     r3, =CS_OFFS         @ offsets s16 x, y (unaligned)
    ldrb    r0, [r3]
    ldrb    r1, [r3, #1]
    lsls    r1, r1, #8
    orrs    r0, r1
    sxth    r0, r0
    ldrb    r1, [r3, #2]
    ldrb    r2, [r3, #3]
    lsls    r2, r2, #8
    orrs    r1, r2
    sxth    r1, r1
    mov     r3, sp
    movs    r2, #TH_X
    ldrsh   r4, [r3, r2]
    movs    r2, #TH_X+2
    ldrsh   r5, [r3, r2]
    subs    r4, r4, r0           @ r4 = Bx, r5 = By
    subs    r5, r5, r1
    ldr     r3, =MAG_XYZ
    movs    r0, #4
    ldrsh   r6, [r3, r0]         @ r6 = Bz with its offset
    ldr     r7, =TL_U
    ldr     r3, =TL_VAL
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     1f
    bl      tl_fit
1:  ldr     r3, =TL_ZOK
    ldrh    r0, [r3]
    cmp     r0, #0
    beq     8f                   @ not known yet: flat heading
    movs    r0, #2
    ldrsh   r0, [r3, r0]
    subs    r6, r6, r0
    movs    r0, #0               @ east = down x B, down = -up
    ldrsh   r0, [r7, r0]
    mov     r1, r6
    bl      tl_mul               @ ux Bz
    str     r0, [sp, #TH_EY]
    movs    r0, #4
    ldrsh   r0, [r7, r0]
    mov     r1, r4
    bl      tl_mul               @ uz Bx
    ldr     r1, [sp, #TH_EY]
    subs    r0, r1, r0
    str     r0, [sp, #TH_EY]
    movs    r0, #4
    ldrsh   r0, [r7, r0]
    mov     r1, r5
    bl      tl_mul               @ uz By
    str     r0, [sp, #TH_EX]
    movs    r0, #2
    ldrsh   r0, [r7, r0]
    mov     r1, r6
    bl      tl_mul               @ uy Bz
    ldr     r1, [sp, #TH_EX]
    subs    r0, r1, r0
    str     r0, [sp, #TH_EX]
    movs    r0, #2
    ldrsh   r0, [r7, r0]
    mov     r1, r4
    bl      tl_mul               @ uy Bx
    str     r0, [sp, #TH_EZ]
    movs    r0, #0
    ldrsh   r0, [r7, r0]
    mov     r1, r5
    bl      tl_mul               @ ux By
    ldr     r1, [sp, #TH_EZ]
    subs    r0, r1, r0
    str     r0, [sp, #TH_EZ]
    movs    r1, #0               @ north = east x down, its 12 o'clock part
    ldrsh   r1, [r7, r1]
    bl      tl_mul               @ Ez ux
    mov     r4, r0
    ldr     r0, [sp, #TH_EX]
    movs    r1, #4
    ldrsh   r1, [r7, r1]
    bl      tl_mul               @ Ex uz
    subs    r5, r0, r4           @ r5 = Ny
    ldr     r4, [sp, #TH_EY]     @ r4 = Ey
    ldr     r0, [sp, #TH_EX]
    muls    r0, r0
    ldr     r1, [sp, #TH_EZ]
    muls    r1, r1
    adds    r0, r0, r1
    mov     r1, r4
    muls    r1, r1
    adds    r0, r0, r1
    bl      lv_isqrt             @ horizontal field, for the stock disturbance check
    mov     r6, r0
    ldr     r3, [sp, #TH_H]
    strh    r0, [r3]
    ldr     r3, =CV_ON           @ upright (12 o'clock raised over 50 deg, back below 40): where one looks through the
    ldrb    r0, [r3]             @ watch, -z, as a camera. Both directions have the same azimuth when 12 o'clock is up
    ldr     r2, =12551
    cmp     r0, #0
    beq     2f
    ldr     r2, =10531
2:  movs    r1, #2
    ldrsh   r1, [r7, r1]
    movs    r0, #0
    cmp     r1, r2
    blt     3f
    movs    r0, #1
3:  strb    r0, [r3]
    cmp     r0, #0
    beq     4f
    movs    r0, #0
    ldrsh   r0, [r7, r0]
    mov     r1, r4
    bl      tl_mul               @ ux Ey
    mov     r5, r0
    movs    r0, #2
    ldrsh   r0, [r7, r0]
    ldr     r1, [sp, #TH_EX]
    bl      tl_mul               @ uy Ex
    subs    r5, r0, r5           @ r5 = -Nz
    ldr     r4, [sp, #TH_EZ]
    rsbs    r4, r4, #0           @ r4 = -Ez
4:  mov     r0, r4
    muls    r0, r0
    mov     r1, r5
    muls    r1, r1
    adds    r0, r0, r1
    bl      lv_isqrt
    lsls    r0, r0, #2
    ldr     r7, =TL_LAST
    cmp     r0, r6
    bhs     1f
    movs    r0, #0               @ 12 o'clock points nearly straight up or down: hold the last heading
    ldrsh   r0, [r7, r0]
    b       9f
1:  mov     r0, r4
    mov     r1, r5
    bl      ATAN2_10
    strh    r0, [r7]
    b       9f
8:  ldr     r0, [sp, #TH_FLAT]
    ldr     r3, =TL_LAST
    strh    r0, [r3]
9:  add     sp, #36
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
    .global tilt_acal
tilt_acal:                       @ running auto calibration, replaces 'ldrb r0,[r4,#0x1a]; cmp r0,#0': r0 = its step. It takes the
    ldrb    r0, [r4, #0x1a]      @ samples as a flat circle, so with Tilt 3D On it gets none (step 4) from a tilted or moving watch
    ldr     r3, =TL_ON
    ldrb    r1, [r3]
    ldrb    r2, [r3, #TL_VAL-TL_ON]
    tst     r1, r1
    beq     8f
    cmp     r2, #1
    blo     8f                   @ no acceleration
    bhi     7f
    movs    r1, #TL_U+4-TL_ON
    ldrsh   r1, [r3, r1]
    ldr     r2, =TL_LEVEL
    cmp     r1, r2
    bge     8f
7:  movs    r0, #4
8:  cmp     r0, #0
    bx      lr

    .thumb_func
tl_fit:                          @ r4, r5, r6 = field (z with the offset), r7 = up: vertical field = const + offset * up z
    push    {r4, r5, r6, lr}     @ -> running least squares fit of the offset
    movs    r0, #0
    ldrsh   r0, [r7, r0]
    mov     r1, r4
    bl      tl_mul
    mov     r4, r0
    movs    r0, #2
    ldrsh   r0, [r7, r0]
    mov     r1, r5
    bl      tl_mul
    adds    r4, r4, r0
    movs    r0, #4
    ldrsh   r5, [r7, r0]         @ r5 = up z
    mov     r0, r5
    mov     r1, r6
    bl      tl_mul
    adds    r4, r4, r0
    lsls    r4, r4, #4           @ r4 = vertical field * 16
    ldr     r6, =TL_MU
    ldr     r3, =TL_N
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    str     r5, [r6]             @ first sample
    str     r4, [r6, #TL_MY-TL_MU]
    movs    r0, #1
    strb    r0, [r3]
    pop     {r4, r5, r6, pc}
1:  cmp     r0, #TL_NMAX
    bhs     2f
    adds    r0, r0, #1
    strb    r0, [r3]
2:  push    {r0, r7}             @ n
    ldr     r1, [r6]
    subs    r5, r5, r1           @ du
    ldr     r1, [r6, #TL_MY-TL_MU]
    subs    r4, r4, r1           @ dy * 16
    mov     r7, r0
    mov     r0, r5
    mov     r1, r7
    bl      IDIV
    ldr     r1, [r6]
    adds    r0, r0, r1
    str     r0, [r6]
    mov     r0, r4
    mov     r1, r7
    bl      IDIV
    ldr     r1, [r6, #TL_MY-TL_MU]
    adds    r0, r0, r1
    str     r0, [r6, #TL_MY-TL_MU]
    asrs    r4, r4, #4
    ldr     r0, =4000            @ a magnet passing by: limit the step
    cmp     r4, r0
    ble     3f
    mov     r4, r0
3:  rsbs    r0, r0, #0
    cmp     r4, r0
    bge     4f
    mov     r4, r0
4:  mov     r0, r5
    muls    r0, r5, r0
    asrs    r0, r0, #8
    ldr     r1, [r6, #TL_W-TL_MU]
    subs    r0, r0, r1
    mov     r1, r7
    bl      IDIV
    ldr     r1, [r6, #TL_W-TL_MU]
    adds    r0, r0, r1
    str     r0, [r6, #TL_W-TL_MU]
    mov     r0, r5
    muls    r0, r4, r0
    asrs    r0, r0, #4
    ldr     r1, [r6, #TL_C-TL_MU]
    subs    r0, r0, r1
    mov     r1, r7
    bl      IDIV
    ldr     r1, [r6, #TL_C-TL_MU]
    adds    r0, r0, r1
    str     r0, [r6, #TL_C-TL_MU]
    cmp     r7, #TL_NMAX/2
    blo     9f
    ldr     r5, [r6, #TL_W-TL_MU]
    ldr     r2, =TL_WMIN
    cmp     r5, r2
    blt     9f                   @ held flat all the time
    lsls    r0, r0, #6           @ slope = C * 2^10 / W
    asrs    r1, r5, #4
    bl      IDIV
    ldr     r1, =TL_OZMAX
    mov     r2, r0
    adds    r2, r2, r1
    lsls    r1, r1, #1
    cmp     r2, r1
    bhi     9f
    ldr     r3, =TL_ZOK
    ldrh    r2, [r3]
    cmp     r2, #0
    bne     4f
    ldr     r1, =0x7f00          @ never saved
    strh    r1, [r3, #4]
4:  ldr     r1, =TL_WFINE
    cmp     r5, r1
    blt     6f
    cmp     r2, #1
    beq     5f
    movs    r1, #1               @ the first good one
7:  strh    r1, [r3]
    strh    r0, [r3, #2]
    b       9f
6:  cmp     r2, #1
    beq     9f                   @ small tilts do not spoil a good one
    movs    r1, #2
    cmp     r2, #0
    beq     7b                   @ the first rough one
5:  movs    r1, #2
    ldrsh   r1, [r3, r1]
    subs    r0, r0, r1
    asrs    r0, r0, #3
    adds    r0, r0, r1
    strh    r0, [r3, #2]
9:  pop     {r0, r7}
    pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

@ ================= Compass > Memory: Custom 1..3 azimuths =================

    .thumb_func
cm_next0:
    movs    r0, #0
    b       cm_next
    .thumb_func
cm_next1:
    movs    r0, #1
    b       cm_next
    .thumb_func
cm_next2:
    movs    r0, #2
cm_next:                         @ NEXT in a Custom N menu: 0 Set, 1 Save, 2 Edit, 3 Delete
    push    {r4, r5, lr}
    ldr     r3, =REF_SLOT
    strb    r0, [r3]
    lsls    r5, r0, #1
    ldr     r3, =AZ
    adds    r5, r5, r3
    ldr     r3, =SLOT_CUR
    ldrb    r4, [r3]
    ldrb    r1, [r3, #1]
    adds    r4, r4, r1
    uxtb    r4, r4
    ldr     r2, =360
    ldr     r3, =HEADING
    ldrh    r1, [r3]             @ r1 = heading now
    ldrh    r0, [r5]
    cmp     r4, #1
    beq     2f
    blo     1f
    cmp     r4, #2
    beq     3f
    cmp     r0, r2               @ Delete: ask first
    bhs     9f                   @ already empty
    movs    r0, #CF_AZ
    bl      cf_open
    b       9f
1:  cmp     r0, r2               @ Set: bearing lock with this azimuth
    bhs     9f                   @ empty slot: nothing to set
    bl      cm_set
    b       9f
2:  mov     r0, r1               @ Save the heading; without one: enter it by hand
    cmp     r0, r2
    bhs     3f
4:  strh    r0, [r5]
    bl      az_save
    bl      goBack
    b       9f
3:  ldrh    r0, [r5]             @ Edit
    cmp     r0, r2
    blo     5f
    mov     r0, r1
    cmp     r0, r2
    blo     5f
    movs    r0, #0
5:  ldr     r3, =AZ_EDIT
    strh    r0, [r3]
    ldr     r0, =azEdView
    bl      openView
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
az_save:
    push    {lr}
    ldr     r0, =azRec
    bl      persSave
    bl      lr_beep
    pop     {pc}

    .thumb_func
cm_set:                          @ r0 = azimuth: lock it and show the compass
    push    {r4, lr}
    ldr     r3, =BRG_LOCK        @ as the stock lock (UP) does, with our azimuth instead of the heading
    strh    r0, [r3]
    movs    r0, #1
    ldr     r3, =BRG_ON
    strb    r0, [r3]
    ldr     r3, =BRG_DIR
    strb    r0, [r3]
    movs    r0, #0
    ldr     r3, =BRG_ST
    strb    r0, [r3]
    ldr     r0, =HEADING
    bl      BRG_UPDATE           @ direction at once, not after the next measurement
    bl      cm_resume
    bl      lr_beep
    bl      goTop                @ closes the menus; in COMP its screen comes back with the lock
    ldr     r3, =modeIndex
    ldrb    r0, [r3]
    cmp     r0, #3
    beq     1f
    bl      cm_resume
    ldr     r4, =MODE_SEL        @ opened from Tools > Settings: go to COMP
    mov     r0, r4
    movs    r1, #4
    bl      SEL_EVT
    ldr     r1, [r4, #8]
    movs    r0, #3
    strb    r0, [r1]
    mov     r0, r4
    movs    r1, #1
    bl      SEL_EVT
1:  ldr     r3, =CS_RUN          @ asleep: start it, as UP on "Start compass"; the bearing screen follows
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r3, =CS_CALOK        @ never calibrated: the stock guides through that first
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      CS_WAKE1
    bl      CS_WAKE2
    ldr     r3, =CS_CALST
    ldrb    r0, [r3]
    movs    r1, #1
    cmp     r0, #0
    beq     2f
    movs    r1, #2
2:  ldr     r3, =CS_STATE
    strb    r1, [r3]
    bl      CS_START
    movs    r0, #0x5c
    bl      notify
9:  pop     {r4, pc}

    .thumb_func
cm_resume:                       @ the state COMP keeps while a locked bearing waits for its return
    movs    r0, #0
    ldr     r3, =CS_FLG          @ +0 lock row, +1 bearing screen, +2 next row, +3 asleep
    strb    r0, [r3]
    strb    r0, [r3, #2]
    strb    r0, [r3, #3]
    movs    r1, #1
    strb    r1, [r3, #1]
    ldr     r3, =CS_BRGV         @ bearing screen open, left by NEXT, left by DOWN
    strb    r0, [r3]
    strb    r0, [r3, #2]
    strb    r0, [r3, #3]
    bx      lr

    .thumb_func
az_ed_enter:
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {pc}
    .thumb_func
az_up1:
    movs    r0, #1
    b       az_step
    .thumb_func
az_dn1:
    ldr     r0, =359
az_step:
    push    {lr}
    ldr     r3, =AZ_EDIT
    ldrh    r1, [r3]
    adds    r0, r0, r1
    ldr     r1, =360
    cmp     r0, r1
    blo     1f
    subs    r0, r0, r1
1:  strh    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}
    .thumb_func
az_ed_ok:
    push    {lr}
    ldr     r3, =REF_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #1
    ldr     r3, =AZ
    ldr     r1, =AZ_EDIT
    ldrh    r1, [r1]
    strh    r1, [r3, r0]
    bl      az_save
    bl      goBack
    movs    r0, #1
    pop     {pc}
    .thumb_func
az_val_r:                        @ T_FN: azimuth
    push    {lr}
    ldr     r3, =AZ_EDIT
    ldrh    r0, [r3]
    movs    r1, #1
    bl      pnum
    pop     {pc}
    .thumb_func
az_dir_r:                        @ T_FN: its compass point, "SW"
    push    {lr}
    ldr     r0, =AZ_EDIT
    bl      HEAD_NAME
    bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

@ ================= Apps > Press O2 =================

    .thumb_func
o2_enter:
    push    {lr}
    bl      app_awake
    bl      ALTI_ON
    movs    r0, #1
nx_open:
    ldr     r3, =NX_FLD
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}
    .thumb_func
o2_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =NX_FLD
    strb    r0, [r3]
    bl      ALTI_OFF
    movs    r0, #1
    pop     {pc}

    .thumb_func
o2_calc:                         @ -> r0 = pressure of oxygen, 0.1 % of sea level, 0 without an altitude
    push    {r4, r5, lr}
    bl      ALT_GET
    sxth    r4, r0
    ldr     r1, =-32768
    cmp     r4, r1
    beq     7f
    ldr     r1, =500
    adds    r4, r4, r1           @ table: -500, 0, .. 9500 m
    bpl     1f
    movs    r4, #0
1:  ldr     r0, =9999
    cmp     r4, r0
    ble     2f
    mov     r4, r0
2:  mov     r0, r4
    bl      divmod
    ldr     r3, =o2Tab
    lsls    r0, r0, #1
    adds    r3, r3, r0
    ldrh    r5, [r3]
    ldrh    r2, [r3, #2]
    subs    r0, r5, r2           @ straight line between two rows
    muls    r0, r1
    ldr     r1, =500
    lsrs    r2, r1, #1
    adds    r0, r0, r2
    bl      divmod
    subs    r0, r5, r0
    movs    r1, #10              @ 0.01 % -> 0.1 %
    adds    r0, r0, #5
    bl      divmod
    pop     {r4, r5, pc}
7:  movs    r0, #0
    pop     {r4, r5, pc}

    .thumb_func
o2_mid_r:                        @ T_FN: "88.7"
    push    {r4, lr}
    bl      o2_calc
    cmp     r0, #0
    bne     1f
    ldr     r0, =bpaNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  movs    r1, #10
    bl      divmod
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
o2_bot_r:                        @ T_FN: "%  1000 m"
    push    {lr}
    bl      app_slp_txt
    cmp     r0, #0
    bne     9f
    ldr     r0, =o2PctStr
    bl      ae_puts
    bl      alt_r
9:  pop     {pc}

    .align  2
    .ltorg
o2Tab:                                      @ standard atmosphere p / p0 x 10000: (1 - 2.25577e-5 h)^5.25588, h = -500, 0, 500 .. 9500 m
    .hword 10607, 10000, 9421, 8870, 8345, 7846, 7371, 6919, 6490, 6083, 5697, 5331
    .hword 4985, 4656, 4346, 4052, 3775, 3513, 3267, 3034, 2815
    .align  2

@ ================= Apps > Sun Compass =================
@ Point 12 o'clock at the sun: the mark on the circle shows north. The sun's azimuth comes from the clock, the date, the
@ saved latitude and today's sunrise / sunset (recalculated on opening): the middle of the day between them is true noon.

    .thumb_func
nx_sel:                          @ r0 = select panel, r1 = kind: show the big number (0) or the text (1)
    push    {lr}
    ldr     r3, =NX_KIND
    strb    r1, [r3]
    movs    r1, #1               @ pick the entry again and redraw
    bl      panelSet
    pop     {pc}

    .thumb_func
sin14:                           @ r0 = angle, 1/4 degree (any) -> r0 = sin * 16384
    push    {r4, r5, lr}
    ldr     r1, =1440
    bl      IDIV
    cmp     r1, #0
    bge     1f
    ldr     r2, =1440
    adds    r1, r1, r2
1:  movs    r5, #0
    ldr     r2, =720
    cmp     r1, r2
    blo     2f
    subs    r1, r1, r2
    movs    r5, #1
2:  lsrs    r2, r2, #1
    cmp     r1, r2
    bls     3f
    lsls    r2, r2, #1
    subs    r1, r2, r1
3:  mov     r0, r1               @ 0..360 quarters: table each 5 degrees, straight line between
    movs    r1, #20
    bl      divmod
    ldr     r3, =sinTab5
    lsls    r0, r0, #1
    adds    r3, r3, r0
    ldrh    r4, [r3]
    ldrh    r0, [r3, #2]
    subs    r0, r0, r4
    muls    r0, r1
    movs    r1, #20
    bl      divmod
    adds    r0, r0, r4
    cmp     r5, #0
    beq     4f
    rsbs    r0, r0, #0
4:  pop     {r4, r5, pc}

    .thumb_func
cos14:
    push    {lr}
    movs    r1, #255
    adds    r1, #105
    adds    r0, r0, r1
    bl      sin14
    pop     {pc}

    .thumb_func
su_min:                          @ r0 = &{u8 hour, u8 minute} -> r0 = minutes
    ldrb    r1, [r0]
    ldrb    r2, [r0, #1]
    movs    r0, #60
    muls    r0, r1
    adds    r0, r0, r2
    bx      lr

    .equ SF_SD, 0                     @ frame: sin / cos of the declination, latitude, hour angle
    .equ SF_CD, 4
    .equ SF_SL, 8
    .equ SF_CL, 12
    .equ SF_SH, 16
    .equ SF_CH, 20

    .thumb_func
su_calc:                         @ once a minute: SU_AZ, SU_OK
    push    {r4, r5, r6, r7, lr}
    sub     sp, #28
    ldr     r7, =TIME
    adds    r0, r7, #4
    bl      su_min
    ldr     r6, =SU_T
    ldrh    r1, [r6]
    cmp     r0, r1
    bne     1f
    b       9f
1:  strh    r0, [r6]
    mov     r5, r0
    movs    r0, #0               @ after midnight: the new day
    bl      SUN_CALC
    ldr     r0, =SR_HM
    bl      su_min
    mov     r4, r0
    ldr     r0, =SR_HM + 2
    bl      su_min
    ldr     r6, =SU_OK
    cmp     r0, r4
    bne     2f
    movs    r0, #2               @ polar day / night
    strb    r0, [r6]
    b       9f
2:  bhi     3f
    ldr     r1, =1440            @ the clock runs in another zone: sunset after midnight
    adds    r0, r0, r1
3:  adds    r0, r0, r4
    lsrs    r0, r0, #1           @ true noon on this clock
    subs    r5, r5, r0           @ hour angle: 1 min = 1/4 degree
    mov     r0, r5
    bl      sin14
    str     r0, [sp, #SF_SH]
    mov     r0, r5
    bl      cos14
    str     r0, [sp, #SF_CH]
    ldr     r3, =LOC_SUN+2       @ s16 0.01 degree
    movs    r0, #0
    ldrsh   r0, [r3, r0]
    movs    r1, #25
    bl      IDIV
    mov     r5, r0
    bl      sin14
    str     r0, [sp, #SF_SL]
    mov     r0, r5
    bl      cos14
    str     r0, [sp, #SF_CL]
    ldrb    r0, [r7, #2]         @ month: days before it
    subs    r0, r0, #1
    lsls    r0, r0, #1
    ldr     r3, =suDays
    ldrh    r0, [r3, r0]
    ldrb    r1, [r7, #3]
    adds    r0, r0, r1
    adds    r0, #10              @ days from the winter solstice
    ldr     r1, =1440
    muls    r0, r1
    ldr     r1, =365
    bl      divmod
    bl      cos14
    ldr     r1, =6518            @ sin 23.44 x 16384
    muls    r0, r1
    asrs    r0, r0, #14
    rsbs    r0, r0, #0           @ sin of the declination
    str     r0, [sp, #SF_SD]
    muls    r0, r0
    ldr     r1, =1 << 28
    subs    r0, r1, r0
    bl      lv_isqrt
    str     r0, [sp, #SF_CD]
    ldr     r1, [sp, #SF_CH]
    bl      tl_mul
    mov     r5, r0               @ cos d * cos H
    ldr     r1, [sp, #SF_CL]
    bl      tl_mul
    mov     r4, r0
    ldr     r0, [sp, #SF_SD]
    ldr     r1, [sp, #SF_SL]
    bl      tl_mul
    adds    r4, r4, r0           @ sin of the height above the horizon
    mov     r0, r4
    bl      su_height
    movs    r0, #0
    ldr     r1, =-238            @ -0.83 degree, as sunrise is defined
    cmp     r4, r1
    blt     4f
    movs    r0, #1
4:  strb    r0, [r6]
    ldr     r0, [sp, #SF_SD]
    ldr     r1, [sp, #SF_CL]
    bl      tl_mul
    mov     r4, r0
    mov     r0, r5
    ldr     r1, [sp, #SF_SL]
    bl      tl_mul
    subs    r4, r4, r0           @ north
    ldr     r0, [sp, #SF_CD]
    ldr     r1, [sp, #SF_SH]
    bl      tl_mul
    rsbs    r0, r0, #0           @ east
    mov     r1, r4
    bl      ATAN2_10
    cmp     r0, #0
    bge     5f
    ldr     r1, =3600
    adds    r0, r0, r1
5:  adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    ldr     r1, =360
    cmp     r0, r1
    blo     6f
    movs    r0, #0
6:  ldr     r3, =SU_AZ
    strh    r0, [r3]
9:  add     sp, #28
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
su_enter:
    push    {lr}
    movs    r0, #1               @ today's sunrise / sunset now
    bl      SUN_CALC
    ldr     r3, =SU_T
    ldr     r0, =0xffff
    strh    r0, [r3]
    bl      su_calc
    bl      mo_calc
    bl      su_sel
    movs    r0, #2
    b       nx_open

    .thumb_func
su_sel:
    push    {lr}
    bl      sm_get
    movs    r0, #1
    eors    r1, r0
    beq     1f
    movs    r1, #1
1:  ldr     r0, =suSel
    bl      nx_sel
    pop     {pc}

    .thumb_func
su_exit:
    push    {lr}
    movs    r0, #0
    ldr     r3, =NX_FLD
    strb    r0, [r3]
    bl      su_wipe
    movs    r0, #1
    pop     {pc}

    .thumb_func
su_wipe:
    push    {lr}
    movs    r1, #0
    movs    r2, #120
    movs    r3, #1
    bl      su_arc
    pop     {pc}

    .thumb_func
su_arc:                          @ r1 = start, r2 = length, r3 = op on the outer circle (seconds circle geometry)
    push    {lr}
    ldr     r0, =SEC_CIRCLE_DATA
    ldr     r0, [r0, #4]
    bl      RING_ARC
    pop     {pc}

    .global su_draw
    .thumb_func
su_draw:                         @ from ring_draw_hook: north = 11 positions wide, E / S / W one position each
    push    {r4, r5, lr}
    bl      su_wipe
    bl      sm_get
    cmp     r1, #1
    bne     9f
    movs    r1, #3
    adds    r0, r0, #1
    bl      divmod
    movs    r4, #120
    subs    r4, r4, r0           @ north is (360 - azimuth) from 12 o'clock
    mov     r1, r4
    subs    r1, r1, #SU_NW/2
    bpl     1f
    adds    r1, #120
1:  mov     r0, r1               @ RING_ARC does not wrap: split
    adds    r0, #SU_NW
    subs    r0, #120
    bls     2f
    mov     r5, r0
    push    {r1}
    movs    r1, #0
    mov     r2, r5
    movs    r3, #0
    bl      su_arc
    pop     {r1}
    movs    r2, #SU_NW
    subs    r2, r2, r5
    b       3f
2:  movs    r2, #SU_NW
3:  movs    r3, #0
    bl      su_arc
    movs    r5, #3
4:  adds    r4, #30
    mov     r1, r4
5:  cmp     r1, #120
    blo     6f
    subs    r1, #120
    b       5b
6:  movs    r2, #1
    movs    r3, #0
    bl      su_arc
    subs    r5, r5, #1
    bne     4b
9:  pop     {r4, r5, pc}
    .equ SU_NW, 11

    .thumb_func
su_mid_r:                        @ T_FN: azimuth of the sun / moon
    push    {lr}
    bl      sm_get
    cmp     r1, #1
    bne     1f
    movs    r1, #1
    bl      pnum
1:  pop     {pc}

    .thumb_func
su_txt_r:                        @ T_FN: instead of the azimuth
    push    {lr}
    bl      sm_get
    cmp     r1, #1
    beq     2f
    bhi     1f
    ldr     r0, =suDownStr
    cmp     r3, #0
    beq     3f
    ldr     r0, =moDownStr
    b       3f
1:  ldr     r0, =suNoStr
    cmp     r3, #0
    beq     3f
    ldr     r0, =bcNoStr
3:  bl      ae_puts
2:  pop     {pc}

    .thumb_func
su_bot_r:                        @ T_FN: "12 to sun" (down: next sunrise, moon: azimuth) and the height take turns
    push    {r4, r5, r6, lr}
    bl      sm_get
    cmp     r1, #1
    bhi     9f
    mov     r4, r0
    mov     r5, r1
    mov     r6, r3
    push    {r2}
    bl      ph2
    pop     {r2}
    cmp     r0, #0
    beq     1f
    mov     r4, r2
    ldr     r0, =heightStr
    bl      ae_puts
    mov     r0, r4
    bl      deg_txt
    pop     {r4, r5, r6, pc}
1:  cmp     r5, #0
    beq     3f
    ldr     r0, =suHintStr
    cmp     r6, #0
    beq     2f
    ldr     r0, =moHintStr
2:  bl      ae_puts
9:  pop     {r4, r5, r6, pc}
3:  cmp     r6, #0
    bne     4f
    ldr     r0, =suRiseStr
    bl      ae_puts
    ldr     r3, =SR_HM
    ldrb    r0, [r3]
    ldrb    r1, [r3, #1]
    movs    r2, #0xff
    bl      mem_clock
    pop     {r4, r5, r6, pc}
4:  ldr     r0, =azSpStr
    bl      ae_puts
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    movs    r0, #0x81
    bl      putChar
    pop     {r4, r5, r6, pc}

    .align  2
    .ltorg
sinTab5:    .hword 0, 1428, 2845, 4240, 5604, 6924, 8192, 9397, 10531, 11585, 12551, 13421, 14189, 14849
            .hword 15396, 15826, 16135, 16322, 16384, 16384
suDays:     .hword 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334
    .align  2

@ ================= Apps > PIN Memory =================

    .thumb_func
pin_ptr:                         @ r0 = slot -> r0 = &PIN_TAB[slot]
    lsls    r1, r0, #2
    adds    r0, r0, r1
    ldr     r1, =PIN_TAB
    adds    r0, r0, r1
    bx      lr

    .thumb_func
pin_check:                       @ r0 = &pin: bad length or digits -> empty
    push    {r4, lr}
    ldrb    r1, [r0]
    cmp     r1, #PIN_DIG
    bhi     8f
    movs    r2, #1
1:  ldrb    r3, [r0, r2]
    lsrs    r4, r3, #4
    cmp     r4, #9
    bhi     8f
    lsls    r4, r3, #28
    lsrs    r4, r4, #28
    cmp     r4, #9
    bhi     8f
    adds    r2, r2, #1
    cmp     r2, #5
    blo     1b
    pop     {r4, pc}
8:  movs    r1, #0
    strb    r1, [r0]
    pop     {r4, pc}

    .thumb_func
pin_count:                       @ -> r0 = saved PINs
    push    {r4, r5, lr}
    movs    r4, #0
    movs    r5, #0
1:  mov     r0, r4
    bl      pin_ptr
    ldrb    r0, [r0]
    cmp     r0, #0
    beq     2f
    adds    r5, r5, #1
2:  adds    r4, r4, #1
    cmp     r4, #PIN_N
    blo     1b
    mov     r0, r5
    pop     {r4, r5, pc}

    .thumb_func
pin_find:                        @ r0 = n (0..), r1 = 1 saved / 0 free -> r0 = slot of the n-th one, 0xff none
    push    {r4, r5, r6, lr}
    mov     r5, r0
    mov     r6, r1
    movs    r4, #0
1:  mov     r0, r4
    bl      pin_ptr
    ldrb    r0, [r0]
    cmp     r0, #0
    beq     2f
    movs    r0, #1
2:  cmp     r0, r6
    bne     3f
    subs    r5, r5, #1
    bmi     4f
3:  adds    r4, r4, #1
    cmp     r4, #PIN_N
    blo     1b
    movs    r4, #0xff
4:  mov     r0, r4
    pop     {r4, r5, r6, pc}

    .thumb_func
pin_store:
    push    {lr}
    ldr     r0, =pinRec
    bl      persSave
    bl      lr_beep
    pop     {pc}

@ list: "Create" (while there is room), then the saved PINs

    .thumb_func
pl_n:                            @ -> r0 = entries, r1 = 1 with Create
    push    {lr}
    bl      pin_count
    movs    r1, #0
    cmp     r0, #PIN_N
    beq     1f
    movs    r1, #1
    adds    r0, r0, #1
1:  pop     {pc}

    .thumb_func
pl_sel:                          @ -> r0 = slot, 0xff = Create
    push    {r4, lr}
    bl      pl_n
    ldr     r3, =PIN_POS
    ldrb    r2, [r3]
    cmp     r2, r0
    blo     1f
    movs    r2, #0
    strb    r2, [r3]
1:  movs    r0, #0xff
    subs    r2, r2, r1
    bmi     2f
    mov     r0, r2
    movs    r1, #1
    bl      pin_find
2:  pop     {r4, pc}

    .thumb_func
pl_enter:
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
pl_up:                           @ as in a menu: UP = previous, goes round as the Logbook
    push    {lr}
    bl      pl_n
    ldr     r3, =PIN_POS
    ldrb    r2, [r3]
    cmp     r2, #0
    bne     1f
    mov     r2, r0
1:  subs    r2, r2, #1
    b       pl_move
    .thumb_func
pl_dn:
    push    {lr}
    bl      pl_n
    ldr     r3, =PIN_POS
    ldrb    r2, [r3]
    adds    r2, r2, #1
    cmp     r2, r0
    blo     pl_move
    movs    r2, #0
pl_move:
    strb    r2, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
pl_ok:
    push    {r4, lr}
    bl      pl_sel
    ldr     r4, =PIN_SLOT
    cmp     r0, #0xff
    bne     1f
    movs    r0, #0               @ Create: lowest free number
    movs    r1, #0
    bl      pin_find
    cmp     r0, #PIN_N
    bhs     9f
    strb    r0, [r4]
    movs    r0, #0
    ldr     r3, =PIN_LEN
    strb    r0, [r3]
    ldr     r3, =PIN_WH
    strb    r0, [r3]
    ldr     r0, =pinEdView
    b       2f
1:  strb    r0, [r4]
    movs    r0, #0
    ldr     r3, =PIN_ACT
    strb    r0, [r3]
    ldr     r0, =pinShView
2:  bl      openView
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pl_mid_r:                        @ T_FN: "Create" / "PIN 1"
    push    {lr}
    bl      pl_sel
    cmp     r0, #0xff
    bne     pin_name
    ldr     r0, =pinCreateStr
    bl      ae_puts
    pop     {pc}
pin_name:                        @ (lr on the stack) r0 = slot: "PIN 1"
    push    {r0}
    ldr     r0, =pinStr
    bl      ae_puts
    pop     {r0}
    adds    r0, r0, #1
    movs    r1, #1
    bl      pnum
    pop     {pc}

    .thumb_func
pl_bot_r:                        @ T_FN: "3/10"
    push    {lr}
    bl      pin_count
    movs    r1, #1
    bl      pnum
    movs    r0, #'/'
    bl      putChar
    movs    r0, #PIN_N
    movs    r1, #1
    bl      pnum
    pop     {pc}

@ shown PIN; the bottom row is what NEXT does: UP / DOWN change Edit / Delete

    .thumb_func
ps_top_r:
    push    {lr}
    ldr     r3, =PIN_SLOT
    ldrb    r0, [r3]
    b       pin_name

    .thumb_func
ps_mid_r:                        @ T_FN: "1234 5678"
    push    {r4, r5, lr}
    ldr     r3, =PIN_SLOT
    ldrb    r0, [r3]
    bl      pin_ptr
    mov     r5, r0
    movs    r4, #0
1:  ldrb    r0, [r5]
    cmp     r4, r0
    bhs     3f
    cmp     r4, #4
    bne     2f
    movs    r0, #' '
    bl      putChar
2:  lsrs    r1, r4, #1
    adds    r1, r1, #1
    ldrb    r0, [r5, r1]
    lsls    r1, r4, #31
    bmi     21f
    lsrs    r0, r0, #4
21: lsls    r0, r0, #28
    lsrs    r0, r0, #28
    adds    r0, #'0'
    bl      putChar
    adds    r4, r4, #1
    b       1b
3:  pop     {r4, r5, pc}

    .thumb_func
ps_bot_r:
    ldr     r3, =PIN_ACT
    ldrb    r3, [r3]
    ldr     r0, =editStr
    cmp     r3, #0
    beq     1f
    ldr     r0, =deleteStr
    b       1f
    .thumb_func
pd_top_r:
    ldr     r0, =pinDelStr
1:  push    {lr}
    bl      ae_puts
    pop     {pc}

    .thumb_func
ps_act:
    push    {lr}
    ldr     r3, =PIN_ACT
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
ps_ok:
    push    {r4, r5, lr}
    ldr     r3, =PIN_ACT
    ldrb    r0, [r3]
    cmp     r0, #0
    ldr     r0, =pinDlView       @ in place of the PIN: BACK returns to the list
    bne     5f
    ldr     r3, =PIN_SLOT        @ Edit: its digits into the editor, at the end
    ldrb    r0, [r3]
    bl      pin_ptr
    ldr     r4, =PIN_ED
    ldrb    r5, [r0]
    movs    r1, #0
1:  lsrs    r2, r1, #1
    adds    r2, r2, #1
    ldrb    r2, [r0, r2]
    lsls    r3, r1, #31
    bmi     2f
    lsrs    r2, r2, #4
2:  lsls    r2, r2, #28
    lsrs    r2, r2, #28
    strb    r2, [r4, r1]
    adds    r1, r1, #1
    cmp     r1, r5
    blo     1b
    movs    r0, #PIN_SAVE
    cmp     r5, #PIN_DIG
    blo     3f
    subs    r5, r5, #1           @ all 8: on the last digit, there is no 9th
    ldrb    r0, [r4, r5]
3:  ldr     r3, =PIN_LEN
    strb    r5, [r3]
    strb    r0, [r3, #PIN_WH-PIN_LEN]
    ldr     r0, =pinEdView
5:  bl      REPLACE_VIEW
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
pd_ok:                           @ confirmed
    push    {lr}
    ldr     r3, =PIN_SLOT
    ldrb    r0, [r3]
    bl      pin_ptr
    movs    r1, #0
    movs    r2, #4
1:  strb    r1, [r0, r2]
    subs    r2, r2, #1
    bpl     1b
    bl      pin_store
    bl      goBack
    movs    r0, #1
    pop     {pc}

@ editor: the digit under the cursor is big, the digits so far below; after them DOWN from 0 / UP from 9 = Save

    .thumb_func
pe_enter:
    push    {lr}
pe_show:
    bl      pe_sel
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
    movs    r0, #FIELD
    bl      blinkStart
    bl      blinkHold            @ start with the value visible
    movs    r0, #1
    pop     {pc}

    .thumb_func
pe_lim:                          @ -> r2 = last wheel value: 9, or Save once there is a digit
    ldr     r3, =PIN_LEN
    ldrb    r1, [r3]
    movs    r2, #9
    cmp     r1, #0
    beq     1f
    movs    r2, #PIN_SAVE
1:  ldr     r3, =PIN_WH
    ldrb    r0, [r3]
    bx      lr

    .thumb_func
pe_up:
    push    {lr}
    bl      pe_lim
    adds    r0, r0, #1
    cmp     r0, r2
    bls     1f
    movs    r0, #0
    b       1f
    .thumb_func
pe_dn:
    push    {lr}
    bl      pe_lim
    subs    r0, r0, #1
    bpl     1f
    mov     r0, r2
1:  strb    r0, [r3]
    bl      pe_sel
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
pe_sel:
    push    {lr}
    ldr     r3, =PIN_WH
    ldrb    r0, [r3]
    movs    r1, #0
    cmp     r0, #PIN_SAVE
    bne     1f
    movs    r1, #1
1:  ldr     r0, =peSel
    bl      nx_sel
    pop     {pc}

    .thumb_func
pe_ok:                           @ NEXT: take the digit; Save or the 8th digit stores the PIN
    push    {r4, r5, lr}
    ldr     r4, =PIN_LEN
    ldrb    r1, [r4]
    ldrb    r0, [r4, #PIN_WH-PIN_LEN]
    cmp     r0, #PIN_SAVE
    beq     2f
    ldr     r3, =PIN_ED
    strb    r0, [r3, r1]
    adds    r1, r1, #1
    strb    r1, [r4]
    movs    r0, #0
    cmp     r1, #4               @ most PINs end here
    bne     1f
    movs    r0, #PIN_SAVE
1:  strb    r0, [r4, #PIN_WH-PIN_LEN]
    cmp     r1, #PIN_DIG
    bhs     2f
    pop     {r4, r5}
    b       pe_show              @ (lr stays on the stack)
2:  ldrb    r5, [r4]
    ldr     r3, =PIN_SLOT
    ldrb    r0, [r3]
    bl      pin_ptr
    strb    r5, [r0]
    ldr     r3, =PIN_ED
    movs    r1, #0
3:  movs    r4, #0               @ two digits per byte, zeros after the end
    cmp     r1, r5
    bhs     4f
    ldrb    r4, [r3, r1]
4:  lsls    r4, r4, #4
    adds    r1, r1, #1
    cmp     r1, r5
    bhs     5f
    ldrb    r2, [r3, r1]
    orrs    r4, r2
5:  adds    r1, r1, #1
    lsrs    r2, r1, #1
    strb    r4, [r0, r2]
    cmp     r1, #PIN_DIG
    blo     3b
    bl      pin_store
    bl      goBack
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
pe_back:                         @ BACK: one digit back, at the first one leave
    push    {lr}
    ldr     r3, =PIN_LEN
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    subs    r1, r1, #1
    strb    r1, [r3]
    ldr     r2, =PIN_ED
    ldrb    r0, [r2, r1]
    strb    r0, [r3, #PIN_WH-PIN_LEN]
    b       pe_show
1:  bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
pe_big_r:                        @ T_FN: big digit
    push    {lr}
    ldr     r3, =PIN_WH
    ldrb    r0, [r3]
    cmp     r0, #PIN_SAVE
    beq     1f
    movs    r1, #1
    bl      pnum
1:  pop     {pc}

    .thumb_func
pe_sav_r:                        @ T_FN: "Save" in its place
    push    {lr}
    ldr     r3, =PIN_WH
    ldrb    r0, [r3]
    cmp     r0, #PIN_SAVE
    bne     1f
    ldr     r0, =pinSaveStr
    bl      ae_puts
1:  pop     {pc}

    .thumb_func
pe_dig_r:                        @ T_FN: "1234 5" (a dash for no digit yet)
    push    {r4, lr}
    movs    r4, #0
1:  ldr     r3, =PIN_LEN
    ldrb    r0, [r3]
    cmp     r4, r0
    bhs     3f
    cmp     r4, #4
    bne     2f
    movs    r0, #' '
    bl      putChar
2:  ldr     r3, =PIN_ED
    ldrb    r0, [r3, r4]
    adds    r0, #'0'
    bl      putChar
    adds    r4, r4, #1
    b       1b
3:  cmp     r4, #0
    bne     4f
    movs    r0, #'-'
    bl      putChar
4:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= data =================

nxStyMid:   .byte 4, 0, 0xe8, 0, 0, 3, 49, 7, 0, 0x20, 0, 0   @ STY_TPL_MID, centred between the title and the bottom row
azRec:      .word 6, AZ, refsDefault, EE_AZ
t3Rec:      .word 1, TL_ON, alDefault, EE_TILT
tlzRec:     .word 4, TL_ZOK, pinDefault, EE_TILTZ
pinRec:     .word PIN_N*5, PIN_TAB, pinDefault, EE_PIN
pinDefault: .space PIN_N*5
    .align  2

    .global t3View
    GE_VIEW t3, ge_enter_t3, STR_TILT
t3Panel:    .word 2, nmt3View, t3PanelList, 2
t3PanelList: .word t3Title, geWord

@ ---- Compass > Memory ----
    .word cmemItems, cmemCount, cmemTitle
    .global cmMenuView
cmMenuView: .word nmCmMenu, cmemCh, 0x1e05
cmemCh:
    .word HND_MENU, 0, cmMenuView-12
    .incbin "gen/menu_children.bin"
cmemItems:
    .word HND_OPEN, STR_CUST1, cslot0View
    .word HND_OPEN, STR_CUST2, cslot1View
    .word HND_OPEN, STR_CUST3, cslot2View
cmemCount:  .word 3, SREF_CUR
cmemTitle:  .word HND_OPEN, STR_MEM, 0

    .macro CSLOTV k
    .word slotItems, slotCount, slotTitle\k
cslot\k\()View: .word nmCSlotView, cslot\k\()Children, 0x1e05
cslot\k\()Children:
    .word HND_MENU, 0, cslot\k\()View-12
    .incbin "gen/menu_children.bin", 0, 12
    .word HND_KEYS, 0, cslot\k\()KeysRef
    .incbin "gen/menu_children.bin", 24, 24
cslot\k\()KeysRef: .word cslot\k\()Keys, 5
cslot\k\()Keys:
    .incbin "gen/menu_keys.bin", 0, 16
    .word cm_next\k, 0x51
    .incbin "gen/menu_keys.bin", 24, 16
    .endm
    CSLOTV 0
    CSLOTV 1
    CSLOTV 2

azEdView:   .word nmAzEdView, azEdCh, 0x1e07
azEdCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, azEdPanel
    .word HND_KEYS,  0, azEdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
azEdKeysRef: .word azEdKeys, 9
azEdKeys:
    .word az_ed_enter, 0x01
    .word cal_exit,  0x04
    .word az_ed_ok,  0x51
    .word az_up1,    0x40
    .word az_up1,    0x45
    .word az_dn1,    0x48
    .word az_dn1,    0x4d
    .word cal_back,  0x59
    .word cal_top,   0x5c
azEdPanel:  .word 2, nmAzEdView, azEdList, 3
azEdList:   .word azEdTitle, azEdMid, azEdBot
    TXTP azEdTitle, FLD_MINUTE, STY_TPL_TOP, T_FN, ref_title_r
    TXTP azEdMid, FIELD, STY_TPL_BIG_MID, T_FN, az_val_r
    TXTP azEdBot, FIELD, STY_TPL_BOTTOM, T_FN, az_dir_r

@ ---- DIVE rows ----
dvTimeV:    .word nmDvTime, dvTimeCh, 1
dvTimeCh:   .word HND_PANEL, 0, dvTimeP
dvMaxV:     .word nmDvMax, dvMaxCh, 1
dvMaxCh:    .word HND_PANEL, 0, dvMaxP
    TXTP dvTimeP, FIELD, STY_TPL_BOTTOM, T_FN, dv_time_r
    TXTP dvMaxP, FIELD, STY_TPL_BOTTOM, T_FN, dv_max_r

    .macro APPV name, nm, enter, exit, extra
\name\()Ch:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, \name\()Panel
    .word HND_KEYS,  0, \name\()KeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
\name\()KeysRef: .word \name\()Keys, 4
\name\()Keys:
    .word \enter,    0x01
    .word \exit,     0x04
    .word cal_back,  0x59
    .word cal_top,   0x5c
    .endm

@ ---- Press O2 ----
    .global o2View
o2View:     .word nmO2View, o2Ch, 4                 @ no automatic return
    APPV o2, nmO2View, o2_enter, o2_exit
o2Panel:    .word 2, nmO2View, o2List, 3
o2List:     .word o2Title, o2Mid, o2Bot
o2Title:    .word 4, nmO2View, STR_O2, STY_LABEL_TOP
    TXTP o2Mid, FIELD, STY_TPL_BIG_MID, T_FN, o2_mid_r
    TXTP o2Bot, FIELD, STY_TPL_BOTTOM, T_FN, o2_bot_r

@ ---- Sun Compass ----
    .global suView
suView:     .word nmSuView, suCh, 5                 @ no automatic return
suCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, suPanel
    .word HND_KEYS,  0, suKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
suKeysRef:  .word suKeys, 6
suKeys:
    .word sm_open,   0x05
    .word su_enter,  0x01
    .word su_exit,   0x04
    .word sm_next,   0x51
    .word cal_back,  0x59
    .word cal_top,   0x5c
suPanel:    .word 2, nmSuView, suList, 4
suList:     .word suTitle, suSel, suBot, suGraph
suSel:      .word 3, nmSuView, suSelL, 2, NX_SELI, NX_KIND
suSelL:     .word suMid, 0, suTxt, 1
    TXTP suTitle, FLD_MINUTE, STY_TPL_TOP, T_FN, sm_top_r
    TXTP suMid, FIELD, STY_TPL_BIG_MID, T_FN, su_mid_r
    TXTP suTxt, FIELD, nxStyMid, T_FN, su_txt_r
    TXTP suBot, FIELD, STY_TPL_BOTTOM, T_FN, su_bot_r
suGraph:    .word 0, nmSuView, FIELD, suGData
    .global suGData
suGData:    .word 8, tdRing, 120 << 8, TD_POS

@ ---- PIN Memory ----
    .global pinView
pinView:    .word nmPinView, plCh, 0x1e07
plCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, plPanel
    .word HND_KEYS,  0, plKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
plKeysRef:  .word plKeys, 8
plKeys:
    .word pl_enter, 0x01
    .word pl_ok,    0x51
    .word pl_up,    0x40
    .word pl_up,    0x45
    .word pl_dn,    0x48
    .word pl_dn,    0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
plPanel:    .word 2, nmPinView, plList, 3
plList:     .word plTitle, plMid, plBot
plTitle:    .word 4, nmPinView, STR_PIN, STY_LABEL_TOP
    TXTP plMid, FIELD, nxStyMid, T_FN, pl_mid_r
    TXTP plBot, FIELD, STY_TPL_BOTTOM, T_FN, pl_bot_r

pinShView:  .word nmPinSh, psCh, 0x1e07
psCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, psPanel
    .word HND_KEYS,  0, psKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
psKeysRef:  .word psKeys, 6
psKeys:
    .word pl_enter, 0x01
    .word ps_ok,    0x51
    .word ps_act,   0x40
    .word ps_act,   0x48
    .word cal_back, 0x59
    .word cal_top,  0x5c
psPanel:    .word 2, nmPinSh, psList, 3
psList:     .word psTop, psMid, psBot
    TXTP psTop, FIELD, STY_TPL_TOP, T_FN, ps_top_r
    TXTP psMid, FIELD, nxStyMid, T_FN, ps_mid_r
    TXTP psBot, FIELD, STY_TPL_BOTTOM, T_FN, ps_bot_r

pinDlView:  .word nmPinDl, pdCh, 0x1e05
pdCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, pdPanel
    .word HND_KEYS,  0, pdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
pdKeysRef:  .word pdKeys, 4
pdKeys:
    .word pl_enter, 0x01
    .word pd_ok,    0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
pdPanel:    .word 2, nmPinDl, pdList, 2
pdList:     .word pdTop, pdMid
    TXTP pdTop, FIELD, STY_TPL_TOP, T_FN, pd_top_r
    TXTP pdMid, FIELD, nxStyMid, T_FN, ps_top_r

pinEdView:  .word nmPinEd, peCh, 7                  @ no automatic return: a half-typed PIN stays
peCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, pePanel
    .word HND_KEYS,  0, peKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
peKeysRef:  .word peKeys, 9
peKeys:
    .word pe_enter, 0x01
    .word cal_exit, 0x04
    .word pe_ok,    0x51
    .word pe_up,    0x40
    .word pe_up,    0x45
    .word pe_dn,    0x48
    .word pe_dn,    0x4d
    .word pe_back,  0x59
    .word cal_top,  0x5c
pePanel:    .word 2, nmPinEd, peList, 3
peList:     .word peTop, peSel, peDig
peSel:      .word 3, nmPinEd, peSelL, 2, NX_SELI, NX_KIND
peSelL:     .word peBig, 0, peSav, 1
    TXTP peTop, FLD_MINUTE, STY_TPL_TOP, T_FN, ps_top_r
    TXTP peBig, FIELD, STY_TPL_BIG_MID, T_FN, pe_big_r
    TXTP peSav, FIELD, nxStyMid, T_FN, pe_sav_r
    TXTP peDig, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, pe_dig_r

    .global tiltStr, deleteStr, o2Str, suncStr, pinMemStr
tiltStr:    .asciz "Tilt 3D"
deleteStr:  .asciz "Delete"
o2Str:      .asciz "Press O2"
suncStr:    .asciz "Sun & moon"
pinMemStr:  .asciz "PIN memory"
pinStr:     .asciz "PIN "
pinCreateStr: .asciz "Create"
pinDelStr:  .asciz "Delete?"
dvDiveStr:  .asciz "Dive "
o2PctStr:   .asciz "%  "
suDownStr:  .asciz "Sun is down"
suNoStr:    .asciz "No sunrise"
suHintStr:  .asciz "12 to sun"
moHintStr:  .asciz "12 to moon"
suRiseStr:  .asciz "Rise "
nmt3View:   .asciz "appTilt3DSettingView"
nmCmMenu:   .asciz "appCompassMemoryMenuView"
nmCSlotView: .asciz "appCompassMemorySlotView"
nmAzEdView: .asciz "appAzimuthEditView"
nmO2View:   .asciz "appPressO2View"
nmSuView:   .asciz "appSunCompassView"
nmPinView:  .asciz "appPinMemoryView"
nmPinSh:    .asciz "appPinShowView"
nmPinDl:    .asciz "appPinDeleteView"
nmPinEd:    .asciz "appPinEditView"
    .align  2
