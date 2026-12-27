@ Corium Suunto Core 1 memory suite (included from corium.s):
@   - ALTI / BARO bottom rows: Log timer, then (while a log is open) height difference, ascent, descent; DIVE: Log timer
@     UP start / stop / restart, hold DOWN = lap while recording, hold UP = reset when stopped
@   - Settings > Alti-baro > Memory > Alti-baro    (automatic memory, 1 sample / 30 min, 10 days)
@   - Memory > Logbook       (10 logs: list -> View / Lock -> summaries -> scrolling details)
@   - Memory > Rec interval  (1, 5, 10, 30, 60 s with the recording time left)
@   - About > EEPROM, RAM

@ ---- Upper SRAM (above 0x20004AE0 CSTACK top, S1C31W74 has 128 KB SRAM to 0x2001FFFF) ----
    .equ MEM_MAGIC,   0x20005FF0      @ u32 MEM_MAGICV when the upper SRAM buffers are initialized
    .equ MEM_MAGICV,  0x4D454D36
    .equ AB7_BUF,     0x20006000      @ 480 x 8 B = 3840 B (10 days x 48 half-hours)
    .equ AB7_N,       480             @ 10 days x 48 half-hours (vs 7 days on Core 1)
    .equ LOG_HDRS,    0x20007000      @ 10 x 64 B: log headers
    .equ LOG_DATA,    0x20008000      @ 10 x 8192 B (4096 s16 samples per log; ends 0x2001C000)
    .equ LOG_LAPS,    0x2001C000      @ 10 x 64 x 8 B: laps {u32 split s, u16 ascent, u16 descent}
    .equ LOG_ANCH,    0x2001D400      @ 10 x 16 x 8 B: restarts {u32 duration, u32 clock}; ends 0x2001D900
    .equ LOG_MAX,     10
    .equ LOG_PTS_MAX, 4096
    .equ LAP_MAX,     64
    .equ ANCH_MAX,    16

@ ---- log header ----
    .equ LH_FL,     0                 @ u8 1 valid, 2 locked, 8 depth log
    .equ LH_IV,     1                 @ u8 rec interval idx
    .equ LH_MON,    2                 @ u8 month, day, hour, minute of the start
    .equ LH_N,      6                 @ u16 samples; sample i was taken at duration i * (interval << LH_SH)
    .equ LH_DUR,    8                 @ u32 recorded seconds
    .equ LH_HI,     12                @ s16 highest / lowest sample (m; depth logs: -0.1 m)
    .equ LH_LO,     14
    .equ LH_ASC,    16                @ u32 total ascent, descent (m)
    .equ LH_DSC,    20
    .equ LH_LAPS,   24                @ u16
    .equ LH_ANCH,   26                @ u8 restarts
    .equ LH_LAST,   28                @ s16 last sample
    .equ LH_SEQ,    30                @ u16 order of the logs
    .equ LH_ASCS,   32                @ u32 seconds spent ascending, descending
    .equ LH_DSCS,   36
    .equ LH_START,  40                @ s16 altitude at the start
    .equ LH_BASE,   42                @ s16 ascent / descent: altitude of the last 5 m step
    .equ LH_PA,     44                @ u16 seconds above / below the base so far
    .equ LH_PD,     46
    .equ LH_ABS,    48                @ u32 clock at the start (s since 2000)
    .equ LH_PT,     52                @ u16 seconds since the base was set
    .equ LH_STL,    55                @ u8 step length cm, 0 = no distance
    .equ LH_STEPS,  56                @ u32 steps while recording (altitude logs)
    .equ LH_SH,     54                @ u8 how many times the log was thinned: a sample every (interval << LH_SH) s

@ ---- Control variables ----
    .equ REC_IV,      FREE_RAM+608    @ u8 Rec interval idx: 0=1s, 1=5s, 2=10s, 3=30s, 4=60s (EE_RECIV, def 2=10s)
    .equ REC_ED,      FREE_RAM+609    @ u8 Rec interval editor temp
    .equ MEM_CUR,     FREE_RAM+610    @ u8[2] Memory submenu cursor + scroll
    .equ AB7_HEAD,    MEM_MAGIC-16    @ u16 next write index in AB7_BUF (0..479)    } next to the buffers: a warm
    .equ AB7_CNT,     MEM_MAGIC-14    @ u16 total valid samples in AB7_BUF (0..480) } restart keeps both or neither
    .equ LOG_SEQ,     MEM_MAGIC-10    @ u16 number of the last log (order of the logs)
    .equ DT_LAST,     MEM_MAGIC-32    @ u8 Dual time: 127 = not checked since the start
    .equ AB7_LAST,    MEM_MAGIC-12    @ u8 last recorded 30-min slot (hour*2 + min/30, 0xFF none)
    .equ AB7_VIEW,    FREE_RAM+618    @ u16 browse offset from newest sample (0 = newest)
    .equ LR_ST,       FREE_RAM+620    @ u8 log: 0 none, 1 recording, 2 stopped (until reset)
    .equ LR_SLOT,     FREE_RAM+621    @ u8 its slot (0..9)
    .equ LR_MSG,      FREE_RAM+622    @ u8 seconds the row still shows the last lap / "Max 64 laps"
    .equ LR_FULL,     FREE_RAM+623    @ u8 1 = the message is "Max 64 laps"
    .equ LB_POS,      FREE_RAM+624    @ u16 Logbook details: sample in the middle of the graph
    .equ LB_CUR,      FREE_RAM+626    @ u8 Logbook: log in the list (0 = newest)
    .equ LB_ACT,      FREE_RAM+627    @ u8 Logbook: 0 View, 1 Lock / Unlock, 2 Delete
    .equ LB_PAGE,     FREE_RAM+628    @ u16 Logbook summary page (0 = graph)
    .equ LB_SPD,      FREE_RAM+638    @ s8 details: scrolling speed -4..4, 0 stopped
    .equ LB_PH,       FREE_RAM+639    @ u8 details: tick phase (slowest speed moves on every 2nd)
    .equ EU_PG,       FREE_RAM+640    @ u16 About > EEPROM: pages read so far
    .equ EU_USED,     FREE_RAM+642    @ u16 pages with data so far
    .equ EU_RES,      FREE_RAM+644    @ u16 result of the last complete count + 1, 0 = none yet
    .equ LB_NODE,     FREE_RAM+648    @ u32[4] soft timer node: details scrolling / EEPROM count

    .equ EU_PAGES,    512             @ 64 KB in pages of 128 B
    .equ LB_PER,      2               @ details scrolling tick, x 100 ms

    .thumb_func
    .global boot_e
boot_e:                          @ called from boot_d: init Rec interval & Memory SRAM buffers
    push    {r4, r5, lr}
    bl      boot_f
    ldr     r0, =riRec
    bl      persLoad
    ldr     r3, =REC_IV
    ldrb    r0, [r3]
    cmp     r0, #4
    bls     1f
    movs    r0, #2               @ default 10 s
    strb    r0, [r3]
1:  movs    r0, #0
    ldr     r3, =LR_ST
    strb    r0, [r3]
    ldr     r3, =MEM_CUR
    strb    r0, [r3]
    strb    r0, [r3, #1]
    movs    r0, #127
    ldr     r3, =DT_LAST
    strb    r0, [r3]
    ldr     r3, =MEM_MAGIC
    ldr     r1, [r3]
    ldr     r2, =MEM_MAGICV
    cmp     r1, r2
    bne     4f
    ldr     r3, =AB7_HEAD
    ldrh    r0, [r3]
    ldr     r1, =AB7_N
    cmp     r0, r1
    bhs     4f
    ldr     r3, =AB7_CNT
    ldrh    r0, [r3]
    cmp     r0, r1
    bhi     4f
    bl      log_check            @ warm restart: keep the logs and the 10-day history
    pop     {r4, r5, pc}
4:  ldr     r3, =MEM_MAGIC
    ldr     r2, =MEM_MAGICV
    str     r2, [r3]
    ldr     r4, =AB7_BUF
    ldr     r5, =AB7_N * 8
    movs    r0, #0
2:  str     r0, [r4]
    adds    r4, r4, #4
    subs    r5, r5, #4
    bne     2b
    ldr     r4, =LOG_HDRS
    ldr     r5, =LOG_MAX * 64
3:  str     r0, [r4]
    adds    r4, r4, #4
    subs    r5, r5, #4
    bne     3b
    ldr     r3, =AB7_HEAD
    strh    r0, [r3]
    ldr     r3, =AB7_CNT
    strh    r0, [r3]
    ldr     r3, =LOG_SEQ
    strh    r0, [r3]
    movs    r0, #0xff
    ldr     r3, =AB7_LAST
    strb    r0, [r3]
    pop     {r4, r5, pc}

    .thumb_func
log_check:                       @ drop every log whose header makes no sense
    ldr     r2, =LOG_HDRS
    movs    r3, #LOG_MAX
1:  ldrh    r0, [r2, #LH_N]
    subs    r0, r0, #1
    ldr     r1, =LOG_PTS_MAX
    cmp     r0, r1
    bhs     2f                   @ 0 or over the limit
    ldrb    r0, [r2, #LH_IV]
    cmp     r0, #4
    bhi     2f
    ldr     r0, [r2, #LH_SH-2]
    lsls    r0, r0, #8
    lsrs    r0, r0, #24
    cmp     r0, #15
    bhi     2f
    ldrh    r0, [r2, #LH_LAPS]
    cmp     r0, #LAP_MAX
    bhi     2f
    ldrb    r0, [r2, #LH_ANCH]
    cmp     r0, #ANCH_MAX
    bls     3f
2:  movs    r0, #0
    strb    r0, [r2, #LH_FL]
3:  adds    r2, r2, #64
    subs    r3, r3, #1
    bne     1b
    bx      lr

@ ================= 1 s background tick (called from c_tick): Alti-baro memory + log =================

    .thumb_func
    .global mem_tick
mem_tick:
    push    {r4, r5, r6, lr}
    @ ---- 1. automatic Alti-baro memory (every 30 min: min == 0 or 30, plus first sample at boot) ----
    ldr     r3, =TIME
    ldrb    r4, [r3, #4]         @ hour
    ldrb    r5, [r3, #5]         @ minute
    ldr     r6, =AB7_LAST
    ldrb    r0, [r6]
    lsls    r1, r4, #1
    cmp     r5, #30
    blo     11f
    adds    r1, r1, #1           @ slot = hour * 2 + (min >= 30)
11: cmp     r0, r1
    beq     2f                   @ already recorded this 30-min slot
    mov     r5, r1
    bl      ab7_record           @ -> r0 = 0: nothing measured yet, try again next second
    cmp     r0, #0
    beq     2f
    strb    r5, [r6]
2:  @ ---- 2. the row message goes away ----
    ldr     r3, =LR_MSG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     3f
    subs    r0, r0, #1
    strb    r0, [r3]
    bne     3f
    movs    r0, #FIELD
    bl      notify
3:  @ ---- 3. log ----
    ldr     r3, =LR_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     9f
    bl      lr_hdr
    mov     r4, r0
    bl      lg_steps
    ldrh    r0, [r4, #LH_N]
    cmp     r0, #0
    bne     4f
    bl      lr_meas
    mov     r0, r4               @ no altitude was known at the start: the log begins with the first one
    bl      lr_begin
    b       5f
4:  ldr     r0, [r4, #LH_DUR]
    adds    r0, r0, #1
    str     r0, [r4, #LH_DUR]
    ldrb    r1, [r4, #LH_IV]
    ldr     r2, =riSecTab
    ldrb    r5, [r2, r1]
    mov     r1, r5
    bl      divmod
    mov     r6, r1
    adds    r0, r6, #1           @ one measurement, a second before it is stored
    cmp     r0, r5
    bne     42f
    bl      lr_meas
42: cmp     r6, #0
    bne     5f
    mov     r0, r4
    bl      lr_sample_point
5:  ldr     r3, =VIEW_SP         @ the rows live on the mode screens only
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    movs    r0, #FIELD
    bl      notify
9:  pop     {r4, r5, r6, pc}

@ The log must not touch what the watch does by itself with every pressure measurement: the Altimeter / Barometer
@ switching (PROF_CB, stays subscribed to every measurement), the storm alarm and the smoothed pressure behind them.
@   - LR_OWN = 1 marks a measurement only the log asked for: prof_gate lets PROF_CB skip it, any other request clears it
@   - afterwards the value counts as too old, so the others measure for themselves as if there was no log
@   - alt_iso / slp_iso read the altitude / pressure without leaving a trace in ALT_CALC

    .thumb_func
lr_meas:                         @ one pressure measurement for the log; nothing when there is a fresh value anyway
    push    {r4, lr}
    ldr     r3, =AB_STATE
    ldrb    r0, [r3]
    cmp     r0, #0               @ Barometer, water: the watch takes the altitude as unchanged
    bne     9f
    ldr     r3, =ALTI_FAST       @ ALTI / BARO on the screen: they measure
    ldrb    r0, [r3]
    ldr     r3, =PRES_BUSY
    ldrb    r1, [r3]
    orrs    r0, r1
    bne     9f
    ldr     r4, =LR_OWN
    movs    r0, #1
    strb    r0, [r4]
    ldr     r0, =lr_meas_cb
    movs    r1, #0               @ no older value will do
    bl      PRES_REQ
    cmp     r0, #0
    bne     9f
    strb    r0, [r4]
9:  pop     {r4, pc}

    .thumb_func
lr_meas_cb:                      @ measured
    ldr     r3, =LR_OWN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f                   @ somebody else asked meanwhile: it is theirs
    ldr     r3, =PRES_AGE
    movs    r0, #60              @ = too old for everybody; the stock counter then stops itself
    strb    r0, [r3]
1:  movs    r0, #0               @ once
    bx      lr

    .thumb_func
    .global pres_req_hook
pres_req_hook:                   @ in the request function, replaces 'movs r6,r0; movs r4,r1'
    movs    r6, r0
    movs    r4, r1
    ldr     r2, =lr_meas_cb
    cmp     r0, r2
    beq     1f
    ldr     r2, =va_meas         @ Variometer
    cmp     r0, r2
    beq     1f
    ldr     r3, =LR_OWN
    movs    r2, #0
    strb    r2, [r3]
1:  bx      lr

    .thumb_func
    .global prof_gate
prof_gate:                       @ in PROF_CB, replaces 'ldr r4,=AB_STATE; ldrb r0,[r4]': "in water" = do nothing
    ldr     r4, =AB_STATE
    ldrb    r0, [r4]
    ldr     r3, =LR_OWN
    ldrb    r3, [r3]
    cmp     r3, #0
    beq     1f
    movs    r0, #2
1:  bx      lr

    .thumb_func
    .global alt_iso, slp_iso
alt_iso:                         @ as ALT_GET
    ldr     r0, =ALT_GET + 1
    b       1f
    .thumb_func
slp_iso:                         @ as SLP_GET
    ldr     r0, =SLP_GET + 1
1:  push    {r4, r5, r6, lr}
    ldr     r4, =ALT_CALC        @ u16 smoothed pressure, altitude, sea-level pressure
    ldr     r5, [r4]
    ldrh    r6, [r4, #4]
    blx     r0
    str     r5, [r4]
    strh    r6, [r4, #4]
    pop     {r4, r5, r6, pc}

    .thumb_func
ab7_record:                      @ append one sample to AB7_BUF -> r0 = 1, or 0 when there is no value yet
    push    {r4, r5, r6, r7, lr}
    ldr     r3, =AB_STATE
    ldrb    r7, [r3]
    cmp     r7, #1
    beq     1f                   @ profile 1 = Barometer (sea-level pressure)
    movs    r7, #0
    bl      alt_iso
    sxth    r6, r0
    ldr     r0, =-32768
    cmp     r6, r0
    beq     8f
    b       2f
1:  bl      slp_iso
    uxth    r6, r0
    ldr     r0, =3000            @ below 300 hPa: no measurement
    cmp     r6, r0
    blo     8f
2:
    ldr     r3, =AB7_HEAD
    ldrh    r4, [r3]
    lsls    r0, r4, #3
    ldr     r5, =AB7_BUF
    adds    r5, r5, r0           @ r5 = &AB7_BUF[head]
    ldr     r3, =TIME
    ldrb    r0, [r3, #2]         @ month
    strb    r0, [r5, #0]
    ldrb    r0, [r3, #3]         @ day
    strb    r0, [r5, #1]
    ldrb    r0, [r3, #4]         @ hour
    strb    r0, [r5, #2]
    ldrb    r0, [r3, #5]         @ min
    strb    r0, [r5, #3]
    strb    r7, [r5, #6]
    strh    r6, [r5, #4]
    movs    r0, #1
    strb    r0, [r5, #7]         @ valid = 1
    adds    r4, r4, #1
    ldr     r0, =AB7_N
    cmp     r4, r0
    blo     3f
    movs    r4, #0
3:  ldr     r3, =AB7_HEAD
    strh    r4, [r3]
    ldr     r3, =AB7_CNT
    ldrh    r1, [r3]
    cmp     r1, r0
    bhs     4f
    adds    r1, r1, #1
    strh    r1, [r3]
4:  movs    r0, #1
    pop     {r4, r5, r6, r7, pc}
8:  movs    r0, #0
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
lr_hdr:                          @ -> r0 = header of the open log
    ldr     r3, =LR_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #6
    ldr     r3, =LOG_HDRS
    adds    r0, r0, r3
    bx      lr

    .thumb_func
now_s:                           @ -> r0 = local seconds since 2000
    push    {lr}
    bl      now2k
    movs    r1, #60
    muls    r0, r1
    ldr     r3, =TIME
    ldrb    r1, [r3, #6]
    adds    r0, r0, r1
    pop     {pc}

    .thumb_func
lr_value:                        @ r0 = hdr* -> r0 = value to record now, -32768 = none yet
    push    {r4, lr}
    mov     r4, r0
    ldr     r3, =AB_STATE
    ldrb    r2, [r3]
    ldrb    r1, [r4, #LH_FL]
    lsls    r1, r1, #28
    bpl     2f
    movs    r0, #0               @ depth log: 0 at the surface
    cmp     r2, #2
    bne     9f
    ldr     r3, =DEPTH
    ldrh    r0, [r3]
    rsbs    r0, r0, #0
9:  pop     {r4, pc}
2:  ldrh    r1, [r4, #LH_N]
    cmp     r1, #0
    beq     3f
    cmp     r2, #0               @ Barometer (or water): the watch takes the altitude as unchanged, the log is flat
    bne     4f
3:  bl      alt_iso
    sxth    r0, r0
    ldr     r1, =-32768
    cmp     r0, r1
    bne     9b
    ldrh    r1, [r4, #LH_N]
    cmp     r1, #0
    beq     9b
4:  movs    r1, #LH_LAST
    ldrsh   r0, [r4, r1]
    pop     {r4, pc}

    .thumb_func
lr_begin:                        @ r0 = hdr*: first sample, when there is a value
    push    {r4, r5, lr}
    mov     r4, r0
    bl      lr_value
    ldr     r1, =-32768
    cmp     r0, r1
    beq     9f
    strh    r0, [r4, #LH_START]
    strh    r0, [r4, #LH_BASE]
    strh    r0, [r4, #LH_HI]
    strh    r0, [r4, #LH_LO]
    bl      now_s
    str     r0, [r4, #LH_ABS]
    mov     r0, r4
    bl      lr_sample_point
9:  pop     {r4, r5, pc}

    .thumb_func
lr_iv:                           @ r4 = hdr* -> r0 = seconds between two stored samples
    ldrb    r1, [r4, #LH_IV]
    ldr     r2, =riSecTab
    ldrb    r0, [r2, r1]
    mov     r1, r4
    adds    r1, #LH_SH
    ldrb    r1, [r1]
    lsls    r0, r1
    bx      lr

    .thumb_func
lr_sample_point:                 @ r0 = hdr*, every Rec interval: update the summary, append the value when its turn comes
    push    {r4, r5, r6, r7, lr}
    mov     r4, r0
    bl      lr_value
    mov     r6, r0
    strh    r6, [r4, #LH_LAST]
    movs    r1, #LH_HI
    ldrsh   r0, [r4, r1]
    cmp     r6, r0
    ble     1f
    strh    r6, [r4, #LH_HI]
1:  movs    r1, #LH_LO
    ldrsh   r0, [r4, r1]
    cmp     r6, r0
    bge     2f
    strh    r6, [r4, #LH_LO]
2:  ldrh    r5, [r4, #LH_N]
    cmp     r5, #0
    beq     8f                   @ the first one
    ldrb    r0, [r4, #LH_FL]     @ ascent / descent: altitude logs only
    lsls    r0, r0, #28
    bmi     7f
    ldrb    r1, [r4, #LH_IV]     @ as the stock altimeter: steps of 5 m, a slower change than 5 m / 3 min is weather
    ldr     r2, =riSecTab
    ldrb    r7, [r2, r1]
    ldrh    r0, [r4, #LH_PT]
    adds    r0, r0, r7
    strh    r0, [r4, #LH_PT]
    movs    r1, #LH_BASE
    ldrsh   r0, [r4, r1]
    subs    r3, r6, r0           @ r3 = above the base
    beq     5f
    blt     3f
    ldrh    r0, [r4, #LH_PA]
    adds    r0, r0, r7
    strh    r0, [r4, #LH_PA]
    cmp     r3, #5
    blt     5f
    ldr     r1, [r4, #LH_ASC]
    adds    r1, r1, r3
    str     r1, [r4, #LH_ASC]
    ldr     r1, [r4, #LH_ASCS]
    adds    r1, r1, r0
    str     r1, [r4, #LH_ASCS]
    b       6f
3:  ldrh    r0, [r4, #LH_PD]
    adds    r0, r0, r7
    strh    r0, [r4, #LH_PD]
    rsbs    r3, r3, #0
    cmp     r3, #5
    blt     5f
    ldr     r1, [r4, #LH_DSC]
    adds    r1, r1, r3
    str     r1, [r4, #LH_DSC]
    ldr     r1, [r4, #LH_DSCS]
    adds    r1, r1, r0
    str     r1, [r4, #LH_DSCS]
    b       6f
5:  ldrh    r0, [r4, #LH_PT]
    cmp     r0, #180
    blo     7f
6:  strh    r6, [r4, #LH_BASE]
    movs    r0, #0
    strh    r0, [r4, #LH_PA]
    strh    r0, [r4, #LH_PD]
    strh    r0, [r4, #LH_PT]
7:  bl      lr_iv                @ thinned log: store only every 2nd, 4th, .. one
    mov     r1, r0
    ldr     r0, [r4, #LH_DUR]
    bl      divmod
    cmp     r1, #0
    bne     9f
8:  ldr     r3, =LR_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #13          @ 8192 B per log
    ldr     r1, =LOG_DATA
    adds    r1, r1, r0
    lsls    r2, r5, #1
    strh    r6, [r1, r2]
    adds    r5, r5, #1
    strh    r5, [r4, #LH_N]
    ldr     r3, =LOG_PTS_MAX
    cmp     r5, r3
    blo     9f
    lsrs    r3, r3, #1           @ full: keep every 2nd sample and go on half as densely, a log never stops by itself
    strh    r3, [r4, #LH_N]
    mov     r0, r1
81: ldrh    r2, [r0]
    strh    r2, [r1]
    adds    r0, r0, #4
    adds    r1, r1, #2
    subs    r3, r3, #1
    bne     81b
    mov     r1, r4
    adds    r1, #LH_SH
    ldrb    r0, [r1]
    adds    r0, r0, #1
    strb    r0, [r1]
    bl      lb_hdr
    cmp     r0, r4
    bne     9f
    ldr     r3, =LB_POS          @ its details may be open: stay at the same time
    ldrh    r0, [r3]
    lsrs    r0, r0, #1
    strh    r0, [r3]
9:  pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
lr_beep:
    push    {lr}
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    pop     {pc}

@ ================= the bottom rows of ALTI / BARO / DIVE =================

    .thumb_func
lr_alloc_slot:                   @ -> r0 = free slot, else the oldest unlocked one, or 0xFF when all 10 are locked
    push    {r4, r5, r6, lr}
    ldr     r2, =LOG_HDRS
    movs    r0, #0xff
    ldr     r5, =0x10000         @ lowest number so far
    movs    r1, #0
1:  ldrb    r3, [r2]
    lsls    r4, r3, #31
    beq     3f                   @ empty
    lsls    r4, r3, #30
    bmi     2f                   @ locked
    ldrh    r4, [r2, #30]
    cmp     r4, r5
    bhs     2f
    mov     r5, r4
    mov     r0, r1
2:  adds    r2, r2, #64
    adds    r1, r1, #1
    cmp     r1, #LOG_MAX
    blo     1b
    pop     {r4, r5, r6, pc}
3:  mov     r0, r1
    pop     {r4, r5, r6, pc}

    .thumb_func
lr_enter:                        @ row shown
    push    {lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #0
    pop     {pc}

    .thumb_func
lr_hold_end:                     @ short release / row left: take the circle back
    push    {lr}
    ldr     r3, =GL_HOLD
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r2, =DOWN_HOLD
    ldrb    r0, [r2]
    cmp     r0, #6               @ the Light hold (lock) is not ours
    beq     9f
    movs    r0, #0
    strb    r0, [r2]
    bl      gl_clear_ring
9:  movs    r0, #0
    pop     {pc}

    .thumb_func
lr_up_press:                     @ UP down: circle for the reset of a stopped log
    push    {lr}
    movs    r0, #2
    movs    r1, #HOLD_UP
    movs    r2, #5
    b       1f
    .thumb_func
lr_dn_press:                     @ DOWN down: circle for a lap while recording
    push    {lr}
    movs    r0, #1
    movs    r1, #HOLD_DOWN
    movs    r2, #1
1:  ldr     r3, =LR_ST
    ldrb    r3, [r3]
    cmp     r3, r0
    bne     9f
    ldr     r3, =DOWN_HOLD
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    push    {r1, r2, r3}
    bl      held_mask
    pop     {r1, r2, r3}
    cmp     r0, r1
    bne     9f
    strb    r2, [r3]
    bl      gl_start
9:  movs    r0, #0
    pop     {pc}

    .thumb_func
lr_start_stop:                   @ UP: start / stop / restart
    push    {r4, r5, lr}
    bl      lr_hold_end
    movs    r0, #0
    ldr     r3, =LR_MSG
    strb    r0, [r3]
    ldr     r4, =LR_ST
    ldrb    r0, [r4]
    cmp     r0, #1
    bne     1f
    movs    r0, #2               @ stop
    strb    r0, [r4]
    b       8f
1:  cmp     r0, #2
    bne     2f
    bl      lr_hdr               @ restart
    mov     r5, r0
    movs    r0, #1
    strb    r0, [r4]
    bl      now_s
    mov     r2, r0
    ldrb    r1, [r5, #LH_ANCH]   @ remember when: the details show the time of day
    cmp     r1, #ANCH_MAX
    blo     12f
    movs    r1, #ANCH_MAX-1
12: adds    r0, r1, #1
    strb    r0, [r5, #LH_ANCH]
    ldr     r3, =LR_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #7
    lsls    r1, r1, #3
    adds    r0, r0, r1
    ldr     r3, =LOG_ANCH
    adds    r3, r3, r0
    ldr     r0, [r5, #LH_DUR]
    str     r0, [r3]
    str     r2, [r3, #4]
    b       8f
2:  bl      lr_alloc_slot        @ new log: a free slot or the oldest unlocked one
    cmp     r0, #0xff
    beq     81f
    ldr     r3, =LR_SLOT
    strb    r0, [r3]
    bl      lr_hdr
    mov     r5, r0
    movs    r0, #0
    movs    r1, #0
21: str     r0, [r5, r1]
    adds    r1, r1, #4
    cmp     r1, #64
    blo     21b
    movs    r0, #1
    ldr     r3, =AB_STATE
    ldrb    r1, [r3]
    cmp     r1, #2
    bne     22f
    movs    r0, #1 + 8           @ in water: depth log
22: strb    r0, [r5, #LH_FL]
    ldr     r3, =REC_IV
    ldrb    r0, [r3]
    strb    r0, [r5, #LH_IV]
    ldr     r3, =TIME
    ldrb    r0, [r3, #2]
    strb    r0, [r5, #LH_MON]
    ldrb    r0, [r3, #3]
    strb    r0, [r5, #LH_MON+1]
    ldrb    r0, [r3, #4]
    strb    r0, [r5, #LH_MON+2]
    ldrb    r0, [r3, #5]
    strb    r0, [r5, #LH_MON+3]
    ldr     r3, =LOG_SEQ
    ldrh    r0, [r3]
    adds    r0, r0, #1
    strh    r0, [r3]
    strh    r0, [r5, #LH_SEQ]
    movs    r0, #1
    strb    r0, [r4]
    mov     r0, r5
    bl      lr_begin
8:  bl      lr_beep
81: movs    r0, #FIELD
    bl      notify
    ldr     r3, =modeIndex
    ldrb    r0, [r3]
    cmp     r0, #0               @ from the watch face: its own icon
    bne     82f
    bl      logf_draw
    b       83f
82: ldr     r0, =lrIcon
    movs    r1, #1
    bl      PANEL_SET
    movs    r0, #FLD_MINUTE      @ time, then the icon: in ALTI the band is partly redrawn after PANEL_SET
    bl      notify
83: movs    r0, #1
    pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ---- watch-face bottom row: open log, behaves as the stock countdown / stopwatch rows ----

    .thumb_func
log_icon:                        @ -> r0 = icon at UP for the shown row: 0 not the log, 5 paused, 6 recording
    ldr     r3, =LROW_IDX
    ldrb    r1, [r3]
    movs    r0, #0
    cmp     r1, #LOG_IDX
    bne     1f
    ldr     r3, =LR_ST
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    movs    r0, #7
    subs    r0, r0, r1
1:  bx      lr

    .thumb_func
    .global lrow_icon_hook
lrow_icon_hook:                  @ replaces 'strb r0,[r4,#28]; movs r1,#2' (row without a timer: no icon)
    push    {lr}
    bl      log_icon
    strb    r0, [r4, #28]
    movs    r1, #2
    pop     {pc}

    .thumb_func
logf_draw:                       @ paused / going on: icon at UP, arrow at BACK
    push    {lr}
    bl      log_icon
    ldr     r3, =LROW_OBJ
    strb    r0, [r3, #28]
    ldr     r3, =UP_ICON_SEL
    strb    r0, [r3]
    ldr     r0, =UP_ICON_PNL
    movs    r1, #1
    bl      PANEL_SET
    ldr     r0, =logArr
    movs    r1, #1
    bl      PANEL_SET
    pop     {pc}

    .thumb_func
    .global lrow_init
lrow_init:                       @ replaces bl LROW_OBJ_INIT (watch face shown, r0 = LROW_OBJ): a recording log comes first,
    push    {r4, lr}             @ a paused one after the countdown and the stopwatch
    mov     r4, r0
    bl      LROW_OBJ_INIT
    ldr     r2, =LROW_IDX
    ldr     r3, =LR_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     2f
    cmp     r0, #0
    beq     1f
    ldrb    r0, [r4, #26]
    ldrb    r1, [r4, #27]
    orrs    r0, r1
    beq     2f
    b       9f
1:  ldrb    r0, [r2]             @ closed in ALTI / BARO / DIVE meanwhile
    cmp     r0, #LOG_IDX
    bne     9f
    ldrb    r0, [r4, #6]
    strb    r0, [r2]
    b       9f
2:  movs    r0, #LOG_IDX
    strb    r0, [r2]
    bl      log_icon
    strb    r0, [r4, #28]
    movs    r0, #0
    strb    r0, [r4, #29]
    strb    r0, [r4, #30]
    pop     {r4, pc}
9:  ldrb    r0, [r2]             @ Seconds taken away: the first row that is left (a running countdown comes itself)
    cmp     r0, #0
    bne     8f
    bl      lrow_fix
8:  pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
lr_lap:                          @ hold DOWN while recording: lap
    push    {r4, r5, lr}
    bl      lr_hold_end
    ldr     r3, =LR_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     9f
    bl      lr_hdr
    mov     r4, r0
    ldrh    r5, [r4, #LH_LAPS]
    movs    r1, #1
    cmp     r5, #LAP_MAX
    bhs     2f                   @ "Max 64 laps" and no beep: this one is not saved
    ldr     r3, =LR_SLOT
    ldrb    r0, [r3]
    mov     r1, r5
    bl      lap_ptr
    ldr     r1, [r4, #LH_DUR]
    str     r1, [r0]
    ldr     r1, [r4, #LH_ASC]
    strh    r1, [r0, #4]
    ldr     r1, [r4, #LH_DSC]
    strh    r1, [r0, #6]
    adds    r5, r5, #1
    strh    r5, [r4, #LH_LAPS]
    bl      lr_beep
    movs    r1, #0
2:  ldr     r3, =LR_FULL
    strb    r1, [r3]
    ldr     r3, =LR_MSG
    movs    r0, #4
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
lap_ptr:                         @ r0 = slot, r1 = lap -> r0 = &lap
    lsls    r0, r0, #9
    lsls    r1, r1, #3
    adds    r0, r0, r1
    ldr     r1, =LOG_LAPS
    adds    r0, r0, r1
    bx      lr

    .thumb_func
lr_reset:                        @ hold UP: a stopped log is closed (it stays in the Logbook), the recorder is ready again
    push    {r4, lr}
    bl      lr_hold_end
    ldr     r4, =LR_ST
    ldrb    r0, [r4]
    cmp     r0, #2
    bne     9f
    bl      lr_hdr
    ldrh    r1, [r0, #LH_N]
    cmp     r1, #0
    bne     1f
    strb    r1, [r0, #LH_FL]     @ nothing was recorded
1:  movs    r0, #0
    strb    r0, [r4]
    ldr     r3, =LR_MSG
    strb    r0, [r3]
    bl      lr_beep
    movs    r0, #FIELD
    bl      notify
    ldr     r3, =modeIndex       @ on a row that is only there with a log: back to the timer
    ldrb    r0, [r3]
    ldr     r4, =ALTI_ROWS
    cmp     r0, #1
    beq     2f
    ldr     r4, =BARO_ROWS
    cmp     r0, #2
    bne     9f
2:  ldr     r3, [r4, #8]
    ldrb    r0, [r3]
    cmp     r0, #LR_ROW1
    blo     9f
    mov     r0, r4
    movs    r1, #4
    bl      SEL_EVT
    ldr     r3, [r4, #8]
    movs    r0, #LR_ROW0
    strb    r0, [r3]
    mov     r0, r4
    movs    r1, #1
    bl      SEL_EVT
9:  movs    r0, #1
    pop     {r4, pc}

    .equ LR_ROW0, 5                   @ ALTI / BARO: rows 0..4 stock, 5 Log, 6 difference, 7 ascent, 8 descent
    .equ LR_ROW1, 6
    .equ LR_ROWS, 10

    .thumb_func
lr_hidden:                       @ row cycler callback: r0 = row -> nonzero = skip it
    movs    r1, r0
    movs    r0, #0
    cmp     r1, #LR_ROW1
    blo     1f
    ldr     r3, =LR_ST
    ldrb    r1, [r3]
    cmp     r1, #0
    bne     1f
    movs    r0, #1
1:  bx      lr

    .global alti_rows_init, baro_rows_init, dive_rows_init
    .thumb_func
alti_rows_init:                  @ replaces bl ALTI_SEL_INIT in the ALTI enter
    push    {lr}
    bl      ALTI_SEL_INIT
    ldr     r0, =ALTI_CYC
    b       1f
    .thumb_func
baro_rows_init:
    push    {lr}
    bl      BARO_SEL_INIT
    ldr     r0, =BARO_CYC
1:  movs    r1, #LR_ROWS
    strb    r1, [r0, #7]
    ldr     r1, =lr_hidden
    str     r1, [r0, #12]
    ldr     r1, [r0]             @ {list, count, current row, shown}
    ldr     r1, [r1, #8]
    ldrb    r2, [r1]
    cmp     r2, #LR_ROW1
    blo     2f
    ldr     r3, =LR_ST
    ldrb    r3, [r3]
    cmp     r3, #0
    bne     2f
    movs    r2, #LR_ROW0
    strb    r2, [r1]
2:  pop     {pc}

    .thumb_func
dive_rows_init:
    push    {lr}
    bl      DIVE_SEL_INIT
    ldr     r0, =DIVE_CYC
    movs    r1, #6
    strb    r1, [r0, #7]
    pop     {pc}

    .align  2
    .ltorg

    .thumb_func
lr_row_r:                        @ T_FN: "Log 00:12'30"; after a lap "L2 00:05'12", "Max 64 laps"
    push    {r4, r5, lr}
    ldr     r3, =LR_ST
    ldrb    r0, [r3]
    movs    r5, #0
    cmp     r0, #0
    beq     3f
    bl      lr_hdr
    mov     r4, r0
    ldr     r5, [r4, #LH_DUR]
    ldr     r3, =LR_MSG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     3f
    ldr     r3, =LR_FULL
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    ldr     r0, =lrFullStr
    bl      ae_puts
    pop     {r4, r5, pc}
1:  movs    r0, #'L'
    bl      putChar
    ldrh    r0, [r4, #LH_LAPS]
    movs    r1, #1
    bl      pnum
    movs    r0, #' '
    bl      putChar
    ldr     r3, =LR_SLOT
    ldrb    r1, [r3]
    ldrh    r2, [r4, #LH_LAPS]
    subs    r2, r2, #1
    mov     r0, r4
    bl      lap_get
    mov     r5, r1
    b       4f
3:  ldr     r0, =360000          @ from 100 hours on there is room for the time only
    cmp     r5, r0
    bhs     4f
    ldr     r0, =lrLogStr
    bl      ae_puts
4:  mov     r0, r5
    movs    r1, #2
    bl      mem_hms
    pop     {r4, r5, pc}

    .thumb_func
lr_dif:                          @ -> r0 = height difference from the start of the log
    push    {r4, lr}
    bl      lr_hdr
    mov     r4, r0
    ldrh    r1, [r4, #LH_N]
    movs    r0, #0
    cmp     r1, #0
    beq     9f
    ldr     r3, =LR_ST
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    mov     r0, r4
    bl      lr_value             @ recording: now
    b       2f
1:  movs    r1, #LH_LAST
    ldrsh   r0, [r4, r1]
2:  movs    r1, #LH_START
    ldrsh   r1, [r4, r1]
    subs    r0, r0, r1
9:  pop     {r4, pc}

    .thumb_func
lr_dif_r:                        @ T_FN: "123 m", at the height of the start with the "no change" icon
    push    {r4, lr}
    bl      lr_dif
    mov     r4, r0
    cmp     r0, #0
    bge     1f
    rsbs    r0, r0, #0
1:  bl      mem_alt
    movs    r0, #0
    bl      mem_unit
    cmp     r4, #0
    bne     2f
    movs    r0, #' '
    bl      putChar
    movs    r0, #0x93
    bl      putChar
2:  pop     {r4, pc}

    .thumb_func
lr_play_r:                       @ T_FN: start icon
    movs    r0, #'>'
    b       1f
    .thumb_func
lr_pause_r:                      @ T_FN (icon font): pause icon
    movs    r0, #'0'
1:  push    {lr}
    bl      putChar
    pop     {pc}

    .thumb_func
lr_dico_r:                       @ T_FN (icon font): above / below the start
    push    {lr}
    bl      lr_dif
    cmp     r0, #0
    beq     2f
    blt     1f
    movs    r0, #'g'
    b       3f
1:  movs    r0, #'f'
3:  bl      putChar
2:  pop     {pc}

    .thumb_func
lr_asc_r:                        @ T_FN: ascent since the start
    push    {r4, lr}
    movs    r4, #0x90
    movs    r1, #LH_ASC
    b       1f
    .thumb_func
lr_dsc_r:                        @ T_FN: descent since the start
    push    {r4, lr}
    movs    r4, #0x8f
    movs    r1, #LH_DSC
1:  push    {r1}
    bl      lr_hdr
    pop     {r1}
    ldr     r0, [r0, r1]
    bl      mem_alt
    movs    r0, #0
    bl      mem_unit
    movs    r0, #' '
    bl      putChar
    mov     r0, r4
    bl      putChar
    pop     {r4, pc}

    .align  2
    .ltorg

@ ================= printing =================

    .thumb_func
mem_hms:                         @ r0 = seconds, r1 = digits of the hours: "1:02'33"
    push    {r4, r5, lr}
    mov     r5, r1
    movs    r1, #60
    bl      divmod
    mov     r4, r1               @ s
    movs    r1, #60
    bl      divmod
    push    {r1}                 @ min
    mov     r1, r5
    bl      pnum
    movs    r0, #':'
    bl      putChar
    pop     {r0}
    movs    r1, #2
    bl      pnum
    movs    r0, #0x27
    bl      putChar
    mov     r0, r4
    movs    r1, #2
    bl      pnum
    pop     {r4, r5, pc}

    .thumb_func
mem_hm:                          @ r0 = seconds: print "HH:MM"
    push    {r4, lr}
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
mem_ss:                          @ r0 = seconds: print "SS"
    push    {lr}
    movs    r1, #60
    bl      divmod
    mov     r0, r1
    movs    r1, #2
    bl      pnum
    pop     {pc}

    .thumb_func
mem_clock:                       @ r0 = hour, r1 = minute, r2 = second or 0xff: "09:41", 12 h clock "9:41a" / "9:41p"
    push    {r4, r5, r6, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     1f
    cmp     r0, #12
    blo     11f
    subs    r0, #12
11: cmp     r0, #0
    bne     12f
    movs    r0, #12
12: movs    r1, #1
    b       2f
1:  movs    r1, #2
2:  bl      pnum
    movs    r0, #':'
    bl      putChar
    mov     r0, r5
    movs    r1, #2
    bl      pnum
    cmp     r6, #0xff
    beq     3f
    movs    r0, #':'
    bl      putChar
    mov     r0, r6
    movs    r1, #2
    bl      pnum
3:  ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     5f
    movs    r0, #'a'
    cmp     r4, #12
    blo     4f
    movs    r0, #'p'
4:  bl      putChar
5:  pop     {r4, r5, r6, pc}

    .thumb_func
    .global clk_hm
clk_hm:                          @ r0 = hour, r1 = minute, Time format: "15:00" / "3:00pm" (as the stock alarm list)
    push    {lr}
    movs    r2, #0xff
    bl      mem_clock
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     1f
    movs    r0, #'m'
    bl      putChar
1:  pop     {pc}

    .thumb_func
mem_dt:                          @ r0 = &{month, day, hour, minute}: "23.12 09:41", date in the chosen order
    push    {r4, r5, lr}
    mov     r4, r0
    ldrb    r0, [r4, #1]
    ldrb    r5, [r4]
    ldr     r3, =DATE_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    mov     r1, r0               @ month first
    mov     r0, r5
    mov     r5, r1
1:  movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r5
    movs    r1, #1
    bl      pnum
    movs    r0, #' '
    bl      putChar
    ldrb    r0, [r4, #2]
    ldrb    r1, [r4, #3]
    movs    r2, #0xff
    bl      mem_clock
    pop     {r4, r5, pc}

    .thumb_func
mem_ucv:                         @ r0 = metres >= 0 -> r0 in the altitude unit
    push    {lr}
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r1, =3281            @ ft = m x 3.281
    muls    r0, r1
    ldr     r1, =500
    adds    r0, r0, r1
    ldr     r1, =1000
    bl      divmod
1:  movs    r2, #0
    ldr     r3, =10000
    cmp     r0, r3
    blo     2f
    movs    r2, #1
2:  ldr     r3, =U_WIDE
    strb    r2, [r3]
    pop     {pc}

    .thumb_func
pnum32:                          @ r0 = u32 below 65536000: PRINT_NUM takes 16 bits only
    push    {r4, lr}
    movs    r4, #1
    lsrs    r1, r0, #16
    beq     1f
    ldr     r1, =1000
    bl      divmod
    mov     r4, r1
    movs    r1, #1
    bl      pnum
    mov     r0, r4
    movs    r4, #3
1:  mov     r1, r4
    bl      pnum
    pop     {r4, pc}

    .thumb_func
mem_alt:                         @ r0 = metres (s32): print in the chosen altitude unit, without the unit
    push    {r4, lr}
    mov     r4, r0
    ldr     r0, =-32768
    cmp     r4, r0
    bne     1f
    ldr     r0, =memNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  cmp     r4, #0
    bge     2f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
2:  mov     r0, r4
    bl      mem_ucv
    bl      pnum32
    pop     {r4, pc}

    .thumb_func
mem_val:                         @ r0 = sample, r1 = log flags: "1234 m" / depth "3.2 m"
    push    {r4, lr}
    lsls    r1, r1, #28
    bmi     1f
    bl      mem_alt
    b       2f
1:  rsbs    r0, r0, #0
    bl      mem_ucv              @ 0.1 m -> 0.1 ft
    movs    r1, #10
    bl      divmod
    mov     r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
2:  movs    r0, #0
    bl      mem_unit
    pop     {r4, pc}

    .thumb_func
mem_pres:                        @ r0 = 0.1 hPa: print "1013.2" or "29.92" without the unit
    push    {r4, lr}
    mov     r4, r0
    ldr     r3, =PUNIT
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     1f
    mov     r0, r4
    movs    r1, #10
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
1:  ldr     r0, =2953            @ inHg x 100 = 0.1 hPa x 2953 / 10000
    muls    r0, r4
    ldr     r1, =5000
    adds    r0, r0, r1
    ldr     r1, =10000
    bl      divmod
    movs    r1, #100
    bl      divmod
    mov     r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
mem_unit:                        @ r0 = 0 altitude / 1 pressure: print " m" / " ft" / " hPa" / " inHg"
    push    {lr}
    cmp     r0, #0
    bne     1f
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    ldr     r0, =altMStr
    cmp     r1, #1
    bne     4f
    ldr     r0, =altFtStr
4:  ldr     r3, =U_WIDE
    ldrb    r1, [r3]
    adds    r0, r0, r1
    b       3f
1:  ldr     r3, =PUNIT
    ldrb    r1, [r3]
    ldr     r0, =bpHpa
    cmp     r1, #1
    bne     3f
    ldr     r0, =bpInHg
3:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

@ ================= Memory > Rec interval (1s, 5s, 10s, 30s, 60s + recording time left) =================

    .thumb_func
ri_enter:
    push    {lr}
    ldr     r3, =REC_IV
    ldrb    r0, [r3]
    ldr     r3, =REC_ED
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE      @ remaining time (does not blink)
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
ri_exit:
    push    {lr}
    movs    r0, #FIELD
    bl      blinkStop
    movs    r0, #1
    pop     {pc}

    .thumb_func
ri_up:
    push    {lr}
    ldr     r3, =REC_ED
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #4
    bls     1f
    movs    r0, #0
1:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE      @ remaining time (does not blink)
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
ri_dn:
    push    {lr}
    ldr     r3, =REC_ED
    ldrb    r0, [r3]
    subs    r0, r0, #1
    bpl     1f
    movs    r0, #4
1:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE      @ remaining time (does not blink)
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {pc}

    .thumb_func
ri_ok:
    push    {lr}
    ldr     r3, =REC_ED
    ldrb    r0, [r3]
    ldr     r3, =REC_IV
    strb    r0, [r3]
    ldr     r0, =riRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
    movs    r0, #1
    pop     {pc}

    .thumb_func
ri_mid_r:                        @ "1 s", "5 s", "10 s", "30 s", "60 s"
    push    {lr}
    ldr     r3, =REC_ED
    ldrb    r0, [r3]
    cmp     r0, #4
    bls     1f
    movs    r0, #2
1:  ldr     r2, =riSecTab
    ldrb    r0, [r2, r0]
    movs    r1, #1
    bl      pnum
    ldr     r0, =riSecStr
    bl      ae_puts
    pop     {pc}

    .thumb_func
ri_bot_r:                        @ how long a log keeps this interval (then it is thinned): "First 11 h", "First 68 min"
    push    {lr}
    ldr     r0, =riFirstStr
    bl      ae_puts
    ldr     r3, =REC_ED
    ldrb    r0, [r3]
    cmp     r0, #4
    bls     1f
    movs    r0, #2
1:  ldr     r2, =riSecTab
    ldrb    r0, [r2, r0]
    ldr     r1, =LOG_PTS_MAX
    muls    r0, r1
    movs    r1, #60
    bl      divmod               @ minutes
    cmp     r0, #120
    blo     2f
    movs    r1, #60
    bl      divmod
    movs    r1, #1
    bl      pnum
    ldr     r0, =riHStr
    b       3f
2:  movs    r1, #1
    bl      pnum
    ldr     r0, =riMStr
3:  bl      ae_puts
    pop     {pc}

@ ================= Memory > Alti-baro (automatic memory, 30-min steps): time / value / unit =================

    .thumb_func
ab7_enter:
    push    {lr}
    movs    r0, #0
    ldr     r3, =AB7_VIEW
    strh    r0, [r3]
    ldr     r3, =AB7_CNT
    ldrh    r0, [r3]
    cmp     r0, #2
    bhs     1f
    movs    r0, #0
1:  lsls    r0, r0, #16
    subs    r1, r0, #1
    sbcs    r0, r1
    ldr     r3, =KR+248
    strb    r0, [r3]             @ 1 = something to go through
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
ab7_up:                          @ step older (+1)
    push    {lr}
    ldr     r3, =AB7_CNT
    ldrh    r1, [r3]
    cmp     r1, #1
    bls     1f
    subs    r1, r1, #1
    ldr     r3, =AB7_VIEW
    ldrh    r0, [r3]
    cmp     r0, r1
    bhs     1f
    adds    r0, r0, #1
    strh    r0, [r3]
    movs    r0, #FIELD
    bl      notify
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
ab7_dn:                          @ step newer (-1)
    push    {lr}
    ldr     r3, =AB7_VIEW
    ldrh    r0, [r3]
    cmp     r0, #0
    beq     1f
    subs    r0, r0, #1
    strh    r0, [r3]
    movs    r0, #FIELD
    bl      notify
1:  movs    r0, #1
    pop     {pc}

    .thumb_func
ab7_entry:                       @ -> r0 = &AB7_BUF[selected] or 0 if empty
    ldr     r3, =AB7_CNT
    ldrh    r1, [r3]
    cmp     r1, #0
    beq     9f
    ldr     r3, =AB7_HEAD
    ldrh    r0, [r3]
    ldr     r3, =AB7_VIEW
    ldrh    r2, [r3]
    adds    r2, r2, #1           @ newest is head - 1
    subs    r0, r0, r2
    bpl     1f
    ldr     r2, =AB7_N
    adds    r0, r0, r2
1:  lsls    r0, r0, #3
    ldr     r2, =AB7_BUF
    adds    r0, r0, r2
    bx      lr
9:  movs    r0, #0
    bx      lr

    .thumb_func
ab7_mid_r:                       @ big middle: altitude or sea-level pressure
    push    {r4, lr}
    bl      ab7_entry
    cmp     r0, #0
    bne     1f
    ldr     r0, =altNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  mov     r4, r0
    ldrb    r1, [r4, #6]
    cmp     r1, #1
    beq     2f
    movs    r1, #4
    ldrsh   r0, [r4, r1]         @ altitude (m)
    bl      mem_alt
    pop     {r4, pc}
2:  ldrh    r0, [r4, #4]         @ sea-level pressure (0.1 hPa)
    bl      mem_pres
    pop     {r4, pc}

    .thumb_func
ab7_top_r:                       @ when
    push    {lr}
    bl      ab7_entry
    cmp     r0, #0
    beq     1f
    bl      mem_dt
    pop     {pc}
1:  ldr     r0, =memAbStr
    bl      ae_puts
    pop     {pc}

    .thumb_func
ab7_bot_r:                       @ unit
    push    {lr}
    bl      ab7_entry
    cmp     r0, #0
    bne     1f
    ldr     r0, =ab7NoStr
    bl      ae_puts
    pop     {pc}
1:  ldrb    r0, [r0, #6]
    cmp     r0, #1
    beq     2f
    movs    r0, #0
2:  bl      mem_unit
    pop     {pc}

    .align  2
    .ltorg

@ ================= Memory > Logbook: list -> View / Lock -> summaries -> details =================

    .thumb_func
lb_count:                        @ -> r0 = number of valid logs (0..10)
    ldr     r2, =LOG_HDRS
    movs    r0, #0
    movs    r1, #0
1:  lsls    r3, r1, #6
    ldrb    r3, [r2, r3]
    lsrs    r3, r3, #1
    bcc     2f
    adds    r0, r0, #1
2:  adds    r1, r1, #1
    cmp     r1, #LOG_MAX
    blo     1b
    bx      lr

    .thumb_func
lb_nth_hdr:                      @ r0 = nth log, newest first (0..cnt-1) -> r0 = hdr* (or 0), r1 = slot idx
    push    {r4, r5, r6, r7, lr}
    mov     r7, r0
    ldr     r2, =LOG_HDRS
    movs    r1, #0
1:  lsls    r3, r1, #6
    adds    r4, r2, r3           @ candidate
    ldrb    r3, [r4]
    lsls    r3, r3, #31
    beq     5f
    ldrh    r5, [r4, #30]
    movs    r6, #0               @ how many logs are newer
    movs    r3, #0
2:  lsls    r0, r3, #6
    adds    r0, r2, r0
    ldrb    r4, [r0]
    lsls    r4, r4, #31
    beq     3f
    ldrh    r4, [r0, #30]
    cmp     r4, r5
    bls     3f
    adds    r6, r6, #1
3:  adds    r3, r3, #1
    cmp     r3, #LOG_MAX
    blo     2b
    cmp     r6, r7
    beq     6f
5:  adds    r1, r1, #1
    cmp     r1, #LOG_MAX
    blo     1b
    movs    r0, #0
    pop     {r4, r5, r6, r7, pc}
6:  lsls    r0, r1, #6
    adds    r0, r2, r0
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
lb_free:                         @ -> r0 = logs that a new one may use (10 - locked)
    ldr     r2, =LOG_HDRS
    movs    r0, #LOG_MAX
    movs    r1, #LOG_MAX
1:  ldrb    r3, [r2]
    lsls    r3, r3, #30
    lsrs    r3, r3, #30
    cmp     r3, #3
    bne     2f
    subs    r0, r0, #1
2:  adds    r2, r2, #64
    subs    r1, r1, #1
    bne     1b
    bx      lr

    .thumb_func
lb_enter:                        @ back from a log keeps the place in the list
    push    {lr}
    bl      lb_count
    ldr     r3, =LB_CUR
    ldrb    r1, [r3]
    cmp     r1, r0
    blo     1f
    movs    r0, #0
    strb    r0, [r3]
1:  bl      lb_count             @ arrows only with something to choose
    subs    r1, r0, #1
    sbcs    r0, r1
    ldr     r3, =KR+244
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
lb_up:
    push    {lr}
    bl      lb_count
    cmp     r0, #0
    beq     9f
    mov     r1, r0
    ldr     r3, =LB_CUR
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    subs    r0, r1, #1
    b       2f
1:  subs    r0, r0, #1
2:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
lb_dn:
    push    {lr}
    bl      lb_count
    cmp     r0, #0
    beq     9f
    mov     r1, r0
    ldr     r3, =LB_CUR
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, r1
    blo     2f
    movs    r0, #0
2:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
lb_ok:
    push    {lr}
    bl      lb_count
    cmp     r0, #0
    beq     9f
    movs    r0, #0
    ldr     r3, =LB_ACT
    strb    r0, [r3]
    ldr     r0, =lbActView
    bl      openView
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
lb_hdr:                          @ -> r0 = header of the chosen log or 0, r1 = its slot
    push    {lr}
    ldr     r3, =LB_CUR
    ldrb    r0, [r3]
    bl      lb_nth_hdr
    pop     {pc}

    .thumb_func
lb_mid_r:                        @ "23.12 09:41" or "Empty"
    push    {lr}
    bl      lb_hdr
    cmp     r0, #0
    bne     1f
    ldr     r0, =emptyStr
    bl      ae_puts
    pop     {pc}
1:  adds    r0, r0, #LH_MON
    bl      mem_dt
    pop     {pc}

    .thumb_func
lb_bot_r:                        @ "1/3" or "1/3  Locked"
    push    {r4, lr}
    bl      lb_count
    cmp     r0, #0
    beq     1f
    mov     r4, r0
    ldr     r3, =LB_CUR
    ldrb    r0, [r3]
    adds    r0, r0, #1
    movs    r1, #1
    bl      pnum
    movs    r0, #'/'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    ldr     r0, =lbSpStr
    bl      ae_puts
    bl      lb_hdr
    cmp     r0, #0
    beq     1f
    ldrb    r0, [r0, #LH_FL]
    lsls    r0, r0, #30
    bpl     1f
    ldr     r0, =lbLkdStr
    bl      ae_puts
    pop     {r4, pc}
1:  pop     {r4, pc}

@ ---- View / Lock (Unlock) / Delete ----
    .thumb_func
lba_up:
    movs    r1, #2
    b       1f
    .thumb_func
lba_dn:
    movs    r1, #1
1:  push    {lr}
    ldr     r3, =LB_ACT
    ldrb    r0, [r3]
    adds    r0, r0, r1
    cmp     r0, #3
    blo     2f
    subs    r0, r0, #3
2:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
lba_why:                         @ -> r0 = 0 the chosen log can be deleted, else the text why not
    push    {lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    ldrb    r2, [r0, #LH_FL]
    ldr     r0, =lbLkdStr
    lsls    r2, r2, #30
    bmi     9f
    movs    r0, #0
    ldr     r3, =LR_ST
    ldrb    r2, [r3]
    cmp     r2, #1
    bne     9f
    ldr     r3, =LR_SLOT
    ldrb    r2, [r3]
    cmp     r1, r2
    bne     9f
    ldr     r0, =lbRecStr
9:  pop     {pc}

    .thumb_func
lba_ok:
    push    {r4, lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    ldr     r3, =LB_ACT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =LB_PAGE
    strh    r0, [r3]
    ldr     r0, =lbSumView       @ instead of this menu: the view stack holds 7 and an alarm popup needs a place
    bl      REPLACE_VIEW
    b       9f
1:  cmp     r0, #2
    bne     11f
    bl      lba_why
    cmp     r0, #0
    bne     9f
    movs    r0, #CF_LOG
    bl      cf_open
    b       9f
11: ldrb    r0, [r4, #LH_FL]
    lsls    r1, r0, #30
    bmi     2f                   @ unlocking always works
    bl      lb_free
    cmp     r0, #1
    bls     9f                   @ 9 are locked: one has to stay for a new log
2:  ldrb    r0, [r4, #LH_FL]
    movs    r1, #2
    eors    r0, r1
    strb    r0, [r4, #LH_FL]
    bl      lr_beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
lba_mid_r:
    push    {lr}
    ldr     r3, =LB_ACT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r0, =lbViewStr
    b       3f
1:  cmp     r0, #2
    bne     11f
    ldr     r0, =deleteStr
    b       3f
11: bl      lb_hdr
    cmp     r0, #0
    beq     2f
    ldrb    r1, [r0, #LH_FL]
    ldr     r0, =lbUnlkStr
    lsls    r1, r1, #30
    bmi     3f
2:  ldr     r0, =lbLockStr
3:  bl      ae_puts
    pop     {pc}

    .thumb_func
lba_bot_r:                       @ Lock with 9 locked logs: "Max 9"; Delete: "Locked", "Recording"
    push    {lr}
    ldr     r3, =LB_ACT
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    cmp     r0, #2
    bne     2f
    bl      lba_why
    cmp     r0, #0
    beq     1f
    bl      ae_puts
    pop     {pc}
2:
    bl      lb_hdr
    cmp     r0, #0
    beq     1f
    ldrb    r0, [r0, #LH_FL]
    lsls    r0, r0, #30
    bmi     1f
    bl      lb_free
    cmp     r0, #1
    bhi     1f
    ldr     r0, =lbMaxStr
    bl      ae_puts
    pop     {pc}
1:  pop     {pc}

    .align  2
    .ltorg

@ ---- graphs: 49 columns of the bar font in two rows (as the Baro mode graph) ----

    .thumb_func
lg_lvl:                          @ r4 = hdr, r0 = sample index -> r0 = level 1..14 (lowest..highest sample)
    push    {r5, lr}
    ldr     r3, =LOG_HDRS
    subs    r3, r4, r3           @ slot * 64
    lsls    r3, r3, #7           @ slot * 8192
    ldr     r2, =LOG_DATA
    adds    r2, r2, r3
    lsls    r0, r0, #1
    ldrsh   r0, [r2, r0]
    movs    r2, #LH_LO
    ldrsh   r3, [r4, r2]
    movs    r2, #LH_HI
    ldrsh   r1, [r4, r2]
    subs    r1, r1, r3           @ range
    beq     1f
    subs    r0, r0, r3
    movs    r2, #13
    muls    r0, r2
    lsrs    r2, r1, #1
    adds    r0, r0, r2
    bl      divmod
    adds    r0, r0, #1
    pop     {r5, pc}
1:  movs    r0, #7               @ flat
    pop     {r5, pc}

    .thumb_func
lg_put:                          @ r0 = level 0..14, r7 = 0 upper / 1 lower row: one column
    push    {lr}
    cmp     r7, #0
    beq     1f
    cmp     r0, #7
    ble     2f
    movs    r0, #7
    b       2f
1:  subs    r0, r0, #7
    bpl     2f
    movs    r0, #0
2:  adds    r0, r0, #'0'
    bl      putChar
    pop     {pc}

    .thumb_func
lg_sum_up_r:
    movs    r0, #0
    b       lg_sum
    .thumb_func
lg_sum_lo_r:
    movs    r0, #1
lg_sum:                          @ the whole log in 49 columns
    push    {r4, r5, r6, r7, lr}
    mov     r7, r0
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    ldrh    r6, [r4, #LH_N]
    cmp     r6, #0
    beq     9f
    subs    r6, r6, #1
    movs    r5, #0
1:  mov     r0, r5
    muls    r0, r6
    movs    r1, #48
    bl      divmod
    bl      lg_lvl
    bl      lg_put
    adds    r5, r5, #1
    cmp     r5, #49
    blo     1b
9:  pop     {r4, r5, r6, r7, pc}

    .thumb_func
lg_det_up_r:
    movs    r0, #0
    b       lg_det
    .thumb_func
lg_det_lo_r:
    movs    r0, #1
lg_det:                          @ one sample per column, the current one in the middle (its neighbours blank)
    push    {r4, r5, r6, r7, lr}
    mov     r7, r0
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    ldr     r3, =LB_POS
    ldrh    r6, [r3]
    subs    r6, #24
    movs    r5, #0
1:  movs    r0, #0
    cmp     r5, #23
    beq     2f
    cmp     r5, #25
    beq     2f
    adds    r1, r6, r5
    bmi     2f
    ldrh    r2, [r4, #LH_N]
    cmp     r1, r2
    bhs     2f
    mov     r0, r1
    bl      lg_lvl
2:  bl      lg_put
    adds    r5, r5, #1
    cmp     r5, #49
    blo     1b
9:  pop     {r4, r5, r6, r7, pc}

@ ---- summary pages: 0 graph; altitude logs 1 descent, 2 ascent, 3 steps; then the laps (altitude logs 2 pages each) ----

    .thumb_func
lbs_max:                         @ -> r0 = last page
    push    {lr}
    bl      lb_hdr
    mov     r1, r0
    movs    r0, #0
    cmp     r1, #0
    beq     9f
    ldrh    r0, [r1, #LH_LAPS]
    adds    r0, r0, #1           @ the part after the last mark is a lap too
    ldrb    r1, [r1, #LH_FL]
    lsls    r1, r1, #28
    bmi     9f
    lsls    r0, r0, #1
    adds    r0, r0, #3
9:  pop     {pc}

    .thumb_func
lbs_up:
    push    {lr}
    ldr     r3, =LB_PAGE
    ldrh    r0, [r3]
    cmp     r0, #0
    beq     9f
    subs    r0, r0, #1
    strh    r0, [r3]
    bne     1f
    ldr     r0, =lbSumView       @ back to the graph
    bl      REPLACE_VIEW
    b       9f
1:  movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
lbs_dn:
    push    {lr}
    bl      lbs_max
    ldr     r3, =LB_PAGE
    ldrh    r1, [r3]
    cmp     r1, r0
    bhs     9f
    adds    r1, r1, #1
    strh    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =lbPgView        @ from the graph to the text pages
    bl      REPLACE_VIEW
    b       9f
1:  movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
lbs_det:                         @ NEXT: details
    push    {lr}
    movs    r0, #0
    ldr     r3, =LB_POS
    strh    r0, [r3]
    movs    r0, #1
    ldr     r3, =LB_SPD
    strb    r0, [r3]
    ldr     r0, =lbDetView
    bl      REPLACE_VIEW
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbd_back:                        @ BACK in the details: the summary page it came from
    push    {lr}
    ldr     r3, =LB_PAGE
    ldrh    r1, [r3]
    ldr     r0, =lbSumView
    cmp     r1, #0
    beq     1f
    ldr     r0, =lbPgView
1:  bl      REPLACE_VIEW
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbs_top_r:                       @ graph page: when
    push    {lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    adds    r0, r0, #LH_MON
    bl      mem_dt
9:  pop     {pc}

    .thumb_func
lbs_bot_r:                       @ graph page: "Top 1234 m" / "Max 3.2 m"
    push    {r4, lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    ldrb    r1, [r4, #LH_FL]
    lsls    r1, r1, #28
    bmi     1f
    ldr     r0, =lbPeakStr
    bl      ae_puts
    movs    r1, #LH_HI
    b       2f
1:  ldr     r0, =lbMaxdStr
    bl      ae_puts
    movs    r1, #LH_LO
2:  ldrsh   r0, [r4, r1]
    ldrb    r1, [r4, #LH_FL]
    bl      mem_val
9:  pop     {r4, pc}

    .thumb_func
lbp_kind:                        @ -> r4 = hdr, r5 = slot, r0 = 0 descent, 1 ascent, 2 lap times, 3 lap heights, 5 steps, r1 = lap (0..)
    push    {lr}
    bl      lb_hdr
    mov     r4, r0
    mov     r5, r1
    movs    r1, #0
    cmp     r0, #0
    beq     8f
    ldr     r3, =LB_PAGE
    ldrh    r0, [r3]
    subs    r0, r0, #1
    ldrb    r2, [r4, #LH_FL]
    lsls    r2, r2, #28
    bmi     2f
    cmp     r0, #2
    blo     9f
    beq     7f
    subs    r0, r0, #3
    lsrs    r1, r0, #1
    movs    r2, #1
    ands    r0, r2
    adds    r0, r0, #2
    pop     {pc}
2:  mov     r1, r0               @ depth log: lap times only
    movs    r0, #2
    pop     {pc}
7:  movs    r0, #5
    pop     {pc}
8:  movs    r0, #4
9:  pop     {pc}

    .thumb_func
lap_get:                         @ r0 = hdr, r1 = slot, r2 = lap -> r0 = split s, r1 = lap time s, r2 = ascent, r3 = descent of the lap
    push    {r4, r5, r6, r7, lr}
    mov     r4, r0
    mov     r5, r1
    mov     r6, r2
    ldrh    r3, [r4, #LH_LAPS]
    cmp     r6, r3
    bhs     1f
    mov     r0, r5
    mov     r1, r6
    bl      lap_ptr
    ldr     r7, [r0]
    ldrh    r2, [r0, #4]
    ldrh    r3, [r0, #6]
    b       2f
1:  ldr     r7, [r4, #LH_DUR]    @ after the last mark: to the end of the log
    ldr     r2, [r4, #LH_ASC]
    ldr     r3, [r4, #LH_DSC]
2:  mov     r0, r7
    mov     r1, r7
    cmp     r6, #0
    beq     3f
    push    {r2, r3}
    mov     r0, r5
    subs    r1, r6, #1
    bl      lap_ptr
    pop     {r2, r3}
    ldr     r1, [r0]
    subs    r1, r7, r1
    ldrh    r4, [r0, #4]
    subs    r2, r2, r4
    ldrh    r4, [r0, #6]
    subs    r3, r3, r4
    mov     r0, r7
3:  pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
lbp_top_r:                       @ "Dsc 123 m" / "Asc 456 m" / "Lap 2"
    push    {r4, r5, r6, lr}
    bl      lbp_kind
    cmp     r0, #5
    beq     3f
    cmp     r0, #4
    bhs     9f
    cmp     r0, #2
    bhs     2f
    movs    r6, #LH_DSC
    cmp     r0, #0
    beq     1f
    movs    r6, #LH_ASC
    ldr     r0, =lbAscStr
    b       11f
1:  ldr     r0, =lbDscStr
11: bl      ae_puts
    ldr     r0, [r4, r6]
    bl      mem_alt
    movs    r0, #0
    bl      mem_unit
    b       9f
2:  mov     r6, r1
    ldr     r0, =lrLapStr
    bl      ae_puts
    adds    r0, r6, #1
    movs    r1, #1
    bl      pnum
    b       9f
3:  ldr     r0, =liStepsStr
    bl      ae_puts
9:  pop     {r4, r5, r6, pc}

    .thumb_func
lbp_time:                        @ -> r0 = seconds of this page, r1 = 1; or r0 = lap ascent, r1 = 0
    push    {r4, r5, lr}
    bl      lbp_kind
    cmp     r0, #4
    bhs     8f
    cmp     r0, #2
    bhs     2f
    movs    r1, #LH_DSCS
    cmp     r0, #0
    beq     1f
    movs    r1, #LH_ASCS
1:  ldr     r0, [r4, r1]
    movs    r1, #1
    pop     {r4, r5, pc}
2:  push    {r0}
    mov     r2, r1
    mov     r0, r4
    mov     r1, r5
    bl      lap_get
    pop     {r3}
    cmp     r3, #2
    bne     3f
    mov     r0, r1
    movs    r1, #1
    pop     {r4, r5, pc}
3:  mov     r0, r2
    movs    r1, #0
    pop     {r4, r5, pc}
8:  movs    r0, #0
    movs    r1, #0
    pop     {r4, r5, pc}

    .thumb_func
lbp_mid_r:                       @ duration "HH:MM" (its seconds beside it), lap heights: "+120"
    push    {r4, r5, lr}
    bl      lbp_kind
    cmp     r0, #5
    bne     3f
    ldr     r0, [r4, #LH_STEPS]
    ldr     r1, =99999           @ 5 big digits
    cmp     r0, r1
    bls     4f
    mov     r0, r1
4:  bl      pnum32
    pop     {r4, r5, pc}
3:  bl      lbp_time
    cmp     r1, #0
    beq     1f
    bl      mem_hm
    pop     {r4, r5, pc}
1:  mov     r4, r0
    bl      mem_ucv
    ldr     r1, =10000           @ 5 digits fill the box
    cmp     r0, r1
    bhs     2f
    movs    r0, #'+'
    bl      putChar
2:  mov     r0, r4
    bl      mem_alt
    pop     {r4, r5, pc}

    .thumb_func
lbp_sec_r:                       @ "SS"; lap heights: nothing
    push    {lr}
    bl      lbp_time
    cmp     r1, #0
    beq     1f
    bl      mem_ss
1:  pop     {pc}

    .thumb_func
lbp_bot_r:                       @ "Avg 12 m/min" / "Split 1:02'33" / "-35 m"
    push    {r4, r5, r6, lr}
    bl      lbp_kind
    cmp     r0, #5
    bne     5f
    bl      lg_dist
    b       9f
5:  cmp     r0, #4
    bhs     9f
    cmp     r0, #2
    bhs     3f
    movs    r2, #LH_DSC
    movs    r3, #LH_DSCS
    cmp     r0, #0
    beq     1f
    movs    r2, #LH_ASC
    movs    r3, #LH_ASCS
1:  ldr     r5, [r4, r2]
    ldr     r6, [r4, r3]
    movs    r0, #0
    cmp     r6, #0
    beq     2f
    mov     r0, r5
    bl      mem_ucv
    movs    r1, #60
    muls    r0, r1
    lsrs    r1, r6, #1
    adds    r0, r0, r1
    mov     r1, r6
    bl      divmod
2:  bl      pnum32
    movs    r0, #0
    ldr     r3, =U_WIDE
    strb    r0, [r3]
    bl      mem_unit
    ldr     r0, =lbPmStr
    bl      ae_puts
    b       9f
3:  mov     r6, r0
    mov     r2, r1
    mov     r0, r4
    mov     r1, r5
    bl      lap_get
    cmp     r6, #2
    bne     4f
    mov     r4, r0
    ldr     r0, =lbSplStr
    bl      ae_puts
    mov     r0, r4
    ldr     r1, =36000           @ from 10 hours on without seconds
    cmp     r0, r1
    blo     31f
    bl      mem_hm
    b       9f
31: movs    r1, #1
    bl      mem_hms
    b       9f
4:  mov     r4, r3
    movs    r0, #'-'
    bl      putChar
    mov     r0, r4
    bl      mem_alt
    movs    r0, #0
    bl      mem_unit
9:  pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

@ ---- details: the graph scrolls under its middle; UP / DOWN speed and direction, NEXT stops / goes on ----

    .thumb_func
lbd_enter:
    push    {lr}
    bl      lbd_run
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbd_exit:
    push    {lr}
    ldr     r0, =LB_NODE
    bl      TMR_STOP
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbd_run:                         @ (re)start the scrolling timer, nothing when stopped
    push    {lr}
    ldr     r0, =LB_NODE
    bl      TMR_STOP
    ldr     r3, =LB_SPD
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r1, =lbd_cb
    movs    r2, #LB_PER
    bl      lb_tmr
9:  pop     {pc}

    .thumb_func
lb_tmr:                          @ r1 = callback, r2 = period
    push    {lr}
    ldr     r0, =LB_NODE         @ timer node {name, u16 due, callback, next}
    str     r1, [r0, #8]
    ldr     r1, =nmLbDet
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    mov     r1, r2
    bl      TMR_START
    pop     {pc}

    .thumb_func
lbd_cb:                          @ soft timer: move, returns the next period, 0 stops
    push    {r4, r5, lr}
    ldr     r3, =LB_SPD
    movs    r1, #0
    ldrsb   r4, [r3, r1]
    cmp     r4, #0
    beq     9f
    mov     r5, r4
    bpl     1f
    rsbs    r5, r5, #0
1:  subs    r5, r5, #1
    bne     2f
    ldr     r3, =LB_PH           @ slowest: every 2nd tick
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    beq     8f
2:  ldr     r3, =lbdStep
    ldrb    r5, [r3, r5]
    cmp     r4, #0
    bge     3f
    rsbs    r5, r5, #0
3:  bl      lb_hdr
    cmp     r0, #0
    beq     9f
    ldrh    r1, [r0, #LH_N]
    subs    r1, r1, #1
    ldr     r3, =LB_POS
    ldrh    r0, [r3]
    adds    r0, r0, r5
    bpl     4f
    movs    r0, #0
    b       5f
4:  cmp     r0, r1
    ble     6f
    mov     r0, r1
5:  ldr     r2, =LB_SPD          @ at an end: stop
    movs    r1, #0
    strb    r1, [r2]
6:  strh    r0, [r3]
    movs    r0, #FIELD
    bl      notify
8:  movs    r0, #LB_PER
    pop     {r4, r5, pc}
9:  movs    r0, #0
    pop     {r4, r5, pc}

    .thumb_func
lbd_up:                          @ faster forward (slower backward)
    movs    r1, #1
    b       lbd_spd
    .thumb_func
lbd_dn:
    movs    r1, #1
    rsbs    r1, r1, #0
lbd_spd:
    push    {lr}
    ldr     r3, =LB_SPD
    movs    r2, #0
    ldrsb   r0, [r3, r2]
    adds    r0, r0, r1
    bne     1f
    mov     r0, r1               @ over zero: the other direction at once
1:  mov     r2, r0
    adds    r2, #4
    cmp     r2, #8
    bhi     2f
    strb    r0, [r3]
2:  bl      lbd_run
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbd_stop:                        @ NEXT: stop; when stopped go on forward
    push    {lr}
    ldr     r3, =LB_SPD
    ldrb    r0, [r3]
    movs    r1, #0
    cmp     r0, #0
    bne     1f
    movs    r1, #1
1:  strb    r1, [r3]
    bl      lbd_run
    movs    r0, #1
    pop     {pc}

    .thumb_func
lbd_top_r:                       @ time of day of the sample in the middle
    push    {r4, r5, r6, r7, lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    ldr     r3, =LOG_ANCH
    lsls    r1, r1, #7
    adds    r5, r3, r1
    bl      lr_iv
    mov     r7, r0
    ldr     r3, =LB_POS
    ldrh    r6, [r3]
    muls    r6, r7               @ duration at the sample
    ldr     r0, [r4, #LH_ABS]
    adds    r0, r0, r6
    ldrb    r2, [r4, #LH_ANCH]
1:  cmp     r2, #0
    beq     3f
    ldr     r1, [r5]             @ restarted before this sample: count from the restart
    cmp     r1, r6
    bhs     3f
    subs    r0, r6, r1
    ldr     r1, [r5, #4]
    adds    r0, r0, r1
    adds    r5, #8
    subs    r2, r2, #1
    b       1b
3:  ldr     r1, =86400
    bl      divmod
    mov     r0, r1
    movs    r1, #60
    bl      divmod
    mov     r5, r1               @ s
    movs    r1, #60
    bl      divmod               @ h, min
    movs    r2, #0xff
    cmp     r7, #60
    beq     4f
    mov     r2, r5
4:  bl      mem_clock
9:  pop     {r4, r5, r6, r7, pc}

    .thumb_func
lbd_bot_r:                       @ altitude / depth of the sample in the middle
    push    {r4, lr}
    bl      lb_hdr
    cmp     r0, #0
    beq     9f
    mov     r4, r0
    lsls    r1, r1, #13
    ldr     r2, =LOG_DATA
    adds    r2, r2, r1
    ldr     r3, =LB_POS
    ldrh    r0, [r3]
    lsls    r0, r0, #1
    ldrsh   r0, [r2, r0]
    ldrb    r1, [r4, #LH_FL]
    bl      mem_val
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ================= About > EEPROM, RAM =================

    .thumb_func
    .global abm_ee, abm_ram, abm_batt
abm_batt:                        @ UP on EEPROM
    ldr     r0, =abtView
    b       1f
    .thumb_func
abm_ee:                          @ DOWN on Battery, UP on RAM
    ldr     r0, =abeView
    b       1f
    .thumb_func
abm_ram:                         @ DOWN on EEPROM
    ldr     r0, =abrView
1:  push    {lr}
    bl      REPLACE_VIEW
    movs    r0, #1
    pop     {pc}

    .thumb_func
abe_enter:
    push    {lr}
    movs    r0, #0
    ldr     r3, =EU_PG
    strh    r0, [r3]
    ldr     r3, =EU_USED
    strh    r0, [r3]
    ldr     r1, =abe_cb
    movs    r2, #1
    bl      lb_tmr
    movs    r0, #1
    pop     {pc}

    .thumb_func
abe_cb:                          @ soft timer, main context: 8 pages (about 25 ms) at a time, so the keys stay quick
    push    {r4, r5, r6, r7, lr}
    sub     sp, #128
    ldr     r4, =EU_PG
    movs    r5, #8
1:  ldrh    r6, [r4]
    lsls    r0, r6, #7
    mov     r1, sp
    movs    r2, #128
    bl      EE_READ
    cmp     r0, #1
    bne     3f                   @ not read: not counted
    mov     r2, sp
    movs    r3, #32
2:  ldmia   r2!, {r0}
    adds    r0, r0, #1
    bne     21f                  @ something else than an erased word
    subs    r3, r3, #1
    bne     2b
    b       3f
21: ldr     r3, =EU_USED
    ldrh    r0, [r3]
    adds    r0, r0, #1
    strh    r0, [r3]
3:  adds    r6, r6, #1
    strh    r6, [r4]
    ldr     r0, =EU_PAGES
    cmp     r6, r0
    bhs     4f
    subs    r5, r5, #1
    bne     1b
    movs    r0, #FIELD
    bl      notify               @ progress
    movs    r0, #1
    b       9f
4:  ldr     r3, =EU_USED
    ldrh    r0, [r3]
    adds    r0, r0, #1
    ldr     r3, =EU_RES
    strh    r0, [r3]
    movs    r0, #FIELD
    bl      notify
    movs    r0, #0               @ done
9:  add     sp, #128
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
abe_kb:                          @ -> r0 = KB used, r1 = KB in all; r0 = -1 while counting
    push    {lr}
    movs    r1, #64
    ldr     r3, =EU_RES
    ldrh    r0, [r3]
    cmp     r0, #0
    beq     1f
    adds    r0, r0, #6           @ (pages + 7) / 8
    lsrs    r0, r0, #3
    pop     {pc}
1:  subs    r0, r0, #1
    pop     {pc}

    .thumb_func
abr_kb:                          @ -> r0 = KB used, r1 = KB in all: the system and its stack + memory and logs
    push    {r4, lr}
    ldr     r4, =0x6000 + LOG_MAX * (64 + LAP_MAX * 8 + ANCH_MAX * 8)
    ldr     r3, =AB7_CNT
    ldrh    r0, [r3]
    lsls    r0, r0, #3
    adds    r4, r4, r0
    ldr     r2, =LOG_HDRS
    movs    r1, #LOG_MAX
1:  ldrb    r0, [r2]
    lsls    r0, r0, #31
    beq     2f
    ldrh    r0, [r2, #LH_N]
    lsls    r0, r0, #1
    adds    r4, r4, r0
2:  adds    r2, r2, #64
    subs    r1, r1, #1
    bne     1b
    ldr     r0, =1023
    adds    r0, r0, r4
    lsrs    r0, r0, #10
    movs    r1, #128
    pop     {r4, pc}

    .thumb_func
ab_pct:                          @ r0 = used, r1 = all: "12%"
    push    {lr}
    adds    r2, r0, #1
    bne     1f
    ldr     r0, =memNoStr
    bl      ae_puts
    b       2f
1:  movs    r2, #100
    muls    r0, r2
    lsrs    r2, r1, #1
    adds    r0, r0, r2
    bl      divmod
    movs    r1, #1
    bl      pnum
2:  movs    r0, #'%'
    bl      putChar
    pop     {pc}

    .thumb_func
ab_of:                           @ r0 = used, r1 = all: "8/64 KB"
    push    {r4, lr}
    mov     r4, r1
    adds    r2, r0, #1
    bne     1f
    ldr     r0, =abRdStr         @ first count since the start: "Reading 40%"
    bl      ae_puts
    ldr     r3, =EU_PG
    ldrh    r0, [r3]
    movs    r1, #100
    muls    r0, r1
    lsrs    r0, r0, #9
    movs    r1, #1
    bl      pnum
    movs    r0, #'%'
    bl      putChar
    pop     {r4, pc}
1:  movs    r1, #1
    bl      pnum
    movs    r0, #'/'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    ldr     r0, =abKbStr
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
abe_pct_r:
    push    {lr}
    bl      abe_kb
    bl      ab_pct
    pop     {pc}
    .thumb_func
abe_of_r:
    push    {lr}
    bl      abe_kb
    bl      ab_of
    pop     {pc}
    .thumb_func
abr_pct_r:
    push    {lr}
    bl      abr_kb
    bl      ab_pct
    pop     {pc}
    .thumb_func
abr_of_r:
    push    {lr}
    bl      abr_kb
    bl      ab_of
    pop     {pc}

    .align  2
    .ltorg

abeView:    .word nmAbeView, abeCh, 8          @ no return to the watch face: reading the EEPROM takes longer
abeCh:
    .word HND_PANEL, 0, abeLabel
    .word HND_PANEL, 0, abePct
    .word HND_PANEL, 0, abeOf
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_D
    .word HND_KEYS,  0, abeKeysRef
    .word HND_PANEL, 0, PNL_FRAME
abeKeysRef: .word abeKeys, 6
abeKeys:
    .word abe_enter,  0x01
    .word lbd_exit,   0x04
    .word ANA_K_BACK, 0x59
    .word ANA_K_TOP,  0x5c
    .word abm_batt,   0x41
    .word abm_ram,    0x49
    TXTP abeLabel, FIELD, STY_TPL_TOP, T_FN, abe_lab_r
    TXTP abePct, FIELD, nxStyMid, T_FN, abe_pct_r
    TXTP abeOf, FIELD, STY_TPL_BOTTOM, T_FN, abe_of_r
abrView:    .word nmAbrView, abrCh, 7
abrCh:
    .word HND_PANEL, 0, abrLabel
    .word HND_PANEL, 0, abrPct
    .word HND_PANEL, 0, abrOf
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_KEYS,  0, abrKeysRef
    .word HND_PANEL, 0, PNL_FRAME
abrKeysRef: .word abrKeys, 3
abrKeys:
    .word ANA_K_BACK, 0x59
    .word ANA_K_TOP,  0x5c
    .word abm_ee,     0x41
    TXTP abrLabel, FIELD, STY_TPL_TOP, T_FN, abr_lab_r
    TXTP abrPct, FIELD, nxStyMid, T_FN, abr_pct_r
    TXTP abrOf, FIELD, STY_TPL_BOTTOM, T_FN, abr_of_r

    .thumb_func
abe_lab_r:
    ldr     r0, =abEeStr
    b       1f
    .thumb_func
abr_lab_r:
    ldr     r0, =abRamStr
1:  push    {lr}
    bl      ae_puts
    pop     {pc}
    .align  2
    .ltorg

@ ---- row lists of the mode screens: stock rows + ours ----
    .global altiRows, baroRows, diveRows
altiRows:
    .incbin "gen/alti_rows.bin"
    .word lrRowV, lrDifV, lrAscV, lrDscV, lrStpV
baroRows:
    .word bpLowView                       @ sea-level pressure instead of the stock mini graph (the big graph is above)
    .incbin "gen/baro_rows.bin", 4
    .word lrRowV, lrDifV, lrAscV, lrDscV, lrStpV
diveRows:
    .incbin "gen/dive_rows.bin"
    .word lrRowV, dvTimeV, dvMaxV

lrRowV:     .word nmLrRow, lrRowCh, 3
lrRowCh:
    .word HND_PANEL, 0, lrRowP
    .word HND_PANEL, 0, lrIcon              @ UP does something here (as in the stock Alt. Dif row)
    .word HND_KEYS,  0, lrKeysRef
lrDifV:     .word nmLrDif, lrDifCh, 4
lrDifCh:
    .word HND_PANEL, 0, lrDifP
    .word HND_PANEL, 0, lrDifIc
    .word HND_PANEL, 0, lrIcon              @ UP does something here (as in the stock Alt. Dif row)
    .word HND_KEYS,  0, lrKeysRef
lrAscV:     .word nmLrAsc, lrAscCh, 3
lrAscCh:
    .word HND_PANEL, 0, lrAscP
    .word HND_PANEL, 0, lrIcon              @ UP does something here (as in the stock Alt. Dif row)
    .word HND_KEYS,  0, lrKeysRef
lrDscV:     .word nmLrDsc, lrDscCh, 3
lrDscCh:
    .word HND_PANEL, 0, lrDscP
    .word HND_PANEL, 0, lrIcon              @ UP does something here (as in the stock Alt. Dif row)
    .word HND_KEYS,  0, lrKeysRef
logFView:   .word nmLogF, logFCh, 3                       @ watch-face bottom row
logFCh:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, lrRowP
    .word HND_PANEL, 0, logArr
logArr:     .word 3, nmLrIcon, logArrL, 3, LOG_ARRI, LR_ST        @ arrow at BACK while paused, as in the stopwatch row
logArrL:    .word 0, 0, 0, 1, PNL_ARROW_L, 2
nmLogF:     .asciz "appLogLowerView"
    .align  2
lrIcon:     .word 3, nmLrIcon, lrIconL, 3, LR_ICI, LR_ST     @ next to UP: start, while recording pause
lrIconL:    .word lrPlay, 0, lrPause, 1, lrPlay, 2
    .align  2
    TXTP lrPlay,  FLD_MINUTE, lrStyPlay,  T_FN, lr_play_r    @ on the minute as the time: its redraw wipes the band
    TXTP lrPause, FLD_MINUTE, lrStyPause, T_FN, lr_pause_r
lrStyPlay:  .byte 4, 0, 0xe8, 0, 44, 0, 5, 7, 0, 0x02, 0, 0       @ as the start / pause icons of the stock countdown
lrStyPause: .byte 4, 0, 0xe8, 0, 44, 0, 5, 7, 0x0b, 0x02, 0, 0
    TXTP lrRowP, FIELD, STY_TPL_BOTTOM, T_FN, lr_row_r
    TXTP lrDifP, FIELD, lrStyVal, T_FN, lr_dif_r
    TXTP lrDifIc, FIELD, lrStyIc, T_FN, lr_dico_r
    TXTP lrAscP, FIELD, STY_TPL_BOTTOM, T_FN, lr_asc_r
    TXTP lrDscP, FIELD, STY_TPL_BOTTOM, T_FN, lr_dsc_r
lbStyBig:   .byte 4, 0, 0xe8, 0, 0, 0, 38, 14, 1, 0x22, 0, 0      @ 5 big digits
lbStySec:   .byte 4, 0, 0xe8, 0, 39, 7, 12, 7, 0, 0x21, 0, 0
lrStyVal:   .byte 4, 0, 0xe8, 0, 0, 0, 43, 7, 0, 0x40, 0, 0
lrStyIc:    .byte 4, 0, 0xe8, 0, 44, 1, 5, 5, 8, 0x40, 0, 0
lrKeysRef:  .word lrKeys, 8
lrKeys:
    .word lr_enter,      0x01
    .word lr_hold_end,   0x04
    .word lr_up_press,   0x40
    .word lr_start_stop, 0x41
    .word lr_reset,      0x44
    .word lr_dn_press,   0x48
    .word lr_hold_end,   0x49
    .word lr_lap,        0x4c

@ ---- Memory submenu (Core 1 order, Core 2 capitalization) ----
    .word memItems, memCount, memTitle
    .global memMenuView
memMenuView: .word nmMemMenu, memCh, 0x1e05
memCh:
    .word HND_MENU, 0, memMenuView-12
    .incbin "gen/menu_children.bin"
memItems:
    .word HND_OPEN, STR_MEMAB,  ab7View
    .word HND_OPEN, STR_LOGBK,  lbListView
    .word HND_OPEN, STR_RECIV,  riView
memCount:   .word 3, MEM_CUR
memTitle:   .word HND_OPEN, STR_MEM, 0

@ ---- Rec interval view ----
riView:     .word nmRiView, riCh, 0x1e07
riCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, riPanel
    .word HND_KEYS,  0, riKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
riKeysRef:  .word riKeys, 9
riKeys:
    .word ri_enter, 0x01
    .word ri_exit,  0x04
    .word ri_ok,    0x51
    .word ri_up,    0x40
    .word ri_up,    0x45
    .word ri_dn,    0x48
    .word ri_dn,    0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
riPanel:    .word 2, nmRiView, riList, 3
riList:     .word riTitle, riMid, riBot
riTitle:    .word 4, nmRiView, STR_RECIV, STY_LABEL_TOP
    TXTP riMid, FIELD, nxStyMid, T_FN, ri_mid_r
    TXTP riBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, ri_bot_r
riRec:      .word 1, REC_IV, riDefault, EE_RECIV
riDefault:  .byte 2              @ default 10 s
riSecTab:   .byte 1, 5, 10, 30, 60
    .align  2

ab7View:    .word nmAb7View, ab7Ch, 0x1e06
ab7Ch:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, ab7Panel
    .word HND_KEYS,  0, ab7KeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, ab7ArU
    .word HND_PANEL, 0, ab7ArD
ab7ArU:     .word 3, nmAb7View, ab7ArUL, 1, KR+249, KR+248
ab7ArUL:    .word PNL_ARROW_U, 1
ab7ArD:     .word 3, nmAb7View, ab7ArDL, 1, KR+250, KR+248
ab7ArDL:    .word PNL_ARROW_D, 1
ab7KeysRef: .word ab7Keys, 7
ab7Keys:
    .word ab7_enter, 0x01
    .word ab7_dn,    0x40            @ UP = newer, as in the Logbook
    .word ab7_dn,    0x45
    .word ab7_up,    0x48
    .word ab7_up,    0x4d
    .word cal_back,  0x59
    .word cal_top,   0x5c
ab7Panel:   .word 2, nmAb7View, ab7List, 3
ab7List:    .word ab7Title, ab7Mid, ab7Bot
    TXTP ab7Title, FIELD, STY_TPL_TOP, T_FN, ab7_top_r
    TXTP ab7Mid, FIELD, STY_TPL_BIG_MID, T_FN, ab7_mid_r
    TXTP ab7Bot, FIELD, STY_TPL_BOTTOM, T_FN, ab7_bot_r

@ ---- Logbook views ----
lbListView: .word nmLbView, lbCh, 0x1e07
lbCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lbPanel
    .word HND_KEYS,  0, lbKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, lbArU
    .word HND_PANEL, 0, lbArR
    .word HND_PANEL, 0, lbArD
lbArU:     .word 3, nmLbView, lbArUL, 1, KR+245, KR+244
lbArUL:    .word PNL_ARROW_U, 1
lbArR:     .word 3, nmLbView, lbArRL, 1, KR+246, KR+244
lbArRL:    .word PNL_ARROW_R, 1
lbArD:     .word 3, nmLbView, lbArDL, 1, KR+247, KR+244
lbArDL:    .word PNL_ARROW_D, 1
lbKeysRef:  .word lbKeys, 8
lbKeys:
    .word lb_enter, 0x01
    .word lb_ok,    0x51
    .word lb_up,    0x40
    .word lb_up,    0x45
    .word lb_dn,    0x48
    .word lb_dn,    0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
lbPanel:    .word 2, nmLbView, lbList, 3
lbList:     .word lbTitle, lbMid, lbBot
lbTitle:    .word 4, nmLbView, STR_LOGBK, STY_LABEL_TOP
    TXTP lbMid, FIELD, nxStyMid, T_FN, lb_mid_r
    TXTP lbBot, FIELD, STY_TPL_BOTTOM, T_FN, lb_bot_r

lbActView:  .word nmLbAct, lbaCh, 0x1e07
lbaCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lbaPanel
    .word HND_KEYS,  0, lbaKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
lbaKeysRef: .word lbaKeys, 7
lbaKeys:
    .word lba_ok,   0x51
    .word lba_up,   0x40
    .word lba_up,   0x45
    .word lba_dn,   0x48
    .word lba_dn,   0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
lbaPanel:   .word 2, nmLbAct, lbaList, 3
lbaList:    .word lbTitle, lbaMid, lbaBot
    TXTP lbaMid, FIELD, nxStyMid, T_FN, lba_mid_r

    TXTP lbaBot, FIELD, STY_TPL_BOTTOM, T_FN, lba_bot_r

lbSumView:  .word nmLbSum, lbsCh, 0x1e06
lbsCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lbsPanel
    .word HND_KEYS,  0, lbsKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
lbPgView:   .word nmLbPg, lbpCh, 0x1e07
lbpCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lbpPanel
    .word HND_KEYS,  0, lbsKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
lbsKeysRef: .word lbsKeys, 7
lbsKeys:
    .word lbs_up,   0x40
    .word lbs_up,   0x45
    .word lbs_dn,   0x48
    .word lbs_dn,   0x4d
    .word lbs_det,  0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
lbsPanel:   .word 2, nmLbSum, lbsList, 4
lbsList:    .word lbsTop, lbsGU, lbsGL, lbsBot
    TXTP lbsTop, FIELD, STY_TPL_TOP, T_FN, lbs_top_r
    TXTP lbsGU, FIELD, bgStyUp, T_FN, lg_sum_up_r
    TXTP lbsGL, FIELD, bgStyLo, T_FN, lg_sum_lo_r
    TXTP lbsBot, FIELD, STY_TPL_BOTTOM, T_FN, lbs_bot_r
lbpPanel:   .word 2, nmLbPg, lbpList, 4
lbpList:    .word lbpTop, lbpMid, lbpSec, lbpBot
    TXTP lbpTop, FIELD, STY_TPL_TOP, T_FN, lbp_top_r
    TXTP lbpMid, FIELD, lbStyBig, T_FN, lbp_mid_r
    TXTP lbpSec, FIELD, lbStySec, T_FN, lbp_sec_r
    TXTP lbpBot, FIELD, STY_TPL_BOTTOM, T_FN, lbp_bot_r

lbDetView:  .word nmLbDet, lbdCh, 7                 @ no automatic return: a long log scrolls for minutes
lbdCh:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, lbdPanel
    .word HND_KEYS,  0, lbdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
lbdKeysRef: .word lbdKeys, 7
lbdKeys:
    .word lbd_enter, 0x01
    .word lbd_exit,  0x04
    .word lbd_up,    0x40
    .word lbd_dn,    0x48
    .word lbd_stop,  0x51
    .word lbd_back,  0x59
    .word cal_top,   0x5c
lbdPanel:   .word 2, nmLbDet, lbdList, 4
lbdList:    .word lbdTop, lbdGU, lbdGL, lbdBot
    TXTP lbdTop, FIELD, STY_TPL_TOP, T_FN, lbd_top_r
    TXTP lbdGU, FIELD, bgStyUp, T_FN, lg_det_up_r
    TXTP lbdGL, FIELD, bgStyLo, T_FN, lg_det_lo_r
    TXTP lbdBot, FIELD, STY_TPL_BOTTOM, T_FN, lbd_bot_r
lbdStep:    .byte 1, 1, 4, 16

    .global memStr, memAbStr, logbkStr, logRecStr, recIvStr
memStr:     .asciz "Memory"
memAbStr:   .asciz "Alti-baro"
ab7NoStr:   .asciz "No data"
logbkStr:   .asciz "Logbook"
logRecStr:  .asciz "Log"
recIvStr:   .asciz "Rec interval"
riSecStr:   .asciz " s"
riFirstStr: .asciz "First "
lrLogStr:   .asciz "Log "
lrFullStr:  .asciz "Max 64 laps"
lrLapStr:   .asciz "Lap "
lbSpStr:    .asciz "  "
lbLkdStr:   .asciz "Locked"
lbMaxStr:   .asciz "Max 9"
lbViewStr:  .asciz "View"
lbLockStr:  .asciz "Lock"
lbUnlkStr:  .asciz "Unlock"
lbRecStr:   .asciz "Recording"
lbAscStr:   .asciz "Asc "
lbDscStr:   .asciz "Dsc "
lbPmStr:    .asciz "/min"
lbSplStr:   .asciz "Split "
lbPeakStr:  .asciz "Top "
lbMaxdStr:  .asciz "Max "
abEeStr:    .asciz "EEPROM"
abRamStr:   .asciz "RAM"
abRdStr:    .asciz "Reading "
abKbStr:    .asciz " KB"
nmMemMenu:  .asciz "appMemoryMenuView"
nmRiView:   .asciz "appRecIntervalView"
nmAb7View:  .asciz "appAltiBaroMemoryView"
nmLbView:   .asciz "appLogbookListView"
nmLbAct:    .asciz "appLogbookActionView"
nmLbSum:    .asciz "appLogbookSummaryView"
nmLbPg:     .asciz "appLogbookSummaryPageView"
nmLbDet:    .asciz "appLogbookDetailView"
nmLrDif:    .asciz "appLogDiffLowerView"
nmLrAsc:    .asciz "appLogAscentLowerView"
nmLrDsc:    .asciz "appLogDescentLowerView"
nmAbeView:  .asciz "appAboutEepromView"
nmAbrView:  .asciz "appAboutRamView"
    .align  2
