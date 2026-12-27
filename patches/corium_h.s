@ Corium 1.7.3 (included from corium.s after corium_g.s):
@   - Settings > General > Step > Step length: distance next to the steps (watch face, Var. line, logs)
@   - ALTI / BARO log: steps and distance while recording, Logbook page
@   - Settings > General > Batt counter > NEXT: Changed, Al. thresh., Maximum; "Replace battery soon" on the watch face
@   - Settings > Display > Var. line (up to 3 items taking turns in one bottom row), Top line
@   - Apps > Swatch time, Binary time, Metronome, Converter, Days until

@ ---- RAM: NX_RAM block (zeroed at every start by boot_f) ----
    .equ STL,         NX_RAM+176      @ u8 step length, cm, 0 = Off (EE_STEPL)
    .equ BCF,         NX_RAM+177      @ u8[3] Batt counter: alarm from this month (0 Off), maximum, last confirmed month (EE_BATCF)
    .equ VLI,         NX_RAM+180      @ u8[3] Var. line: items (EE_VARL)
    .equ TLI,         KR+253          @ u8[3] Top line: items (EE_TOPL the first, EE_TOPX the others)
    .equ DUV,         NX_RAM+184      @ u8[4] Days until: on, day, month, year - 2000 (EE_DAYS)
    .equ NE_ID,       NX_RAM+188      @ u8 number editor: descriptor
    .equ NE_ED,       NX_RAM+189      @ u8 its value
    .equ NE_KIND,     NX_RAM+190      @ u8 0 word (Off), 1 number
    .equ NE_SELI,     NX_RAM+191      @ u8 select panel index
    .equ BCM_CUR,     NX_RAM+192      @ u8[2] Batt counter menu cursor + scroll
    .equ VR_T,        NX_RAM+194      @ u16 seconds the Var. line has been shown
    .equ TL_V,        NX_RAM+196      @ u8 top line: 1 = narrow (an icon stands at UP)
    .equ TX_NAR,      NX_RAM+197      @ u8 the text being printed must be short
    .equ LE_K,        NX_RAM+198      @ u8 line editor: 0 Var. line, 1 Top line
    .equ LE_ST,       NX_RAM+199      @ u8 its step 0..2
    .equ LE_ED,       NX_RAM+200      @ u8[3] its items
    .equ ST_PH,       NX_RAM+203      @ u8 steps row: 0 steps, 1 distance
    .equ LS_PREV,     NX_RAM+204      @ u32 log: step counter a second ago
    .equ LS_OK,       NX_RAM+209      @ u8 1 = LS_PREV is known
    .equ MT_ON,       NX_RAM+208      @ u8 metronome running
    .equ MT_BPM,      NX_RAM+210      @ u8 beats per minute
    .equ MT_T,        NX_RAM+211      @ u8 1/100 s left of the beep
    .equ MT_ACC,      NX_RAM+212      @ u16 beat phase, 6000 = one beat
    .equ DU_ST,       NX_RAM+214      @ u8 Days until: 0 shown, 1 On / Off, 2 day, 3 month, 4 year
    .equ DU_KIND,     NX_RAM+215      @ u8 0 word, 1 number
    .equ DU_SELI,     NX_RAM+216
    .equ DU_ED,       NX_RAM+217      @ u8[4] edited DUV
    .equ CV_ST,       NX_RAM+221      @ u8 converter: 0 quantity, 1 from, 2 to, 3 value
    .equ CV_CAT,      NX_RAM+222
    .equ CV_FR,       NX_RAM+223
    .equ CV_TO,       NX_RAM+224
    .equ CV_KIND,     NX_RAM+225      @ u8 0 text, 1 digits
    .equ CV_SELI,     NX_RAM+226
    .equ CV_CUR,      NX_RAM+227      @ u8 digit under the cursor
    .equ CV_DIG,      NX_RAM+228      @ u8[6] 5 digits and the tenths; temperature: the first one is the sign
    .equ BA_LEFT,     NX_RAM+234      @ u8 not used
    .equ MT_NODE,     NX_RAM+236      @ u32[4] soft timer node: keeps the 1/100 s counter running
    .equ CV_PNL,      NX_RAM+252      @ 6 x 16 B: digit panels (the one under the cursor is on the blinking field)
    .equ CV_BUF,      NX_RAM+348      @ u8[16] digits of the result

    .equ BC_LIM,      60              @ months
    .equ STL_MIN,     30
    .equ STL_MAX,     150
    .equ VAR_IDX,     TEMP_IDX+6      @ bottom row: Var. line
    .equ DAT_IDX,     TEMP_IDX+7      @ bottom row: date (Top line shows something else)
    .equ DAY_IDX,     TEMP_IDX+8      @ bottom row: Days until
    .equ NAM_IDX,     TEMP_IDX+9      @ bottom row: holiday or name day

    .equ LI_OFF,   0                  @ items of Var. line and Top line
    .equ LI_DATE,  1
    .equ LI_SEC,   2
    .equ LI_DUAL,  3
    .equ LI_ZULU,  4
    .equ LI_ALM,   5
    .equ LI_RISE,  6
    .equ LI_SET,   7
    .equ LI_STEP,  8
    .equ LI_DIST,  9
    .equ LI_BATT,  10
    .equ LI_TEMP,  11
    .equ LI_PRES,  12
    .equ LI_ALT,   13
    .equ LI_DAYS,  14
    .equ LI_NAME,  15
    .equ LI_N,     16

    .equ RTC_INTF, 0x400000D0
    .equ RTC_INTE, 0x400000D2
    .equ MT_MIN,   30
    .equ MT_MAX,   240
    .equ MT_LEN,   3                  @ 1/100 s
    .equ MT_HZ,    4096

    .text
    .align  2
    .thumb_func
boot_h:                          @ from boot_g, NX_RAM is zero
    push    {r4, lr}
    ldr     r0, =stlRec
    bl      persLoad
    ldr     r3, =STL
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    mov     r1, r0
    subs    r1, #STL_MIN
    cmp     r1, #STL_MAX-STL_MIN
    bls     1f
    movs    r0, #75
    strb    r0, [r3]
1:  ldr     r0, =bcfRec
    bl      persLoad
    ldr     r3, =BCF
    ldrb    r0, [r3]
    cmp     r0, #BC_LIM
    bhi     11f
    ldrb    r0, [r3, #1]
    subs    r0, r0, #1
    cmp     r0, #BC_LIM
    blo     2f
11: movs    r0, #12
    strb    r0, [r3]
    movs    r0, #16
    strb    r0, [r3, #1]
    movs    r0, #0
    strb    r0, [r3, #2]
2:  ldr     r0, =vlRec
    bl      persLoad
    ldr     r4, =VLI
    movs    r2, #3
3:  ldrb    r0, [r4]
    cmp     r0, #LI_N
    blo     4f
    movs    r0, #0
    strb    r0, [r4]
4:  adds    r4, r4, #1
    subs    r2, r2, #1
    bne     3b
    ldr     r0, =tlRec
    bl      persLoad
    ldr     r3, =TLI
    ldrb    r0, [r3]
    subs    r1, r0, #1
    cmp     r1, #LI_N-1
    blo     5f
    movs    r0, #LI_DATE
    strb    r0, [r3]
5:  ldr     r0, =txRec
    bl      persLoad
    ldr     r3, =TLI
    ldrb    r0, [r3, #1]
    ldrb    r1, [r3, #2]
    cmp     r0, #LI_N
    blo     6f
    movs    r0, #0
6:  cmp     r1, #LI_N
    bhs     7f
    cmp     r0, #0
    bne     8f
7:  movs    r1, #0
8:  strb    r0, [r3, #1]
    strb    r1, [r3, #2]
    ldr     r0, =duRec
    bl      persLoad
    bl      du_check
    ldr     r3, =MT_BPM
    movs    r0, #100
    strb    r0, [r3]
    bl      boot_i
    pop     {r4, pc}

    .thumb_func
face_on:                         @ -> r0 = 1 while the watch face is shown
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    ldr     r3, =modeIndex
    ldrb    r1, [r3]
    orrs    r0, r1
    rsbs    r1, r0, #0
    adcs    r0, r1
    bx      lr

    .thumb_func
h_tick:                          @ 1 s, from dst_main (main context)
    push    {r4, r5, lr}
    bl      ba_tick
    bl      var_tick
    bl      tl_tick
    bl      i_tick
    ldr     r3, =LR_ST           @ not recording: the next log starts counting steps anew
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     3f
    movs    r0, #0
    ldr     r3, =LS_OK
    strb    r0, [r3]
3:  ldr     r4, =hSecViews       @ screens with something that changes every second
1:  ldr     r0, [r4]
    cmp     r0, #0
    beq     9f
    bl      top_is
    cmp     r0, #0
    beq     2f
    bl      hb_redraw
    b       9f
2:  adds    r4, r4, #4
    b       1b
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ================= number editor: Step length, Al. thresh., Maximum =================
@ descriptor (16 B): title, u8 *value, record, min, max, Off allowed, unit (0 cm, 1 months)

    .thumb_func
ne_desc:                         @ -> r0 = descriptor
    ldr     r3, =NE_ID
    ldrb    r0, [r3]
    lsls    r0, r0, #4
    ldr     r3, =neTab
    adds    r0, r0, r3
    bx      lr

    .thumb_func
ne_enter0:
    movs    r0, #0
    b       ne_enter
    .thumb_func
ne_enter1:
    movs    r0, #1
    b       ne_enter
    .thumb_func
ne_enter2:
    movs    r0, #2
ne_enter:
    push    {lr}
    ldr     r3, =NE_ID
    strb    r0, [r3]
    bl      ne_desc
    ldr     r0, [r0, #4]
    ldrb    r0, [r0]
    bl      ne_put
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {pc}

    .thumb_func
ne_put:                          @ r0 = new value: show it
    push    {lr}
    ldr     r3, =NE_ED
    strb    r0, [r3]
    subs    r1, r0, #1
    sbcs    r0, r1               @ 0 word, else number
    ldr     r3, =NE_KIND
    ldrb    r1, [r3]
    strb    r0, [r3]
    cmp     r0, r1
    beq     1f
    ldr     r0, =neSel
    movs    r1, #1
    bl      panelSet
1:  bl      hb_redraw
    pop     {pc}

    .thumb_func
ne_up:
    push    {r4, r5, lr}
    movs    r0, #1
    bl      hold_mul
    mov     r5, r0
    bl      ne_desc
    ldr     r3, =NE_ED
    ldrb    r4, [r3]
    ldrb    r1, [r0, #12]
    ldrb    r2, [r0, #13]
    cmp     r4, r1
    blo     2f                   @ Off -> min
    cmp     r4, r2
    bhs     1f
    adds    r4, r4, r5
    cmp     r4, r2
    bls     ne_set
    mov     r4, r2
    b       ne_set
1:  ldrb    r4, [r0, #14]        @ max -> Off / min
    cmp     r4, #0
    beq     2f
    movs    r4, #0
    b       ne_set
2:  mov     r4, r1
ne_set:
    mov     r0, r4
    bl      ne_put
    bl      blinkHold
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
ne_down:
    push    {r4, r5, lr}
    movs    r0, #1
    bl      hold_mul
    mov     r5, r0
    bl      ne_desc
    ldr     r3, =NE_ED
    ldrb    r4, [r3]
    ldrb    r1, [r0, #12]
    ldrb    r2, [r0, #13]
    cmp     r4, r1
    blo     2f                   @ Off -> max
    beq     1f
    subs    r4, r4, r5
    cmp     r4, r1
    bge     ne_set
    mov     r4, r1
    b       ne_set
1:  ldrb    r4, [r0, #14]        @ min -> Off / max
    cmp     r4, #0
    beq     2f
    movs    r4, #0
    b       ne_set
2:  mov     r4, r2
    b       ne_set

    .thumb_func
ne_ok:
    push    {r4, r5, lr}
    bl      ne_desc
    mov     r4, r0
    ldr     r3, =NE_ED
    ldrb    r0, [r3]
    ldr     r2, [r4, #4]
    ldrb    r1, [r2]
    cmp     r0, r1
    beq     1f
    strb    r0, [r2]
    ldr     r3, =NE_ID
    ldrb    r0, [r3]
    subs    r0, r0, #1
    cmp     r0, #1
    bhi     2f
    movs    r0, #0               @ battery limits changed: the alarm may come again
    ldr     r3, =BCF
    strb    r0, [r3, #2]
2:  ldr     r0, [r4, #8]
    bl      persSave
    bl      lr_beep
1:  bl      goBack
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
ne_title_r:
    push    {lr}
    bl      ne_desc
    ldr     r0, [r0]
    bl      ae_puts
    pop     {pc}

    .thumb_func
ne_word_r:
    push    {lr}
    ldr     r0, =offStr
    bl      ae_puts
    pop     {pc}

    .thumb_func
ne_num_r:
    push    {lr}
    bl      ne_desc
    ldrb    r1, [r0, #15]
    ldr     r3, =NE_ED
    ldrb    r0, [r3]
    cmp     r1, #2
    bne     1f
    bl      k_go_num
    pop     {pc}
1:  movs    r1, #1
    bl      pnum
    pop     {pc}

    .thumb_func
ne_bot_r:                        @ "cm", with feet chosen "cm = 30 in"; "months"; "m" / "yd"
    push    {r4, lr}
    ldr     r3, =NE_ED
    ldrb    r4, [r3]
    cmp     r4, #0
    beq     9f
    bl      ne_desc
    ldrb    r0, [r0, #15]
    cmp     r0, #0
    beq     1f
    cmp     r0, #2
    beq     2f
    ldr     r0, =baMonStr
    bl      ae_puts
    pop     {r4, pc}
2:  bl      k_go_unit
    pop     {r4, pc}
1:  ldr     r0, =cmStr
    bl      ae_puts
    ldr     r3, =ALT_UNIT
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     9f
    ldr     r0, =cmInStr
    bl      ae_puts
    movs    r0, #100             @ / 2.54
    muls    r0, r4
    adds    r0, #127
    movs    r1, #254
    bl      divmod
    movs    r1, #1
    bl      pnum
    ldr     r0, =inStr
    bl      ae_puts
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= steps: distance, row on the watch face, log =================

    .thumb_func
steps_now:                       @ -> r0 = steps of today
    push    {r3, lr}
    mov     r0, sp
    bl      STEPS_GET
    ldr     r0, [sp]
    pop     {r3, pc}

    .thumb_func
dist_txt:                        @ r0 = steps, r1 = step length cm: "6.18 km" / "3.84 mi"
    push    {r4, lr}
    ldr     r2, =6000000         @ no overflow
    cmp     r0, r2
    bls     1f
    mov     r0, r2
1:  muls    r0, r1               @ cm
    ldr     r3, =ALT_UNIT
    ldrb    r2, [r3]
    ldr     r4, =spKmStr
    ldr     r1, =1000            @ 0.01 km
    cmp     r2, #1
    bne     2f
    ldr     r4, =spMiStr
    ldr     r1, =1609            @ 0.01 mi = 1609.3 cm
2:  bl      divmod
    ldr     r1, =10000
    cmp     r0, r1
    blo     3f
    movs    r1, #100             @ from 100 km without decimals
    bl      divmod
    movs    r1, #1
    bl      pnum
    b       4f
3:  movs    r1, #2
    bl      pdec
4:  mov     r0, r4
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
steps_txt:                       @ r0 = steps: "Step 5230"
    push    {r4, lr}
    mov     r4, r0
    ldr     r0, =stepSpStr
    bl      ae_puts
    mov     r0, r4
    bl      pnum32
    pop     {r4, pc}

    .thumb_func
st_top_r:                        @ T_FN: top of the steps row: steps and distance take turns
    push    {lr}
    bl      steps_now
    ldr     r3, =STL
    ldrb    r1, [r3]
    ldr     r3, =ST_PH
    ldrb    r2, [r3]
    cmp     r1, #0
    beq     1f
    cmp     r2, #0
    beq     1f
    bl      dist_txt
    pop     {pc}
1:  bl      steps_txt
    pop     {pc}

    .thumb_func
ph2:                             @ -> r0 = 0 / 1, changes every 2 s
    ldr     r3, =TIME
    ldrb    r0, [r3, #6]
    lsls    r0, r0, #30
    lsrs    r0, r0, #31
    bx      lr

    .thumb_func
lg_steps:                        @ 1 s while recording, r4 = header: adds the steps of this second
    push    {r5, lr}
    ldrb    r0, [r4, #LH_FL]
    lsls    r0, r0, #28
    bmi     9f                   @ depth log: no steps
    bl      steps_now
    ldr     r3, =LS_PREV
    ldr     r1, [r3]
    str     r0, [r3]
    ldrb    r2, [r3, #LS_OK-LS_PREV]
    movs    r5, #1
    strb    r5, [r3, #LS_OK-LS_PREV]
    cmp     r2, #0
    beq     9f
    subs    r1, r0, r1
    bhs     1f
    mov     r1, r0               @ the counter started from 0 at midnight
1:  ldr     r0, [r4, #LH_STEPS]
    adds    r0, r0, r1
    str     r0, [r4, #LH_STEPS]
    mov     r1, r4
    adds    r1, #LH_STL
    ldr     r3, =STL
    ldrb    r0, [r3]
    strb    r0, [r1]
9:  pop     {r5, pc}

    .thumb_func
lg_dist:                         @ r4 = header: print the distance, or nothing without a step length
    push    {lr}
    mov     r1, r4
    adds    r1, #LH_STL
    ldrb    r1, [r1]
    cmp     r1, #0
    beq     9f
    ldr     r0, [r4, #LH_STEPS]
    bl      dist_txt
9:  pop     {pc}

    .thumb_func
lr_stp_r:                        @ T_FN: ALTI / BARO row: steps and distance of the log take turns
    push    {r4, lr}
    bl      lr_hdr
    mov     r4, r0
    adds    r0, #LH_STL
    ldrb    r0, [r0]
    cmp     r0, #0
    beq     1f
    bl      ph2
    cmp     r0, #0
    beq     1f
    bl      lg_dist
    pop     {r4, pc}
1:  ldr     r0, [r4, #LH_STEPS]
    bl      steps_txt
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Batt counter: menu, alarm on the watch face =================

    .thumb_func
bc_menu:                         @ NEXT in Batt counter
    push    {lr}
    ldr     r0, =bcMenuView
    bl      openView
    movs    r0, #1
    pop     {pc}

    .thumb_func
ba_tick:                         @ 1 s: time to replace the battery?
    push    {lr}
    bl      face_on
    cmp     r0, #0
    beq     9f
    ldr     r3, =TIME            @ no date yet right after a start
    ldrh    r0, [r3]
    ldr     r1, =2020
    cmp     r0, r1
    blo     9f
    bl      bc_months
    ldr     r3, =BCF
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     9f
    cmp     r0, r1               @ signed: -1 = no date set
    blt     9f
    ldrb    r1, [r3, #2]
    cmp     r0, r1
    ble     9f
    bl      alRingBusy
    cmp     r0, #0
    bne     9f
    ldr     r0, =baView
    bl      openView
9:  pop     {pc}

    .thumb_func
ba_ok:                           @ BACK: seen, again next month
    push    {lr}
    bl      bc_months
    cmp     r0, #250
    ble     1f
    movs    r0, #250
1:  ldr     r3, =BCF
    strb    r0, [r3, #2]
    ldr     r0, =bcfRec
    bl      persSave
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
ba_left:                         @ -> r0 = months left to the maximum (signed)
    push    {lr}
    bl      bc_months
    ldr     r3, =BCF
    ldrb    r1, [r3, #1]
    subs    r0, r1, r0
    pop     {pc}

    .thumb_func
ba_lo_r:                         @ T_FN: "soon" / "now"
    push    {lr}
    bl      ba_left
    ldr     r1, =baSoonStr
    cmp     r0, #0
    bgt     1f
    ldr     r1, =baNowStr
1:  mov     r0, r1
    bl      ae_puts
    pop     {pc}

    .thumb_func
ba_bot_r:                        @ T_FN: "4 months" left
    push    {r4, lr}
    bl      ba_left
    mov     r4, r0
    cmp     r0, #0
    bgt     1f
    movs    r0, #0
1:  movs    r1, #1
    bl      pnum
    ldr     r0, =baLeftStr
    cmp     r4, #1
    bne     2f
    ldr     r0, =baLeft1Str
2:  bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= items of Var. line and Top line =================

    .thumb_func
li_avail:                        @ r0 = item -> r0 = 1 when it has something to show
    push    {lr}
    cmp     r0, #LI_OFF
    beq     8f
    cmp     r0, #LI_DUAL
    bne     1f
    ldr     r3, =DUAL_ON
    b       6f
1:  cmp     r0, #LI_ALM
    bne     2f
    bl      al_next
    mvns    r0, r0
    lsrs    r0, r0, #31
    pop     {pc}
2:  cmp     r0, #LI_RISE
    beq     3f
    cmp     r0, #LI_SET
    bne     4f
3:  ldr     r3, =SR_HM
    ldrb    r0, [r3]
    cmp     r0, #23
    bhi     8f
    b       7f
4:  cmp     r0, #LI_STEP
    beq     5f
    cmp     r0, #LI_DIST
    bne     41f
    ldr     r3, =STL
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     8f
5:  ldr     r3, =STEPS_ON
    b       6f
41: cmp     r0, #LI_NAME
    bne     42f
    bl      k_nd_on
    pop     {pc}
42: cmp     r0, #LI_DAYS
    bne     7f
    ldr     r3, =DUV
6:  ldrb    r0, [r3]
    cmp     r0, #0
    beq     8f
7:  movs    r0, #1
    pop     {pc}
8:  movs    r0, #0
    pop     {pc}

    .thumb_func
li_name:                         @ r0 = item -> r0 = its name
    lsls    r0, r0, #2
    ldr     r3, =liNames
    ldr     r0, [r3, r0]
    bx      lr

    .thumb_func
li_txt:                          @ r0 = item: print it
    push    {r4, lr}
    lsls    r0, r0, #2
    ldr     r3, =liFns
    ldr     r3, [r3, r0]
    blx     r3
    pop     {r4, pc}

    .thumb_func
li_none:
    push    {lr}
    ldr     r0, =offStr
    bl      ae_puts
    pop     {pc}

    .thumb_func
dt_txt:                          @ "Th 24.12.26", without the year when an icon stands at UP
    push    {r4, r5, r6, lr}
    ldr     r0, =WD_ARG               @ the factory weekday object {9, WEEKDAY, strings, 7}
    bl      TYPE9_RENDER
    movs    r0, #' '
    bl      putChar
    ldr     r6, =TIME
    ldrb    r4, [r6, #3]
    ldrb    r5, [r6, #2]
    ldr     r3, =DATE_FMT
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     1f
    mov     r0, r4               @ month first
    mov     r4, r5
    mov     r5, r0
1:  mov     r0, r4
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r5
    movs    r1, #1
    bl      pnum
    ldr     r3, =TX_NAR
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    movs    r0, #'.'
    bl      putChar
    ldrh    r0, [r6]
    movs    r1, #100
    bl      divmod
    mov     r0, r1
    movs    r1, #2
    bl      pnum
9:  pop     {r4, r5, r6, pc}

    .thumb_func
sec_txt:
    push    {lr}
    ldr     r3, =TIME
    ldrb    r0, [r3, #6]
    movs    r1, #2
    bl      pnum                 @ only the number, as the stock bottom row
    pop     {pc}

    .thumb_func
dual_txt:                        @ "19:45 D" / "7:45pm D"
    push    {lr}
    ldr     r3, =DT_HM
    ldrb    r0, [r3]
    ldrb    r1, [r3, #1]
    bl      clk_hm
    movs    r0, #' '
    bl      putChar
    movs    r0, #'D'
    bl      putChar
    pop     {pc}

    .thumb_func
bmt:                             @ -> r0 = 0.01 beat 0..99999 (Biel time, UTC + 1), r1 = 1; r1 = 0 without a date
    push    {lr}
    bl      ep_calc
    movs    r1, #0
    cmp     r0, #0
    beq     9f
    ldr     r1, =3600
    adds    r0, r0, r1
    ldr     r1, =86400
    bl      divmod
    movs    r0, #125
    muls    r0, r1
    movs    r1, #108
    bl      divmod
    movs    r1, #1
9:  pop     {pc}

    .thumb_func
li_zulu:
    push    {lr}
    bl      zu_render
    pop     {pc}

    .thumb_func
alm_txt:                         @ "Al 15:00"
    push    {r4, lr}
    bl      al_next
    mov     r4, r0
    ldr     r0, =liAlStr
    bl      ae_puts
    mov     r0, r4
    movs    r1, #60
    bl      divmod
    bl      clk_hm
    pop     {r4, pc}

    .thumb_func
rise_txt:                        @ "Rise 7:58"
    push    {r4, lr}
    ldr     r0, =liRiseStr
    ldr     r1, =liSrStr
    ldr     r4, =SR_HM
    b       1f
    .thumb_func
set_txt:                         @ "Set 16:01"
    push    {r4, lr}
    ldr     r0, =liSetStr
    ldr     r1, =liSsStr
    ldr     r4, =SR_HM+2
1:  ldr     r3, =TX_NAR          @ "SR 10:02 am" next to an icon
    ldrb    r3, [r3]
    cmp     r3, #0
    beq     2f
    mov     r0, r1
2:  bl      ae_puts
    ldrb    r0, [r4]
    ldrb    r1, [r4, #1]
    bl      clk_hm
    pop     {r4, pc}

    .thumb_func
li_steps:
    push    {lr}
    bl      steps_now
    bl      steps_txt
    pop     {pc}

    .thumb_func
li_dist:
    push    {lr}
    bl      steps_now
    ldr     r3, =STL
    ldrb    r1, [r3]
    bl      dist_txt
    pop     {pc}

    .thumb_func
li_batt:                         @ "Batt 87%"
    push    {lr}
    ldr     r0, =liBattStr
    bl      ae_puts
    bl      batt_pct
    movs    r1, #1
    bl      pnum
    movs    r0, #'%'
    bl      putChar
    pop     {pc}

    .thumb_func
li_temp:                         @ "21.5 C" with the degree sign
    push    {r4, lr}
    ldr     r3, =TEMP_VAL
    movs    r1, #0
    ldrsh   r0, [r3, r1]
    movs    r4, #'C'
    ldr     r3, =TEMP_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    movs    r1, #9
    muls    r0, r1
    movs    r1, #5
    bl      sdiv
    ldr     r1, =320
    adds    r0, r0, r1
    movs    r4, #'F'
1:  bl      sdec1
    movs    r0, #0x81
    bl      putChar
    mov     r0, r4
    bl      putChar
    pop     {r4, pc}

    .thumb_func
sdiv:                            @ r0 = signed / r1 unsigned, rounded -> r0
    push    {r4, lr}
    mov     r4, r0
    lsrs    r2, r1, #1
    cmp     r0, #0
    bge     1f
    rsbs    r0, r0, #0
1:  adds    r0, r0, r2
    bl      divmod
    cmp     r4, #0
    bge     2f
    rsbs    r0, r0, #0
2:  pop     {r4, pc}

    .thumb_func
sdec1:                           @ r0 = signed, 0.1 units: "-12.3"
    push    {r4, lr}
    mov     r4, r0
    cmp     r0, #0
    bge     1f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
1:  mov     r0, r4
    movs    r1, #1
    bl      pdec32
    pop     {r4, pc}

    .thumb_func
pdec32:                          @ r0 = u32, 0.1 units
    push    {r4, lr}
    movs    r1, #10
    bl      divmod
    mov     r4, r1
    bl      pnum32
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    pop     {r4, pc}

    .thumb_func
li_pres:                         @ "1013.2 hPa"; no unit next to an icon
    push    {lr}
    bl      slp_iso
    uxth    r0, r0
    bl      mem_pres
    ldr     r3, =TX_NAR
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    movs    r0, #1
    bl      mem_unit
9:  pop     {pc}

    .thumb_func
li_alt:                          @ "1234 m", from the background measurement
    push    {lr}
    bl      alt_iso
    sxth    r0, r0
    bl      mem_alt
    movs    r0, #0
    bl      mem_unit
    pop     {pc}

    .align  2
    .ltorg

@ ================= Var. line, Top line, Date and Days until on the watch face =================

    .thumb_func
var_count:                       @ -> r0 = items of the Var. line that can be shown now
    ldr     r0, =VLI
    .thumb_func
cyc_count:                       @ r0 = u8[3] items -> r0 = how many of them can be shown now
    push    {r4, r5, r6, lr}
    mov     r4, r0
    movs    r5, #3
    movs    r6, #0
1:  ldrb    r0, [r4]
    bl      li_avail
    adds    r6, r6, r0
    adds    r4, r4, #1
    subs    r5, r5, #1
    bne     1b
    mov     r0, r6
    pop     {r4, r5, r6, pc}

    .thumb_func
cyc_item:                        @ r0 = u8[3] items -> r0 = the one whose turn it is, 0 none. By the clock: both lines change
    push    {r4, r5, lr}         @ together (one display refresh)
    mov     r5, r0
    bl      cyc_count
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    movs    r0, #0
    bl      k_turn
    mov     r1, r4
    bl      divmod
    mov     r4, r1               @ the r1-th shown one
2:  ldrb    r0, [r5]
    bl      li_avail
    cmp     r0, #0
    beq     3f
    subs    r4, r4, #1
    bmi     4f
3:  adds    r5, r5, #1
    b       2b
4:  ldrb    r0, [r5]
9:  pop     {r4, r5, pc}

    .thumb_func
var_r:                           @ T_FN: "Cycle" for the first 2 to 4 s, then the items by turns
    push    {lr}
    movs    r0, #0
    ldr     r3, =TX_NAR
    strb    r0, [r3]
    ldr     r3, =VR_T
    ldrh    r0, [r3]
    cmp     r0, #5
    bhs     1f
    ldr     r0, =cycleStr
    bl      ae_puts
    pop     {pc}
1:  ldr     r0, =VLI
    bl      cyc_item
    cmp     r0, #0
    beq     9f
    bl      li_txt
9:  pop     {pc}

    .thumb_func
tl_has:                          @ r4 = item -> r0 = 1 when it is one of the top line
    ldr     r3, =TLI
    ldrb    r0, [r3]
    cmp     r0, r4
    beq     1f
    ldrb    r0, [r3, #1]
    cmp     r0, r4
    beq     1f
    ldrb    r0, [r3, #2]
    cmp     r0, r4
    beq     1f
    movs    r0, #0
    bx      lr
1:  movs    r0, #1
    bx      lr

    .thumb_func
var_has:                         @ r0 = item -> r0 = 1 when the Var. line row or the top line shows it now
    push    {r4, lr}
    mov     r4, r0
    bl      face_on
    cmp     r0, #0
    beq     8f
    bl      tl_has
    cmp     r0, #0
    bne     7f
    ldr     r3, =LROW_IDX
    ldrb    r0, [r3]
    cmp     r0, #VAR_IDX
    bne     8f
    ldr     r3, =VLI
    ldrb    r0, [r3]
    cmp     r0, r4
    beq     7f
    ldrb    r0, [r3, #1]
    cmp     r0, r4
    beq     7f
    ldrb    r0, [r3, #2]
    cmp     r0, r4
    beq     7f
8:  movs    r0, #0
    pop     {r4, pc}
7:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
temp_want:                       @ -> r0 = 1 while the watch face shows a temperature (measured once a minute)
    push    {lr}
    bl      face_on
    cmp     r0, #0
    beq     9f
    ldr     r3, =LROW_IDX
    ldrb    r1, [r3]
    cmp     r1, #TEMP_IDX
    beq     9f
    movs    r0, #LI_TEMP
    bl      var_has
9:  pop     {pc}

    .thumb_func
var_tick:
    push    {r4, r5, lr}
    ldr     r4, =VR_T
    bl      face_on
    cmp     r0, #0
    beq     8f
    ldr     r3, =LROW_IDX
    ldrb    r0, [r3]
    cmp     r0, #3               @ steps row
    beq     5f
    cmp     r0, #DAT_IDX
    beq     2f
    cmp     r0, #DAY_IDX
    beq     2f
    cmp     r0, #NAM_IDX
    beq     2f
    cmp     r0, #VAR_IDX
    bne     8f
    ldrh    r0, [r4]
    cmp     r0, #5
    bhs     1f
    adds    r0, r0, #1
    cmp     r0, #3
    blo     11f
    movs    r0, #1               @ "Cycle" ends when a new turn begins, at the latest after 5 s
    bl      k_turn
    cmp     r0, #0
    beq     12f
    ldrh    r0, [r4]
    adds    r0, r0, #1
    b       11f
12: movs    r0, #5
11: strh    r0, [r4]
1:
    ldr     r0, =var_r+1
    b       21f
2:  ldr     r1, =dat_r+1
    cmp     r0, #DAT_IDX
    beq     20f
    ldr     r1, =days_txt+1
    cmp     r0, #DAY_IDX
    beq     20f
    ldr     r1, =nam_r+1
20: mov     r0, r1
21: movs    r1, #0
    bl      k_changed            @ drawing clears the row first: only when the text is another one
    cmp     r0, #0
    beq     9f
    movs    r0, #FIELD
    bl      notify
    b       9f
5:  movs    r0, #0               @ steps and distance, in step with Cycle
    bl      k_turn
    movs    r1, #1
    ands    r0, r1
    ldr     r3, =ST_PH
    strb    r0, [r3]
    ldr     r0, =st_top_r+1
    movs    r1, #0
    bl      k_changed            @ the stock tells about new steps itself
    cmp     r0, #0
    beq     8f
    movs    r0, #FLD_STEPS
    bl      notify
8:  movs    r0, #0               @ not shown: "Cycle" again next time
    strh    r0, [r4]
9:  ldr     r3, =TIME            @ today's sunrise and sunset (stock computes them only for its own row)
    ldrb    r0, [r3, #6]
    cmp     r0, #1
    bne     7f
    movs    r0, #LI_RISE
    bl      var_has
    mov     r5, r0
    movs    r0, #LI_SET
    bl      var_has
    orrs    r0, r5
    beq     7f
    movs    r0, #0
    bl      SUN_CALC
7:  pop     {r4, r5, pc}

    .thumb_func
tl_cur:                          @ -> r0 = item of the top line now; nothing to show: the date
    push    {lr}
    ldr     r0, =TLI
    bl      cyc_item
    cmp     r0, #0
    bne     1f
    movs    r0, #LI_DATE
1:  pop     {pc}

    .thumb_func
tl_r:                            @ T_FN: top line, full width
    push    {r4, lr}
    bl      tl_cur
    movs    r1, #0
    cmp     r0, #LI_DATE
    bne     tl_put
    ldr     r3, =UP_ICON_SEL     @ the date leaves out the year next to an icon
    ldrb    r1, [r3]
    b       tl_put
    .thumb_func
tl_nar_r:                        @ T_FN: narrow, an icon stands at UP
    push    {r4, lr}
    bl      tl_cur
    movs    r1, #1
tl_put:
    ldr     r4, =TX_NAR
    strb    r1, [r4]
    bl      li_txt
    movs    r0, #0
    strb    r0, [r4]
    pop     {r4, pc}

    .thumb_func
tl_tick:
    push    {r4, lr}
    bl      face_on
    cmp     r0, #0
    beq     9f
    ldr     r3, =TLI
    ldrb    r0, [r3]
    ldrb    r1, [r3, #1]
    subs    r0, #LI_DATE
    orrs    r0, r1
    mov     r4, r0               @ 0 = only the date: the stock redraws it every day
    bl      tl_cur
    movs    r1, #0
    cmp     r0, #LI_DATE
    beq     1f
    ldr     r3, =UP_ICON_SEL
    ldrb    r1, [r3]
    subs    r0, r1, #1
    sbcs    r1, r0               @ 0 / 1
1:  ldr     r3, =TL_V
    ldrb    r0, [r3]
    strb    r1, [r3]
    cmp     r0, r1
    beq     2f
    ldr     r0, =PNL_DATE_TOP
    movs    r1, #1
    bl      panelSet
    b       9f
2:  cmp     r4, #0
    beq     9f
    ldr     r0, =tl_r+1
    cmp     r1, #0
    beq     3f
    ldr     r0, =tl_nar_r+1
3:  movs    r1, #1
    bl      k_changed
    cmp     r0, #0
    beq     9f
    movs    r0, #FLD_DATE
    bl      notify
9:  pop     {r4, pc}

    .thumb_func
dat_r:                           @ T_FN: bottom row: date
    push    {lr}
    movs    r0, #0
    ldr     r3, =TX_NAR
    strb    r0, [r3]
    bl      dt_txt
    pop     {pc}

    .thumb_func
nam_r:                           @ bottom row: holiday or name day, whole
    push    {lr}
    movs    r0, #0
    ldr     r3, =TX_NAR
    strb    r0, [r3]
    bl      k_nd
    pop     {pc}

    .thumb_func
    .global zu_hide, lrow_fix
zu_hide:                         @ replaces bl LROW_HIDE in the bottom-row next-visible loop: r0 = row -> 1 = hidden
    push    {r4, lr}
    mov     r4, r0
    ldr     r3, =K_MASK          @ taken away in Bottom rows
    ldr     r1, [r3]
    lsrs    r1, r4
    lsls    r1, r1, #31
    bne     7f
    cmp     r0, #VAR_IDX
    bne     1f
    bl      var_count
    rsbs    r1, r0, #0
    adcs    r0, r1               @ nothing chosen
    pop     {r4, pc}
1:  cmp     r0, #DAT_IDX
    bne     2f
    movs    r4, #LI_DATE         @ the date is on top already
    bl      tl_has
    pop     {r4, pc}
2:  cmp     r0, #DAY_IDX
    beq     3f
    cmp     r0, #NAM_IDX
    beq     6f
    ldr     r3, =rowItems        @ the top line shows the same
    ldrb    r1, [r3, r4]
    cmp     r1, #0
    beq     4f
    push    {r4}
    mov     r4, r1
    bl      tl_has
    mov     r1, r4
    pop     {r4}
    cmp     r0, #0
    beq     4f
    mov     r0, r1
    bl      li_avail             @ (hidden only when it really does)
    pop     {r4, pc}
3:  movs    r4, #LI_DAYS
    bl      tl_has
    cmp     r0, #0
    bne     5f
    ldr     r3, =DUV
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    pop     {r4, pc}
5:  movs    r0, #LI_DAYS
    bl      li_avail
    pop     {r4, pc}
4:  mov     r0, r4
    bl      zu_hide0
    pop     {r4, pc}
6:  bl      k_nd_on              @ Name days off, or a day without a name
    cmp     r0, #0
    beq     7f
    movs    r4, #LI_NAME
    bl      tl_has
    pop     {r4, pc}
7:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
lrow_fix:                        @ after a setting changed: the row shown may be gone -> the next one, Seconds when there is none
    push    {r4, lr}
    ldr     r4, =LROW_IDX
    ldrb    r0, [r4]
    bl      zu_hide
    cmp     r0, #0
    beq     9f
    ldrb    r0, [r4]
    movs    r1, #1
    bl      lrow_step
    ldrb    r1, [r4]
    cmp     r0, r1
    bne     1f
    movs    r0, #0
1:  strb    r0, [r4]
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Settings > Display > Var. line, Top line =================
@ Top "Line 1/3", middle the item, bottom what it would show right now. NEXT goes on, Off ends the list.

    .thumb_func
le_enter_v:
    movs    r0, #0
    ldr     r2, =VLI
    b       1f
    .thumb_func
le_enter_t:
    movs    r0, #1
    ldr     r2, =TLI
1:  push    {lr}
    ldr     r3, =LE_K
    strb    r0, [r3]
    movs    r0, #0
    strb    r0, [r3, #LE_ST-LE_K]
    ldrb    r0, [r2]
    strb    r0, [r3, #LE_ED-LE_K]
    ldrb    r0, [r2, #1]
    strb    r0, [r3, #LE_ED+1-LE_K]
    ldrb    r0, [r2, #2]
    strb    r0, [r3, #LE_ED+2-LE_K]
    movs    r0, #1               @ today's sunrise for the preview
    bl      SUN_CALC
    movs    r0, #FIELD
    bl      blinkStart
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
le_p:                            @ -> r3 = &edited item, r0 = item
    ldr     r3, =LE_ST
    ldrb    r0, [r3]
    ldr     r3, =LE_ED
    adds    r3, r3, r0
    ldrb    r0, [r3]
    bx      lr

    .thumb_func
le_used:                         @ r0 = item -> r0 = 1 when an earlier line has it (never Off)
    push    {r4, lr}
    movs    r2, #0
    cmp     r0, #0
    beq     9f
    ldr     r3, =LE_ST
    ldrb    r1, [r3]
    ldr     r3, =LE_ED
1:  subs    r1, r1, #1
    bmi     9f
    ldrb    r4, [r3, r1]
    cmp     r4, r0
    bne     1b
    movs    r2, #1
9:  mov     r0, r2
    pop     {r4, pc}

    .thumb_func
le_up:
    push    {r4, r5, lr}
    movs    r5, #1
    b       1f
    .thumb_func
le_down:
    push    {r4, r5, lr}
    movs    r5, #LI_N-1
1:  bl      le_p
    mov     r4, r0
2:  adds    r4, r4, r5
    cmp     r4, #LI_N
    blo     4f
    subs    r4, #LI_N
4:  cmp     r4, #0
    bne     3f
    ldr     r3, =LE_K            @ the first item of the top line has no Off
    ldrb    r0, [r3]
    ldrb    r1, [r3, #LE_ST-LE_K]
    cmp     r0, r1
    bhi     2b
3:  mov     r0, r4
    bl      le_used
    cmp     r0, #0
    bne     2b
    bl      le_p
    strb    r4, [r3]
    bl      hb_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
le_back:
    push    {lr}
    ldr     r3, =LE_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    subs    r0, r0, #1
    strb    r0, [r3]
    bl      hb_redraw
    b       9f
1:  bl      goBack
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
le_next:
    push    {r4, r5, lr}
    bl      le_p
    ldr     r4, =LE_ST
    ldrb    r1, [r4]
    cmp     r0, #LI_OFF
    beq     2f                   @ Off: the lines after it are off too
    cmp     r1, #2
    bhs     3f
    adds    r1, r1, #1
    strb    r1, [r4]
    bl      le_p                 @ the next one may repeat a line changed just now
    bl      le_used
    cmp     r0, #0
    beq     1f
    bl      le_p
    movs    r0, #LI_OFF
    strb    r0, [r3]
1:  bl      hb_redraw
    b       9f
2:  movs    r0, #0
    ldr     r3, =LE_ED
4:  strb    r0, [r3, r1]
    adds    r1, r1, #1
    cmp     r1, #3
    blo     4b
3:  ldr     r2, =VLI
    ldr     r3, =LE_K
    ldrb    r4, [r3]
    cmp     r4, #0
    beq     5f
    ldr     r2, =TLI
5:  ldrb    r0, [r3, #LE_ED-LE_K]
    strb    r0, [r2]
    ldrb    r0, [r3, #LE_ED+1-LE_K]
    strb    r0, [r2, #1]
    ldrb    r0, [r3, #LE_ED+2-LE_K]
    strb    r0, [r2, #2]
    ldr     r0, =vlRec
    cmp     r4, #0
    beq     6f
    ldr     r0, =txRec
    bl      persSave
    ldr     r0, =tlRec
6:  bl      persSave
    bl      lrow_fix
    bl      lr_beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
le_title_r:                      @ "Line 1/3"
    push    {lr}
    ldr     r0, =lineStr
    bl      ae_puts
    ldr     r3, =LE_ST
    ldrb    r0, [r3]
    adds    r0, #'1'
    bl      putChar
    ldr     r0, =of3Str
    bl      ae_puts
    pop     {pc}

    .thumb_func
le_mid_r:
    push    {lr}
    bl      le_p
    bl      li_name
    bl      ae_puts
    pop     {pc}

    .thumb_func
le_bot_r:                        @ preview; an item without a value: "not set"
    push    {r4, lr}
    movs    r0, #0
    ldr     r3, =TX_NAR
    strb    r0, [r3]
    bl      le_p
    mov     r4, r0
    cmp     r0, #LI_OFF
    beq     9f
    bl      li_avail
    cmp     r0, #0
    bne     1f
    ldr     r0, =notSetStr
    bl      ae_puts
    b       9f
1:  mov     r0, r4
    bl      li_txt
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Apps > Swatch time =================

    .thumb_func
bm_mid_r:                        @ "417.25"
    push    {lr}
    bl      bmt
    cmp     r1, #0
    beq     1f
    push    {r4}
    movs    r1, #100
    bl      divmod
    mov     r4, r1
    movs    r1, #3
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #2
    bl      pnum
    pop     {r4}
    pop     {pc}
1:  ldr     r0, =bcNoStr
    bl      ae_puts
    pop     {pc}

@ ================= Apps > Binary time =================
@ One row per hours, minutes and seconds, 6 bits from 32 to 1: full block = 1, line at the bottom = 0.

    .thumb_func
bi_h_r:
    push    {lr}
    movs    r0, #4
    b       1f
    .thumb_func
bi_m_r:
    push    {lr}
    movs    r0, #5
    b       1f
    .thumb_func
bi_s_r:
    push    {lr}
    movs    r0, #6
1:  push    {r4, r5, r6}
    ldr     r3, =TIME
    ldrb    r4, [r3, r0]
    movs    r5, #6
    cmp     r0, #4
    bne     2f
    movs    r6, #7               @ hours: 5 bits, the first place stays empty
3:  movs    r0, #'0'
    bl      putChar
    subs    r6, r6, #1
    bne     3b
    movs    r5, #5
2:  subs    r5, r5, #1
    movs    r6, #'1'
    mov     r0, r4
    lsrs    r0, r5
    lsls    r0, r0, #31
    beq     4f
    movs    r6, #'6'
4:  bl      bi_col               @ 5 columns and 2 empty ones
    bl      bi_col
    bl      bi_col
    bl      bi_col
    bl      bi_col
    movs    r0, #'0'
    bl      putChar
    movs    r0, #'0'
    bl      putChar
    cmp     r5, #0
    bne     2b
    pop     {r4, r5, r6}
    pop     {pc}

    .thumb_func
bi_col:
    push    {lr}
    mov     r0, r6
    bl      putChar
    pop     {pc}

    .thumb_func
bi_lh_r:
    movs    r0, #'h'
    b       1f
    .thumb_func
bi_lm_r:
    movs    r0, #'m'
    b       1f
    .thumb_func
bi_ls_r:
    movs    r0, #'s'
1:  push    {lr}
    bl      putChar
    pop     {pc}

    .align  2
    .ltorg

@ ================= Apps > Metronome =================
@ The clock's 1/100 s interrupt counts bpm up; every 6000 is a beat. A soft timer node keeps that counter running.

    .thumb_func
    .global rtc_isr
rtc_isr:                         @ RTC interrupt vector
    push    {r4, lr}
    ldr     r3, =MT_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r2, =RTC_INTF
    ldrh    r0, [r2]
    movs    r1, #0x10
    lsls    r1, r1, #8
    tst     r0, r1
    beq     9f
    strh    r1, [r2]
    ldrb    r0, [r3, #MT_T-MT_ON]
    cmp     r0, #0
    beq     1f
    subs    r0, r0, #1
    strb    r0, [r3, #MT_T-MT_ON]
    bne     1f
    ldr     r2, =SND_BUSY        @ an alarm or a key tone took over: not ours to stop
    ldrb    r2, [r2]
    cmp     r2, #0
    bne     1f
    bl      BZ_STOP
1:  ldr     r3, =MT_ON
    ldrb    r1, [r3, #MT_BPM-MT_ON]
    ldrh    r0, [r3, #MT_ACC-MT_ON]
    adds    r0, r0, r1
    ldr     r1, =6000
    cmp     r0, r1
    blo     2f
    subs    r0, r0, r1
    strh    r0, [r3, #MT_ACC-MT_ON]
    ldr     r2, =SND_BUSY
    ldrb    r2, [r2]
    cmp     r2, #0
    bne     9f
    movs    r0, #MT_LEN
    strb    r0, [r3, #MT_T-MT_ON]
    ldr     r2, =ST_ON           @ Stealth
    ldrb    r2, [r2]
    cmp     r2, #0
    bne     9f
    ldr     r0, =MT_HZ
    bl      BZ_TONE
    bl      BZ_START
    b       9f
2:  strh    r0, [r3, #MT_ACC-MT_ON]
9:  pop     {r4}
    pop     {r3}
    mov     lr, r3
    ldr     r3, =RTC_ISR+1
    bx      r3

    .thumb_func
mt_cb:                           @ soft timer, every 0.1 s
    ldr     r3, =MT_ON
    ldrb    r0, [r3]
    bx      lr

    .thumb_func
mt_inte:                         @ r0 = 1 / 0: 1/100 s interrupt on / off
    mrs     r3, PRIMASK
    cpsid   i
    ldr     r2, =RTC_INTE
    movs    r1, #0x10
    lsls    r1, r1, #8
    push    {r4}
    ldrh    r4, [r2]
    bics    r4, r1
    cmp     r0, #0
    beq     1f
    orrs    r4, r1
1:  strh    r4, [r2]
    pop     {r4}
    msr     PRIMASK, r3
    bx      lr

    .align  2
    .ltorg

    .thumb_func
mt_start:
    push    {r4, lr}
    bl      tone_cal_hook        @ clock of the buzzer: measured once here, not in the interrupt
    ldr     r3, =IOSC_HZ
    str     r0, [r3]
    ldr     r4, =MT_ON
    movs    r0, #1
    strb    r0, [r4]
    movs    r0, #0
    strb    r0, [r4, #MT_T-MT_ON]
    ldr     r0, =5900            @ first beat right away
    strh    r0, [r4, #MT_ACC-MT_ON]
    ldr     r0, =MT_NODE
    ldr     r1, =nmMtView
    str     r1, [r0]
    ldr     r1, =mt_cb
    str     r1, [r0, #8]
    movs    r1, #1
    bl      TMR_START
    movs    r0, #1
    bl      mt_inte
    pop     {r4, pc}

    .thumb_func
mt_stop:
    push    {r4, lr}
    ldr     r4, =MT_ON
    ldrb    r0, [r4]
    cmp     r0, #0
    beq     9f
    movs    r0, #0
    bl      mt_inte
    movs    r0, #0
    strb    r0, [r4]
    ldrb    r1, [r4, #MT_T-MT_ON]
    strb    r0, [r4, #MT_T-MT_ON]
    cmp     r1, #0
    beq     1f
    ldr     r3, =SND_BUSY
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      BZ_STOP
1:  ldr     r0, =MT_NODE
    bl      TMR_STOP
9:  pop     {r4, pc}

    .thumb_func
mt_exit:
    push    {lr}
    bl      mt_stop
    movs    r0, #1
    pop     {pc}

    .thumb_func
mt_next:
    push    {lr}
    ldr     r3, =MT_ON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      mt_stop
    b       2f
1:  bl      mt_start
2:  bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
mt_up:
    push    {lr}
    movs    r0, #1
    bl      hold_mul
    b       1f
    .thumb_func
mt_down:
    push    {lr}
    movs    r0, #1
    bl      hold_mul
    rsbs    r0, r0, #0
1:  ldr     r3, =MT_BPM
    ldrb    r1, [r3]
    adds    r0, r0, r1
    cmp     r0, #MT_MIN
    bge     2f
    movs    r0, #MT_MIN
2:  cmp     r0, #MT_MAX
    ble     3f
    movs    r0, #MT_MAX
3:  strb    r0, [r3]
    bl      hb_redraw
    movs    r0, #1
    pop     {pc}

    .thumb_func
mt_mid_r:
    push    {lr}
    ldr     r3, =MT_BPM
    ldrb    r0, [r3]
    movs    r1, #1
    bl      pnum
    pop     {pc}

    .thumb_func
mt_bot_r:                        @ "bpm  On" / "bpm  Off"
    push    {lr}
    ldr     r0, =bpmStr
    bl      ae_puts
    ldr     r3, =MT_ON
    ldrb    r1, [r3]
    ldr     r0, =offStr
    cmp     r1, #0
    beq     1f
    ldr     r0, =onStr
1:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

@ ================= Apps > Days until =================

    .thumb_func
du_check:                        @ nonsense from the EEPROM: off
    ldr     r3, =DUV
    ldrb    r0, [r3]
    cmp     r0, #1
    bhi     1f
    ldrb    r0, [r3, #1]
    subs    r0, r0, #1
    cmp     r0, #30
    bhi     1f
    ldrb    r0, [r3, #2]
    subs    r0, r0, #1
    cmp     r0, #11
    bhi     1f
    ldrb    r0, [r3, #3]
    cmp     r0, #99
    bls     2f
1:  movs    r0, #0
    strb    r0, [r3]
    strb    r0, [r3, #1]         @ day 0 = never set
2:  bx      lr

    .thumb_func
du_left:                         @ -> r0 = days from today to the date (signed)
    push    {r4, lr}
    ldr     r3, =TIME
    ldrh    r0, [r3]
    ldrb    r1, [r3, #2]
    ldrb    r2, [r3, #3]
    bl      days70
    mov     r4, r0
    ldr     r3, =DUV
    ldrb    r0, [r3, #3]
    ldr     r1, =2000
    adds    r0, r0, r1
    ldrb    r1, [r3, #2]
    ldrb    r2, [r3, #1]
    bl      days70
    subs    r0, r0, r4
    pop     {r4, pc}

    .thumb_func
pint:                            @ r0 = signed
    push    {r4, lr}
    mov     r4, r0
    cmp     r0, #0
    bge     1f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
1:  mov     r0, r4
    bl      pnum32
    pop     {r4, pc}

    .thumb_func
days_txt:                        @ "Days: 200d"
    push    {lr}
    ldr     r0, =daysStr
    bl      ae_puts
    bl      du_left
    bl      pint
    movs    r0, #'d'
    bl      putChar
    pop     {pc}

    .thumb_func
du_sync:                         @ word or number in the middle; redraw
    push    {lr}
    ldr     r3, =DU_ST
    ldrb    r1, [r3]
    movs    r0, #0
    cmp     r1, #1
    beq     2f
    movs    r0, #1
    bhi     2f
    ldr     r3, =DUV
    ldrb    r0, [r3]
2:  ldr     r3, =DU_KIND
    ldrb    r1, [r3]
    strb    r0, [r3]
    cmp     r0, r1
    beq     1f
    ldr     r0, =duSel
    movs    r1, #1
    bl      panelSet
1:  ldr     r0, =duArU
    movs    r1, #1
    bl      panelSet
    ldr     r0, =duArD
    movs    r1, #1
    bl      panelSet
    bl      hb_redraw
    pop     {pc}

    .align  2
    .ltorg

    .thumb_func
du_enter:
    push    {lr}
    movs    r0, #0
    ldr     r3, =DU_ST
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStop
    bl      du_sync
    movs    r0, #1
    pop     {pc}

    .thumb_func
du_next:                         @ shown -> On / Off -> day -> month -> year -> save
    push    {r4, r5, lr}
    ldr     r4, =DU_ST
    ldr     r5, =DU_ED
    ldrb    r0, [r4]
    cmp     r0, #0
    bne     2f
    ldr     r3, =DUV
    ldrb    r0, [r3]
    strb    r0, [r5]
    ldrb    r0, [r3, #1]
    ldrb    r1, [r3, #2]
    ldrb    r2, [r3, #3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =TIME            @ never set: from today
    ldrb    r0, [r3, #3]
    ldrb    r1, [r3, #2]
    ldrh    r2, [r3]
    ldr     r3, =2000
    subs    r2, r2, r3
1:  strb    r0, [r5, #1]
    strb    r1, [r5, #2]
    strb    r2, [r5, #3]
    movs    r0, #1
    strb    r0, [r4]
    movs    r0, #FIELD
    bl      blinkStart
    bl      du_sync
    b       9f
2:  cmp     r0, #1
    bne     3f
    ldrb    r1, [r5]
    cmp     r1, #0
    beq     5f                   @ Off: done
3:  cmp     r0, #4
    bhs     5f
    adds    r0, r0, #1
    strb    r0, [r4]
    bl      du_sync
    b       9f
5:  ldrb    r0, [r5, #3]         @ save: day clamped to the month
    ldrb    r1, [r5, #2]
    bl      td_mlen
    ldrb    r1, [r5, #1]
    cmp     r1, r0
    bls     6f
    mov     r1, r0
6:  ldr     r3, =DUV
    strb    r1, [r3, #1]
    ldrb    r0, [r5]
    strb    r0, [r3]
    ldrb    r0, [r5, #2]
    strb    r0, [r3, #2]
    ldrb    r0, [r5, #3]
    strb    r0, [r3, #3]
    ldr     r0, =duRec
    bl      persSave
    bl      lrow_fix
    bl      lr_beep
    bl      du_enter
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
du_up:
    movs    r2, #1
    b       du_adj
    .thumb_func
du_down:
    movs    r2, #0
du_adj:
    push    {r4, r5, lr}
    ldr     r3, =DU_ST
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     9f
    subs    r1, r1, #1
    lsls    r0, r1, #1
    ldr     r3, =duLims
    adds    r3, r3, r0
    ldrb    r4, [r3]             @ min
    ldrb    r5, [r3, #1]         @ max
    ldr     r3, =DU_ED
    adds    r3, r3, r1
    ldrb    r0, [r3]
    cmp     r2, #0
    beq     2f
    adds    r0, r0, #1
    cmp     r0, r5
    ble     4f
    mov     r0, r4
    b       4f
2:  subs    r0, r0, #1
    cmp     r0, r4
    bge     4f
    mov     r0, r5
4:  strb    r0, [r3]
    bl      hb_redraw
    bl      blinkHold
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
du_back:
    push    {lr}
    ldr     r3, =DU_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  subs    r0, r0, #1
    strb    r0, [r3]
    bne     2f
    movs    r0, #FIELD
    bl      blinkStop
2:  bl      du_sync
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
du_word_r:                       @ On / Off
    push    {lr}
    ldr     r3, =DU_ST
    ldrb    r1, [r3]
    movs    r0, #0
    cmp     r1, #0
    beq     1f
    ldr     r3, =DU_ED
    ldrb    r0, [r3]
1:  ldr     r1, =offStr
    cmp     r0, #0
    beq     2f
    ldr     r1, =onStr
2:  mov     r0, r1
    bl      ae_puts
    pop     {pc}

    .thumb_func
du_num_r:                        @ days left, or the edited "24.12." / "2026"
    push    {r4, lr}
    ldr     r3, =DU_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      du_left
    bl      pint
    pop     {r4, pc}
1:  ldr     r4, =DU_ED
    cmp     r0, #4
    beq     2f
    ldrb    r0, [r4, #1]
    movs    r1, #2
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    ldrb    r0, [r4, #2]
    movs    r1, #2
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    pop     {r4, pc}
2:  ldrb    r0, [r4, #3]
    ldr     r1, =2000
    adds    r0, r0, r1
    movs    r1, #4
    bl      pnum
    pop     {r4, pc}

    .thumb_func
du_bot_r:                        @ the date, or what is being set
    push    {r4, lr}
    ldr     r3, =DU_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    ldr     r4, =DUV
    ldrb    r0, [r4]
    cmp     r0, #0
    beq     3f
    ldrb    r0, [r4, #1]
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    ldrb    r0, [r4, #2]
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    ldrb    r0, [r4, #3]
    ldr     r1, =2000
    adds    r0, r0, r1
    movs    r1, #4
    bl      pnum
    pop     {r4, pc}
3:  ldr     r0, =bcSetStr
    b       4f
2:  subs    r0, r0, #2
    bmi     9f
    lsls    r0, r0, #2
    ldr     r3, =bcHints
    ldr     r0, [r3, r0]
4:  bl      ae_puts
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= Apps > Converter =================
@ Quantity -> from -> to -> value: 5 digits and tenths, NEXT moves the cursor, the result is always at the bottom.
@ gen/units.inc (build_corium.py): cvCats = {name, unit names, factors from x to, number of units} per quantity;
@ factor = mantissa (20 bits, 6 digits) | (exponent + 64) << 24. Temperature has no factors.

    .thumb_func
cv_cat:                          @ -> r3 = quantity
    ldr     r3, =CV_CAT
    ldrb    r3, [r3]
    lsls    r3, r3, #4
    ldr     r2, =cvCats
    adds    r3, r3, r2
    bx      lr

    .thumb_func
cv_unit:                         @ r0 = unit -> r0 = its name
    push    {lr}
    bl      cv_cat
    ldr     r3, [r3, #4]
    lsls    r0, r0, #2
    ldr     r0, [r3, r0]
    pop     {pc}

    .thumb_func
cv_temp:                         @ -> r0 = 1 for the temperature
    push    {lr}
    bl      cv_cat
    ldr     r0, [r3, #8]
    rsbs    r1, r0, #0
    adcs    r0, r1
    pop     {pc}

    .thumb_func
cv_sync:                         @ text or digits in the middle, cursor on the blinking field; redraw
    push    {r4, r5, lr}
    ldr     r3, =CV_CUR
    ldrb    r4, [r3]
    ldr     r3, =CV_PNL
    movs    r5, #0
1:  movs    r0, #FLD_MINUTE
    cmp     r5, r4
    bne     2f
    movs    r0, #FIELD
2:  str     r0, [r3, #8]
    adds    r3, #16
    adds    r5, r5, #1
    cmp     r5, #6
    blo     1b
    ldr     r3, =CV_ST
    ldrb    r0, [r3]
    lsrs    r1, r0, #1
    ands    r0, r1               @ 3 -> 1, 0..2 -> 0
    ldr     r3, =CV_KIND
    ldrb    r1, [r3]
    strb    r0, [r3]
    cmp     r0, r1
    beq     3f
    ldr     r0, =cvSel
    movs    r1, #1
    bl      panelSet
3:  bl      hb_redraw
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
cv_enter:
    push    {r4, r5, lr}
    ldr     r2, =CV_PNL          @ the digit panels live in RAM: their field changes
    ldr     r4, =cvDigD
    movs    r5, #6
1:  movs    r0, #0
    str     r0, [r2]
    ldr     r1, =nmGeValue
    str     r1, [r2, #4]
    ldr     r0, [r4]
    str     r0, [r2, #12]
    adds    r2, #16
    adds    r4, r4, #4
    subs    r5, r5, #1
    bne     1b
    movs    r0, #0
    ldr     r3, =CV_ST
    strb    r0, [r3]
    ldr     r3, =CV_TO
    ldrb    r0, [r3]
    ldr     r2, =CV_FR
    ldrb    r1, [r2]
    cmp     r0, r1
    bne     2f
    bl      cv_reset
2:  bl      cv_sync
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
cv_reset:                        @ new quantity: first two units, value 1
    movs    r0, #0
    ldr     r3, =CV_FR
    strb    r0, [r3]
    ldr     r3, =CV_DIG
    strb    r0, [r3]
    strb    r0, [r3, #1]
    strb    r0, [r3, #2]
    strb    r0, [r3, #3]
    strb    r0, [r3, #5]
    movs    r0, #1
    strb    r0, [r3, #4]
    ldr     r3, =CV_TO
    strb    r0, [r3]
    movs    r0, #4
    ldr     r3, =CV_CUR
    strb    r0, [r3]
    bx      lr

    .align  2
    .ltorg

    .thumb_func
cv_up:
    push    {r4, r5, r6, lr}
    movs    r4, #1
    b       1f
    .thumb_func
cv_down:
    push    {r4, r5, r6, lr}
    movs    r4, #1
    rsbs    r4, r4, #0
1:  ldr     r3, =CV_ST
    ldrb    r5, [r3]
    cmp     r5, #3
    beq     5f
    ldr     r6, =CV_CAT
    adds    r6, r6, r5           @ CV_CAT, CV_FR, CV_TO
    movs    r5, #CV_CATS
    cmp     r6, r3
    ldr     r3, =CV_CAT
    cmp     r6, r3
    beq     2f
    bl      cv_cat
    ldr     r5, [r3, #12]
2:  ldrb    r0, [r6]             @ r5 = how many
    adds    r0, r0, r4
    bpl     3f
    subs    r0, r5, #1
3:  cmp     r0, r5
    blt     4f
    movs    r0, #0
4:  strb    r0, [r6]
    ldr     r3, =CV_TO           @ from and to never the same
    cmp     r6, r3
    bne     41f
    ldr     r2, =CV_FR
    ldrb    r1, [r2]
    cmp     r0, r1
    beq     2b
41: ldr     r3, =CV_CAT
    cmp     r6, r3
    bne     8f
    bl      cv_reset
    b       8f
5:  ldr     r3, =CV_CUR
    ldrb    r5, [r3]
    ldr     r6, =CV_DIG
    adds    r6, r6, r5
    movs    r1, #9
    cmp     r5, #0
    bne     6f
    push    {r1}
    bl      cv_temp
    pop     {r1}
    cmp     r0, #0
    beq     6f
    movs    r1, #1               @ sign
6:  ldrb    r0, [r6]
    adds    r0, r0, r4
    bpl     7f
    mov     r0, r1
7:  cmp     r0, r1
    ble     71f
    movs    r0, #0
71: strb    r0, [r6]
8:  bl      hb_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, r5, r6, pc}

    .thumb_func
cv_next:
    push    {lr}
    ldr     r3, =CV_ST
    ldrb    r0, [r3]
    cmp     r0, #3
    beq     2f
    adds    r0, r0, #1
    strb    r0, [r3]
    cmp     r0, #2
    bne     1f
    ldr     r3, =CV_FR           @ from == to: swap to another one
    ldrb    r0, [r3]
    ldrb    r1, [r3, #CV_TO-CV_FR]
    cmp     r0, r1
    bne     1f
    movs    r1, #0
    cmp     r0, #0
    bne     11f
    movs    r1, #1
11: strb    r1, [r3, #CV_TO-CV_FR]
1:  bl      cv_sync
    b       9f
2:  ldr     r3, =CV_CUR          @ next digit, round
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #6
    blo     3f
    movs    r0, #0
3:  strb    r0, [r3]
    bl      cv_sync
9:  bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
cv_back:
    push    {lr}
    ldr     r3, =CV_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    subs    r0, r0, #1
    strb    r0, [r3]
    bl      cv_sync
    b       9f
1:  bl      goBack
9:  movs    r0, #1
    pop     {pc}

    .align  2
    .ltorg

    .thumb_func
cv_top_r:                        @ "Converter" / "From" / "To" / "km > mi"
    push    {lr}
    ldr     r3, =CV_ST
    ldrb    r0, [r3]
    cmp     r0, #3
    beq     1f
    lsls    r0, r0, #2
    ldr     r3, =cvTops
    ldr     r0, [r3, r0]
    bl      ae_puts
    pop     {pc}
1:  ldr     r3, =CV_FR
    ldrb    r0, [r3]
    bl      cv_unit
    bl      ae_puts
    ldr     r0, =cvToStr
    bl      ae_puts
    ldr     r3, =CV_TO
    ldrb    r0, [r3]
    bl      cv_unit
    bl      ae_puts
    pop     {pc}

    .thumb_func
cv_mid_r:                        @ quantity / unit
    push    {lr}
    ldr     r3, =CV_ST
    ldrb    r1, [r3]
    cmp     r1, #0
    bne     1f
    bl      cv_cat
    ldr     r0, [r3]
    b       2f
1:  ldr     r3, =CV_CAT
    ldrb    r0, [r3, r1]         @ CV_FR, CV_TO
    bl      cv_unit
2:  bl      ae_puts
    pop     {pc}

    .thumb_func
cv_bot_r:                        @ first units of the quantity / its name / from what / the result
    push    {r4, r5, lr}
    ldr     r3, =CV_ST
    ldrb    r0, [r3]
    cmp     r0, #3
    beq     4f
    cmp     r0, #1
    beq     2f
    bhi     3f
    movs    r4, #0
1:  mov     r0, r4
    bl      cv_unit
    bl      ae_puts
    movs    r0, #' '
    bl      putChar
    adds    r4, r4, #1
    cmp     r4, #3
    blo     1b
    pop     {r4, r5, pc}
2:  bl      cv_cat
    ldr     r0, [r3]
    bl      ae_puts
    pop     {r4, r5, pc}
3:  ldr     r3, =CV_FR
    ldrb    r0, [r3]
    bl      cv_unit
    bl      ae_puts
    ldr     r0, =cvToStr
    bl      ae_puts
    movs    r0, #'?'
    bl      putChar
    pop     {r4, r5, pc}
4:  bl      cv_result
    movs    r0, #' '
    bl      putChar
    ldr     r3, =CV_TO
    ldrb    r0, [r3]
    bl      cv_unit
    bl      ae_puts
    pop     {r4, r5, pc}

    .irp i, 0, 1, 2, 3, 4, 5
    .thumb_func
cv_d\i\()_r:
    movs    r0, #\i
    b       cv_dig_r
    .endr
cv_dig_r:                        @ one digit; the tenths with their point; the sign of a temperature
    push    {r4, r5, lr}
    mov     r4, r0
    ldr     r3, =CV_DIG
    ldrb    r5, [r3, r4]
    cmp     r4, #5
    bne     1f
    movs    r0, #'.'
    bl      putChar
1:  cmp     r4, #0
    bne     2f
    bl      cv_temp
    cmp     r0, #0
    beq     2f
    movs    r0, #'+'
    cmp     r5, #0
    beq     3f
    movs    r0, #'-'
    b       3f
2:  mov     r0, r5
    adds    r0, #'0'
3:  bl      putChar
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
cv_val:                          @ -> r0 = value in 0.1 units (temperature: signed)
    push    {r4, r5, lr}
    bl      cv_temp
    mov     r4, r0               @ temperature: the first place is the sign
    movs    r0, #0
    ldr     r3, =CV_DIG
1:  movs    r1, #10
    muls    r0, r1
    ldrb    r1, [r3, r4]
    adds    r0, r0, r1
    adds    r4, r4, #1
    cmp     r4, #6
    blo     1b
    mov     r5, r0
    bl      cv_temp
    cmp     r0, #0
    beq     2f
    ldr     r3, =CV_DIG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     2f
    rsbs    r5, r5, #0
2:  mov     r0, r5
    pop     {r4, r5, pc}

    .thumb_func
cv_result:
    push    {r4, r5, r6, r7, lr}
    bl      cv_val
    mov     r5, r0
    bl      cv_temp
    cmp     r0, #0
    beq     1f
    ldr     r3, =CV_FR
    ldrb    r0, [r3]
    ldrb    r1, [r3, #CV_TO-CV_FR]
    mov     r2, r5
    bl      cv_tconv
    bl      sdec1
    pop     {r4, r5, r6, r7, pc}
1:  bl      cv_cat
    ldr     r4, [r3, #8]         @ factor [from][to]
    ldr     r1, [r3, #12]
    ldr     r3, =CV_FR
    ldrb    r0, [r3]
    muls    r0, r1
    ldrb    r1, [r3, #CV_TO-CV_FR]
    adds    r0, r0, r1
    lsls    r0, r0, #2
    ldr     r4, [r4, r0]
    ldr     r3, =CV_TO
    ldrb    r0, [r3]
    bl      cv_unit
    movs    r1, #0               @ length of the unit
2:  ldrb    r2, [r0, r1]
    adds    r1, r1, #1
    cmp     r2, #0
    bne     2b
    movs    r2, #9               @ characters left for the number
    subs    r2, r2, r1
    mov     r0, r5
    mov     r1, r4
    bl      cv_print
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
cv_tconv:                        @ r2 = 0.1 degrees of unit r0 (0 C, 1 F, 2 K) -> r0 = 0.1 degrees of unit r1
    push    {r4, lr}
    mov     r4, r1
    cmp     r0, #1
    beq     1f
    movs    r3, #10
    muls    r2, r3               @ 0.01 C
    cmp     r0, #2
    bne     2f
    ldr     r3, =27315
    subs    r2, r2, r3
    b       2f
1:  ldr     r3, =320
    subs    r0, r2, r3
    movs    r1, #50
    muls    r0, r1
    movs    r1, #9
    bl      sdiv
    mov     r2, r0
2:  mov     r0, r2
    cmp     r4, #1
    beq     3f
    cmp     r4, #2
    bne     4f
    ldr     r3, =27315
    adds    r0, r0, r3
4:  movs    r1, #10
    bl      sdiv
    pop     {r4, pc}
3:  movs    r1, #9
    muls    r0, r1
    movs    r1, #50
    bl      sdiv
    ldr     r1, =320
    adds    r0, r0, r1
    pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
cv_print:                        @ r0 = N (0.1 units, < 10^6), r1 = factor, r2 = characters: print N / 10 x factor
    push    {r4, r5, r6, r7, lr}
    sub     sp, #20              @ [0] limit, [4] exponent, [8] nh, [12] nl, [16] mh:ml
    str     r2, [sp]
    lsrs    r3, r1, #24
    subs    r3, #64
    str     r3, [sp, #4]
    lsls    r4, r1, #12
    lsrs    r4, r4, #12          @ mantissa
    ldr     r1, =1000
    bl      divmod
    str     r0, [sp, #8]
    str     r1, [sp, #12]
    mov     r0, r4
    ldr     r1, =1000
    bl      divmod
    mov     r6, r0               @ mh
    mov     r7, r1               @ ml
    ldr     r0, [sp, #12]        @ limb 0: nl ml
    muls    r0, r7
    ldr     r1, =1000
    bl      divmod
    mov     r5, r0
    movs    r0, #10
    bl      cv_limb
    ldr     r0, [sp, #12]        @ limb 1: nl mh + nh ml + carry
    muls    r0, r6
    adds    r5, r5, r0
    ldr     r0, [sp, #8]
    muls    r0, r7
    adds    r0, r0, r5
    ldr     r1, =1000
    bl      divmod
    mov     r5, r0
    movs    r0, #7
    bl      cv_limb
    ldr     r0, [sp, #8]         @ limb 2: nh mh + carry
    muls    r0, r6
    adds    r0, r0, r5
    ldr     r1, =1000
    bl      divmod
    mov     r5, r0
    movs    r0, #4
    bl      cv_limb
    mov     r1, r5               @ limb 3
    movs    r0, #1
    bl      cv_limb
    ldr     r4, =CV_BUF          @ digits 1..12, 0 stays for a carry
    movs    r0, #0
    strb    r0, [r4]
    movs    r5, #1               @ r5 = first digit
1:  ldrb    r0, [r4, r5]
    cmp     r0, #0
    bne     2f
    adds    r5, r5, #1
    cmp     r5, #13
    blo     1b
    movs    r0, #'0'             @ zero
    bl      putChar
    b       99f
2:  movs    r7, #13              @ digits before the point: 12 - (r5 - 1) + e - 1
    subs    r7, r7, r5
    ldr     r0, [sp, #4]
    adds    r7, r7, r0
    subs    r7, r7, #1
    ldr     r0, [sp]             @ r6 = digits to print
    cmp     r7, r0
    bgt     5f                   @ too long: exponent
    cmp     r7, #0
    ble     3f
    subs    r6, r0, #1           @ one place for the point
    cmp     r6, r7
    bge     4f
    mov     r6, r7
    b       4f
3:  subs    r6, r0, #2           @ "0." and zeros
    adds    r6, r6, r7
    cmp     r6, #2
    blt     5f
4:  cmp     r6, #6
    bls     41f
    cmp     r7, #6
    bgt     40f
    movs    r6, #6
    b       41f
40: mov     r6, r7
41: bl      cv_round             @ may add a digit in front
    cmp     r0, #0
    beq     42f
    adds    r7, r7, #1
42: bl      cv_fix
    b       99f
5:  movs    r6, #3               @ "1.23e-4"
    ldr     r0, [sp]
    cmp     r0, #7
    bhs     51f
    movs    r6, #2
51: bl      cv_round
    adds    r7, r7, r0
    subs    r7, r7, #1           @ exponent
    push    {r7}
    movs    r7, #1
    bl      cv_fix
    movs    r0, #'e'
    bl      putChar
    pop     {r0}
    bl      pint
99: add     sp, #20
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
cv_limb:                         @ r1 = 0..999 -> 3 digits at CV_BUF + r0
    push    {r4, r5, lr}
    ldr     r4, =CV_BUF
    adds    r4, r4, r0
    mov     r0, r1
    movs    r1, #10
    bl      divmod
    strb    r1, [r4, #2]
    movs    r1, #10
    bl      divmod
    strb    r1, [r4, #1]
    strb    r0, [r4]
    pop     {r4, r5, pc}

    .thumb_func
cv_round:                        @ r4 = digits, r5 = first, r6 = how many: round -> r0 = 1 and r5 one lower when a digit was added
    adds    r2, r5, r6
    cmp     r2, #13
    bhs     8f
    ldrb    r0, [r4, r2]
    cmp     r0, #5
    blo     8f
1:  subs    r2, r2, #1
    ldrb    r0, [r4, r2]
    adds    r0, r0, #1
    cmp     r0, #10
    blo     2f
    movs    r0, #0
    strb    r0, [r4, r2]
    b       1b
2:  strb    r0, [r4, r2]
    cmp     r2, r5
    bhs     8f
    mov     r5, r2
    movs    r0, #1
    bx      lr
8:  movs    r0, #0
    bx      lr

    .thumb_func
cv_fix:                          @ r4 = digits, r5 = first, r6 = how many, r7 = digits before the point (may be <= 0)
    push    {r5, r6, r7, lr}
    adds    r6, r6, r5           @ end
    cmp     r6, #13
    bls     1f
    movs    r6, #13
1:  adds    r2, r5, r7           @ first decimal place
2:  cmp     r6, r2               @ no zeros at the end of the decimals
    ble     3f
    subs    r3, r6, #1
    ldrb    r0, [r4, r3]
    cmp     r0, #0
    bne     3f
    mov     r6, r3
    b       2b
3:  cmp     r7, #0
    bgt     5f
    movs    r0, #'0'
    bl      putChar
    movs    r0, #'.'
    bl      putChar
4:  cmp     r7, #0
    beq     7f
    movs    r0, #'0'
    bl      putChar
    adds    r7, r7, #1
    b       4b
5:  movs    r0, #0               @ whole part
    cmp     r5, #13
    bhs     6f
    ldrb    r0, [r4, r5]
6:  adds    r0, #'0'
    bl      putChar
    adds    r5, r5, #1
    subs    r7, r7, #1
    bne     5b
    cmp     r5, r6
    bge     9f
    movs    r0, #'.'
    bl      putChar
7:  cmp     r5, r6
    bge     9f
    ldrb    r0, [r4, r5]
    adds    r0, #'0'
    bl      putChar
    adds    r5, r5, #1
    b       7b
9:  pop     {r5, r6, r7, pc}

    .align  2
    .ltorg

@ ================= data =================

    @ screen with the standard frame, 5 key handlers (UP and DOWN also while held) and all four arrows
    .macro HVIEW name, title, panel, enter, exit, next, up, down, back, flags, aup=PNL_ARROW_U, adn=PNL_ARROW_D
    .align  2
\name:       .word \title, \name\()_c, \flags
\name\()_c:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, \panel
    .word HND_KEYS,  0, \name\()_kr
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, \aup
    .word HND_PANEL, 0, \adn
\name\()_kr: .word \name\()_k, 9
\name\()_k:
    .word \enter, 0x01
    .word \exit,  0x04
    .word \next,  0x51
    .word \up,    0x40
    .word \up,    0x45
    .word \down,  0x48
    .word \down,  0x4d
    .word \back,  0x59
    .word cal_top, 0x5c
    .endm

    HVIEW neStlView, nmNeView, nePanel, ne_enter0, nap_exit, ne_ok, ne_up, ne_down, cal_back, 0x1e07
    HVIEW neThrView, nmNeView, nePanel, ne_enter1, nap_exit, ne_ok, ne_up, ne_down, cal_back, 0x1e07
    HVIEW neMaxView, nmNeView, nePanel, ne_enter2, nap_exit, ne_ok, ne_up, ne_down, cal_back, 0x1e07
nePanel:    .word 2, nmNeView, neList, 3
neList:     .word neTitleP, neSel, neBotP
neSel:      .word 3, nmNeView, neSelL, 2, NE_SELI, NE_KIND
neSelL:     .word neWordP, 0, neNumP, 1
    TXTP neTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, ne_title_r
    TXTP neWordP, FIELD, nxStyMid, T_FN, ne_word_r
    TXTP neNumP, FIELD, STY_TPL_BIG_MID, T_FN, ne_num_r
    TXTP neBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, ne_bot_r
neTab:      .word stepLenStr, STL, stlRec
            .byte STL_MIN, STL_MAX, 1, 0
            .word alThrStr, BCF, bcfRec
            .byte 1, BC_LIM, 1, 1
            .word maxiStr, BCF+1, bcfRec
            .byte 1, BC_LIM, 0, 1
            .word stepsGoStr, K_GO, 0
            .byte 1, 250, 1, 2

    .global step_items, step_count          @ Settings > General > Step
step_items:
    .incbin "gen/step_items.bin"
    .word HND_OPEN, STR_STEPL, neStlView
step_count: .word STEP_N+1, STEP_CURSOR

    .word bcmItems, bcmCount, bcmTitle      @ menu record (view - 12)
bcMenuView: .word nmBcMenu, bcmCh, 0x1e05
bcmCh:      .word HND_MENU, 0, bcMenuView-12
    .incbin "gen/menu_children.bin"
bcmItems:   .word HND_OPEN, STR_CHANGED, bcEdView
            .word HND_OPEN, STR_ALTHR, neThrView
            .word HND_OPEN, STR_MAXI, neMaxView
bcmCount:   .word 3, BCM_CUR
bcmTitle:   .word HND_OPEN, STR_BATTC, 0

    .global sfView                @ watch face: steps (copy of the stock view, own top)
sfView:     .word nmSfView, stCh, 3
stCh:
    .word HND_PANEL, 0, stTopP
    .word HND_PANEL, 0, PNL_STEP_GRAPH
    .word HND_KEYS,  0, STEP_KEYS
    TXTP stTopP, FLD_STEPS, STY_TPL_TOP, T_FN, st_top_r

lrStpV:     .word nmLrStp, lrStpCh, 3       @ ALTI / BARO row
lrStpCh:
    .word HND_PANEL, 0, lrStpP
    .word HND_PANEL, 0, lrIcon
    .word HND_KEYS,  0, lrKeysRef
    TXTP lrStpP, FIELD, lrStyVal, T_FN, lr_stp_r

baView:     .word nmBaView, baCh, 7         @ "Replace battery soon": stays until BACK
baCh:
    .word HND_PANEL, 0, PNL_SNZ_FRAME
    .word HND_PANEL, 0, baP1
    .word HND_PANEL, 0, baP2
    .word HND_PANEL, 0, baP3
    .word HND_PANEL, 0, baP4
    .word HND_KEYS,  0, baKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
baKeysRef:  .word baKeys, 3
baKeys:
    .word pl_enter, 0x01
    .word ba_ok, 0x59
    .word ba_ok, 0x5c
    TXTP baP1, FLD_MINUTE, STY_TPL_TOP, T_STR, baReplStr
    TXTP baP2, FLD_MINUTE, styMidU, T_STR, baBattStr
    TXTP baP3, FLD_MINUTE, styMidL, T_FN, ba_lo_r
    TXTP baP4, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, ba_bot_r
styMidU:    .byte 4,0,0xe8,0, 0,0,49,7,0,0x20,0,0
styMidL:    .byte 4,0,0xe8,0, 0,7,49,7,0,0x20,0,0

    .global tpList
tpList:     .word tlP, 0, tlNarP, 1         @ PNL_DATE_TOP, on TL_V
    TXTP tlP, FLD_DATE, STY_TPL_TOP, T_FN, tl_r
    TXTP tlNarP, FLD_DATE, tlNarSty, T_FN, tl_nar_r
tlNarSty:   .byte 4,0,0xe8,0, 0,0,42,7,0,0,0,0
varView:    .word nmVarView, varCh, 2
varCh:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, varP
datView:    .word nmDatView, datCh, 2
datCh:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, datP
dayView:    .word nmDayView, dayCh, 2
dayCh:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, dayP
namView:    .word nmNamView, namCh, 2
namCh:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, namP
    TXTP namP, FIELD, STY_TPL_BOTTOM, T_FN, nam_r
    TXTP varP, FIELD, STY_TPL_BOTTOM, T_FN, var_r
    TXTP datP, FIELD, STY_TPL_BOTTOM, T_FN, dat_r
    TXTP dayP, FIELD, STY_TPL_BOTTOM, T_FN, days_txt

    HVIEW leVarView, nmLeView, lePanel, le_enter_v, nap_exit, le_next, le_up, le_down, le_back, 0x1e07
    HVIEW leTopView, nmLeTView, lePanel, le_enter_t, nap_exit, le_next, le_up, le_down, le_back, 0x1e07
lePanel:    .word 2, nmLeView, leList, 3
leList:     .word leTitleP, leMidP, leBotP
    TXTP leTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, le_title_r
    TXTP leMidP, FIELD, nxStyMid, T_FN, le_mid_r
    TXTP leBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, le_bot_r

bmView:     .word nmBmView, bmCh, 4         @ Swatch time
bmCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, bmPanel
    .word HND_KEYS,  0, hBackKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
hBackKeysRef: .word hBackKeys, 3
hBackKeys:
    .word pl_enter, 0x01
    .word cal_back, 0x59
    .word cal_top,  0x5c
bmPanel:    .word 2, nmBmView, bmList, 3
bmList:     .word bmTitleP, bmMidP, bmBotP
bmTitleP:   .word 4, nmBmView, STR_SWATCH, STY_LABEL_TOP
    TXTP bmMidP, FIELD, STY_TPL_BIG_MID, T_FN, bm_mid_r
    TXTP bmBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_STR, bmBeatStr

bnView:     .word nmBiView, biCh, 4         @ Binary time
biCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, bnPanel
    .word HND_KEYS,  0, hBackKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
bnPanel:    .word 2, nmBiView, biList, 7
biList:     .word biTitleP, biHP, biMP, biSP, biLHP, biLMP, biLSP
biTitleP:   .word 4, nmBiView, STR_BINARY, STY_LABEL_TOP
    TXTP biHP, FIELD, biStyH, T_FN, bi_h_r
    TXTP biMP, FIELD, biStyM, T_FN, bi_m_r
    TXTP biSP, FIELD, biStyS, T_FN, bi_s_r
    TXTP biLHP, FLD_MINUTE, biStyLH, T_FN, bi_lh_r
    TXTP biLMP, FLD_MINUTE, biStyLM, T_FN, bi_lm_r
    TXTP biLSP, FLD_MINUTE, biStyLS, T_FN, bi_ls_r
biStyH:     .byte 4,0,0xe8,0, 8,0,41,7,5,0x21,0,0
biStyM:     .byte 4,0,0xe8,0, 8,7,41,7,5,0x21,0,0
biStyS:     .byte 4,0,0xe8,0, 8,0,41,7,5,0x41,0,0
biStyLH:    .byte 4,0,0xe8,0, 2,0,6,7,0,0x21,0,0
biStyLM:    .byte 4,0,0xe8,0, 2,7,6,7,0,0x21,0,0
biStyLS:    .byte 4,0,0xe8,0, 2,0,6,7,0,0x41,0,0

    HVIEW mtView, nmMtView, mtPanel, pl_enter, mt_exit, mt_next, mt_up, mt_down, cal_back, 7
mtPanel:    .word 2, nmMtView, mtList, 3
mtList:     .word mtTitleP, mtMidP, mtBotP
mtTitleP:   .word 4, nmMtView, STR_METRO, STY_LABEL_TOP
    TXTP mtMidP, FIELD, STY_TPL_BIG_MID, T_FN, mt_mid_r
    TXTP mtBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, mt_bot_r

    HVIEW duView, nmDuView, duPanel, du_enter, nap_exit, du_next, du_up, du_down, du_back, 7, duArU, duArD
duArU:      .word 3, nmDuView, duArUL, 4, KR+251, DU_ST     @ UP and DOWN only while something is set
duArUL:     .word PNL_ARROW_U, 1, PNL_ARROW_U, 2, PNL_ARROW_U, 3, PNL_ARROW_U, 4
duArD:      .word 3, nmDuView, duArDL, 4, KR+252, DU_ST
duArDL:     .word PNL_ARROW_D, 1, PNL_ARROW_D, 2, PNL_ARROW_D, 3, PNL_ARROW_D, 4
duPanel:    .word 2, nmDuView, duList, 3
duList:     .word duTitleP, duSel, duBotP
duTitleP:   .word 4, nmDuView, STR_DAYSU, STY_LABEL_TOP
duSel:      .word 3, nmDuView, duSelL, 2, DU_SELI, DU_KIND
duSelL:     .word duWordP, 0, duNumP, 1
    TXTP duWordP, FIELD, nxStyMid, T_FN, du_word_r
    TXTP duNumP, FIELD, STY_TPL_BIG_MID, T_FN, du_num_r
    TXTP duBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, du_bot_r

    HVIEW cvView, nmCvView, cvPanel, cv_enter, nap_exit, cv_next, cv_up, cv_down, cv_back, 7
cvPanel:    .word 2, nmCvView, cvList, 3
cvList:     .word cvTopP, cvSel, cvBotP
cvSel:      .word 3, nmCvView, cvSelL, 2, CV_SELI, CV_KIND
cvSelL:     .word cvMidP, 0, cvDigs, 1
cvDigs:     .word 2, nmCvView, cvDigL, 6
cvDigL:     .word CV_PNL, CV_PNL+16, CV_PNL+32, CV_PNL+48, CV_PNL+64, CV_PNL+80
    TXTP cvTopP, FLD_MINUTE, STY_TPL_TOP, T_FN, cv_top_r
    TXTP cvMidP, FIELD, nxStyMid, T_FN, cv_mid_r
    TXTP cvBotP, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, cv_bot_r
cvDigD:     .word cvD0_d, cvD1_d, cvD2_d, cvD3_d, cvD4_d, cvD5_d
    TXTD cvD0, cvSty0, T_FN, cv_d0_r
    TXTD cvD1, cvSty1, T_FN, cv_d1_r
    TXTD cvD2, cvSty2, T_FN, cv_d2_r
    TXTD cvD3, cvSty3, T_FN, cv_d3_r
    TXTD cvD4, cvSty4, T_FN, cv_d4_r
    TXTD cvD5, cvSty5, T_FN, cv_d5_r
cvSty0:     .byte 4,0,0xe8,0, 0,0,8,14,1,0x21,0,0
cvSty1:     .byte 4,0,0xe8,0, 8,0,8,14,1,0x21,0,0
cvSty2:     .byte 4,0,0xe8,0, 16,0,8,14,1,0x21,0,0
cvSty3:     .byte 4,0,0xe8,0, 24,0,8,14,1,0x21,0,0
cvSty4:     .byte 4,0,0xe8,0, 32,0,8,14,1,0x21,0,0
cvSty5:     .byte 4,0,0xe8,0, 40,7,9,7,0,0x21,0,0
cvTops:     .word convStr, cvFromStr, cvToTStr

hSecViews:  .word bmView, bnView, leVarView, leTopView, 0

    .include "gen/units.inc"

stlRec:     .word 1, STL, stlDef, EE_STEPL
bcfRec:     .word 3, BCF, bcfDef, EE_BATCF
vlRec:      .word 3, VLI, vlDef, EE_VARL
tlRec:      .word 1, TLI, tlDef, EE_TOPL
txRec:      .word 2, TLI+1, vlDef, EE_TOPX
duRec:      .word 4, DUV, duDef, EE_DAYS
stlDef:     .byte 75
bcfDef:     .byte 12, 16, 0
vlDef:      .byte 0, 0, 0
tlDef:      .byte LI_DATE
duDef:      .byte 0, 0, 0, 0
duLims:     .byte 0, 1, 1, 31, 1, 12, 20, 99
rowItems:                                    @ bottom row -> the same item (0 = none)
    .byte 0, LI_DUAL, 0, 0, 0, 0, 0, LI_BATT, 0, LI_ZULU, LI_TEMP, 0, LI_ALM, LI_PRES, LI_ALT, 0, 0, 0, LI_DAYS, LI_NAME
rowItemsEnd:
    .if rowItemsEnd - rowItems - LROW_N
    .error "rowItems does not list every bottom-row view"
    .endif
    .align  2
liNames:    .word offStr, liDateStr, liSecStr, liDualStr, zuluStr, liAlmStr, liSunrStr, liSunsStr
            .word liStepsStr, liDistStr, batteryStr, liTempStr, prStr, liAltStr, daysUStr, nameIStr
liFns:      .word li_none, dt_txt, sec_txt, dual_txt, li_zulu, alm_txt, rise_txt, set_txt
            .word li_steps, li_dist, li_batt, li_temp, li_pres, li_alt, days_txt, k_nd
    .if (liFns - liNames) / 4 - LI_N
    .error "liNames"
    .endif
    .align  2

swatchStr:  .asciz "Swatch time"
binaryStr:  .asciz "Binary time"
metroStr:   .asciz "Metronome"
convStr:    .asciz "Converter"
daysUStr:   .asciz "Days until"
varLineStr: .asciz "Var. line"
topLineStr: .asciz "Top line"
stepLenStr: .asciz "Step length"
alThrStr:   .asciz "Al. thresh."
maxiStr:    .asciz "Maximum"
cmStr:      .asciz "cm"
cmInStr:    .asciz " = "
inStr:      .asciz " in"
spKmStr:    .asciz " km"
spMiStr:    .asciz " mi"
stepSpStr:  .asciz "Step "
baReplStr:  .asciz "Replace"
baBattStr:  .asciz "battery"
baSoonStr:  .asciz "soon"
baNowStr:   .asciz "now"
baMonStr:   .asciz "months"
baLeftStr:  .asciz " mo. left"
baLeft1Str: .asciz " month"
liDateStr:  .asciz "Date"
liSecStr:   .asciz "Seconds"
liAlmStr:   .asciz "Alarm"
liSunrStr:  .asciz "Sunrise"
liSunsStr:  .asciz "Sunset"
liStepsStr: .asciz "Steps"
liDistStr:  .asciz "Distance"
liTempStr:  .asciz "Temperat."
liAltStr:   .asciz "Altitude"
liAlStr:    .asciz "Al "
liSetStr:   .asciz "Set "
liSrStr:    .asciz "SR "
liSsStr:    .asciz "SS "
liBattStr:  .asciz "Batt "
cycleStr:   .asciz "Cycle"
lineStr:    .asciz "Line "
of3Str:     .asciz "/3"
notSetStr:  .asciz "not set"
bmBeatStr:  .asciz "beats"
bpmStr:     .asciz "bpm  "
daysStr:    .asciz "Days: "
cvFromStr:  .asciz "From"
cvToTStr:   .asciz "To"
cvToStr:    .asciz " > "
nmNeView:   .asciz "appNumberSettingView"
nmBcMenu:   .asciz "appBattCounterMenuView"
nmSfView:   .asciz "appStepDistanceView"
nmLrStp:    .asciz "appLogStepsLowerView"
nmBaView:   .asciz "appBattReplaceView"
nmVarView:  .asciz "appVarLineLowerView"
nmDatView:  .asciz "appDateLowerView"
nmDayView:  .asciz "appDaysUntilLowerView"
nmNamView:  .asciz "appNameDayLowerView"
nmLeView:   .asciz "appVarLineSettingView"
nmLeTView:  .asciz "appTopLineSettingView"
nmBmView:   .asciz "appSwatchTimeView"
nmBiView:   .asciz "appBinaryTimeView"
nmMtView:   .asciz "appMetronomeView"
nmDuView:   .asciz "appDaysUntilView"
nmCvView:   .asciz "appConverterView"
    .align  2
