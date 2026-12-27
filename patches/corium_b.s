@ ================= Corium 1.2.2 additions (included from corium.s) =================
@ Battery indicator (critical state, Only low, drain blink switch), Alti-baro >
@ Indicator, bottom-row temperature and barometer graph, About > Battery,
@ Apps > Storm dist., Compass > Mag. field, Alti-baro > Save ref.

    .equ CRIT_MV,    2500             @ battery mV at or below which the low segment goes too (stock low from 2700, shutdown warning below 2400)
    .equ TEMP_IDX,   ZU_IDX+1         @ bottom-row index of the temperature view
    .equ ALM_IDX,    TEMP_IDX+2       @ bottom-row index of the next alarm view (hidden while no alarm is on)
    .equ PRS_IDX,    TEMP_IDX+3       @ bottom-row index of the sea-level pressure view
    .equ ALT_IDX,    TEMP_IDX+4       @ bottom-row index of the live altitude view
    .equ LOG_IDX,    TEMP_IDX+5       @ bottom-row index of the log view (hidden without an open log)
    .equ LROW_N,     TEMP_IDX+10      @ bottom-row views (stock + battery, date, Zulu, temperature, graph, alarm, pressure, altitude, log, Var. line, date, Days until, name day)
    .equ REF_NONE,   0x8000           @ empty Save ref slot
    .equ REF_MIN,    -500             @ altitude range of the stock reference editor
    .equ REF_MAX,    9000
    .equ SD_PER,     1                @ storm timer period in soft-timer units
    .equ SD_TMS16,   1600             @ milliseconds per storm timer tick x16 (soft timer unit = 100 ms, measured)

@ ---- generic formatter arg type T_FN: the arg word is the renderer ----

    .thumb_func
    .global fn_render
fn_render:
    ldr     r1, [r0, #4]
    bx      r1

    .thumb_func
pnum:                            @ r0 = unsigned value, r1 = min digits
    ldr     r2, =0xffffff        @ PRINT_NUM prints dashes above this maximum
    ldr     r3, =printNum+1
    bx      r3

    .thumb_func
pdec:                            @ r0 = value in 1/10^r1 units, r1 = decimals (1 or 2): "I.F"
    push    {r4, r5, lr}
    mov     r5, r1
    movs    r1, #10
    cmp     r5, #1
    beq     1f
    movs    r1, #100
1:  bl      divmod
    mov     r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    mov     r1, r5
    bl      pnum
    pop     {r4, r5, pc}

@ ---- Turn off? view: "Alarm N" on top ----

    .thumb_func
    .global al_title
al_title:                        @ T_FN: the alarm that rings ("Alarm N" / "Nap Alarm")
    push    {r4, lr}
    ldr     r3, =AL_FIRE
    ldrb    r0, [r3]
    cmp     r0, #NAP_FIRE
    beq     8f
    cmp     r0, #NAP_FIRE+1
    beq     7f
    cmp     r0, #3
    bhs     9f
    ldr     r0, =alarmSp
    bl      ae_puts
    ldr     r3, =AL_FIRE
    ldrb    r0, [r3]
    adds    r0, r0, #'1'
    bl      putChar
9:  pop     {r4, pc}
7:  ldr     r0, =srAlStr
    b       1f
8:  ldr     r0, =napStr
1:  bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- Tools > Alarm > Nap Alarm: rings once, 15..180 min after it is started ----

    .equ NAP_FIRE, 4                 @ AL_FIRE values: 0..2 alarms, 3 = Zulu editor slot, 4 Nap alarm, 5 Sunrise al. (corium_k.c)
    .equ NAP_N,    8

nap_redraw:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
    pop     {r4, pc}

    .thumb_func
    .global nap_enter
nap_enter:
    push    {r4, lr}
    ldr     r3, =NAP_ON
    ldrb    r0, [r3]
    movs    r1, #0
    cmp     r0, #1
    bne     1f
    movs    r1, #1
1:  ldr     r3, =NAP_TON
    strb    r1, [r3]
    ldr     r3, =NAP_IDX
    ldrb    r0, [r3]
    ldr     r3, =NAP_TIDX
    strb    r0, [r3]
    ldr     r3, =NAP_STEP
    movs    r0, #0
    strb    r0, [r3]
    bl      nap_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
nap_exit:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      blinkStop
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
nap_up:
    movs    r2, #1
    b       nap_adj
    .thumb_func
nap_down:
    movs    r2, #NAP_N-1
    .thumb_func
nap_adj:                         @ r2 = +1 / +7 (= -1 mod 8)
    push    {r4, lr}
    ldr     r3, =NAP_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =NAP_TON
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    b       2f
1:  ldr     r3, =NAP_TIDX
    ldrb    r0, [r3]
    adds    r0, r0, r2
    movs    r1, #NAP_N-1
    ands    r0, r1
    strb    r0, [r3]
2:  bl      nap_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
nap_next:
    push    {r4, r5, r6, lr}
    ldr     r3, =NAP_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     5f
    ldr     r1, =NAP_TON
    ldrb    r1, [r1]
    cmp     r1, #0
    beq     4f
    movs    r0, #1               @ On -> pick the duration
    strb    r0, [r3]
    bl      nap_redraw
    b       9f
4:  ldr     r3, =NAP_ON          @ Off: cancel an armed nap (a ringing one ends with its alert)
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     8f
    movs    r0, #0
    strb    r0, [r3]
    b       8f
5:  ldr     r3, =NAP_TIDX        @ start: count the duration down
    ldrb    r0, [r3]
    ldr     r3, =NAP_IDX
    strb    r0, [r3]
    lsls    r0, r0, #1
    ldr     r3, =napTab
    ldrh    r0, [r3, r0]
    movs    r1, #60
    muls    r0, r1
    ldr     r3, =NAP_REM
    strh    r0, [r3]
    ldr     r2, =TIME
    ldrb    r0, [r2, #6]
    strb    r0, [r3, #NAP_S-NAP_REM]
    ldr     r3, =NAP_ON
    movs    r0, #1
    strb    r0, [r3]
    ldr     r0, =napRec
    bl      persSave
8:  bl      al_sync
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, r5, r6, pc}

    .thumb_func
nap_back:
    push    {r4, lr}
    ldr     r3, =NAP_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  movs    r0, #0
    strb    r0, [r3]
    bl      nap_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
nap_mid_r:                       @ T_FN: "On" / "Off" or "30 min"
    push    {r4, lr}
    ldr     r3, =NAP_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    ldr     r0, =offStr
    ldr     r3, =NAP_TON
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    ldr     r0, =onStr
1:  bl      ae_puts
    pop     {r4, pc}
2:  ldr     r3, =NAP_TIDX
    ldrb    r0, [r3]
    lsls    r0, r0, #1
    ldr     r3, =napTab
    ldrh    r0, [r3, r0]
    movs    r1, #1
    movs    r2, #0xff
    bl      printNum
    ldr     r0, =napMinStr
    bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- Tones > Hourly beep, Time-date > Snooze rep., Alti-baro > Temp offset / Alt. alarm ----

    .thumb_func
    .global hb_tick
hb_tick:                         @ 1 s: one beep at every full hour inside the chosen hours
    push    {r4, lr}
    ldr     r3, =TIME
    ldrb    r1, [r3, #5]         @ minute
    ldrb    r4, [r3, #4]         @ hour
    ldr     r2, =HB_LAST
    cmp     r1, #0
    beq     1f
    movs    r0, #0xff            @ re-arm for the next full hour
    strb    r0, [r2]
    pop     {r4, pc}
1:  ldrb    r0, [r2]
    cmp     r0, r4
    beq     9f                   @ this hour done
    strb    r4, [r2]
    ldr     r3, =HB
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     5f                   @ Always
    cmp     r0, #2
    bne     9f                   @ Off
    ldrb    r0, [r3, #1]         @ Custom: first hour
    ldrb    r1, [r3, #2]         @ last hour
    cmp     r0, r1
    bhi     4f
    cmp     r4, r0               @ S <= E: S <= h <= E
    blo     9f
    cmp     r4, r1
    bhi     9f
    b       5f
4:  cmp     r4, r0               @ S > E (over midnight): h >= S or h <= E
    bhs     5f
    cmp     r4, r1
    bhi     9f
5:
    ldr     r3, =SNZ_IDLE        @ not over a ringing / snoozing alarm
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r0, =hbPat
    movs    r1, #2               @ kind 2: plays even with button tones off
    movs    r2, #1
    bl      beep
9:  pop     {r4, pc}

    .thumb_func
    .global snzc_arm
snzc_arm:                        @ replaces 'movs r0,#12; ldr r1,=SNZ_REP' at ring start: r0 = re-rings, r1 = &SNZ_REP
    ldr     r1, =SNZC
    ldrb    r0, [r1]
    cmp     r0, #11
    bls     1f
    movs    r0, #11
1:  adds    r0, r0, #1
    ldr     r1, =SNZ_REP
    bx      lr

    .thumb_func
    .global temp_off
temp_off:                        @ replaces 'ldrh r0,[r0]; ldr r1,=TEMP_VAL' in the temperature sample: + offset (0.1 C)
    movs    r1, #0
    ldrsh   r0, [r0, r1]
    ldr     r1, =TC_RAW          @ TCXO RTC: raw sample (crystal temperature), fresh
    strh    r0, [r1]
    movs    r2, #0
    ldr     r1, =TC_AGE
    strb    r2, [r1]
    ldr     r1, =TOFF
    ldrb    r1, [r1]
    cmp     r1, #20
    bhi     1f
    subs    r1, r1, #10
    movs    r2, #10
    muls    r1, r2
    adds    r0, r0, r1
1:  ldr     r1, =TEMP_VAL
    bx      lr

    .thumb_func
aa_save:
    push    {r4, lr}
    ldr     r0, =aaRec
    bl      persSave
    pop     {r4, pc}

    .thumb_func
aa_side:                         @ r0 = target -> r0 = 1 if the current altitude is at / above it
    push    {r4, lr}
    sxth    r4, r0
    bl      alt_iso              @ every second: leaves no trace in the Altimeter / Barometer switching
    sxth    r0, r0
    cmp     r0, r4
    blt     1f
    movs    r0, #1
    pop     {r4, pc}
1:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
    .global aa_tick
aa_tick:                         @ 1 s: ring once when the altitude crosses the target
    push    {r4, lr}
    ldr     r4, =AA_ON
    ldrb    r0, [r4]
    cmp     r0, #1
    bne     9f
    ldr     r3, =AA_ALT
    movs    r0, #0
    ldrsh   r0, [r3, r0]
    bl      aa_side
    ldrb    r1, [r4, #1]         @ AA_SIDE
    cmp     r0, r1
    beq     9f
    cmp     r1, #2               @ first look after a restart: no ring, the reference starts anew
    bne     1f
    strb    r0, [r4, #1]
    b       9f
1:  ldr     r3, =ALERT_RUN       @ another alert sounds or is just being stopped: wait, the crossing stays for the next second
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    movs    r0, #0               @ crossed: off (rings once)
    strb    r0, [r4]
    bl      aa_save
    ldr     r0, =aaAlView        @ "Alt. alarm / 1234 / Turn off?" (first, so the light gets the App light time)
    bl      openView
    bl      al_light             @ Time-date > Alarm light On: light stays on like a ringing alarm (stock LIGHT_ON)
    ldr     r0, =aaPat
    movs    r1, #2
    movs    r2, #30
    bl      beep
9:  pop     {r4, pc}

    .thumb_func
aa_al_ok:                        @ alert screen: any key / timeout -> close (aa_al_exit stops the sound)
    push    {r4, lr}
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
snd_stop:                        @ the stock stop only mutes: its 100 ms tick plays the melody on unless it is cleared too
    push    {lr}
    bl      SND_STOP
    bl      SND_RESET
    pop     {pc}

    .thumb_func
aa_al_exit:                      @ closed: stop the sound, a lit backlight times out normally
    push    {r4, lr}
    bl      snd_stop
    ldr     r3, =ALLT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      st_light
1:
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
aa_tgt_r:                        @ T_FN: target altitude (big digits)
    push    {r4, lr}
    ldr     r3, =AA_ALT
    ldrh    r0, [r3]
    bl      aa_alt_print
    pop     {r4, pc}

    .thumb_func
aa_al_title_r:                   @ T_FN: "Alt. alarm"
    push    {r4, lr}
    ldr     r0, =aaStr
    bl      ae_puts
    pop     {r4, pc}

@ ---- Tones > Hourly beep editor: Off / Always / Custom (start hour, end hour) ----

    .thumb_func
hb_redraw:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
    pop     {r4, pc}

    .thumb_func
    .global hb_enter
hb_enter:
    push    {r4, lr}
    ldr     r3, =HB
    ldr     r2, =HB_TM
    ldrb    r0, [r3]
    strb    r0, [r2]
    ldrb    r0, [r3, #1]
    strb    r0, [r2, #1]
    ldrb    r0, [r3, #2]
    strb    r0, [r2, #2]
    ldr     r3, =HB_STEP
    movs    r0, #0
    strb    r0, [r3]
    bl      hb_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
hb_up:
    movs    r2, #1
    b       hb_adj
    .thumb_func
hb_down:
    movs    r2, #0
    .thumb_func
hb_adj:                          @ r2 = 1 up / 0 down
    push    {r4, lr}
    ldr     r3, =HB_STEP
    ldrb    r1, [r3]
    ldr     r3, =HB_TM
    adds    r3, r3, r1           @ &HB_TM / &HB_TS / &HB_TE
    movs    r4, #3               @ modulus: 3 modes or 24 hours
    cmp     r1, #0
    beq     1f
    movs    r4, #24
1:  ldrb    r0, [r3]
    cmp     r2, #0
    beq     2f
    adds    r0, r0, #1
    cmp     r0, r4
    blo     3f
    movs    r0, #0
    b       3f
2:  cmp     r0, #0
    bne     4f
    mov     r0, r4
4:  subs    r0, r0, #1
3:  strb    r0, [r3]
    bl      hb_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
hb_next:
    push    {r4, lr}
    ldr     r4, =HB_STEP
    ldrb    r0, [r4]
    cmp     r0, #0
    bne     1f
    ldr     r3, =HB_TM
    ldrb    r1, [r3]
    cmp     r1, #2
    bne     5f                   @ Off / Always: save
1:  cmp     r0, #2
    beq     5f
    adds    r0, r0, #1           @ Custom -> start -> end
    strb    r0, [r4]
    bl      hb_redraw
    b       9f
5:  ldr     r3, =HB_TM
    ldr     r2, =HB
    ldrb    r0, [r3]
    strb    r0, [r2]
    ldrb    r0, [r3, #1]
    strb    r0, [r2, #1]
    ldrb    r0, [r3, #2]
    strb    r0, [r2, #2]
    ldr     r0, =hbRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
hb_back:
    push    {r4, lr}
    ldr     r3, =HB_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  subs    r0, r0, #1
    strb    r0, [r3]
    bl      hb_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
hb_title_r:                      @ T_FN: "Hourly beep" / "Start time" / "End time"
    push    {r4, lr}
    ldr     r3, =HB_STEP
    ldrb    r0, [r3]
    lsls    r0, r0, #2
    ldr     r3, =hbTitles
    ldr     r0, [r3, r0]
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
hb_hour:                         @ r0 = hour -> "07:00" / "7:00am"
    push    {r4, lr}
    movs    r1, #0
    bl      clk_hm
    pop     {r4, pc}

    .thumb_func
hb_h1:                           @ r0 = hour -> "7" / "7am"
    push    {r4, lr}
    mov     r4, r0
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     2f
    bl      h12
    movs    r1, #1
    bl      pnum
    mov     r0, r4
    bl      ampm
    pop     {r4, pc}
2:  movs    r1, #1
    bl      pnum
    pop     {r4, pc}

    .thumb_func
h12:                             @ r0 = 0..23 -> 12, 1..11
    cmp     r0, #12
    blo     1f
    subs    r0, #12
1:  cmp     r0, #0
    bne     2f
    movs    r0, #12
2:  bx      lr

    .thumb_func
ampm:                            @ r0 = 0..23: "am" / "pm"
    push    {lr}
    cmp     r0, #12
    ldr     r0, =amStr
    blo     1f
    ldr     r0, =pmStr
1:  bl      ae_puts
    pop     {pc}

    .align  2
    .ltorg

    .thumb_func
hb_mid_r:                        @ T_FN: mode word, or the hour being set
    push    {r4, lr}
    ldr     r3, =HB_STEP
    ldrb    r1, [r3]
    ldr     r3, =HB_TM
    ldrb    r0, [r3, r1]
    cmp     r1, #0
    beq     1f
    bl      hb_hour
    pop     {r4, pc}
1:  cmp     r0, #2
    bls     2f
    movs    r0, #0
2:  lsls    r0, r0, #2
    ldr     r3, =hbModes
    ldr     r0, [r3, r0]
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
hb_bot_r:                        @ T_FN: "7-22 h" / "7am-10pm" for Custom on the first screen
    push    {r4, lr}
    ldr     r3, =HB_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r4, =HB_TM
    ldrb    r0, [r4]
    cmp     r0, #2
    bne     9f
    ldrb    r0, [r4, #1]
    bl      hb_h1
    movs    r0, #'-'
    bl      putChar
    ldrb    r0, [r4, #2]
    bl      hb_h1
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     9f
    ldr     r0, =hbHStr
    bl      ae_puts
9:  pop     {r4, pc}

    .thumb_func
aa_redraw:
    push    {r4, lr}
    ldr     r0, =aaSel
    movs    r1, #1
    bl      panelSet
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
    pop     {r4, pc}

    .thumb_func
    .global aa_enter
aa_enter:
    push    {r4, lr}
    ldr     r3, =AA_ON
    ldrb    r0, [r3]
    ldr     r1, =AA_TON
    strb    r0, [r1]
    ldr     r3, =AA_ALT
    ldrh    r0, [r3]
    ldr     r1, =REF_NONE        @ never set: start at the current altitude
    cmp     r0, r1
    bne     1f
    bl      ALT_GET
1:  bl      ref_clamp
    ldr     r3, =AA_EDIT
    strh    r0, [r3]
    ldr     r3, =AA_STEP
    movs    r0, #0
    strb    r0, [r3]
    bl      aa_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
aa_ud:                           @ r0 = step in m (step 1), toggles On/Off in step 0 (r1 = 1: single press)
    push    {r4, lr}
    ldr     r3, =AA_STEP
    ldrb    r2, [r3]
    cmp     r2, #0
    bne     2f
    cmp     r1, #0               @ auto-repeat / hold: ignore on the On/Off screen
    beq     9f
    ldr     r3, =AA_TON
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    b       8f
2:  bl      hold_mul
    ldr     r4, =AA_EDIT
    movs    r1, #0
    ldrsh   r1, [r4, r1]
    adds    r0, r0, r1
    bl      ref_clamp
    strh    r0, [r4]
    bl      blinkHold
8:  movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
aa_up1:
    movs    r0, #1
    movs    r1, #1
    b       aa_ud
    .thumb_func
aa_uph:                          @ held
    movs    r0, #1
    movs    r1, #0
    b       aa_ud
    .thumb_func
aa_dn1:
    movs    r0, #1
    rsbs    r0, r0, #0
    movs    r1, #1
    b       aa_ud
    .thumb_func
aa_dnh:
    movs    r0, #1
    rsbs    r0, r0, #0
    movs    r1, #0
    b       aa_ud

    .thumb_func
aa_next:
    push    {r4, lr}
    ldr     r3, =AA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     5f
    ldr     r1, =AA_TON
    ldrb    r1, [r1]
    cmp     r1, #0
    beq     4f
    movs    r0, #1               @ On -> altitude
    strb    r0, [r3]
    bl      aa_redraw
    b       9f
4:  ldr     r3, =AA_ON           @ Off
    strb    r1, [r3]
    b       8f
5:  ldr     r3, =AA_EDIT         @ arm: target + side of the current altitude
    ldrh    r0, [r3]
    ldr     r4, =AA_ON
    strh    r0, [r4, #2]         @ AA_ALT
    bl      aa_side
    strb    r0, [r4, #1]         @ AA_SIDE
    movs    r0, #1
    strb    r0, [r4]
8:  bl      aa_save
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
aa_back:
    push    {r4, lr}
    ldr     r3, =AA_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  movs    r0, #0
    strb    r0, [r3]
    bl      aa_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
aa_onoff_r:                      @ T_FN: "On" / "Off"
    push    {r4, lr}
    ldr     r0, =offStr
    ldr     r3, =AA_TON
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    ldr     r0, =onStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
aa_alt_print:                    @ r0 = s16 metres, signed: printed in the chosen altitude unit
    push    {lr}
    sxth    r0, r0
    bl      mem_alt
    pop     {pc}

    .thumb_func
alt_u_r:                         @ T_FN: "m" / "ft"
    push    {lr}
    ldr     r0, =mStr
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     1f
    ldr     r0, =altFtStr+1
1:  bl      ae_puts
    pop     {pc}

    .thumb_func
aa_info_r:                       @ T_FN: "at 1234 m" while armed
    push    {r4, lr}
    ldr     r3, =AA_ON
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     9f
    ldr     r3, =AA_TON
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r0, =napAtStr
    bl      ae_puts
    ldr     r3, =AA_ALT
    ldrh    r0, [r3]
    bl      aa_alt_print
    movs    r0, #0
    bl      mem_unit
9:  pop     {r4, pc}

    .thumb_func
aa_val_r:                        @ T_FN: edited altitude
    push    {r4, lr}
    ldr     r3, =AA_EDIT
    ldrh    r0, [r3]
    bl      aa_alt_print
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- key lock: the Turn off? view takes keys like the stock Snooze? view ----

    .thumb_func
    .global lock_view_cmp
lock_view_cmp:                   @ replaces 'ldr r1,=appClockSnoozeView; cmp r0,r1' in the key-lock filter, r0 = top view; flags = result
    ldr     r1, =offView
    cmp     r0, r1
    beq     1f
    ldr     r1, =aaAlView
    cmp     r0, r1
    beq     1f
    ldr     r1, =cdRpView        @ Countdown repeat question
    cmp     r0, r1
    beq     1f
    ldr     r1, =stmAlView
    cmp     r0, r1
    beq     1f
    ldr     r1, =baView          @ Replace battery soon
    cmp     r0, r1
    beq     1f
    ldr     r1, =VIEW_SNOOZE
1:  cmp     r0, r1
    bx      lr

    .align  2
    .ltorg

@ ---- watch-face bottom row: own order (Zulu right after Dual time), BACK cycles backwards ----

    .thumb_func
lrow_vis:                        @ r0 = index -> 1 if shown (the stock next-visible from index-1 lands on it)
    push    {r4, lr}
    mov     r4, r0
    subs    r0, r0, #1
    bpl     1f
    movs    r0, #LROW_N-1
1:  bl      LROW_NEXT
    subs    r0, r0, r4
    rsbs    r1, r0, #0
    adcs    r0, r1               @ r0 = (r0 == 0)
    pop     {r4, pc}

    .thumb_func
lrow_step:                       @ r0 = current index, r1 = +1 / -1 -> next shown index in lrowOrd order
    push    {r4, r5, r6, r7, lr}
    mov     r4, r0
    mov     r6, r1
    ldr     r7, =lrowOrd
    movs    r5, #0               @ position of the current index (0 if not listed)
1:  ldrb    r0, [r7, r5]
    cmp     r0, r4
    beq     2f
    adds    r5, r5, #1
    cmp     r5, #LROW_N
    blo     1b
    movs    r5, #0
2:  movs    r0, #LROW_N
    push    {r0}
3:  adds    r5, r5, r6
    bpl     4f
    movs    r5, #LROW_N-1
4:  cmp     r5, #LROW_N
    blo     5f
    movs    r5, #0
5:  ldrb    r0, [r7, r5]
    cmp     r0, r4
    beq     8f
    bl      lrow_vis
    cmp     r0, #0
    bne     7f
    ldr     r0, [sp]
    subs    r0, r0, #1
    str     r0, [sp]
    bne     3b
8:  mov     r0, r4               @ nothing else shown
    b       9f
7:  ldrb    r0, [r7, r5]
9:  add     sp, #4
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
    .global lrow_next
lrow_next:                       @ replaces bl LROW_NEXT in the DOWN handlers
    movs    r1, #1
    b       lrow_step

    .thumb_func
    .global lrow_back
lrow_back:                       @ short BACK on the watch face: previous bottom-row view
    push    {r4, r5, r6, lr}
    ldr     r3, =LROW_OBJ        @ stock BACK clears a finished timer / resets a stopped stopwatch shown there: leave it alone
    ldr     r2, =LROW_IDX
    ldrb    r4, [r2]
    cmp     r4, #LOG_IDX         @ paused log: close it, its row goes away
    bne     3f
    ldr     r2, =LR_ST
    ldrb    r2, [r2]
    cmp     r2, #2
    bne     2f
    bl      lr_reset
    ldr     r3, =LROW_OBJ
    ldrb    r5, [r3, #6]         @ the row shown before
    mov     r0, r5
    bl      lrow_vis
    cmp     r0, #0
    bne     4f
    mov     r0, r5
    movs    r1, #1
    bl      lrow_step
    mov     r5, r0
    b       4f
3:  ldrb    r1, [r3, #4]
    cmp     r4, r1
    bne     1f
    ldrb    r1, [r3, #26]
    cmp     r1, #1
    beq     9f
1:  ldrb    r1, [r3, #5]
    cmp     r4, r1
    bne     2f
    ldrb    r1, [r3, #27]
    cmp     r1, #1
    beq     9f
2:  ldr     r3, =LROW_EN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    mov     r0, r4
    movs    r1, #0
    subs    r1, r1, #1
    bl      lrow_step
    mov     r5, r0               @ target
4:  cmp     r5, r4
    beq     9f
    mov     r0, r5
    movs    r1, #0
    subs    r1, r1, #1
    bl      lrow_step
    mov     r6, r0               @ the one before it: the stock DOWN pre-handler from there prepares the target
    ldr     r2, =LROW_IDX
    strb    r6, [r2]
    bl      LROW_PRE
    ldr     r2, =LROW_IDX
    strb    r4, [r2]
    ldr     r0, =LOWER_PNL       @ switch as the stock DOWN handler does: leave, set, enter
    movs    r1, #4
    bl      modeFwd
    ldr     r2, =LROW_IDX
    strb    r5, [r2]
    ldr     r0, =LOWER_PNL
    movs    r1, #1
    bl      modeFwd
    bl      LROW_POST            @ the icon at UP follows the new row, as after DOWN
9:  pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

@ ---- battery icon: Only low, critical state (no segments) ----

    .thumb_func
batt_pct:                        @ r0 = battery % from the SVD level
    ldr     r0, =BATTMV
    ldrh    r0, [r0]
    ldr     r1, =battTab
1:  ldrh    r2, [r1]
    cmp     r0, r2
    bhs     2f
    adds    r1, r1, #4
    b       1b
2:  ldrh    r0, [r1, #2]
    bx      lr

    .thumb_func
batt_vis:                        @ r0 = 1 if the battery icon is shown (Always, or Only low while low)
    ldr     r3, =BIND
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    ldr     r3, =BATT_LOW
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
1:  movs    r0, #1
9:  bx      lr

    .thumb_func
batt_crit:                       @ r0 = 1 at the critical level: low and at most CRIT_MV
    ldr     r3, =BATT_LOW
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    ldr     r3, =BATTMV
    ldrh    r1, [r3]
    movs    r0, #0
    ldr     r2, =CRIT_MV
    cmp     r1, r2
    bhi     9f
    movs    r0, #1
9:  bx      lr

    .thumb_func
    .global batt_get_board
batt_get_board:                  @ field FLD_BATT getter (stock: always 1): battery outline
    b       batt_vis

    .thumb_func
    .global batt_get_seg
batt_get_seg:                    @ field FLD_BATT_V getter, r0 = &BATT_LOW: level segments while not low
    push    {r4, lr}
    ldrb    r4, [r0]
    bl      batt_vis
    cmp     r4, #0
    beq     9f
    movs    r0, #0
9:  pop     {r4, pc}

    .thumb_func
    .global batt_get_low
batt_get_low:                    @ field FLD_CRIT getter: the last segment, gone at the critical level
    push    {r4, lr}
    bl      batt_vis
    mov     r4, r0
    bl      batt_crit
    cmp     r0, #0
    beq     1f
    movs    r4, #0
1:  mov     r0, r4
    pop     {r4, pc}

    .thumb_func
batt_crit_upd:                   @ redraw the last segment when the critical state changes
    push    {r4, lr}
    bl      batt_crit
    ldr     r3, =CRIT_LAST
    ldrb    r1, [r3]
    cmp     r0, r1
    beq     9f
    strb    r0, [r3]
    movs    r0, #FLD_CRIT
    bl      notify
9:  pop     {r4, pc}

    .thumb_func
    .global batt_status_draw
batt_status_draw:                @ menu status icons draw the battery panels: mode 2 (blinking) like the stock bell
    push    {r4, lr}
    mov     r4, r0
    movs    r0, #FLD_BATT
    bl      BLINK_IS
    movs    r1, #1
    cmp     r0, #0
    beq     1f
    movs    r1, #2
1:  mov     r0, r4
    bl      panelSet
    pop     {r4, pc}

    .thumb_func
    .global opts_changed
opts_changed:                    @ after a generic option was saved: apply indicator / battery options
    push    {r4, lr}
    bl      ind_sync
    movs    r0, #FLD_BATT
    bl      notify
    movs    r0, #FLD_BATT_V
    bl      notify
    movs    r0, #FLD_CRIT
    bl      notify
    bl      icons_tick
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- Alti-baro > Indicator: 0 Inline, 1 Off (stock), 2 Trend ----
@ WF_V: watch-face frame select (profile underline 0..2, 3 = plain stock frame)
@ MF_V: mode-screen frame selects (0 Tools underline, 1 the mode's own underline)
@ TR_V: watch-face trend select (stock entries: 0/1 trend shown, 2 none)

    .thumb_func
    .global ind_sync
ind_sync:
    push    {r4, r5, r6, lr}
    ldr     r3, =IND
    ldrb    r4, [r3]
    ldr     r3, =AB_STATE
    ldrb    r5, [r3]
    movs    r6, #0
    mov     r0, r5
    movs    r1, #2
    cmp     r4, #0               @ Inline: profile underline on the face, mode + Tools underline in modes; Off / Trend: stock frames
    beq     1f
    movs    r0, #3
    movs    r1, #1
1:  ldr     r3, =MF_V
    strb    r1, [r3]
    ldr     r3, =WF_V
    ldrb    r2, [r3]
    cmp     r2, r0
    beq     2f
    strb    r0, [r3]
    movs    r6, #1
2:  mov     r0, r5
    cmp     r4, #3               @ Hidden: no trend indicator at all
    beq     5f
    cmp     r4, #2
    bne     3f
    cmp     r5, #1
    beq     3f
5:  movs    r0, #2
3:  ldr     r3, =TR_V
    ldrb    r2, [r3]
    cmp     r2, r0
    beq     4f
    strb    r0, [r3]
    movs    r6, #1
4:  cmp     r6, #0
    beq     9f
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r3, =modeIndex
    ldrb    r4, [r3]
    cmp     r4, #1               @ ALTI mode shows the trend too
    beq     5f
    cmp     r4, #0
    bne     9f
    ldr     r0, =abSel           @ watch face shown: redraw the underline and the trend
    movs    r1, #1
    bl      panelSet
5:  ldr     r0, =trSel
    movs    r1, #1
    bl      panelSet
9:  pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

@ ---- bottom row: temperature (measured once a minute while shown) ----

    .thumb_func
temp_tick:                       @ 1 s (main context)
    push    {r4, lr}
    ldr     r4, =TMP_CNT
    bl      temp_want            @ its own row, Var. line or Top line
    cmp     r0, #0
    beq     8f
    ldrb    r0, [r4]
    cmp     r0, #0
    beq     1f
    subs    r0, r0, #1
    strb    r0, [r4]
    pop     {r4, pc}
1:  movs    r0, #59
    strb    r0, [r4]
    ldr     r3, =TEMP_ST         @ 0 idle, 1 measuring, 2 cached
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     9f
    movs    r0, #0
    strb    r0, [r3]
    bl      TEMP_MEAS            @ new sample, its callback redraws the temperature panels
    pop     {r4, pc}
8:  movs    r0, #0               @ not shown: measure as soon as it is
    strb    r0, [r4]
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ---- About > Battery ----

    .thumb_func
    .global abt_open
abt_open:                        @ DOWN on the last About screen
    push    {r4, lr}
    ldr     r0, =abtView
    bl      REPLACE_VIEW
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global abt_up
abt_up:
    push    {r4, lr}
    ldr     r0, =VIEW_ANATEL
    bl      REPLACE_VIEW
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
abt_pct_r:                       @ T_FN: "87%"
    push    {r4, lr}
    bl      batt_pct
    movs    r1, #1
    bl      pnum
    movs    r0, #'%'
    bl      putChar
    pop     {r4, pc}

    .thumb_func
abt_mv_r:                        @ T_FN: "2900 mV"
    push    {r4, lr}
    ldr     r3, =BATTMV
    ldrh    r0, [r3]
    movs    r1, #1
    bl      pnum
    ldr     r0, =mvStr
    bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- Apps > Storm dist.: NEXT starts timing (flash), NEXT again shows the distance (thunder) ----

    .thumb_func
sd_tmr_cb:                       @ soft timer: returns the next period, 0 stops
    ldr     r3, =SD_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     1f
    movs    r0, #0
    bx      lr
1:  push    {r4, lr}
    ldr     r3, =SD_T
    ldrh    r0, [r3]
    adds    r0, r0, #1
    lsrs    r1, r0, #16
    bne     2f
    strh    r0, [r3]
2:  movs    r0, #FIELD
    bl      notify
    movs    r0, #SD_PER
    pop     {r4, pc}

    .thumb_func
sd_stop:
    push    {r4, lr}
    ldr     r3, =SD_ST
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     9f
    movs    r0, #2
    strb    r0, [r3]
    ldr     r0, =TNODE
    bl      TMR_STOP
9:  pop     {r4, pc}

    .thumb_func
    .global sd_enter
sd_enter:                        @ 0x05 opened (0x01 comes also after an alarm screen on top: the measurement goes on)
    push    {r4, lr}
    ldr     r3, =SD_ST
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =SD_T
    strh    r0, [r3]
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
sd_show:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global sd_exit
sd_exit:                         @ 0x06 closed for good (0x04 comes also when an alarm covers it)
    push    {r4, lr}
    bl      sd_stop
    ldr     r3, =SD_ST
    movs    r0, #0
    strb    r0, [r3]
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global sd_next
sd_next:
    push    {r4, lr}
    ldr     r4, =SD_ST
    ldrb    r0, [r4]
    cmp     r0, #1
    bne     1f
    bl      sd_stop              @ thunder: stop, show the distance
    b       2f
1:  ldr     r3, =SD_T            @ flash: start timing
    movs    r0, #0
    strh    r0, [r3]
    movs    r0, #1
    strb    r0, [r4]
    ldr     r0, =TNODE           @ timer node {name, u16 due, callback, next}
    ldr     r1, =nmSdTimer
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    ldr     r1, =sd_tmr_cb
    str     r1, [r0, #8]
    movs    r1, #SD_PER
    bl      TMR_START
2:  movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
sd_ms:                           @ r0 = elapsed ms
    ldr     r3, =SD_T
    ldrh    r0, [r3]
    ldr     r1, =SD_TMS16
    muls    r0, r1
    lsrs    r0, r0, #4
    bx      lr

    .thumb_func
sd_val_r:                        @ T_FN: seconds "3.4" while timing, then km / mi "1.17"
    push    {r4, lr}
    bl      sd_ms
    ldr     r3, =SD_ST
    ldrb    r1, [r3]
    cmp     r1, #2
    beq     2f
    movs    r1, #100
    bl      divmod
    movs    r1, #1
    bl      pdec
    pop     {r4, pc}
2:  ldr     r1, =343             @ speed of sound, m/s: ms * 343 = mm
    muls    r0, r1
    ldr     r1, =10000           @ -> 10 m units
    ldr     r3, =ALT_UNIT
    ldrb    r3, [r3]
    cmp     r3, #1
    bne     3f
    ldr     r1, =16093           @ -> 0.01 mi
3:  bl      divmod
    movs    r1, #2
    bl      pdec
    pop     {r4, pc}

    .thumb_func
sd_unit_r:                       @ T_FN: "sec" / "km" / "mi"
    push    {r4, lr}
    ldr     r0, =secStr
    ldr     r3, =SD_ST
    ldrb    r1, [r3]
    cmp     r1, #2
    bne     1f
    bl      px_unit
    pop     {r4, pc}
1:  bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- Compass > Mag. field: |B| from the magnetometer (0.1 uT), compass sensor kept running ----

    .thumb_func
mf_wake:                         @ (re)start the compass sensor; it sleeps again after the Compass > Sleep time
    push    {r4, lr}
    ldr     r3, =CS_CTR
    movs    r0, #0
    str     r0, [r3]
    ldr     r3, =CS_RUN
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =CS_STATE        @ asleep (3) -> awake (2), else CS_START keeps it asleep for good
    ldrb    r0, [r3]
    cmp     r0, #3
    bne     2f
    movs    r0, #2
    strb    r0, [r3]
2:  bl      CS_START
    ldr     r3, =MF_OWN
    movs    r0, #1
    strb    r0, [r3]
1:  movs    r0, #FIELD
    bl      notify
    pop     {r4, pc}

    .thumb_func
    .global mf_enter
mf_enter:
    push    {r4, lr}
    ldr     r3, =MF_OWN
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =MF_ON
    movs    r0, #1
    strb    r0, [r3]
    bl      mf_wake
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
mf_resume:                       @ UP / DOWN: wake the sensor after it went to sleep
    push    {r4, lr}
    bl      mf_wake
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global mf_exit
mf_exit:                         @ leaving Mag. field always stops the sensor (the enter key 0x01 can come twice, so MF_OWN is not reliable)
    push    {r4, lr}
    ldr     r3, =MF_ON
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =MF_OWN
    strb    r0, [r3]
    ldr     r3, =CS_RUN
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      CS_STOP
1:  ldr     r3, =CS_STATE        @ slept here: leave the compass idle, not asleep
    ldrb    r0, [r3]
    cmp     r0, #3
    bne     9f
    movs    r0, #2
    strb    r0, [r3]
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
mf_unit_r:                       @ T_FN: "uT" / "UP: wake" while the sensor sleeps
    push    {r4, lr}
    ldr     r0, =utStr
    ldr     r3, =CS_RUN
    ldrb    r1, [r3]
    cmp     r1, #0
    bne     1f
    ldr     r0, =csOffStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
isqrt:                           @ r0 = floor(sqrt(r0)), unsigned
    movs    r1, #0
    movs    r2, #1
    lsls    r2, r2, #30
1:  cmp     r2, r0
    bls     2f
    lsrs    r2, r2, #2
    bne     1b
2:  cmp     r2, #0
    beq     9f
    adds    r3, r1, r2
    cmp     r0, r3
    blo     3f
    subs    r0, r0, r3
    lsrs    r1, r1, #1
    adds    r1, r1, r2
    b       4f
3:  lsrs    r1, r1, #1
4:  lsrs    r2, r2, #2
    b       2b
9:  mov     r0, r1
    bx      lr

    .thumb_func
mf_val_r:                        @ T_FN: "48.3" (uT)
    push    {r4, r5, lr}
    ldr     r4, =MAG_XYZ         @ s16 x, y, z in 0.1 uT (compensated, before calibration)
    movs    r5, #0
    movs    r2, #0
1:  lsls    r3, r2, #1
    ldrsh   r0, [r4, r3]
    muls    r0, r0
    adds    r5, r5, r0
    adds    r2, r2, #1
    cmp     r2, #3
    blo     1b
    mov     r0, r5
    bl      isqrt
    movs    r1, #1
    bl      pdec
    pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ---- Alti-baro > Reference > Save ref: Custom 1..3 = Set / Save / Edit ----

    .thumb_func
ref_apply:                       @ r0 = altitude (m): set it as the reference, as the stock editor's confirm does
    push    {r4, r5, r6, lr}
    sxth    r6, r0
    bl      ALT_GET
    sxth    r4, r0
    bl      SLP_GET
    uxth    r5, r0
    mov     r0, r6
    bl      ALT_SET
    bl      SLP_GET
    uxth    r0, r0
    subs    r1, r0, r5
    sxth    r1, r1
    subs    r0, r6, r4
    sxth    r0, r0
    bl      REF_ADJ              @ shift the logs / graph by the change
    pop     {r4, r5, r6, pc}

    .thumb_func
ref_clamp:                       @ r0 -> clamped to REF_MIN..REF_MAX
    sxth    r0, r0
    ldr     r1, =REF_MIN
    cmp     r0, r1
    bge     1f
    mov     r0, r1
1:  ldr     r1, =REF_MAX
    cmp     r0, r1
    ble     2f
    mov     r0, r1
2:  bx      lr

    .thumb_func
refs_save:
    push    {r4, lr}
    ldr     r0, =refsRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    pop     {r4, pc}

    .thumb_func
    .global slot_next0
slot_next0:
    movs    r0, #0
    b       slot_next
    .thumb_func
    .global slot_next1
slot_next1:
    movs    r0, #1
    b       slot_next
    .thumb_func
    .global slot_next2
slot_next2:
    movs    r0, #2
slot_next:                       @ NEXT in a Custom N menu: item 0 Set, 1 Save, 2 Edit, 3 Delete
    push    {r4, r5, lr}
    ldr     r3, =REF_SLOT
    strb    r0, [r3]
    lsls    r5, r0, #1
    ldr     r3, =REFS
    adds    r5, r5, r3
    ldr     r3, =SLOT_CUR    @ item = highlighted line + scroll (menu cursor u8[2])
    ldrb    r4, [r3]
    ldrb    r1, [r3, #1]
    adds    r4, r4, r1
    uxtb    r4, r4
    cmp     r4, #1
    beq     2f
    bhi     3f
    ldrh    r0, [r5]             @ Set
    ldr     r1, =REF_NONE
    cmp     r0, r1
    beq     9f                   @ empty slot: nothing to set
    bl      ref_apply
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    b       8f
2:  bl      ALT_GET              @ Save the current altitude
    bl      ref_clamp
7:  strh    r0, [r5]
    bl      refs_save
8:  bl      goBack
    b       9f
3:  cmp     r4, #2
    beq     5f
    ldrh    r0, [r5]             @ Delete: ask first
    ldr     r1, =REF_NONE
    cmp     r0, r1
    beq     9f                   @ already empty
    movs    r0, #CF_REF
    bl      cf_open
    b       9f
5:  ldrh    r0, [r5]             @ Edit
    ldr     r1, =REF_NONE
    cmp     r0, r1
    bne     4f
    bl      ALT_GET
4:  bl      ref_clamp
    ldr     r3, =REF_EDIT
    strh    r0, [r3]
    ldr     r0, =refEdView       @ in place of the menu: one level of the view stack stays free for an alarm
    bl      REPLACE_VIEW
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
    .global ref_ed_enter
ref_ed_enter:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global ref_up1
ref_up1:
    movs    r0, #1
    b       ref_step
    .thumb_func
    .global ref_dn1
ref_dn1:
    movs    r0, #1
    rsbs    r0, r0, #0
ref_step:
    push    {r4, lr}
    bl      hold_mul
    ldr     r4, =REF_EDIT
    movs    r1, #0
    ldrsh   r1, [r4, r1]
    adds    r0, r0, r1
    bl      ref_clamp
    strh    r0, [r4]
    movs    r0, #FIELD
    bl      notify
    bl      blinkHold
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
    .global ref_ed_ok
ref_ed_ok:
    push    {r4, lr}
    ldr     r3, =REF_SLOT
    ldrb    r0, [r3]
    lsls    r0, r0, #1
    ldr     r3, =REFS
    ldr     r1, =REF_EDIT
    ldrh    r1, [r1]
    strh    r1, [r3, r0]
    bl      refs_save
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
ref_title_r:                     @ T_FN: "Custom N"
    push    {r4, lr}
    ldr     r0, =customSp
    bl      ae_puts
    ldr     r3, =REF_SLOT
    ldrb    r0, [r3]
    adds    r0, r0, #'1'
    bl      putChar
    pop     {r4, pc}

    .thumb_func
ref_val_r:                       @ T_FN: edited altitude, signed
    push    {lr}
    ldr     r3, =REF_EDIT
    ldrh    r0, [r3]
    bl      aa_alt_print
    pop     {pc}

    .thumb_func
    .global boot_b
boot_b:                          @ from boot_ge: batch B state
    push    {r4, lr}
    ldr     r3, =CRIT_LAST
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =TMP_CNT
    strb    r0, [r3]
    ldr     r3, =SD_ST
    strb    r0, [r3]
    ldr     r3, =MF_ON
    strb    r0, [r3]
    ldr     r3, =MF_OWN
    strb    r0, [r3]
    ldr     r3, =MF_SELI
    strb    r0, [r3]
    ldr     r3, =TR_SELI
    strb    r0, [r3]
    movs    r0, #0xff            @ force the first ind_sync to store
    ldr     r3, =WF_V
    strb    r0, [r3]
    ldr     r3, =TR_V
    strb    r0, [r3]
    ldr     r0, =refsRec
    bl      persLoad
    ldr     r3, =HB_LAST
    movs    r0, #0xff
    strb    r0, [r3]
    ldr     r0, =hbRec
    bl      persLoad
    ldr     r3, =HB
    ldrb    r0, [r3]
    cmp     r0, #2
    bhi     3f
    ldrb    r0, [r3, #1]
    cmp     r0, #23
    bhi     3f
    ldrb    r0, [r3, #2]
    cmp     r0, #23
    bls     4f
3:  movs    r0, #0               @ bad block: Off, 7-22
    strb    r0, [r3]
    movs    r0, #7
    strb    r0, [r3, #1]
    movs    r0, #22
    strb    r0, [r3, #2]
4:
    ldr     r3, =AA_SELI
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =AA_STEP
    strb    r0, [r3]
    ldr     r0, =aaRec
    bl      persLoad
    ldr     r3, =AA_SIDE
    movs    r0, #2
    strb    r0, [r3]
    ldr     r3, =AA_ON
    ldrb    r0, [r3]
    cmp     r0, #1
    bls     2f
    movs    r0, #0
    strb    r0, [r3]
2:  ldr     r3, =NAP_ON          @ Nap alarm: never armed after a restart, last duration kept
    movs    r0, #0
    strb    r0, [r3]
    ldr     r0, =napRec
    bl      persLoad
    ldr     r3, =NAP_IDX
    ldrb    r0, [r3]
    cmp     r0, #NAP_N-1
    bls     1f
    movs    r0, #1
    strb    r0, [r3]
1:  bl      ind_sync
    pop     {r4, pc}

    .align  2
    .ltorg

@ ---- data ----

    .macro TXTP name, field, style, type, arg
\name:       .word 0, nmGeValue, \field, \name\()_d
    TXTD \name, \style, \type, \arg
    .endm

    .macro TXTD name, style, type, arg         @ the data alone, for a panel record built in RAM
\name\()_d:  .word 10, \name\()_o, \style
\name\()_o:  .word STR_TPL_ARG0, \name\()_a, 1
\name\()_a:  .word \name\()_g
\name\()_g:  .word \type, \arg
    .endm

lrowOrd:                                    @ bottom-row cycling order: Seconds, Dual time, Zulu, sunrise .. moon,
    .byte 0, VAR_IDX, 1, ZU_IDX             @ next alarm, timer, stopwatch, log, battery, date, temperature, graph,
    .set lri, 2                             @ pressure, altitude
    .rept LOWER_N-4
    .byte lri
    .set lri, lri+1
    .endr
    .byte ALM_IDX, LOWER_N-2, LOWER_N-1, LOG_IDX, DAY_IDX, DAT_IDX, NAM_IDX
    .byte LOWER_N, LOWER_N+1, TEMP_IDX, TEMP_IDX+1, PRS_IDX, ALT_IDX
lrowOrdEnd:
    .if lrowOrdEnd - lrowOrd - LROW_N
    .error "lrowOrd does not list every bottom-row view"
    .endif

    .align  2
    .global dtObj
dtObj:      .word STR_DTFMT, DT_ARGS, 3           @ dual time "HH:MM D"

    .global critPanel
critPanel:  .word 0, BLOW_NAME, FLD_CRIT, BLOW_DATA   @ copy of appBatteryLowPanel on its own field

    .global trSel
trSel:      .word 3, TREND_NAME, TREND_LIST, 3, TR_SELI, TR_V   @ watch-face trend on TR_V
    .global mfAlti, mfBaro, mfComp, mfDive
mfAlti:     .word 3, nmMfSel, mfAltiL, 3, MF_SELI, MF_V
mfAltiL:    .word PNL_SNZ_FRAME, 0, PNL_ALTI_FRAME, 1, mfAltiB, 2
mfAltiB:    .word 2, nmMfSel, mfAltiBL, 2        @ Inline: mode underline + Tools underline
mfAltiBL:   .word PNL_ALTI_FRAME, PNL_SNZ_FRAME
mfBaro:     .word 3, nmMfSel, mfBaroL, 3, MF_SELI, MF_V
mfBaroL:    .word PNL_SNZ_FRAME, 0, PNL_BARO_FRAME, 1, mfBaroB, 2
mfBaroB:    .word 2, nmMfSel, mfBaroBL, 2        @ Inline: mode underline + Tools underline
mfBaroBL:   .word PNL_BARO_FRAME, PNL_SNZ_FRAME
mfComp:     .word 3, nmMfSel, mfCompL, 3, MF_SELI, MF_V
mfCompL:    .word PNL_SNZ_FRAME, 0, PNL_COMP_FRAME, 1, mfCompB, 2
mfCompB:    .word 2, nmMfSel, mfCompBL, 2        @ Inline: mode underline + Tools underline
mfCompBL:   .word PNL_COMP_FRAME, PNL_SNZ_FRAME
mfDive:     .word 3, nmMfSel, mfDiveL, 3, MF_SELI, MF_V
mfDiveL:    .word PNL_SNZ_FRAME, 0, PNL_DIVE_FRAME, 1, mfDiveB, 2
mfDiveB:    .word 2, nmMfSel, mfDiveBL, 2        @ Inline: mode underline + Tools underline
mfDiveBL:   .word PNL_DIVE_FRAME, PNL_SNZ_FRAME

    .global tempView, bgView
tempView:   .word nmTempView, tempChildren, 2
tempChildren:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, PNL_TEMP
bgView:     .word nmBgView, bgChildren, 2
bgChildren:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, PNL_BGRAPH

    .global anaChildren, anaKeys            @ last About screen: + arrow down, + DOWN -> Battery
anaChildren:
    .incbin "gen/ana_children.bin"
    .word HND_PANEL, 0, PNL_ARROW_D
anaKeys:
    .incbin "gen/ana_keys.bin"
    .word abt_open, 0x49

    .global abtView
abtView:    .word nmAbtView, abtChildren, 8       @ About stays open
abtChildren:
    .word HND_PANEL, 0, abtLabel
    .word HND_PANEL, 0, abtPct
    .word HND_PANEL, 0, abtMv
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_KEYS,  0, abtKeysRef
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, PNL_ARROW_D
abtKeysRef: .word abtKeys, 4
abtKeys:
    .word ANA_K_BACK, 0x59
    .word ANA_K_TOP,  0x5c
    .word abt_up,     0x41
    .word abm_ee,     0x49            @ DOWN -> EEPROM -> RAM
abtLabel:   .word 4, nmAbtView, STR_BATTERY, STY_LABEL_TOP
    TXTP abtPct, FLD_MINUTE, nxStyMid, T_FN, abt_pct_r
    TXTP abtMv, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, abt_mv_r

    .global sdView
sdView:     .word nmSdView, sdChildren, 5                 @ no automatic return
sdChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, sdPanel
    .word HND_KEYS,  0, sdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
sdKeysRef:  .word sdKeys, 6
sdKeys:
    .word sd_enter, 0x05
    .word sd_show,  0x01
    .word sd_exit,  0x06
    .word sd_next,  0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
sdPanel:    .word 2, nmSdView, sdList, 3
sdList:     .word sdTitle, sdVal, sdUnit
sdTitle:    .word 4, nmSdView, STR_STORMD, STY_LABEL_TOP
    TXTP sdVal, FIELD, STY_TPL_BIG_MID, T_FN, sd_val_r
    TXTP sdUnit, FIELD, STY_TPL_BOTTOM, T_FN, sd_unit_r

    .global aaView
aaView:     .word nmAaView, aaChildren, 0x1e07
aaChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, aaSel
    .word HND_KEYS,  0, aaKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
aaKeysRef:  .word aaKeys, 9
aaKeys:
    .word aa_enter,  0x01
    .word nap_exit,  0x04
    .word aa_next,   0x51
    .word aa_up1,    0x40
    .word aa_uph,    0x45
    .word aa_dn1,    0x48
    .word aa_dnh,    0x4d
    .word aa_back,   0x59
    .word cal_top,   0x5c
aaSel:      .word 3, nmAaSel, aaSelList, 2, AA_SELI, AA_STEP
aaSelList:  .word aaBox0, 0, aaBox1, 1
aaBox0:     .word 2, nmAaView, aaList0, 3
aaList0:    .word aaTitle, aaOnOff, aaInfo
aaBox1:     .word 2, nmAaView, aaList1, 3
aaList1:    .word aaTitle, aaVal, aaUnit
aaTitle:    .word 4, nmAaView, STR_AA, STY_LABEL_TOP
    TXTP aaOnOff, FIELD, nxStyMid, T_FN, aa_onoff_r
    TXTP aaInfo, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, aa_info_r
    TXTP aaVal, FIELD, STY_TPL_BIG_MID, T_FN, aa_val_r
    TXTP aaUnit, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, alt_u_r
aaRec:      .word 4, AA_ON, aaDefault, EE_AALT
aaDefault:  .byte 0, 0, 0x00, 0x80                   @ off, AA_ALT = 0x8000 (never set)
    .global aaAlView
aaAlView:   .word nmAaAlView, aaAlChildren, 0x1e05
aaAlChildren:
    .word HND_PANEL, 0, aaAlPanel
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_D
    .word HND_KEYS,  0, aaAlKeysRef
    .word HND_PANEL, 0, PNL_SNZ_FRAME
aaAlKeysRef: .word aaAlKeys, 6
aaAlKeys:
    .word aa_al_ok,   0x49            @ DOWN
    .word aa_al_ok,   0x59            @ BACK
    .word aa_al_ok,   0x51            @ NEXT
    .word aa_al_ok,   0x07            @ alert timeout
    .word aa_al_ok,   0x4d
    .word aa_al_exit, 0x04
aaAlPanel:  .word 2, nmAaAlView, aaAlList, 3
aaAlList:   .word aaAlTitle, aaAlVal, aaAlBot
    TXTP aaAlTitle, FLD_MINUTE, STY_TPL_TOP, T_FN, aa_al_title_r
    TXTP aaAlVal, FLD_MINUTE, STY_TPL_BIG_MID, T_FN, aa_tgt_r
    TXTP aaAlBot, FLD_MINUTE, STY_TPL_BOTTOM, T_STR, turnOffStr

    .global hbView
hbView:     .word nmHbView, hbChildren, 0x1e07
hbChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, hbPanel
    .word HND_KEYS,  0, hbKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
hbKeysRef:  .word hbKeys, 9
hbKeys:
    .word hb_enter,  0x01
    .word nap_exit,  0x04
    .word hb_next,   0x51
    .word hb_up,     0x40
    .word hb_up,     0x45
    .word hb_down,   0x48
    .word hb_down,   0x4d
    .word hb_back,   0x59
    .word cal_top,   0x5c
hbPanel:    .word 2, nmHbView, hbList, 3
hbList:     .word hbTitleP, hbMid, hbBot
    TXTP hbTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, hb_title_r
    TXTP hbMid, FIELD, nxStyMid, T_FN, hb_mid_r
    TXTP hbBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, hb_bot_r
hbRec:      .word 3, HB, hbDefault, EE_HB
hbDefault:  .byte 0, 7, 22
    .align  2
hbTitles:   .word hbStr, hbStartStr, hbEndStr
hbModes:    .word offStr, hbAlwaysStr, hbCustomStr
    .global scWords, toWords, toWordsF, scDefault, toDefault
scWords:    .word sc1, sc2, sc3, sc4, sc5, sc6, sc7, sc8, sc9, sc10, sc11, sc12
toWords:    .word tm10, tm9, tm8, tm7, tm6, tm5, tm4, tm3, tm2, tm1, t0, tp1, tp2, tp3, tp4, tp5, tp6, tp7, tp8, tp9, tp10
toWordsF:   .word tfm10, tfm9, tfm8, tfm7, tfm6, tfm5, tfm4, tfm3, tfm2, tfm1, tf0, tfp1, tfp2, tfp3, tfp4, tfp5, tfp6, tfp7, tfp8, tfp9, tfp10
scDefault:  .byte 11
toDefault:  .byte 10
    .align  2

    .global napView
napView:    .word nmNapView, napChildren, 0x1e07
napChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, napPanel
    .word HND_KEYS,  0, napKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
napKeysRef: .word napKeys, 9
napKeys:
    .word nap_enter, 0x01
    .word nap_exit,  0x04
    .word nap_next,  0x51
    .word nap_up,    0x40
    .word nap_up,    0x45
    .word nap_down,  0x48
    .word nap_down,  0x4d
    .word nap_back,  0x59
    .word cal_top,   0x5c
napPanel:   .word 2, nmNapView, napList, 3
napList:    .word napTitle, napMid, napBot
napTitle:   .word 4, nmNapView, STR_NAP, STY_LABEL_TOP
    TXTP napMid, FIELD, nxStyMid, T_FN, nap_mid_r
    TXTP napBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, k_nap_bot
napRec:     .word 1, NAP_IDX, napDefault, EE_NAP
napTab:     .hword 15, 30, 45, 60, 90, 120, 150, 180
napDefault: .byte 1
    .align  2

    .global mfView
mfView:     .word nmMfView, mfChildren, 0x1e04
mfChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, mfPanel
    .word HND_KEYS,  0, mfKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
mfKeysRef:  .word mfKeys, 7
mfKeys:
    .word mf_resume, 0x41
    .word mf_resume, 0x49
    .word mf_enter, 0x01
    .word mf_exit,  0x04
    .word mf_resume, 0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
mfPanel:    .word 2, nmMfView, mfList, 3
mfList:     .word mfTitle, mfVal, mfUnit
mfTitle:    .word 4, nmMfView, STR_MAG, STY_LABEL_TOP
    TXTP mfVal, FIELD, STY_TPL_BIG_MID, T_FN, mf_val_r
    TXTP mfUnit, FIELD, STY_TPL_BOTTOM, T_FN, mf_unit_r

    .word srefItems, srefCount, srefTitle           @ Save ref menu record (view - 12)
    .global srefView
srefView:   .word nmSrefView, srefChildren, 0x1e05
srefChildren:
    .word HND_MENU, 0, srefView-12
    .incbin "gen/menu_children.bin"
srefItems:
    .word HND_OPEN, STR_CUST1, slot0View
    .word HND_OPEN, STR_CUST2, slot1View
    .word HND_OPEN, STR_CUST3, slot2View
srefCount:  .word 3, SREF_CUR
srefTitle:  .word HND_OPEN, STR_SAVEREF, 0

    .macro SLOTV k
    .word slotItems, slotCount, slotTitle\k
slot\k\()View: .word nmSlotView, slot\k\()Children, 0x1e05
slot\k\()Children:
    .word HND_MENU, 0, slot\k\()View-12
    .incbin "gen/menu_children.bin", 0, 12
    .word HND_KEYS, 0, slot\k\()KeysRef
    .incbin "gen/menu_children.bin", 24, 24
slot\k\()KeysRef: .word slot\k\()Keys, 5
slot\k\()Keys:
    .incbin "gen/menu_keys.bin", 0, 16
    .word slot_next\k, 0x51
    .incbin "gen/menu_keys.bin", 24, 16
slotTitle\k: .word HND_OPEN, STR_CUST1+\k, 0
    .endm
    SLOTV 0
    SLOTV 1
    SLOTV 2
slotItems:
    .word HND_OPEN, STR_SET,  0
    .word HND_OPEN, STR_SAVE, 0
    .word HND_OPEN, STR_EDIT, 0
    .word HND_OPEN, STR_DELETE, 0
slotCount:  .word 4, SLOT_CUR

    .global refEdView
refEdView:  .word nmRefEdView, refEdChildren, 0x1e07
refEdChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, refEdPanel
    .word HND_KEYS,  0, refEdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
refEdKeysRef: .word refEdKeys, 9
refEdKeys:
    .word ref_ed_enter, 0x01
    .word cal_exit,  0x04
    .word ref_ed_ok, 0x51
    .word ref_up1,   0x40
    .word ref_up1,   0x45
    .word ref_dn1,   0x48
    .word ref_dn1,   0x4d
    .word cal_back,  0x59
    .word cal_top,   0x5c
refEdPanel: .word 2, nmRefEdView, refEdList, 3
refEdList:  .word refEdTitle, refEdVal, refEdUnit
    TXTP refEdTitle, FLD_MINUTE, STY_TPL_TOP, T_FN, ref_title_r
    TXTP refEdVal, FIELD, STY_TPL_BIG_MID, T_FN, ref_val_r
    TXTP refEdUnit, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, alt_u_r

refsRec:    .word 6, REFS, refsDefault, EE_REFS
refsDefault: .hword REF_NONE, REF_NONE, REF_NONE

dtFmtStr:   .asciz "%0:%1%2 D"
drainStr:   .asciz "Drain ind."
    .global tindStr
tindStr:    .asciz "Timer ind."
bindStr:    .asciz "Batt. ind."
indStr:     .asciz "Indicator"
saveRefStr: .asciz "Save ref"
cust1Str:   .asciz "Custom 1"
cust2Str:   .asciz "Custom 2"
cust3Str:   .asciz "Custom 3"
setStr:     .asciz "Set"
saveStr:    .asciz "Save"
editStr:    .asciz "Edit"
stormDStr:  .asciz "Storm dist."
magStr2:    .asciz "Mag. field"
batteryStr: .asciz "Battery"
customSp:   .asciz "Custom "
onlyLowStr: .asciz "Only low"
inlineStr:  .asciz "Inline"
trendStr:   .asciz "Trend"
hiddenStr:  .asciz "Hidden"
mvStr:      .asciz " mV"
kmStr:      .asciz "km"
utStr:      .asciz "uT"
csOffStr:   .asciz "UP: wake"
mStr:       .asciz "m"
nmTempView: .asciz "appTemperatureLowerView"
nmBgView:   .asciz "appBaroGraphClockView"
nmAbtView:  .asciz "appAboutBatteryView"
nmSdView:   .asciz "appStormDistanceView"
nmMfView:   .asciz "appMagFieldView"
nmNapView:  .asciz "appNapAlarmView"
    .global napStr
napStr:     .asciz "Nap alarm"
napMinStr:  .asciz " min"
napAtStr:   .asciz "at "
nmAaView:   .asciz "appAltAlarmSettingView"
    .global hbStr, snzcStr, toffStr, aaStr
hbStr:      .asciz "Hourly beep"
snzcStr:    .asciz "Snooze rep."
toffStr:    .asciz "Temp offset"
aaStr:      .asciz "Alt. alarm"
hbCustomStr: .asciz "Custom"
hbStartStr: .asciz "Start time"
hbEndStr:   .asciz "End time"
amStr:      .asciz "am"
pmStr:      .asciz "pm"
hbHStr:     .asciz " h"
nmHbView:   .asciz "appHourlyBeepSettingView"
nmAaAlView: .asciz "appAltAlarmAlertView"
hbPat:      .asciz "  6 6"
aaPat:      .asciz "656565   "
sc1:     .asciz "1x"
sc2:     .asciz "2x"
sc3:     .asciz "3x"
sc4:     .asciz "4x"
sc5:     .asciz "5x"
sc6:     .asciz "6x"
sc7:     .asciz "7x"
sc8:     .asciz "8x"
sc9:     .asciz "9x"
sc10:    .asciz "10x"
sc11:    .asciz "11x"
sc12:    .asciz "12x"
tm1:     .asciz "-1\201C"
tp1:     .asciz "+1\201C"
tm2:     .asciz "-2\201C"
tp2:     .asciz "+2\201C"
tm3:     .asciz "-3\201C"
tp3:     .asciz "+3\201C"
tm4:     .asciz "-4\201C"
tp4:     .asciz "+4\201C"
tm5:     .asciz "-5\201C"
tp5:     .asciz "+5\201C"
tm6:     .asciz "-6\201C"
tp6:     .asciz "+6\201C"
tm7:     .asciz "-7\201C"
tp7:     .asciz "+7\201C"
tm8:     .asciz "-8\201C"
tp8:     .asciz "+8\201C"
tm9:     .asciz "-9\201C"
tp9:     .asciz "+9\201C"
tm10:    .asciz "-10\201C"
tp10:    .asciz "+10\201C"
t0:      .asciz "0\201C"
tfm1: .asciz "-1.8\201F"
tfp1: .asciz "+1.8\201F"
tfm2: .asciz "-3.6\201F"
tfp2: .asciz "+3.6\201F"
tfm3: .asciz "-5.4\201F"
tfp3: .asciz "+5.4\201F"
tfm4: .asciz "-7.2\201F"
tfp4: .asciz "+7.2\201F"
tfm5: .asciz "-9\201F"
tfp5: .asciz "+9\201F"
tfm6: .asciz "-10.8\201F"
tfp6: .asciz "+10.8\201F"
tfm7: .asciz "-12.6\201F"
tfp7: .asciz "+12.6\201F"
tfm8: .asciz "-14.4\201F"
tfp8: .asciz "+14.4\201F"
tfm9: .asciz "-16.2\201F"
tfp9: .asciz "+16.2\201F"
tfm10: .asciz "-18\201F"
tfp10: .asciz "+18\201F"
tf0: .asciz "0\201F"
nmSrefView: .asciz "appSaveRefMenuView"
nmSlotView: .asciz "appSaveRefSlotMenuView"
nmRefEdView: .asciz "appSaveRefEditView"
    .align  2

@ ================= TCXO RTC (Time-date > TCXO RTC) =================
@ Tuning-fork crystal: f error = -b * (T - T0)^2 ppm. Every 10 min the last raw temperature
@ sample adds b*d^2*6/1000 us (b in 0.001 ppm/C^2, d in 0.1 C) to TC_US; at 03:00:30 the
@ RTC ISR (tick_hook) moves the whole ms into ACC together with Calibr. RTC.

    .text
    .align  2
    .thumb_func
tc_par:                          @ -> r0 = b (0.001 ppm/C^2), r1 = T0 (0.1 C) of the active curve
    ldr     r3, =TCX
    ldrb    r0, [r3]
    movs    r1, #0
    cmp     r0, #2
    bne     1f
    ldrb    r1, [r3, #1]         @ TCX_P
    cmp     r1, #TCX_PN
    blo     2f
    movs    r1, #0
2:  adds    r1, r1, #1           @ preset n -> table row n+1
1:  lsls    r1, r1, #2
    ldr     r3, =tcxTab
    adds    r3, r3, r1
    ldrh    r0, [r3]
    ldrh    r1, [r3, #2]
    bx      lr

    .thumb_func
tc_bd2:                          @ r0 = b, r1 = T0 -> r0 = b * d^2 with d = |TC_RAW - T0| clamped (<= 40*600^2)
    ldr     r3, =TC_RAW
    movs    r2, #0
    ldrsh   r2, [r3, r2]
    subs    r2, r2, r1
    bpl     1f
    negs    r2, r2
1:  ldr     r1, =TC_DMAX
    cmp     r2, r1
    bls     2f
    mov     r2, r1
2:  muls    r2, r2, r2
    muls    r0, r2, r0
    bx      lr

    .thumb_func
tcx_tick:                        @ 1 s (main context): 10-min step + temperature sample requests
    push    {r4, r5, lr}
    ldr     r3, =TCX
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     7f
    cmp     r0, #2
    bhi     7f
    ldr     r3, =TIME
    ldrb    r4, [r3, #4]         @ hour
    ldrb    r0, [r3, #5]         @ minute
    movs    r1, #10
    bl      divmod
    movs    r1, #6
    muls    r4, r1, r4
    adds    r4, r4, r0           @ slot 0..143
    ldr     r5, =TC_SLOT
    ldrb    r0, [r5]
    cmp     r0, r4
    beq     5f
    strb    r4, [r5]
    ldr     r5, =TC_AGE
    ldrb    r0, [r5]
    cmp     r0, #6               @ sample older than 1 h (or none): skip this step
    bhs     2f
    bl      tc_par
    bl      tc_bd2
    movs    r1, #6
    muls    r0, r1, r0
    ldr     r1, =1000
    bl      divmod               @ us lost in 10 min
    mrs     r2, PRIMASK          @ TC_US is also taken by the RTC ISR
    cpsid   i
    ldr     r3, =TC_US
    ldr     r1, [r3]
    adds    r1, r1, r0
    ldr     r0, =100000000       @ cap at 100 s (never reached when 03:00:30 takes it daily)
    cmp     r1, r0
    bls     4f
    mov     r1, r0
4:  str     r1, [r3]
    msr     PRIMASK, r2
2:  ldrb    r0, [r5]
    cmp     r0, #0xfe
    bhs     3f
    adds    r0, r0, #1
    strb    r0, [r5]
3:  ldr     r3, =TC_PEND
    movs    r0, #1
    strb    r0, [r3]
5:  ldr     r3, =TC_PEND
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     8f
    ldr     r3, =modeIndex
    ldrb    r0, [r3]
    cmp     r0, #1               @ ALTI / BARO / DIVE run the pressure sensor: wait
    beq     8f
    cmp     r0, #2
    beq     8f
    cmp     r0, #4
    beq     8f
    ldr     r3, =TEMP_ST         @ 0 idle, 1 measuring, 2 cached
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     8f                   @ a sample is on its way, temp_off stores it
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =TC_PEND
    strb    r0, [r3]
    bl      TEMP_MEAS
    b       8f
7:  movs    r0, #0               @ off: drop the pending correction
    mrs     r2, PRIMASK
    cpsid   i
    ldr     r3, =TC_US
    str     r0, [r3]
    msr     PRIMASK, r2
    ldr     r3, =TC_SLOT
    movs    r0, #0xff
    strb    r0, [r3]
    b       5b                   @ the editor may still want a sample
8:  bl      tcx_view_top         @ editor open: refresh the live ppm line
    cmp     r0, #0
    beq     9f
    movs    r0, #FLD_MINUTE
    bl      notify
9:  pop     {r4, r5, pc}

    .thumb_func
tcx_view_top:                    @ -> r0 = 1 if tcxView is the top view
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    sxtb    r1, r1
    movs    r0, #0
    cmp     r1, #0
    ble     9f
    lsls    r1, r1, #2
    ldr     r3, =VIEW_STACK
    ldr     r1, [r3, r1]
    ldr     r3, =tcxView
    cmp     r1, r3
    bne     9f
    movs    r0, #1
9:  bx      lr

    .thumb_func
    .global tc_take
tc_take:                         @ RTC ISR, interrupts off: -> r0 = whole ms of TC_US (taken), keeps the rest
    push    {r4, lr}
    ldr     r4, =TC_US
    ldr     r0, [r4]
    ldr     r3, =TCX
    ldrb    r1, [r3]
    subs    r1, r1, #1
    cmp     r1, #1
    bhi     8f                   @ Off (or bad): nothing
    cmp     r0, #0
    blt     8f                   @ never negative: treat as corrupt
    ldr     r1, =1000
    bl      divmod
    str     r1, [r4]
    ldr     r1, =30000           @ sanity: a day can add at most ~12.4 s
    cmp     r0, r1
    bls     9f
    movs    r0, #0
    b       9f
8:  movs    r0, #0
    str     r0, [r4]
9:  pop     {r4, pc}

    .thumb_func
    .global boot_tcxo
boot_tcxo:                       @ after the settings load
    push    {r4, lr}
    ldr     r0, =tcxRec
    bl      persLoad
    ldr     r3, =TCX
    ldrb    r0, [r3]
    cmp     r0, #2
    bhi     1f
    ldrb    r0, [r3, #1]
    cmp     r0, #TCX_PN
    blo     2f
1:  movs    r0, #0
    strb    r0, [r3]
    strb    r0, [r3, #1]
2:  movs    r0, #0
    ldr     r3, =TC_US
    str     r0, [r3]
    ldr     r3, =TCX_STEP
    strb    r0, [r3]
    ldr     r3, =TC_RAW
    strh    r0, [r3]
    movs    r0, #0xff
    ldr     r3, =TC_AGE
    strb    r0, [r3]
    ldr     r3, =TC_SLOT
    strb    r0, [r3]
    movs    r0, #1
    ldr     r3, =TC_PEND
    strb    r0, [r3]
    bl      sw_clear             @ stopwatch laps
    movs    r0, #0
    ldr     r3, =SW_SELI
    strb    r0, [r3]
    ldr     r3, =SW_MODE
    strb    r0, [r3]
    ldr     r3, =SW_KIND
    strb    r0, [r3]
    pop     {r4, pc}

@ ---- editor: TCXO RTC Off / On / Custom -> Crystal preset ----

    .thumb_func
tcx_redraw:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #FLD_MINUTE
    bl      notify
    pop     {r4, pc}

    .thumb_func
tcx_enter:
    push    {r4, lr}
    ldr     r3, =TCX
    ldr     r2, =TCX_TM
    ldrb    r0, [r3]
    strb    r0, [r2]
    ldrb    r0, [r3, #1]
    strb    r0, [r2, #1]
    ldr     r3, =TCX_STEP
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =TC_PEND         @ fresh temperature for the live line
    movs    r0, #1
    strb    r0, [r3]
    bl      tcx_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
tcx_up:
    movs    r2, #1
    b       tcx_adj
    .thumb_func
tcx_down:
    movs    r2, #0
    .thumb_func
tcx_adj:                         @ r2 = 1 up / 0 down
    push    {r4, lr}
    ldr     r3, =TCX_STEP
    ldrb    r1, [r3]
    ldr     r3, =TCX_TM
    movs    r4, #3               @ 3 modes or TCX_PN presets
    cmp     r1, #0
    beq     1f
    adds    r3, r3, #1           @ &TCX_TP
    movs    r4, #TCX_PN
1:  ldrb    r0, [r3]
    cmp     r0, r4
    blo     5f
    movs    r0, #0
5:  cmp     r2, #0
    beq     2f
    adds    r0, r0, #1
    cmp     r0, r4
    blo     3f
    movs    r0, #0
    b       3f
2:  cmp     r0, #0
    bne     4f
    mov     r0, r4
4:  subs    r0, r0, #1
3:  strb    r0, [r3]
    bl      tcx_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
tcx_next:
    push    {r4, lr}
    ldr     r4, =TCX_STEP
    ldrb    r0, [r4]
    cmp     r0, #0
    bne     5f                   @ preset chosen: save
    ldr     r3, =TCX_TM
    ldrb    r1, [r3]
    cmp     r1, #2
    bne     5f                   @ Off / On: save
    movs    r0, #1               @ Custom -> crystal
    strb    r0, [r4]
    ldr     r3, =TCX_TP
    ldrb    r0, [r3]
    cmp     r0, #TCX_PN
    blo     1f
    movs    r0, #0
    strb    r0, [r3]
1:  bl      tcx_redraw
    b       9f
5:  ldr     r3, =TCX_TM
    ldr     r2, =TCX
    ldrb    r0, [r3]
    cmp     r0, #2
    bls     6f
    movs    r0, #0
6:  strb    r0, [r2]
    ldrb    r0, [r3, #1]
    cmp     r0, #TCX_PN
    blo     7f
    movs    r0, #0
7:  strb    r0, [r2, #1]
    ldr     r0, =tcxRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
tcx_back:
    push    {r4, lr}
    ldr     r3, =TCX_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  movs    r0, #0
    strb    r0, [r3]
    bl      tcx_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
tcx_title_r:                     @ T_FN: "TCXO RTC" / "Crystal"
    push    {r4, lr}
    ldr     r0, =tcxoStr
    ldr     r3, =TCX_STEP
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    ldr     r0, =tcxCrStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
tcx_mid_r:                       @ T_FN: mode word / preset name
    push    {r4, lr}
    ldr     r3, =TCX_STEP
    ldrb    r1, [r3]
    ldr     r3, =TCX_TM
    ldr     r2, =tcxModes
    movs    r4, #3
    cmp     r1, #0
    beq     1f
    adds    r3, r3, #1
    ldr     r2, =tcxNames
    movs    r4, #TCX_PN
1:  ldrb    r0, [r3]
    cmp     r0, r4
    blo     2f
    movs    r0, #0
2:  lsls    r0, r0, #2
    ldr     r0, [r2, r0]
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
tcx_p01:                         @ r0 = value in 0.1: "I.F" below 10, else whole (rounded)
    push    {r4, lr}
    cmp     r0, #100
    bhs     1f
    movs    r1, #1
    bl      pdec
    pop     {r4, pc}
1:  adds    r0, r0, #5
    movs    r1, #10
    bl      divmod
    movs    r1, #1
    bl      pnum
    pop     {r4, pc}

    .thumb_func
tcx_bot_r:                       @ T_FN: live "-0.9ppm -0.08s" (On/Custom) or the preset curve "-0.040 25°C"
    push    {r4, r5, lr}
    ldr     r3, =TCX_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     5f
    ldr     r3, =TCX_TM
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    cmp     r0, #2
    bhi     9f
    ldr     r3, =TC_AGE
    ldrb    r1, [r3]
    cmp     r1, #6
    bhs     8f
    ldr     r3, =tcxTab          @ curve of the edited choice
    movs    r1, #0
    cmp     r0, #2
    bne     1f
    ldr     r2, =TCX_TP
    ldrb    r1, [r2]
    cmp     r1, #TCX_PN
    blo     2f
    movs    r1, #0
2:  adds    r1, r1, #1
1:  lsls    r1, r1, #2
    adds    r3, r3, r1
    ldrh    r0, [r3]
    ldrh    r1, [r3, #2]
    bl      tc_bd2
    movs    r4, r0               @ b*d^2: ppm = /100000, s/day = *864/10^9
    ldr     r1, =5000
    adds    r0, r0, r1
    ldr     r1, =10000
    bl      divmod               @ 0.1 ppm
    cmp     r0, #0
    beq     3f
    movs    r5, r0
    movs    r0, #'-'
    bl      putChar
    movs    r0, r5
3:  bl      tcx_p01
    ldr     r0, =tcxPpmStr
    bl      ae_puts
    movs    r0, r4
    ldr     r1, =1000
    bl      divmod
    ldr     r1, =864
    muls    r0, r1, r0
    ldr     r1, =50000
    adds    r0, r0, r1
    ldr     r1, =100000
    bl      divmod               @ 0.1 s/day (no sign: the daily correction)
    bl      tcx_p01
    movs    r0, #'s'
    bl      putChar
    b       9f
8:  ldr     r0, =tcxNoStr        @ no fresh temperature yet
    bl      ae_puts
    b       9f
5:  ldr     r3, =TCX_TP          @ preset curve
    ldrb    r1, [r3]
    cmp     r1, #TCX_PN
    blo     6f
    movs    r1, #0
6:  adds    r1, r1, #1
    lsls    r1, r1, #2
    ldr     r3, =tcxTab
    adds    r4, r3, r1
    ldr     r0, =tcxBStr         @ "-0.0"
    bl      ae_puts
    ldrh    r0, [r4]
    movs    r1, #2
    bl      pnum
    movs    r0, #' '
    bl      putChar
    ldrh    r0, [r4, #2]         @ 0.1 C
    ldr     r4, =tcxDegStr
    ldr     r3, =TEMP_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    bne     7f
    movs    r1, #18              @ F = C x 1.8 + 32, rounded
    muls    r0, r1
    movs    r1, #10
    bl      divmod
    ldr     r1, =325
    adds    r0, r0, r1
    ldr     r4, =tcxDegFStr
7:  movs    r1, #10
    bl      divmod
    movs    r1, #1
    bl      pnum
    mov     r0, r4
    bl      ae_puts
9:  pop     {r4, r5, pc}

    .align  2
    .ltorg

    .global tcxView
tcxView:    .word nmTcxView, tcxChildren, 0x1e07
tcxChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, tcxPanel
    .word HND_KEYS,  0, tcxKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
tcxKeysRef: .word tcxKeys, 9
tcxKeys:
    .word tcx_enter, 0x01
    .word nap_exit,  0x04
    .word tcx_next,  0x51
    .word tcx_up,    0x40
    .word tcx_up,    0x45
    .word tcx_down,  0x48
    .word tcx_down,  0x4d
    .word tcx_back,  0x59
    .word cal_top,   0x5c
tcxPanel:   .word 2, nmTcxView, tcxList, 3
tcxList:    .word tcxTitleP, tcxMid, tcxBot
    TXTP tcxTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, tcx_title_r
    TXTP tcxMid, FIELD, nxStyMid, T_FN, tcx_mid_r
    TXTP tcxBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, tcx_bot_r
tcxRec:     .word 2, TCX, tcxDefault, EE_TCXO
tcxModes:   .word offStr, onStr, hbCustomStr
tcxNames:   .word tcxN0, tcxN1, tcxN2, tcxN3, tcxN4
tcxTab:     .hword 34, 250            @ On: -0.034 ppm/C^2, 25 C
            .hword 40, 250            @ FC-135
            .hword 35, 250            @ CM7V
            .hword 34, 200            @ Cold (turnover 20 C)
            .hword 34, 300            @ Warm (turnover 30 C)
            .hword 30, 250            @ Flat
tcxDefault: .byte 0, 0
    .global tcxoStr
tcxoStr:    .asciz "TCXO RTC"
tcxCrStr:   .asciz "Crystal"
tcxN0:      .asciz "FC-135"
tcxN1:      .asciz "CM7V"
tcxN2:      .asciz "Cold"
tcxN3:      .asciz "Warm"
tcxN4:      .asciz "Flat"
tcxPpmStr:  .asciz "ppm "
tcxNoStr:   .asciz "-- ppm"
tcxBStr:    .asciz "-0.0"
tcxDegStr:  .asciz "\201C"
tcxDegFStr: .asciz "\201F"
nmTcxView:  .asciz "appTcxoSettingView"
    .align  2

@ ================= Apps > Epoch Time =================
@ Top "Epoch Time", middle the local time, bottom Unix time (UTC from Default TZ and DST, see zu_off).

    .text
    .align  2
    .thumb_func
days70:                          @ r0 = year, r1 = month 1..12, r2 = day 1..31 -> r0 = days since 1970-01-01, or -1
    push    {r4, r5, lr}
    mov     r4, r0
    ldr     r3, =1970
    subs    r0, r4, r3
    blo     8f
    cmp     r0, #129             @ 2099
    bhi     8f
    subs    r1, r1, #1
    cmp     r1, #11
    bhi     8f
    subs    r2, r2, #1
    cmp     r2, #30
    bhi     8f
    ldr     r3, =365
    muls    r3, r0, r3           @ days of whole years
    adds    r0, r0, #1           @ leap days 1972.. before this year: (y - 1969) / 4
    lsrs    r0, r0, #2
    adds    r5, r3, r0
    adds    r5, r5, r2
    lsls    r2, r1, #1
    ldr     r3, =epMonTab
    ldrh    r2, [r3, r2]
    adds    r5, r5, r2
    cmp     r1, #2               @ March or later in a leap year
    blo     1f
    lsls    r0, r4, #30
    bne     1f
    adds    r5, r5, #1
1:  mov     r0, r5
    pop     {r4, r5, pc}
8:  movs    r0, #0
    subs    r0, r0, #1
    pop     {r4, r5, pc}

    .thumb_func
ep_calc:                         @ -> r0 = Unix seconds, or 0 if the date is out of 1970..2099
    push    {r4, r5, r6, lr}
    ldr     r6, =TIME
    ldrh    r0, [r6]
    ldrb    r1, [r6, #2]
    ldrb    r2, [r6, #3]
    bl      days70
    adds    r1, r0, #1
    beq     8f
    mov     r5, r0
    ldr     r0, =86400
    muls    r5, r0, r5
    ldrb    r0, [r6, #4]
    ldr     r1, =3600
    muls    r0, r1, r0
    adds    r5, r5, r0
    ldrb    r0, [r6, #5]
    movs    r1, #60
    muls    r0, r1, r0
    adds    r5, r5, r0
    ldrb    r0, [r6, #6]
    adds    r5, r5, r0
    bl      zu_off
    movs    r2, #60
    muls    r0, r2, r0
    subs    r5, r5, r0
    movs    r0, r5
    pop     {r4, r5, r6, pc}
8:  movs    r0, #0
    pop     {r4, r5, r6, pc}

    .thumb_func
ep_tick:                         @ 1 s: redraw while Epoch Time is the top view
    push    {r4, lr}
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    sxtb    r1, r1
    cmp     r1, #0
    ble     9f
    lsls    r1, r1, #2
    ldr     r3, =VIEW_STACK
    ldr     r1, [r3, r1]
    ldr     r3, =epView
    cmp     r1, r3
    bne     9f
    movs    r0, #FIELD
    bl      notify
9:  bl      td_tick
    pop     {r4, pc}

    .thumb_func
ep_time_r:                       @ T_FN: "13:45:07"
    push    {r4, lr}
    ldr     r4, =TIME
    ldrb    r0, [r4, #4]
    movs    r1, #2
    bl      pnum
    movs    r0, #':'
    bl      putChar
    ldrb    r0, [r4, #5]
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
ep_sec_r:                        @ T_FN: "07" (small font right of the big HH:MM)
    push    {r4, lr}
    ldr     r4, =TIME
    ldrb    r0, [r4, #6]
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
ep_val_r:                        @ T_FN: "1797811200"
    push    {r4, lr}
    bl      ep_calc
    cmp     r0, #0
    beq     8f
    ldr     r1, =1000000         @ PRINT_NUM takes 16 bits only: print 4 + 3 + 3 digits
    bl      divmod
    movs    r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, r4
    ldr     r1, =1000
    bl      divmod
    movs    r4, r1
    movs    r1, #3
    bl      pnum
    movs    r0, r4
    movs    r1, #3
    bl      pnum
    pop     {r4, pc}
8:  ldr     r0, =epNoStr
    bl      ae_puts
    pop     {r4, pc}

    .thumb_func
ep_enter:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    movs    r0, #1
    pop     {r4, pc}

    .align  2
    .ltorg

    .global epView
epView:     .word nmEpView, epChildren, 4                 @ no automatic return
epChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, epPanel
    .word HND_KEYS,  0, epKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
epKeysRef:  .word epKeys, 3
epKeys:
    .word ep_enter, 0x01
    .word cal_back, 0x59
    .word cal_top,  0x5c
epPanel:    .word 2, nmEpView, epList, 4
epList:     .word epTitle, epTime, epSec, epVal
epTitle:    .word 4, nmEpView, STR_EPOCH, STY_LABEL_TOP
    TXTP epTime, FIELD, epStyBig, T_FN, ep_time_r
    TXTP epSec, FIELD, epStySec, T_FN, ep_sec_r
@ text styles {4, 0xe8, x, y, w, h, font, band | align}: big HH:MM right-aligned in 0..36, small seconds on its baseline from 38
epStyBig:   .byte 4, 0, 0xe8, 0, 0, 0, 37, 14, 1, 0x22, 0, 0
epStySec:   .byte 4, 0, 0xe8, 0, 38, 7, 12, 7, 0, 0x21, 0, 0
tdStyUnit:  .byte 4, 0, 0xe8, 0, 38, 7, 10, 7, 0, 0x21, 0, 0      @ narrower: x 48..49 holds the NEXT arrow
    TXTP epVal, FIELD, STY_TPL_BOTTOM, T_FN, ep_val_r
epMonTab:   .hword 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334
    .global epochStr
epochStr:   .asciz "Epoch time"
epNoStr:    .asciz "----------"
nmEpView:   .asciz "appEpochTimeView"
    .align  2

@ ================= Stopwatch laps =================
@ NEXT while running stores a lap (the stopwatch keeps running), DOWN cycles the laps on the
@ bottom row ("2: 0:12.3"), BACK or leaving the view clears them. Until the first lap the
@ bottom row is the stock time of day.

    .text
    .align  2
    .thumb_func
sw_now:                          @ -> r0 = stopwatch time in 0.1 s
    push    {r4, r5, lr}
    mrs     r5, PRIMASK
    cpsid   i
    ldr     r3, =SW_TIME
    ldrb    r0, [r3]             @ hours
    ldrb    r1, [r3, #1]         @ minutes
    ldrb    r2, [r3, #2]         @ seconds
    ldrb    r4, [r3, #3]         @ tenths
    msr     PRIMASK, r5
    movs    r3, #60
    muls    r0, r3, r0
    adds    r0, r0, r1
    muls    r0, r3, r0
    adds    r0, r0, r2
    movs    r3, #10
    muls    r0, r3, r0
    adds    r0, r0, r4
    pop     {r4, r5, pc}

    .thumb_func
sw_show:                         @ bottom row: time of day (mode Time) or the lap / split panel, redraw
    push    {r4, lr}
    ldr     r3, =SW_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #1
1:  ldr     r3, =SW_KIND
    strb    r0, [r3]
    ldr     r0, =swSel
    movs    r1, #1
    bl      panelSet
    movs    r0, #FIELD
    bl      notify
    pop     {r4, pc}

    .thumb_func
sw_clear:                        @ forget the laps / splits (the mode stays)
    movs    r0, #0
    ldr     r3, =SW_LN
    strb    r0, [r3]
    ldr     r3, =SW_LS
    strb    r0, [r3]
    bx      lr

    .thumb_func
sw_zero:                         @ -> r0 != 0 when the stopwatch is reset (stock state bit 6)
    ldr     r3, =SW_STATE
    ldrb    r0, [r3]
    movs    r1, #0x40
    ands    r0, r1
    bx      lr

    .thumb_func
sw_sync:                         @ reset anywhere (also BACK on the watch face): the laps go too
    push    {r4, lr}
    bl      sw_zero
    cmp     r0, #0
    beq     9f
    bl      sw_clear
9:  pop     {r4, pc}

    .thumb_func
sw_enter:                        @ 0x01: stock enter, then the bottom row (may arrive more than once)
    push    {r4, lr}
    mov     r4, r0
    bl      SW_K_ENTER
    mov     r4, r0
    bl      sw_sync
    bl      sw_show
    mov     r0, r4
    pop     {r4, pc}

    .thumb_func
sw_lap:                          @ NEXT while running: store the time (lap and split share it)
    push    {r4, r5, lr}
    ldr     r3, =SW_STATE
    ldrb    r0, [r3]
    lsls    r0, r0, #24
    bpl     9f                   @ not running: nothing
    ldr     r3, =SW_MODE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f                   @ mode Time: nothing
    ldr     r4, =SW_LN
    ldrb    r5, [r4]
    cmp     r5, #SW_LMAX
    bhs     9f                   @ full
    bl      sw_now
    lsls    r1, r5, #2
    ldr     r3, =SW_LAPS
    str     r0, [r3, r1]         @ stopwatch time at this mark
    ldr     r3, =SW_LS           @ show the new one
    strb    r5, [r3]
    adds    r5, r5, #1
    strb    r5, [r4]
    bl      sw_show
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
sw_dn:                           @ DOWN: reset -> mode Time / Lap / Split, else the next lap / split
    push    {r4, lr}
    bl      sw_sync
    bl      sw_zero
    cmp     r0, #0
    beq     2f
    ldr     r3, =SW_MODE
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, #3
    blo     1f
    movs    r0, #0
1:  strb    r0, [r3]
    bl      sw_show
    b       9f
2:  ldr     r3, =SW_LN
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     9f
    ldr     r3, =SW_LS
    ldrb    r0, [r3]
    adds    r0, r0, #1
    cmp     r0, r1
    blo     3f
    movs    r0, #0
3:  strb    r0, [r3]
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
sw_up_long:                      @ hold UP: stop if running, reset, laps / splits gone
    push    {r4, lr}
    mov     r4, r0
    bl      up_spin_stop
    ldr     r3, =SW_STATE
    ldrb    r0, [r3]
    lsls    r0, r0, #24
    bpl     1f
    mov     r0, r4               @ running: the stock UP stops it (with its beep)
    movs    r1, #0x41
    bl      SW_K_UP
1:  bl      sw_zero
    cmp     r0, #0
    bne     2f
    mov     r0, r4               @ stopped with a time: the stock BACK resets it and stays
    movs    r1, #0x59
    bl      SW_K_BACK
2:  bl      sw_clear
    bl      sw_show
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
sw_back:                         @ BACK always leaves; time, laps and splits stay (reset = hold UP)
    push    {r4, lr}
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
sw_lap_r:                        @ T_FN: "L2 0:12.3" / "S2 1:02:03", without marks "Lap" / "Split"
    push    {r4, r5, r6, lr}
    ldr     r3, =SW_MODE
    ldrb    r6, [r3]
    ldr     r3, =SW_LN
    ldrb    r1, [r3]
    cmp     r1, #0
    bne     4f
    ldr     r0, =swLapStr
    cmp     r6, #2
    bne     5f
    ldr     r0, =swSplitStr
5:  bl      ae_puts
    pop     {r4, r5, r6, pc}
4:  ldr     r3, =SW_LS
    ldrb    r4, [r3]
    cmp     r4, r1
    blo     1f
    movs    r4, #0
1:  movs    r0, #'L'
    cmp     r6, #2
    bne     6f
    movs    r0, #'S'
6:  bl      putChar
    adds    r0, r4, #1
    movs    r1, #1
    bl      pnum
    movs    r0, #' '
    bl      putChar
    lsls    r4, r4, #2
    ldr     r3, =SW_LAPS
    ldr     r0, [r3, r4]
    cmp     r6, #2
    beq     7f                   @ split: the time itself
    cmp     r4, #0
    beq     7f
    subs    r4, r4, #4           @ lap: minus the previous mark
    ldr     r1, [r3, r4]
    subs    r0, r0, r1
7:  movs    r1, #10
    bl      divmod
    movs    r5, r1               @ tenths
    ldr     r1, =3600
    bl      divmod
    movs    r4, r1               @ seconds within the hour
    cmp     r0, #0
    beq     2f
    movs    r1, #1               @ H:MM:SS
    bl      pnum
    movs    r0, #':'
    bl      putChar
    movs    r0, r4
    movs    r1, #60
    bl      divmod
    movs    r4, r1
    movs    r1, #2
    bl      pnum
    movs    r0, #':'
    bl      putChar
    movs    r0, r4
    movs    r1, #2
    bl      pnum
    pop     {r4, r5, r6, pc}
2:  movs    r0, r4               @ M:SS.t
    movs    r1, #60
    bl      divmod
    movs    r4, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #':'
    bl      putChar
    movs    r0, r4
    movs    r1, #2
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    movs    r0, r5
    movs    r1, #1
    bl      pnum
    pop     {r4, r5, r6, pc}

    .align  2
    .ltorg

    .global swLower, swKeysRef
swLower:    .word 2, nmSwLower, swLowList, 4
swLowList:  .word SW_ARROWS, swSel, PNL_RING_IND, spcPanel     @ + the long-press circle (hold UP)
swSel:      .word 3, nmSwSel, swSelList, 2, SW_SELI, SW_KIND
swSelList:  .word SW_TIME_PNL, 0, swLapP, 1
    TXTP swLapP, FIELD, STY_TPL_BOTTOM, T_FN, sw_lap_r
swKeysRef:  .word swKeys, SW_KEYS_N + 8
swKeys:
    .word sw_enter, 0x01
    .word SW_K_EXIT|1, 0x04
    .word up_spin_stop, 0x04
    .word sw_up_press, 0x40
    .word sw_back, 0x59
    .word sw_lap,  0x51
    .word sw_dn,   0x49
    .word sw_up_long, 0x44
    .incbin "gen/sw_keys.bin"
swLapStr:   .asciz "Lap"
swSplitStr: .asciz "Split"
    .align  2

@ ================= Apps > Tide wave =================
@ Semidiurnal (M2) tide from one known high tide: period 12 h 25 min 14 s = 745.24 min.
@ Middle: one period of the curve around now (or the browsed event) with a dot, height scaled
@ by the moon (spring tides ~1.5 days after new / full moon, neap after the quarters).
@ Bottom: "High 14:32" / "Low 20:45"; UP/DOWN browse the events, the top shows their date.
@ NEXT switches to the heights: the event's in the middle, the level now on top (m / ft as the altitude).
@ Hold NEXT sets the reference high tide (day, month, hour, minute; this or last year) and its high / low water.

    .equ TD_P,       74524            @ M2 period in 0.01 min
    .equ TD_H,       37262            @ half period
    .equ TD_SYN,     42524            @ synodic month in min
    .equ TD_MOON0,   10454            @ new moon 2000-01-06 18:14 + 1.5 days lag, min since 2000
    .equ TD_XL,      3                @ graph: columns 3..47, centre 25
    .equ TD_YC,      16               @ graph centre row, height up to +-5: with the dot rows 10..22 of 9..22 (23 = mode line)
    .equ TD_HMIN,    -1000            @ heights in cm
    .equ TD_HMAX,    2000

    .text
    .align  2
    .thumb_func
now2k:                           @ -> r0 = local minutes since 2000-01-01, 0 if the clock is unset
    push    {r4, lr}
    ldr     r4, =TIME
    ldrh    r0, [r4]
    ldrb    r1, [r4, #2]
    ldrb    r2, [r4, #3]
    bl      days70
    ldr     r1, =10957
    subs    r0, r0, r1
    bmi     8f
    ldr     r1, =1440
    muls    r0, r1, r0
    ldrb    r1, [r4, #4]
    movs    r2, #60
    muls    r1, r2, r1
    adds    r0, r0, r1
    ldrb    r1, [r4, #5]
    adds    r0, r0, r1
    pop     {r4, pc}
8:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
td_r:                            @ -> r0 = phase of now in 0.01 min after a high tide (0..TD_P-1), r1 = now
    push    {r4, r5, lr}
    bl      now2k
    mov     r4, r0
    ldr     r3, =TD_REF
    ldr     r1, [r3]
    subs    r0, r4, r1
    bmi     2f
    movs    r1, #100
    muls    r0, r1, r0
    ldr     r1, =TD_P
    bl      divmod
    mov     r0, r1
    b       9f
2:  negs    r0, r0               @ reference in the future: count back
    movs    r1, #100
    muls    r0, r1, r0
    ldr     r1, =TD_P
    bl      divmod
    ldr     r0, =TD_P
    subs    r0, r0, r1
    ldr     r1, =TD_P
    cmp     r0, r1
    blo     9f
    movs    r0, #0
9:  mov     r1, r4
    pop     {r4, r5, pc}

    .thumb_func
td_ref:                          @ -> r0 = 0 when there is no tide to count from; r3 = &TD_REF
    push    {lr}
    bl      k_td_db
    cmp     r0, #0
    bne     1f
    ldr     r3, =TD_REF
    ldr     r0, [r3]
1:  pop     {pc}

    .thumb_func
td_evdb:                         @ td_event from the database
    mov     r0, r6
    bl      k_td_event
    lsrs    r1, r0, #31
    lsls    r0, r0, #1
    lsrs    r0, r0, #1
    pop     {r4, r5, r6, pc}

    .thumb_func
td_event:                        @ r0 = event index -> r0 = its local minute since 2000, r1 = 0 high / 1 low
    push    {r4, r5, r6, lr}
    mov     r6, r0
    bl      k_td_db
    cmp     r0, #0
    bne     td_evdb
    bl      td_r
    mov     r5, r1               @ now
    ldr     r2, =TD_H
    movs    r4, #1               @ first event a low tide (rising half done)
    cmp     r0, r2
    blo     1f
    lsls    r2, r2, #1           @ falling half: the next is a high tide
    movs    r4, #0
1:  subs    r0, r2, r0           @ 0.01 min to the first event
    ldr     r2, =TD_H
    muls    r2, r6, r2
    adds    r0, r0, r2
    movs    r1, #100
    bl      divmod
    adds    r0, r5, r0
    movs    r1, #1
    ands    r1, r6
    eors    r1, r4
    pop     {r4, r5, r6, pc}

    .thumb_func
td_amp:                          @ r0 = minute -> r0 = curve height 2 (neap) .. 5 (spring) rows
    push    {lr}
    bl      td_rng
    movs    r1, #150
    bl      divmod
    pop     {pc}

    .thumb_func
td_rng:                          @ r0 = minute -> r0 = relative tidal range 317 (neap) .. 825 (spring)
    push    {r4, lr}
    ldr     r1, =TD_MOON0
    subs    r0, r0, r1
    bpl     1f
    ldr     r1, =TD_SYN
    adds    r0, r0, r1
1:  ldr     r1, =TD_SYN
    bl      divmod
    lsls    r0, r1, #7           @ age * 128 / synodic month = twice the moon phase in 64ths
    ldr     r1, =TD_SYN
    bl      divmod
    movs    r1, #63
    ands    r0, r1
    ldr     r3, =tdCos
    ldrsb   r0, [r3, r0]
    lsls    r0, r0, #1
    ldr     r1, =571
    adds    r0, r0, r1
    pop     {r4, pc}

    .thumb_func
td_level:                        @ r0 = minute, r1 = cos * 16 (+-2032, 2032 = high water) -> r0 = level in cm
    push    {r4, r5, r6, lr}
    mov     r4, r1
    mov     r5, r0
    bl      k_td_db
    cmp     r0, #0
    beq     1f
    mov     r0, r5
    bl      k_td_level
    pop     {r4, r5, r6, pc}
1:  mov     r0, r5
    bl      td_rng
    mov     r5, r0
    ldr     r3, =TD_REF
    ldr     r0, [r3]
    bl      td_rng
    mov     r1, r0               @ range at the reference tide
    ldr     r3, =TD_HI
    movs    r0, #0
    ldrsh   r2, [r3, r0]
    movs    r0, #2
    ldrsh   r3, [r3, r0]
    adds    r6, r2, r3
    subs    r0, r2, r3
    muls    r0, r5, r0           @ full range then, cm (up to 78 m)
    bl      divmod
    muls    r0, r4, r0
    ldr     r1, =2032
    muls    r6, r1, r6
    adds    r0, r0, r6           @ (range * cos + high + low) / 2, in 1/4064
    ldr     r1, =4064*8192+2032
    adds    r0, r0, r1           @ positive for divmod, rounded
    ldr     r1, =4064
    bl      divmod
    ldr     r1, =8192
    subs    r0, r0, r1
    pop     {r4, r5, r6, pc}

    .thumb_func
td_hset:                         @ -> r0 = 1 if the heights and the tide are set (flags too)
    push    {lr}
    bl      td_ref
    cmp     r0, #0
    beq     9f
    bl      now2k
    cmp     r0, #0
    beq     9f
    bl      k_td_db              @ the database knows the heights
    cmp     r0, #0
    bne     9f
    ldr     r3, =TD_HI
    ldrh    r0, [r3]
    ldrh    r1, [r3, #2]
    subs    r0, r0, r1
    beq     9f
    movs    r0, #1
9:  cmp     r0, #0
    pop     {pc}

    .thumb_func
td_now:                          @ -> r0 = level now, cm
    push    {r4, r5, lr}
    bl      k_td_db
    cmp     r0, #0
    beq     1f
    bl      now2k
    bl      k_td_level
    pop     {r4, r5, pc}
1:
    bl      td_r
    mov     r5, r1
    lsls    r0, r0, #10
    ldr     r1, =TD_P
    bl      divmod               @ 0..1023
    lsrs    r1, r0, #4
    ldr     r3, =tdCos
    ldrsb   r4, [r3, r1]
    adds    r1, r1, #1
    movs    r2, #63
    ands    r1, r2
    ldrsb   r1, [r3, r1]
    subs    r1, r1, r4
    lsls    r0, r0, #28
    lsrs    r0, r0, #28
    muls    r1, r0, r1           @ between two table entries
    lsls    r4, r4, #4
    adds    r1, r1, r4
    mov     r0, r5
    bl      td_level
    pop     {r4, r5, pc}

    .thumb_func
td_c2t:                          @ r0 = cm (signed) -> r0 = tenths of the altitude unit (signed)
    push    {r4, lr}
    asrs    r4, r0, #31
    eors    r0, r4
    subs    r0, r0, r4
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     1f
    adds    r0, r0, #5
    movs    r1, #10
    b       2f
1:  movs    r1, #125             @ 0.1 ft = 3.048 cm
    muls    r0, r1, r0
    adds    r0, #190
    ldr     r1, =381
2:  bl      divmod
    eors    r0, r4
    subs    r0, r0, r4
    pop     {r4, pc}

    .thumb_func
td_t2c:                          @ r0 = tenths of the altitude unit (signed) -> r0 = cm (signed)
    push    {r4, lr}
    asrs    r4, r0, #31
    eors    r0, r4
    subs    r0, r0, r4
    ldr     r3, =ALT_UNIT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     1f
    movs    r1, #10
    muls    r0, r1, r0
    b       2f
1:  ldr     r1, =381
    muls    r0, r1, r0
    adds    r0, #62
    movs    r1, #125
    bl      divmod
2:  eors    r0, r4
    subs    r0, r0, r4
    pop     {r4, pc}

    .thumb_func
td_hput:                         @ r0 = cm: print "3.4" / "-0.2" in the altitude unit
    push    {r4, lr}
    bl      td_c2t
    mov     r4, r0
    bpl     1f
    rsbs    r4, r4, #0
    movs    r0, #'-'
    bl      putChar
1:  mov     r0, r4
    movs    r1, #1
    bl      pdec
    pop     {r4, pc}

    .thumb_func
td_draw:                         @ from ring_draw_hook: clear the old points, compute and draw the new ones
    push    {r4, r5, r6, r7, lr}
    ldr     r3, =TD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     0f
    pop     {r4, r5, r6, r7, pc} @ heights: nothing to draw (td_next wiped the curve)
0:
    ldr     r0, =tdRing
    movs    r1, #0
    movs    r2, #TD_NP
    movs    r3, #1
    bl      RING_ARC
    movs    r7, #0               @ phase 0..1023 at the centre
    movs    r6, #0               @ height
    bl      td_ref
    cmp     r0, #0
    beq     3f                   @ no reference: flat line
    bl      now2k
    cmp     r0, #0
    beq     3f
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      k_td_db
    cmp     r0, #0
    beq     11f
    bl      now2k
    mov     r4, r0
    b       3f
11: bl      td_r                 @ now
    mov     r4, r1
    lsls    r0, r0, #10
    ldr     r1, =TD_P
    bl      divmod
    mov     r7, r0
    b       2f
1:  bl      td_event             @ browsed event: high or low in the centre
    mov     r4, r0
    lsls    r7, r1, #9           @ low = 512
2:  mov     r0, r4
    bl      td_amp
    mov     r6, r0
3:  ldr     r5, =TD_PTS
    bl      td_ref
    cmp     r0, #0
    beq     31f
    bl      k_td_db
    cmp     r0, #0
    beq     31f
    mov     r7, r4               @ database: the minute in the centre
    movs    r4, #0
41: movs    r0, r4               @ 745 min in 44 columns
    subs    r0, #22
    ldr     r1, =TD_P/44
    muls    r0, r1
    movs    r1, #100
    bl      sdiv
    adds    r0, r0, r7
    bl      k_td_row
    movs    r1, #TD_YC
    subs    r1, r1, r0
    adds    r0, r4, #TD_XL
    strb    r0, [r5]
    strb    r1, [r5, #1]
    adds    r5, r5, #2
    adds    r4, r4, #1
    cmp     r4, #45
    blo     41b
    b       42f
31: movs    r4, #0               @ column
4:  movs    r0, r4
    lsls    r0, r0, #10
    movs    r1, #44
    bl      divmod
    adds    r0, r0, r7
    movs    r1, #128
    lsls    r1, r1, #2           @ +512: column 22 is the centre
    adds    r0, r0, r1
    lsrs    r0, r0, #4
    movs    r1, #63
    ands    r0, r1
    ldr     r3, =tdCos
    ldrsb   r0, [r3, r0]
    muls    r0, r6, r0
    ldr     r1, =1016+63         @ round(cos * height / 127), kept positive for divmod
    adds    r0, r0, r1
    movs    r1, #127
    bl      divmod
    movs    r1, #TD_YC+8
    subs    r1, r1, r0           @ y
    adds    r0, r4, #TD_XL       @ x
    strb    r0, [r5]
    strb    r1, [r5, #1]
    adds    r5, r5, #2
    adds    r4, r4, #1
    cmp     r4, #45
    blo     4b
42: ldr     r3, =TD_PTS+22*2+1   @ the dot: 8 pixels around the centre point
    ldrb    r2, [r3]
    ldr     r6, =tdDot
    movs    r4, #0
5:  movs    r1, #0
    ldrsb   r0, [r6, r1]
    movs    r1, #1
    ldrsb   r1, [r6, r1]
    adds    r0, r0, #TD_XL+22
    adds    r1, r1, r2
    strb    r0, [r5]
    strb    r1, [r5, #1]
    adds    r5, r5, #2
    adds    r6, r6, #2
    adds    r4, r4, #1
    cmp     r4, #8
    blo     5b
    ldr     r0, =tdRing
    movs    r1, #0
    movs    r2, #TD_NP
    movs    r3, #0
    bl      RING_ARC
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
td_mlen:                         @ r0 = year, r1 = month 1..12 -> r0 = days in the month
    ldr     r3, =tdMonLen
    subs    r2, r1, #1
    ldrb    r2, [r3, r2]
    cmp     r1, #2
    bne     1f
    lsls    r0, r0, #30
    bne     1f
    adds    r2, r2, #1
1:  mov     r0, r2
    bx      lr

    .thumb_func
td_hm:                           @ r0 = minute since 2000 -> "14:32" / "2:32pm"
    push    {r4, lr}
    ldr     r1, =1440
    bl      divmod
    mov     r0, r1
    movs    r1, #60
    bl      divmod
    bl      clk_hm
    pop     {r4, pc}

    .thumb_func
td_dm:                           @ r0 = day, r1 = month, Date format: "22.12." / month first "12.22" (as mem_dt)
    push    {r4, r5, lr}
    mov     r4, r1
    ldr     r3, =DATE_FMT
    ldrb    r5, [r3]
    cmp     r5, #1
    bne     1f
    mov     r4, r0
    mov     r0, r1
1:  movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r4
    movs    r1, #1
    bl      pnum
    cmp     r5, #1
    beq     2f
    movs    r0, #'.'
    bl      putChar
2:  pop     {r4, r5, pc}

    .thumb_func
tde_fld:                         @ r0 = step 0..3 -> r0 = its value in TD_ED: day, month, hour, minute; month first by Date format
    cmp     r0, #2
    bhs     1f
    ldr     r3, =DATE_FMT
    ldrb    r3, [r3]
    cmp     r3, #1
    bne     1f
    movs    r3, #1
    eors    r0, r3
1:  bx      lr

    .thumb_func
td_title_r:                      @ T_FN: "Tide wave", or "Tue 22.12." for an event on another day
    push    {r4, r5, r6, r7, lr}
    bl      td_ref
    cmp     r0, #0
    beq     8f
    bl      now2k
    cmp     r0, #0
    beq     8f
    ldr     r1, =1440
    bl      divmod
    mov     r7, r0               @ today
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    bl      td_event
    ldr     r1, =1440
    bl      divmod
    mov     r6, r0               @ event day
    subs    r4, r6, r7
    beq     8f
    cmp     r4, #40
    bhi     8f
    ldr     r1, =10957+4         @ weekday: 1970-01-01 was a Thursday
    adds    r0, r6, r1
    movs    r1, #7
    bl      divmod
    lsls    r1, r1, #2
    ldr     r3, =tdWdays
    ldr     r0, [r3, r1]
    bl      ae_puts
    movs    r0, #' '
    bl      putChar
    ldr     r3, =TIME            @ today + r4 days
    ldrb    r5, [r3, #3]         @ day
    ldrb    r6, [r3, #2]         @ month
    ldrh    r7, [r3]             @ year
1:  adds    r5, r5, #1
    mov     r0, r7
    mov     r1, r6
    bl      td_mlen
    cmp     r5, r0
    bls     2f
    movs    r5, #1
    adds    r6, r6, #1
    cmp     r6, #12
    bls     2f
    movs    r6, #1
    adds    r7, r7, #1
2:  subs    r4, r4, #1
    bne     1b
    mov     r0, r5
    mov     r1, r6
    bl      td_dm
    pop     {r4, r5, r6, r7, pc}
8:  ldr     r3, =TD_PG           @ heights page: "Now 3.4m"
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     7f
    bl      td_hset
    beq     7f
    ldr     r0, =tdNowStr
    bl      ae_puts
    bl      td_now
    bl      td_hput
    bl      alt_u_r
    pop     {r4, r5, r6, r7, pc}
7:  bl      k_td_name            @ the harbour, or "Tide wave"
    pop     {r4, r5, r6, r7, pc}

    .align  2
    .ltorg

    .thumb_func
td_big_r:                        @ T_FN: heights page: water level of the event, big
    push    {r4, lr}
    ldr     r3, =TD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      td_hset
    beq     8f
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    bl      td_event
    ldr     r2, =2032
    cmp     r1, #0
    beq     1f
    rsbs    r2, r2, #0
1:  mov     r1, r2
    bl      td_level
    bl      td_hput
    pop     {r4, pc}
8:  ldr     r0, =tdNoStr
    bl      ae_puts
9:  pop     {r4, pc}

    .thumb_func
td_unit_r:                       @ T_FN: its unit
    push    {lr}
    ldr     r3, =TD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      alt_u_r
9:  pop     {pc}

    .thumb_func
td_bot_r:                        @ T_FN: "High 14:32" / "Low 20:45", "Hold NEXT" (to set) without a tide or heights
    push    {r4, lr}
    ldr     r3, =TD_PG
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     2f
    bl      td_hset
    beq     8f
2:
    bl      td_ref
    cmp     r0, #0
    beq     8f
    bl      now2k
    cmp     r0, #0
    beq     8f
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    bl      td_event
    mov     r4, r0
    ldr     r0, =tdHighStr
    cmp     r1, #0
    beq     1f
    ldr     r0, =tdLowStr
1:  bl      ae_puts
    mov     r0, r4
    bl      td_hm
    pop     {r4, pc}
8:  ldr     r0, =tdSetStr
    bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
td_redraw:
    push    {r4, lr}
    movs    r0, #FIELD
    bl      notify
    pop     {r4, pc}

    .thumb_func
td_enter:
    push    {r4, lr}
    ldr     r3, =TD_E
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =TD_POS
    strb    r0, [r3]
    bl      td_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
td_exit:                         @ leaving (BACK, editor, hold BACK): wipe the graph points, the menu draws only its own boxes
    push    {r4, lr}
    bl      lr_hold_end
    ldr     r0, =tdRing
    movs    r1, #0
    movs    r2, #TD_NP
    movs    r3, #1
    bl      RING_ARC
    movs    r0, #0
    pop     {r4, pc}

    .thumb_func
td_up:                           @ earlier event
    push    {r4, lr}
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    subs    r0, r0, #1
    strb    r0, [r3]
    bl      td_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
td_dn:                           @ later event
    push    {r4, lr}
    bl      td_ref
    cmp     r0, #0
    beq     9f
    ldr     r3, =TD_E
    ldrb    r0, [r3]
    cmp     r0, #TD_EMAX
    bhs     9f
    adds    r0, r0, #1
    strb    r0, [r3]
    bl      td_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
td_press:                        @ NEXT down: circle for the editor
    push    {lr}
    ldr     r3, =DOWN_HOLD
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    bl      held_mask
    cmp     r0, #2               @ NEXT alone; crown_chk_hook asks the same in state 0
    bne     9f
    bl      gl_start
9:  movs    r0, #1
    pop     {pc}

    .thumb_func
td_next:                         @ NEXT short: graph <-> heights
    push    {r4, lr}
    bl      td_exit
    ldr     r3, =TD_PG
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    bl      td_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
td_set:                          @ hold NEXT: high-tide editor
    push    {r4, lr}
    bl      lr_hold_end
    ldr     r0, =pkTView         @ Manual (goes on to the editor) or a harbour
    bl      openView
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
td_tick:                         @ 1 s: redraw Tide wave every minute while it is the top view
    push    {r4, lr}
    ldr     r3, =TIME
    ldrb    r0, [r3, #6]
    cmp     r0, #0
    bne     9f
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    sxtb    r1, r1
    cmp     r1, #0
    ble     9f
    lsls    r1, r1, #2
    ldr     r3, =VIEW_STACK
    ldr     r1, [r3, r1]
    ldr     r3, =tdView
    cmp     r1, r3
    bne     9f
    bl      td_redraw
9:  pop     {r4, pc}

    .align  2
    .ltorg

@ ---- high-tide editor ----

    .thumb_func
tde_enter:
    push    {r4, lr}
    ldr     r3, =TIME            @ start from today and now
    ldr     r2, =TD_ED
    ldrb    r0, [r3, #3]
    strb    r0, [r2]
    ldrb    r0, [r3, #2]
    strb    r0, [r2, #1]
    ldrb    r0, [r3, #4]
    strb    r0, [r2, #2]
    ldrb    r0, [r3, #5]
    strb    r0, [r2, #3]
    ldr     r3, =TD_HI
    ldr     r0, [r3]
    ldr     r3, =TD_EDH
    str     r0, [r3]
    ldr     r3, =TD_STEP
    movs    r0, #0
    strb    r0, [r3]
    bl      hb_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
tde_hadj:                        @ steps 4, 5: r2 = 1 up / 0 down: high / low water by 0.1, held faster
    push    {r4, r5, lr}
    ldr     r3, =TD_STEP
    ldrb    r5, [r3]
    ldr     r4, =TD_EDH
    movs    r0, #1
    cmp     r2, #0
    bne     1f
    rsbs    r0, r0, #0
1:  bl      hold_mul
    mov     r2, r0
    cmp     r5, #4
    beq     2f
    adds    r4, r4, #2
2:  movs    r0, #0
    ldrsh   r0, [r4, r0]
    push    {r2}
    bl      td_c2t
    pop     {r2}
    adds    r0, r0, r2
    bl      td_t2c
    ldr     r1, =TD_HMAX
    cmp     r5, #4
    beq     3f
    subs    r3, r4, #2           @ low water: not above the high water
    movs    r1, #0
    ldrsh   r1, [r3, r1]
3:  cmp     r0, r1
    ble     4f
    mov     r0, r1
4:  ldr     r1, =TD_HMIN
    cmp     r0, r1
    bge     5f
    mov     r0, r1
5:  strh    r0, [r4]
    bl      hb_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
tde_up:
    movs    r2, #1
    b       tde_adj
    .thumb_func
tde_down:
    movs    r2, #0
    .thumb_func
tde_adj:                         @ r2 = 1 up / 0 down; day 1..31, month 1..12, hour 0..23, minute 0..59
    ldr     r3, =TD_STEP
    ldrb    r0, [r3]
    cmp     r0, #3
    bhi     tde_hadj
    push    {r4, r5, lr}
    bl      tde_fld
    mov     r1, r0
    ldr     r3, =tdLims
    lsls    r4, r1, #1
    adds    r4, r3, r4
    ldrb    r5, [r4]             @ min
    ldrb    r4, [r4, #1]         @ max
    ldr     r3, =TD_ED
    adds    r3, r3, r1
    ldrb    r0, [r3]
    cmp     r0, r5
    blo     6f
    cmp     r0, r4
    bls     5f
6:  mov     r0, r5
5:  cmp     r2, #0
    beq     2f
    cmp     r0, r4
    blo     3f
    mov     r0, r5
    b       4f
3:  adds    r0, r0, #1
    b       4f
2:  cmp     r0, r5
    bhi     7f
    mov     r0, r4
    b       4f
7:  subs    r0, r0, #1
4:  strb    r0, [r3]
    bl      hb_redraw
    bl      blinkHold
    movs    r0, #1
    pop     {r4, r5, pc}

    .align  2
    .ltorg

    .thumb_func
tde_mins:                        @ r0 = year -> r0 = TD_ED as minutes since 2000 (day clamped), 0 if invalid
    push    {r4, r5, lr}
    mov     r4, r0
    ldr     r5, =TD_ED
    ldrb    r1, [r5, #1]
    bl      td_mlen
    ldrb    r2, [r5]
    cmp     r2, r0
    bls     1f
    mov     r2, r0
1:  mov     r0, r4
    ldrb    r1, [r5, #1]
    bl      days70
    ldr     r1, =10957
    subs    r0, r0, r1
    bmi     8f
    ldr     r1, =1440
    muls    r0, r1, r0
    ldrb    r1, [r5, #2]
    movs    r2, #60
    muls    r1, r2, r1
    adds    r0, r0, r1
    ldrb    r1, [r5, #3]
    adds    r0, r0, r1
    pop     {r4, r5, pc}
8:  movs    r0, #0
    pop     {r4, r5, pc}

    .thumb_func
tde_next:
    push    {r4, r5, lr}
    ldr     r4, =TD_STEP
    ldrb    r0, [r4]
    cmp     r0, #5
    bhs     5f
    adds    r0, r0, #1
    strb    r0, [r4]
    cmp     r0, #5
    bne     4f
    ldr     r3, =TD_EDH          @ low water starts at most at the high one
    movs    r1, #0
    ldrsh   r1, [r3, r1]
    movs    r2, #2
    ldrsh   r2, [r3, r2]
    cmp     r2, r1
    ble     4f
    strh    r1, [r3, #2]
4:  bl      hb_redraw
    b       9f
5:  ldr     r3, =TIME            @ this year, or last year if that is still to come
    ldrh    r5, [r3]
    mov     r0, r5
    bl      tde_mins
    mov     r4, r0
    bl      now2k
    cmp     r4, r0
    bls     6f
    subs    r0, r5, #1
    bl      tde_mins
    mov     r4, r0
6:  cmp     r4, #0
    beq     7f
    ldr     r3, =TD_REF
    str     r4, [r3]
    ldr     r0, =tdRec
    bl      persSave
    ldr     r3, =TD_EDH          @ an EEPROM write only for changed heights
    ldr     r0, [r3]
    ldr     r3, =TD_HI
    ldr     r1, [r3]
    cmp     r0, r1
    beq     8f
    str     r0, [r3]
    ldr     r0, =tdhRec
    bl      persSave
8:
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
7:  bl      goBack
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
tde_back:
    push    {r4, lr}
    ldr     r3, =TD_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      goBack
    b       9f
1:  subs    r0, r0, #1
    strb    r0, [r3]
    bl      hb_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
tde_mid_r:                       @ T_FN: "22.12." (day, month), "14:32" (hour, minute) or "3.4" (high, low water)
    push    {r4, lr}
    ldr     r4, =TD_ED
    ldr     r3, =TD_STEP
    ldrb    r0, [r3]
    cmp     r0, #4
    blo     3f
    ldr     r3, =TD_EDH
    subs    r0, r0, #4
    lsls    r0, r0, #1
    ldrsh   r0, [r3, r0]
    bl      td_hput
    pop     {r4, pc}
3:
    cmp     r0, #2
    bhs     1f
    ldrb    r0, [r4]
    ldrb    r1, [r4, #1]
    bl      td_dm
    pop     {r4, pc}
1:  ldrb    r0, [r4, #2]
    movs    r1, #2
    ldr     r3, =TIME_FMT
    ldrb    r2, [r3]
    cmp     r2, #1
    beq     2f
    bl      h12                  @ am / pm is in the bottom line
    movs    r1, #1
2:  bl      pnum
    movs    r0, #':'
    bl      putChar
    ldrb    r0, [r4, #3]
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
tde_bot_r:                       @ T_FN: what is being set
    push    {r4, lr}
    ldr     r3, =TD_STEP
    ldrb    r0, [r3]
    cmp     r0, #3
    bls     1f
    ldr     r0, =tdLvlStr        @ "Level m" / "Level ft"
    bl      ae_puts
    bl      alt_u_r
    pop     {r4, pc}
1:  bl      tde_fld
    lsls    r0, r0, #2
    ldr     r3, =tdeHints
    mov     r4, r0
    ldr     r0, [r3, r0]
    bl      ae_puts
    cmp     r4, #8               @ hour, minute: "Hour pm"
    blo     2f
    ldr     r3, =TIME_FMT
    ldrb    r1, [r3]
    cmp     r1, #1
    beq     2f
    movs    r0, #' '
    bl      putChar
    ldr     r3, =TD_ED
    ldrb    r0, [r3, #2]
    bl      ampm
2:  pop     {r4, pc}

    .thumb_func
tde_title_r:
    push    {r4, lr}
    ldr     r3, =TD_STEP
    ldrb    r1, [r3]
    ldr     r0, =tdHtStr
    cmp     r1, #5
    bne     1f
    ldr     r0, =tdLtStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
    .global boot_tide
boot_tide:
    push    {r4, lr}
    ldr     r0, =tdRec
    bl      persLoad
    ldr     r3, =TD_E
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =TD_STEP
    strb    r0, [r3]
    ldr     r3, =TD_POS
    strb    r0, [r3]
    ldr     r3, =TD_PTS          @ valid points for the first "clear old" pass
    movs    r1, #0
1:  movs    r0, #TD_XL+22
    strb    r0, [r3]
    movs    r0, #TD_YC
    strb    r0, [r3, #1]
    adds    r3, r3, #2
    adds    r1, r1, #1
    cmp     r1, #TD_NP
    blo     1b
    pop     {r4, pc}

    .align  2
    .ltorg

    .global tdView, tdEdView
tdView:     .word nmTdView, tdChildren, 7                 @ no automatic return
tdChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, tdPanel
    .word HND_KEYS,  0, tdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
tdKeysRef:  .word tdKeys, 11
tdKeys:
    .word td_enter, 0x01
    .word td_exit,  0x04
    .word td_press, 0x50
    .word td_next,  0x51
    .word td_set,   0x54
    .word td_up,    0x40
    .word td_up,    0x45
    .word td_dn,    0x48
    .word td_dn,    0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
tdPanel:    .word 2, nmTdView, tdList, 5
tdList:     .word tdTitleP, tdBig, tdUnit, tdGraph, tdBot      @ the graph after the texts: empty ones clear their boxes
    TXTP tdBig, FIELD, epStyBig, T_FN, td_big_r
    TXTP tdUnit, FIELD, tdStyUnit, T_FN, td_unit_r
    TXTP tdTitleP, FIELD, STY_TPL_TOP, T_FN, td_title_r
tdGraph:    .word 0, nmTdGraph, FIELD, tdGData
tdGData:    .word 8, tdRing, TD_NP << 8, TD_POS   @ the renderer stores the field value at +12: RAM only
    TXTP tdBot, FIELD, STY_TPL_BOTTOM, T_FN, td_bot_r
    .global tdRing
tdRing:     .word TD_NP, TD_PTS

tdEdView:   .word nmTdEdView, tdeChildren, 0x1e07
tdeChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, tdePanel
    .word HND_KEYS,  0, tdeKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
tdeKeysRef: .word tdeKeys, 9
tdeKeys:
    .word tde_enter, 0x01
    .word nap_exit,  0x04
    .word tde_next,  0x51
    .word tde_up,    0x40
    .word tde_up,    0x45
    .word tde_down,  0x48
    .word tde_down,  0x4d
    .word tde_back,  0x59
    .word cal_top,   0x5c
tdePanel:   .word 2, nmTdEdView, tdeList, 3
tdeList:    .word tdeTitleP, tdeMid, tdeBot
    TXTP tdeTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, tde_title_r
    TXTP tdeMid, FIELD, STY_TPL_BIG_MID, T_FN, tde_mid_r
    TXTP tdeBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, tde_bot_r
tdRec:      .word 4, TD_REF, tdDefault, EE_TIDE
tdDefault:  .word 0
    .global tdhRec
tdhRec:     .word 4, TD_HI, tdDefault, EE_TIDEH
tdWdays:    .word tdW0, tdW1, tdW2, tdW3, tdW4, tdW5, tdW6
tdeHints:   .word tdDayStr, tdMonStr, tdHourStr, tdMinStr
tdCos:      .byte 127,126,125,122,117,112,106,98,90,81,71,60,49,37,25,12,0,-12,-25,-37,-49,-60,-71,-81,-90,-98,-106,-112,-117,-122,-125,-126
            .byte -127,-126,-125,-122,-117,-112,-106,-98,-90,-81,-71,-60,-49,-37,-25,-12,0,12,25,37,49,60,71,81,90,98,106,112,117,122,125,126
tdDot:      .byte -1,-1, 0,-1, 1,-1, -1,0, 1,0, -1,1, 0,1, 1,1
tdMonLen:   .byte 31,28,31,30,31,30,31,31,30,31,30,31
tdLims:     .byte 1,31, 1,12, 0,23, 0,59
    .global tideStr
tideStr:    .asciz "Tide wave"
tdHighStr:  .asciz "High "
tdLowStr:   .asciz "Low "
tdSetStr:   .asciz "Hold NEXT"
tdHtStr:    .asciz "High tide"
tdLtStr:    .asciz "Low tide"
tdLvlStr:   .asciz "Level "
tdNowStr:   .asciz "Now "
tdNoStr:    .asciz "-.-"
tdDayStr:   .asciz "Day"
tdMonStr:   .asciz "Month"
tdHourStr:  .asciz "Hour"
tdMinStr:   .asciz "Minute"
tdW0:       .asciz "Sun"
tdW1:       .asciz "Mon"
tdW2:       .asciz "Tue"
tdW3:       .asciz "Wed"
tdW4:       .asciz "Thu"
tdW5:       .asciz "Fri"
tdW6:       .asciz "Sat"
nmTdView:   .asciz "appTideWaveView"
nmTdEdView: .asciz "appTideRefSettingView"
    .align  2
