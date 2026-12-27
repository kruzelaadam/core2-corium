@ ================= Corium 1.4.2 additions (included from corium.s) =================

    .text
    .align  2

    .thumb_func
    .global top_is
top_is:                          @ r0 = view -> r0 = 1 when it is the top of the view stack
    ldr     r3, =VIEW_SP
    ldrb    r1, [r3]
    sxtb    r1, r1
    cmp     r1, #0
    blt     8f
    lsls    r1, r1, #2
    ldr     r3, =VIEW_STACK
    ldr     r1, [r3, r1]
    cmp     r1, r0
    bne     8f
    movs    r0, #1
    bx      lr
8:  movs    r0, #0
    bx      lr

    .thumb_func
    .global c_tick
c_tick:                          @ 1 s from dst_main (main context)
    push    {r4, lr}
    bl      app_tick
    bl      fade_done
    bl      mem_tick
    bl      lv_bpa_tick
    bl      dt_dst_tick
    bl      lk_icon_tick
    ldr     r0, =cdRpView        @ Countdown repeat question: live time left
    bl      top_is
    cmp     r0, #0
    beq     9f
    movs    r0, #FIELD
    bl      notify
9:  ldr     r0, =pmView          @ pmView left without its own exit (hold BACK in the editor): forget its state
    bl      top_is
    cmp     r0, #0
    bne     8f
    ldr     r3, =PM_RET
    strb    r0, [r3]
    ldr     r3, =PM_ST
    strb    r0, [r3]
8:  ldr     r3, =AT_TON          @ Alarm tone preview still playing after its view was left some other way: stop it
    ldrb    r0, [r3]
    cmp     r0, #2
    bne     7f
    ldr     r0, =atView
    bl      top_is
    cmp     r0, #0
    bne     7f
    ldr     r3, =AT_TON
    strb    r0, [r3]
    ldr     r3, =SND_PAT         @ only while the player still runs one of our melodies (never cut a real alert)
    ldr     r0, [r3]
    ldr     r2, =atPats
    movs    r1, #0
6:  ldr     r3, [r2, r1]
    cmp     r3, r0
    beq     5f
    adds    r1, #4
    cmp     r1, #4*(AT_MAX+1)
    blo     6b
    b       7f
5:  bl      snd_stop
7:  bl      alt_tick
    pop     {r4, pc}

    .thumb_func
    .global boot_c
boot_c:                          @ from the settings load: 1.4.2 state
    push    {r4, lr}
    ldr     r0, =cdRec
    bl      persLoad
    ldr     r3, =CD_RPT
    ldrb    r0, [r3]
    cmp     r0, #1
    bls     1f
    movs    r0, #0
    strb    r0, [r3]
1:  movs    r0, #0
    ldr     r3, =CD_MISS
    strb    r0, [r3]
    movs    r0, #0xff
    ldr     r3, =RA_MIN
    strb    r0, [r3]
    ldr     r3, =ALM_BELL_POS
    strb    r0, [r3]
    ldr     r0, =bcRec
    bl      persLoad
    ldr     r0, =atRec
    bl      persLoad
    ldr     r3, =ATONE
    ldrb    r0, [r3]
    cmp     r0, #AT_MAX
    bls     3f
    movs    r0, #0
    strb    r0, [r3]
3:  movs    r0, #0
    ldr     r3, =AT_TON
    strb    r0, [r3]
    ldr     r0, =pmRec
    bl      persLoad
    ldr     r3, =PMODE
    ldrb    r0, [r3]
    cmp     r0, #1
    bls     1f
    movs    r0, #0
    strb    r0, [r3]
1:  movs    r0, #0
    ldr     r3, =PM_ST
    strb    r0, [r3]
    ldr     r3, =PM_RET
    strb    r0, [r3]
    ldr     r3, =BG_LOG          @ own baro log starts empty (stock samples until it fills)
    movs    r1, #0
2:  strh    r0, [r3]
    adds    r3, r3, #2
    adds    r1, r1, #1
    cmp     r1, #49
    blo     2b
    movs    r0, #0
    ldr     r3, =BC_STEP
    strb    r0, [r3]
    ldr     r3, =DSTZ            @ DST region: first boot after 1.2.4 takes the old On (EU) / Off
    ldrb    r0, [r3]
    cmp     r0, #3
    bls     2f
    ldr     r0, =dsRec
    bl      persLoad
    ldr     r3, =DSTV
    ldrb    r1, [r3]
    movs    r0, #1               @ old 0 = On -> EU
    cmp     r1, #0
    beq     3f
    movs    r0, #0               @ Off
3:  ldr     r3, =DSTZ
    strb    r0, [r3]
    ldr     r0, =dzRec
    bl      persSave
2:  bl      boot_d
    pop     {r4, pc}

@ ---- Tools > Countdown: Repeat (hold UP in the countdown screen) ----
@ With Repeat on the countdown does not stop at zero: it reloads the set time and keeps
@ running, rings as stock and asks "Countdown / Yes / No" like Snooze?. Yes (DOWN) keeps it
@ running, No (BACK) stops it. Unanswered it repeats up to Time-date > Snooze rep. times.

    .thumb_func
cd_halt:                         @ stop the countdown as the stock end does (timer, run flag, reload + state)
    push    {r4, lr}
    ldr     r0, =CD_TICK+1
    bl      TIMER_STOP
    bl      CD_STOP
    bl      CD_RELOAD
    movs    r0, #0
    ldr     r3, =CD_MISS
    strb    r0, [r3]
    pop     {r4, pc}

    .thumb_func
al_up:                           @ -> r0 and flags: an alarm rings on the screen now
    push    {lr}
    ldr     r0, =offView
    bl      top_is
    cmp     r0, #0
    bne     1f
    ldr     r0, =VIEW_SNOOZE
    bl      top_is
    cmp     r0, #0
1:  pop     {pc}

    .thumb_func
    .global cd_zero
cd_zero:                         @ replaces bl TIMER_STOP at zero and the two calls after it. An alarm that rings now goes on:
    push    {r4, lr}             @ the stock end would close it and its four beeps would replace the sound for good
    ldr     r3, =CD_RPT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    bl      cd_halt
    b       9f
1:  ldr     r3, =CD_SET          @ Repeat: time left = set time, the 1 s tick keeps running
    ldrb    r0, [r3]
    ldrb    r1, [r3, #1]
    ldr     r3, =CD_REM
    strb    r0, [r3]
    strb    r1, [r3, #1]
    movs    r0, #0x31
    bl      notify
    movs    r0, #0x32
    bl      notify
    ldr     r3, =CD_MISS         @ unanswered repeats, capped by Snooze rep.
    ldrb    r0, [r3]
    adds    r0, r0, #1
    strb    r0, [r3]
    ldr     r3, =SNZC
    ldrb    r1, [r3]
    cmp     r1, #11
    bls     2f
    movs    r1, #11
2:  adds    r1, r1, #1
    cmp     r0, r1
    bls     3f
    bl      cd_halt              @ nobody answered: stop
    ldr     r0, =cdRpView
    bl      top_is
    cmp     r0, #0
    beq     9f
    bl      goBack
    b       9f
3:  bl      al_up
    bne     9f
    ldr     r0, =cdRpView
    bl      top_is
    cmp     r0, #0
    bne     9f
    ldr     r0, =cdRpView
    bl      openView
9:  bl      al_up
    pop     {r4}
    pop     {r3}
    beq     10f
    adds    r3, #0x30636-0x30620  @ behind the beeps (build_corium.py checks the distances)
10: adds    r3, #0x30620-0x30618  @ behind the three calls
    bx      r3

    .thumb_func
cd_yes:                          @ NEXT: keep repeating (cd_rp_exit stops the sound)
    push    {r4, lr}
    movs    r0, #0
    ldr     r3, =CD_MISS
    strb    r0, [r3]
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
cd_no:                           @ BACK: stop the countdown
    push    {r4, lr}
    bl      cd_halt
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
cd_rp_exit:                      @ view closed: silence
    push    {r4, lr}
    bl      snd_stop
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
cd_rem_r:                        @ T_FN: time left "14:59"
    push    {r4, lr}
    ldr     r4, =CD_REM
    ldrb    r0, [r4]
    movs    r1, #2
    bl      pnum
    movs    r0, #':'
    bl      putChar
    ldrb    r0, [r4, #1]
    movs    r1, #2
    bl      pnum
    pop     {r4, pc}

    .thumb_func
cd_title_r:                      @ T_FN: countdown screen title "Countdown" / "Repeat"
    push    {r4, lr}
    ldr     r0, =cdStr
    ldr     r3, =CD_RPT
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    ldr     r0, =cdRepeatStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
cd_rq_r:                         @ T_FN: countdown repeat question title
    push    {r4, lr}
    ldr     r0, =cdRqStr
    bl      ae_puts
    pop     {r4, pc}

@ ---- hold UP in the stopwatch / countdown setting: the long-press circle (spinner state 5, UP alone) ----

@ ---- Crown spinner shown late: a short Light / DOWN / BACK tap no longer swaps the seconds ring for the spinner ----

    .thumb_func
    .global sel_spin
sel_spin:                        @ selector 0x76 (stock: ldrb r0,[r0]): spinner flag && CPROG >= hold_show (2 ticks, ~200 ms)
    ldrb    r0, [r0]
    cmp     r0, #0
    beq     1f
    push    {r2, lr}
    bl      hold_show
    ldr     r2, =CPROG
    ldrb    r2, [r2]
    movs    r0, #0
    cmp     r2, r1
    blo     2f
    movs    r0, #1
2:  pop     {r2, pc}
1:  bx      lr

    .thumb_func
    .global spin_tick_ntf
spin_tick_ntf:                   @ replaces bl NOTIFY(0x77) in the spinner tick: re-select 0x76 as well
    push    {r4, lr}
    bl      notify
    movs    r0, #0x76
    bl      notify
    bl      gl_spin_draw
    pop     {r4, pc}

    .thumb_func
    .global up_spin, up_spin_stop
up_spin:
    push    {r4, lr}
    ldr     r2, =DOWN_HOLD
    ldrb    r3, [r2]
    cmp     r3, #0
    bne     9f
    bl      held_mask
    cmp     r0, #HOLD_UP
    bne     9f
    ldr     r2, =DOWN_HOLD
    movs    r3, #5
    strb    r3, [r2]
    ldr     r2, =CPROG
    movs    r0, #0
    strb    r0, [r2]
    bl      crownStart
9:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
up_spin_stop:
    push    {r4, lr}
    ldr     r2, =DOWN_HOLD
    ldrb    r3, [r2]
    cmp     r3, #5
    bne     9f
    movs    r3, #0
    strb    r3, [r2]
    bl      crownStop
9:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
    .global sw_up_press
sw_up_press:                     @ UP down in the stopwatch: circle only when hold UP does something
    push    {r4, lr}
    ldr     r3, =SW_STATE
    ldrb    r0, [r3]
    movs    r1, #0xC0            @ running (bit 7) or not reset (bit 6 clear)
    ands    r0, r1
    cmp     r0, #0x40
    beq     9f
    bl      up_spin
9:  movs    r0, #0
    pop     {r4, pc}

    .thumb_func
cd_up_press:                     @ UP down in the countdown setting (not while editing): circle for Repeat
    push    {r4, lr}
    ldr     r3, =CD_EDIT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    bl      up_spin
9:  movs    r0, #0
    pop     {r4, pc}

    .align  2
    .ltorg

    .thumb_func
cd_up_long:                      @ hold UP in the countdown screen: paused -> reset, else Repeat on / off (not while editing)
    push    {r4, lr}
    bl      up_spin_stop
    ldr     r3, =CD_EDIT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r3, =CD_PAUSE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #0x59            @ the stock BACK of a paused countdown: reset to the set time
    movs    r1, #0
    bl      CD_K_BACK
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    b       9f
1:  ldr     r3, =CD_RPT
    ldrb    r0, [r3]
    movs    r1, #1
    eors    r0, r1
    strb    r0, [r3]
    movs    r0, #0
    ldr     r3, =CD_MISS
    strb    r0, [r3]
    ldr     r0, =cdRec
    bl      persSave
    ldr     r0, =beepPat
    movs    r1, #1
    movs    r2, #0
    bl      beep
    movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
cd_back:                         @ BACK in the countdown screen: paused -> leave, the time left stays (hold UP resets)
    push    {r4, r5, lr}
    mov     r4, r0
    mov     r5, r1
    ldr     r3, =CD_EDIT
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     1f
    ldr     r3, =CD_PAUSE
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #1
    ldr     r3, =CD_LEAVE
    strb    r0, [r3]
    bl      goBack
    movs    r0, #1
    pop     {r4, r5, pc}
1:  mov     r0, r4
    mov     r1, r5
    bl      CD_K_BACK
    pop     {r4, r5, pc}

    .thumb_func
cd_up:                           @ UP in the countdown screen: a start by hand clears the unanswered count
    push    {r4, r5, lr}
    mov     r4, r0
    mov     r5, r1
    movs    r0, #0
    ldr     r3, =CD_MISS
    strb    r0, [r3]
    mov     r0, r4
    mov     r1, r5
    bl      CD_K_UP
    pop     {r4, r5, pc}

    .align  2
    .ltorg

@ ---- General > Batt counter: months since the battery was changed; NEXT: menu (corium_h.s) with the date, the alarm and the maximum ----

    .thumb_func
bc_months:                       @ -> r0 = whole months since the change date, -1 if not set
    push    {r4, r5, lr}
    ldr     r4, =BC_DATE         @ day, month, year - 2000
    ldrb    r1, [r4, #1]
    cmp     r1, #1
    blo     8f
    cmp     r1, #12
    bhi     8f
    ldr     r3, =TIME
    ldrh    r0, [r3]
    ldr     r2, =2000
    subs    r0, r0, r2
    movs    r2, #12
    muls    r0, r2, r0
    ldrb    r2, [r3, #2]
    adds    r0, r0, r2           @ now in months
    ldrb    r2, [r4, #2]
    movs    r5, #12
    muls    r2, r5, r2
    adds    r2, r2, r1           @ change in months
    subs    r0, r0, r2
    ldrb    r1, [r3, #3]         @ the day of the month not reached yet: one less
    ldrb    r2, [r4]
    cmp     r1, r2
    bhs     1f
    subs    r0, r0, #1
1:  cmp     r0, #0
    bge     9f
    movs    r0, #0
9:  pop     {r4, r5, pc}
8:  movs    r0, #0
    mvns    r0, r0
    pop     {r4, r5, pc}

    .thumb_func
bc_enter:                        @ months shown (also back from the menu)
    movs    r0, #0
    b       1f
    .thumb_func
bc_exit:                         @ editor left
    movs    r0, #0
1:  push    {r4, lr}
    ldr     r3, =BC_STEP
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStop
    bl      hb_redraw
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
bc_ed_enter:                     @ Batt counter > Changed: from the saved date, or today
    push    {r4, r5, lr}
    ldr     r4, =BC_STEP
    ldr     r3, =BC_DATE
    ldr     r2, =BC_ED
    ldrb    r0, [r3, #1]
    cmp     r0, #0
    bne     1f
    ldr     r3, =TIME
    ldrb    r0, [r3, #3]
    strb    r0, [r2]
    ldrb    r0, [r3, #2]
    strb    r0, [r2, #1]
    ldrh    r0, [r3]
    ldr     r1, =2000
    subs    r0, r0, r1
    strb    r0, [r2, #2]
    b       3f
1:  ldrb    r0, [r3]
    strb    r0, [r2]
    ldrb    r0, [r3, #1]
    strb    r0, [r2, #1]
    ldrb    r0, [r3, #2]
    strb    r0, [r2, #2]
3:  movs    r0, #1
    strb    r0, [r4]
    bl      hb_redraw
    movs    r0, #FIELD
    bl      blinkStart
    movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
bc_next:                         @ NEXT: day -> month -> year -> save
    push    {r4, r5, lr}
    ldr     r4, =BC_STEP
    ldrb    r0, [r4]
    cmp     r0, #3
    bhs     5f
    adds    r0, r0, #1
    strb    r0, [r4]
    bl      hb_redraw
    b       9f
5:  ldr     r5, =BC_ED           @ save: day clamped to the month
    ldrb    r0, [r5, #2]
    ldrb    r1, [r5, #1]
    bl      td_mlen
    ldrb    r1, [r5]
    cmp     r1, r0
    bls     6f
    mov     r1, r0
6:  ldr     r3, =BC_DATE
    strb    r1, [r3]
    ldrb    r0, [r5, #1]
    strb    r0, [r3, #1]
    ldrb    r0, [r5, #2]
    strb    r0, [r3, #2]
    ldr     r0, =bcRec
    bl      persSave
    ldr     r3, =BCF             @ new battery: its alarm starts again
    ldrb    r0, [r3, #2]
    cmp     r0, #0
    beq     7f
    movs    r0, #0
    strb    r0, [r3, #2]
    ldr     r0, =bcfRec
    bl      persSave
7:  bl      lr_beep
    bl      goBack
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
bc_up:
    movs    r2, #1
    b       bc_adj
    .thumb_func
bc_down:
    movs    r2, #0
    .thumb_func
bc_adj:                          @ r2 = 1 up / 0 down; day 1..31, month 1..12, year 2020..2099 (wraps)
    push    {r4, r5, lr}
    ldr     r3, =BC_STEP
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     9f
    subs    r1, r1, #1
    ldr     r3, =bcLims
    lsls    r4, r1, #1
    adds    r4, r3, r4
    ldrb    r5, [r4]             @ min
    ldrb    r4, [r4, #1]         @ max
    ldr     r3, =BC_ED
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
9:  movs    r0, #1
    pop     {r4, r5, pc}

    .thumb_func
bc_back:                         @ BACK: one step back, from the first one leave
    push    {r4, lr}
    ldr     r3, =BC_STEP
    ldrb    r0, [r3]
    cmp     r0, #1
    bhi     1f
    bl      goBack
    b       9f
1:  subs    r0, r0, #1
    strb    r0, [r3]
    bl      hb_redraw
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
bc_title_r:                      @ T_FN: "Batt counter" / "Changed"
    push    {r4, lr}
    ldr     r0, =bcStr
    ldr     r3, =BC_STEP
    ldrb    r1, [r3]
    cmp     r1, #0
    beq     1f
    ldr     r0, =bcChStr
1:  bl      ae_puts
    pop     {r4, pc}

    .thumb_func
bc_mid_r:                        @ T_FN: months "7", or the edited "12.05." / "2026"
    push    {r4, lr}
    ldr     r3, =BC_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    bl      bc_months
    cmp     r0, #0
    bge     1f
    ldr     r0, =bcNoStr
    bl      ae_puts
    pop     {r4, pc}
1:  movs    r1, #1
    bl      pnum
    pop     {r4, pc}
2:  ldr     r4, =BC_ED
    cmp     r0, #3
    beq     3f
    ldrb    r0, [r4]
    movs    r1, #2
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    ldrb    r0, [r4, #1]
    movs    r1, #2
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    pop     {r4, pc}
3:  ldrb    r0, [r4, #2]
    ldr     r1, =2000
    adds    r0, r0, r1
    movs    r1, #4
    bl      pnum
    pop     {r4, pc}

    .thumb_func
bc_bot_r:                        @ T_FN: "months (16)" / "NEXT: set" / what is being set
    push    {r4, lr}
    ldr     r3, =BC_STEP
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     2f
    bl      bc_months
    ldr     r1, =bcSetStr
    cmp     r0, #0
    blt     1f
    ldr     r0, =bcMonStr        @ "months (16)": the maximum
    bl      ae_puts
    ldr     r3, =BCF
    ldrb    r0, [r3, #1]
    movs    r1, #1
    bl      pnum
    movs    r0, #')'
    bl      putChar
    pop     {r4, pc}
1:  mov     r0, r1
    bl      ae_puts
    pop     {r4, pc}
2:  subs    r0, r0, #1
    lsls    r0, r0, #2
    ldr     r3, =bcHints
    ldr     r0, [r3, r0]
    bl      ae_puts
    pop     {r4, pc}

    .align  2
    .ltorg

    .global bcView
bcView:     .word nmBcView, bcChildren, 0x1e05
bcChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, bcPanel
    .word HND_KEYS,  0, bcKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
bcKeysRef:  .word bcKeys, 4
bcKeys:
    .word bc_enter, 0x01
    .word bc_menu,  0x51
    .word cal_back, 0x59
    .word cal_top,  0x5c
    .global bcEdView
bcEdView:   .word nmBcEdView, bcEdChildren, 0x1e07
bcEdChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, bcPanel
    .word HND_KEYS,  0, bcEdKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
bcEdKeysRef: .word bcEdKeys, 9
bcEdKeys:
    .word bc_ed_enter, 0x01
    .word bc_exit,  0x04
    .word bc_next,  0x51
    .word bc_up,    0x40
    .word bc_up,    0x45
    .word bc_down,  0x48
    .word bc_down,  0x4d
    .word bc_back,  0x59
    .word cal_top,  0x5c
bcPanel:    .word 2, nmBcView, bcList, 3
bcList:     .word bcTitleP, bcMid, bcBot
    TXTP bcTitleP, FLD_MINUTE, STY_TPL_TOP, T_FN, bc_title_r
    TXTP bcMid, FIELD, STY_TPL_BIG_MID, T_FN, bc_mid_r
    TXTP bcBot, FLD_MINUTE, STY_TPL_BOTTOM, T_FN, bc_bot_r
bcRec:      .word 3, BC_DATE, bcDefault, EE_BATTC
bcDefault:  .byte 0, 0, 0
bcLims:     .byte 1, 31, 1, 12, 20, 99
    .align  2
bcHints:    .word tdDayStr, tdMonStr, bcYearStr
    .global bcStr
bcStr:      .asciz "Batt counter"
bcChStr:    .asciz "Changed"
bcNoStr:    .asciz "--"
bcSetStr:   .asciz "NEXT: set"
bcMonStr:   .asciz "months ("
bcYearStr:  .asciz "Year"
nmBcView:   .asciz "appBattCounterView"
nmBcEdView: .asciz "appBattCounterDateView"
    .align  2

    .align  2
    .ltorg

@ ---- Baro mode: big graph in the middle (0.5 hPa per pixel), pressure in the bottom row ----
@ Own 49-sample log in 0.1 hPa next to the stock 1 hPa one (BG_STOCK); a sample that disagrees with
@ the stock byte (fill, reset) falls back to the stock value.

    .thumb_func
bg_shift_hook:                   @ replaces 'bl BG_SHIFT' in the n-sample shift loop
    push    {r4, lr}
    bl      BG_SHIFT
    ldr     r4, =BG_LOG
    movs    r1, #0
1:  ldrh    r0, [r4, #2]
    strh    r0, [r4]
    adds    r4, r4, #2
    adds    r1, r1, #1
    cmp     r1, #48
    blo     1b
    bl      SLP_GET
    strh    r0, [r4]
    pop     {r4, pc}

    .thumb_func
bg_adj_hook:                     @ replaces 'bl BG_ADJ' (r0 = sea-level change in 0.1 hPa after a reference change)
    push    {r4, lr}
    mov     r4, r0
    bl      BG_ADJ
    ldr     r3, =BG_LOG
    movs    r1, #0
1:  ldrh    r0, [r3]
    cmp     r0, #0
    beq     2f
    adds    r0, r0, r4
    strh    r0, [r3]
2:  adds    r3, r3, #2
    adds    r1, r1, #1
    cmp     r1, #49
    blo     1b
    pop     {r4, pc}

    .thumb_func
bg_val:                          @ r0 = sample 0..48 -> r0 = pressure in 0.5 hPa
    ldr     r3, =BG_STOCK
    ldrb    r2, [r3, r0]         @ stock: hPa - 920
    ldr     r3, =BG_LOG
    lsls    r0, r0, #1
    ldrh    r0, [r3, r0]
    movs    r1, #10
    muls    r2, r1, r2
    ldr     r1, =9205
    adds    r2, r2, r1           @ stock value in 0.1 hPa (middle of the 1 hPa step)
    subs    r1, r0, r2
    adds    r1, r1, #15          @ own sample within -1.5..+1.5 hPa of the stock one?
    cmp     r1, #30
    bls     1f
    mov     r0, r2
1:  movs    r1, #5
    push    {lr}
    bl      divmod
    pop     {pc}

    .thumb_func
bg_row:                          @ r0 = 0 upper / 1 lower row: 49 graph-font columns
    push    {r4, r5, r6, r7, lr}
    mov     r7, r0
    movs    r4, #0
    movs    r5, #0
1:  mov     r0, r4
    bl      bg_val
    adds    r5, r5, r0
    adds    r4, r4, #1
    cmp     r4, #49
    blo     1b
    mov     r0, r5
    movs    r1, #49
    bl      divmod
    subs    r6, r0, #7           @ base: mean in the middle
    movs    r0, #48
    bl      bg_val               @ the latest sample stays inside
    subs    r1, r0, r6
    cmp     r1, #14
    ble     2f
    mov     r6, r0
    subs    r6, r6, #14
2:  cmp     r1, #1
    bge     3f
    subs    r6, r0, #1
3:  movs    r4, #0
4:  mov     r0, r4
    bl      bg_val
    subs    r0, r0, r6           @ level 0..14 (0 = empty)
    bpl     5f
    movs    r0, #0
5:  cmp     r0, #14
    ble     6f
    movs    r0, #14
6:  cmp     r7, #0
    beq     7f
    cmp     r0, #7               @ lower row: up to 7 px
    ble     8f
    movs    r0, #7
    b       8f
7:  subs    r0, r0, #7           @ upper row: what is above 7 px
    bpl     8f
    movs    r0, #0
8:  adds    r0, r0, #'0'
    bl      putChar
    adds    r4, r4, #1
    cmp     r4, #49
    blo     4b
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
bg_up_r:
    movs    r0, #0
    b       bg_row
    .thumb_func
bg_lo_r:
    movs    r0, #1
    b       bg_row

    .thumb_func
up_clr_r:                        @ T_FN: no icon at UP -> empty, then the date over it
    push    {r3, lr}
    movs    r0, #FLD_DATE
    bl      notify
    pop     {r3, pc}

    .thumb_func
bp_r:                            @ T_FN: bottom row "1013.2 hPa" / "29.92 inHg" (sea level)
    push    {r4, r5, lr}
    bl      SLP_GET
    lsls    r4, r0, #16
    lsrs    r4, r4, #16
2:  ldr     r3, =PUNIT
    ldrb    r0, [r3]
    cmp     r0, #1
    beq     4f
    mov     r0, r4
    movs    r1, #10
    bl      divmod
    mov     r5, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r5
    movs    r1, #1
    bl      pnum
    ldr     r0, =bpHpa
    bl      ae_puts
    pop     {r4, r5, pc}
4:  ldr     r0, =2953            @ inHg x 100 = 0.1 hPa x 2953 / 10000
    muls    r0, r4, r0
    ldr     r1, =5000
    adds    r0, r0, r1
    ldr     r1, =10000
    bl      divmod
    movs    r1, #100
    bl      divmod
    mov     r5, r1
    movs    r1, #1
    bl      pnum
    movs    r0, #'.'
    bl      putChar
    mov     r0, r5
    movs    r1, #2
    bl      pnum
    ldr     r0, =bpInHg
    bl      ae_puts
    pop     {r4, r5, pc}

@ ---- Alti-baro > Reference > Pressure (was Sea level): the entered pressure is QNH (default) or Real ----
@ Real = the pressure at this place (as the sensor reads it): it is turned into sea level with the ratio of the
@ current reference (SLP_old / station pressure), so the altimeter reference is set as from a QNH.
@ pmView wraps the stock sea-level editor: its enter opens the editor, the editor's exit hook leaves PM_RET
@ (1 cancelled, 2 confirmed; the stock exit already applied the value as QNH), and the enter that follows
@ the editor's pop asks QNH / Real. NEXT: Real converts; BACK / hold BACK: back to the old reference.

    .thumb_func
pm_ed_exit:                      @ stock sea-level editor exit (0x04)
    push    {r4, lr}
    bl      ED_CONFIRMED
    movs    r1, #1
    cmp     r0, #0
    beq     1f
    movs    r1, #2
1:  ldr     r3, =PM_RET
    strb    r1, [r3]
    bl      SL_ED_EXIT
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pm_enter:
    push    {r4, lr}
    ldr     r4, =PM_RET
    ldrb    r0, [r4]
    cmp     r0, #2
    beq     2f
    cmp     r0, #1
    beq     1f
    ldr     r3, =PM_ST           @ choosing already (a repeated enter): redraw
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     3f
    ldr     r0, =VIEW_SL_ED      @ fresh from the Reference menu: the stock pressure editor first
    bl      OPEN_VIEW
    b       9f
1:  movs    r0, #0               @ cancelled: back to the menu
    strb    r0, [r4]
    bl      goBack
    b       9f
2:  movs    r0, #0
    strb    r0, [r4]
    ldr     r3, =PM_ST
    movs    r0, #1
    strb    r0, [r3]
    ldr     r3, =PMODE           @ always offered as QNH first
    movs    r0, #0
    strb    r0, [r3]
    movs    r0, #19              @ GE 19: QNH / Real
    bl      ge_enter
    b       9f
3:  movs    r0, #FIELD
    bl      notify
9:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pm_exit:                         @ 0x04: also comes when the editor opens over pmView (PM_RET 0, PM_ST 0)
    push    {r4, lr}
    ldr     r3, =PM_RET          @ the editor is gone and pmView is popped with it (hold BACK): reset
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    movs    r0, #0
    strb    r0, [r3]
    ldr     r3, =PM_ST
    strb    r0, [r3]
1:  ldr     r3, =PM_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     2f
    movs    r0, #FIELD
    bl      blinkStop
2:  movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pm_set_slp:                      @ r0 = sea-level pressure (0.1 hPa): set it as the reference, as the stock editor does
    push    {r4, r5, r6, lr}
    uxth    r6, r0
    bl      ALT_GET
    sxth    r4, r0
    bl      SLP_GET
    uxth    r5, r0
    mov     r0, r6
    bl      SLP_SET
    bl      ALT_GET
    subs    r4, r0, r4
    bl      SLP_GET
    uxth    r0, r0
    subs    r1, r0, r5
    sxth    r1, r1
    sxth    r0, r4
    bl      REF_ADJ              @ shift the logs / graph by the change
    pop     {r4, r5, r6, pc}

    .thumb_func
pm_revert:                       @ the choice was cancelled: the reference from before the editor
    push    {r4, lr}
    ldr     r3, =PM_ST
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    movs    r0, #0
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStop
    ldr     r3, =SL_OLD
    ldrh    r0, [r3]
    bl      pm_set_slp
9:  pop     {r4, pc}

    .thumb_func
pm_ok:
    push    {r4, lr}
    ldr     r3, =PM_ST
    movs    r0, #0
    strb    r0, [r3]
    movs    r0, #FIELD
    bl      blinkStop
    ldr     r3, =GE_EDIT
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     1f
    ldr     r3, =SL_EDV          @ Real: entered (hPa) x 10 x SLP_old / station pressure
    ldrh    r0, [r3]
    movs    r1, #10
    muls    r0, r1, r0
    ldr     r3, =SL_OLD
    ldrh    r1, [r3]
    muls    r0, r1, r0
    ldr     r3, =ABSP
    ldrh    r1, [r3]
    cmp     r1, #0
    beq     1f
    lsrs    r2, r1, #1           @ rounded
    adds    r0, r0, r2
    bl      divmod
    ldr     r1, =8800            @ stock editor range 880..1080 hPa
    cmp     r0, r1
    bhs     2f
    mov     r0, r1
2:  ldr     r1, =10800
    cmp     r0, r1
    bls     3f
    mov     r0, r1
3:  bl      pm_set_slp
1:  bl      ge_ok
    pop     {r4, pc}

    .thumb_func
pm_back:
    push    {r4, lr}
    bl      pm_revert
    bl      goBack
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
pm_top:
    push    {r4, lr}
    bl      pm_revert
    bl      cal_top
    pop     {r4, pc}

    .align  2
    .ltorg

    .global bgMidPanel, bpLowView, pmView, pmEdKeysRef
bgMidPanel: .word 2, nmBgMid, bgMidList, 2
bgMidList:  .word bgUpP, bgLoP
    TXTP bgUpP, 1, bgStyUp, T_FN, bg_up_r
    TXTP bgLoP, 1, bgStyLo, T_FN, bg_lo_r
bgStyUp:    .byte 4,0,0xe8,0, 0,0,49,7,5,0x21,0,0
bgStyLo:    .byte 4,0,0xe8,0, 0,7,49,7,5,0x21,0,0
bpLowView:  .word nmBpLow, bpChildren, 1
bpChildren: .word HND_PANEL, 0, bpPanel
    TXTP bpPanel, 0x38, STY_TPL_BOTTOM, T_FN, bp_r

pmView:     .word nmPmView, pmChildren, 0x1e07
pmChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, pmPanel
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
    .word HND_KEYS,  0, pmKeysRef        @ last: its enter may open or close views
pmKeysRef:  .word pmKeys, 9
pmKeys:
    .word pm_enter, 0x01
    .word pm_exit,  0x04
    .word pm_ok,    0x51
    .word ge_up,    0x40
    .word ge_up,    0x45
    .word ge_down,  0x48
    .word ge_down,  0x4d
    .word pm_back,  0x59
    .word pm_top,   0x5c
pmPanel:    .word 2, nmPmView, pmList, 2
pmList:     .word pmTitle, geWord
pmTitle:    .word 4, nmPmView, STR_AIRP, STY_LABEL_TOP
pmEdKeysRef: .word pmEdKeys, 2
pmEdKeys:
    .word SL_ED_ENTER + 1, 0x01
    .word pm_ed_exit, 0x04
    .global pmRec, pmWords, prStr
prStr:      .asciz "Pressure"
indsStr:    .asciz "Indicators"
    .align  2
pmRec:      .word 1, PMODE, cdDefault, EE_PMODE
pmWords:    .word qnhStr, realStr
qnhStr:     .asciz "QNH"
realStr:    .asciz "Real"
bpHpa:      .asciz " hPa"
bpInHg:     .asciz " inHg"
nmBpLow:    .asciz "appBaroPressureLowView"
nmPmView:   .asciz "appPressureModeView"
    .align  2

    .align  2
    .ltorg

@ ---- Tones > Alarm tone: the alarm clock / Nap melody (Default = stock), previewed while browsing ----

    .thumb_func
    .global at_pat
at_pat:                          @ r0 = stock pattern -> r0 = the chosen alarm melody
    ldr     r3, =ATONE
    ldrb    r3, [r3]
    cmp     r3, #0
    beq     9f
    cmp     r3, #AT_MAX
    bhi     9f
    lsls    r3, r3, #2
    ldr     r2, =atPats
    ldr     r0, [r2, r3]
9:  bx      lr

    .thumb_func
at_tmr_cb:                       @ soft timer: play the edited melody once (after the key click), then stop
    push    {r4, lr}
    ldr     r3, =AT_TON
    movs    r0, #2               @ 2 = preview playing (c_tick stops it if the view is left without at_exit)
    strb    r0, [r3]
    ldr     r3, =GE_EDIT
    ldrb    r3, [r3]
    lsls    r3, r3, #2
    ldr     r2, =atPats
    ldr     r0, [r2, r3]
    movs    r1, #0               @ once (1 would repeat it)
    movs    r2, #0
    bl      SND_PLAY
    movs    r0, #0
    pop     {r4, pc}

    .thumb_func
at_tstop:                        @ cancel a pending preview
    push    {r4, lr}
    ldr     r3, =AT_TON
    ldrb    r0, [r3]
    movs    r1, #0
    strb    r1, [r3]
    cmp     r0, #1               @ timer armed only in state 1
    bne     9f
    ldr     r0, =AT_NODE
    bl      TMR_STOP
9:  pop     {r4, pc}

    .thumb_func
at_preview:                      @ preview 200 ms after the key (its click would cut it)
    push    {r4, lr}
    bl      at_tstop
    ldr     r0, =AT_NODE         @ timer node {name, u16 due, callback, next}
    ldr     r1, =nmAtView
    str     r1, [r0]
    movs    r1, #0
    str     r1, [r0, #4]
    str     r1, [r0, #12]
    ldr     r1, =at_tmr_cb
    str     r1, [r0, #8]
    ldr     r3, =AT_TON
    movs    r1, #1
    strb    r1, [r3]
    movs    r1, #2
    bl      TMR_START
    pop     {r4, pc}

    .thumb_func
at_enter:
    push    {r4, lr}
    movs    r0, #20              @ GE 20: Alarm tone
    bl      ge_enter
    pop     {r4, pc}

    .thumb_func
at_up:
    push    {r4, lr}
    bl      ge_up
    bl      at_preview
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
at_down:
    push    {r4, lr}
    bl      ge_down
    bl      at_preview
    movs    r0, #1
    pop     {r4, pc}

    .thumb_func
at_exit:
    push    {r4, lr}
    ldr     r3, =AT_TON          @ no preview: do not cut the confirmation tone of at_ok
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     1f
    bl      at_tstop
    bl      snd_stop
1:  bl      cal_exit
    pop     {r4, pc}

    .thumb_func
at_ok:
    push    {r4, lr}
    bl      at_tstop
    bl      snd_stop
    bl      ge_ok
    pop     {r4, pc}

    .align  2
    .ltorg

    .global atView
atView:     .word nmAtView, atChildren, 0x1e07
atChildren:
    .word HND_PANEL, 0, PNL_FRAME
    .word HND_PANEL, 0, atPanel
    .word HND_KEYS,  0, atKeysRef
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_U
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
atKeysRef:  .word atKeys, 9
atKeys:
    .word at_enter, 0x01
    .word at_exit,  0x04
    .word at_ok,    0x51
    .word at_up,    0x40
    .word at_up,    0x45
    .word at_down,  0x48
    .word at_down,  0x4d
    .word cal_back, 0x59
    .word cal_top,  0x5c
atPanel:    .word 2, nmAtView, atList, 2
atList:     .word atTitle, geWord
atTitle:    .word 4, nmAtView, STR_ATONE, STY_LABEL_TOP
    .global atRec, atWords
atRec:      .word 1, ATONE, cdDefault, EE_ATONE
atWords:    .word atW0, atW1, atW2, atW3, atW4, atW5
atPats:     .word AT_STOCK, atP1, atP2, atP3, atP4, atP5
atW1:       .asciz "Rising"
atW2:       .asciz "Chirp"
atW3:       .asciz "Double"
atW4:       .asciz "Melody"
atW5:       .asciz "Siren"
atP1:       .asciz "0123456789      "
atP2:       .asciz "9 9 9 9         "
atP3:       .asciz "55  55          "
atP4:       .asciz "0247 742 0247 9     "
atP5:       .asciz "37373737        "
    .global atStr
atStr:      .asciz "Alarm tone"
nmAtView:   .asciz "appAlarmToneView"
    .align  2

    .align  2
    .ltorg

    .global dzRec, dzWords
dzRec:      .word 1, DSTZ, dzDefault, EE_DSTZ
dzWords:    .word offStr, euStr, usaStr, auStr
cdRec:      .word 1, CD_RPT, cdDefault, EE_CDRPT
cdDefault:  .byte 0
dzDefault:  .byte 0xff
euStr:      .asciz "EU"
usaStr:     .asciz "USA"
auStr:      .asciz "Australia"
    .align  2
    .global cdUpList, cdKeys
cdUpList:   .word cdTitle, CD_UP_ICON, CD_UP_ARROW, PNL_RING_IND   @ countdown screen top: own title, stock start/pause icon and arrow
    TXTP cdTitle, FIELD, cdStyTitle, T_FN, cd_title_r
cdStyTitle: .byte 4, 0, 0xe8, 0, 0, 0, 43, 7, 0, 0x00, 0, 0      @ as the stock title: top band, 0..42 centred
    .align  2
cdKeys:
    .word cd_up_press, 0x40
    .word up_spin_stop, 0x04
    .word cd_up_long, 0x44
    .word cd_up, 0x41
    .word cd_back, 0x59
    .incbin "gen/cd_keys.bin"

    .global cdRpView
cdRpView:   .word nmCdRpView, cdRpChildren, 0x1e06
cdRpChildren:
    .word HND_PANEL, 0, cdRpPanel
    .word HND_PANEL, 0, PNL_ARROW_L
    .word HND_PANEL, 0, PNL_ARROW_R
    .word HND_PANEL, 0, PNL_ARROW_D
    .word HND_KEYS,  0, cdRpKeysRef
    .word HND_PANEL, 0, PNL_SNZ_FRAME
cdRpKeysRef: .word cdRpKeys, 4
cdRpKeys:
    .word cd_yes,     0x51            @ NEXT = Yes
    .word cd_yes,     0x49            @ DOWN too: "Yes" is printed next to it
    .word cd_no,      0x59            @ BACK = No
    .word cd_rp_exit, 0x04
cdRpPanel:  .word 2, nmCdRpView, cdRpList, 3
cdRpList:   .word cdRpTitle, cdRpVal, PNL_SNZ_YESNO
    TXTP cdRpTitle, FIELD, STY_TPL_TOP, T_FN, cd_rq_r
    TXTP cdRpVal, FIELD, STY_TPL_BIG_MID, T_FN, cd_rem_r
cdStr:       .asciz "Countdown"
cdRqStr:    .asciz "Repeat?"
nmCdRpView:  .asciz "appTimerRepeatView"
    .align  2

@ ---- Watch-face bottom row: next alarm "ALARM 15:00", sea-level pressure, live altitude ----

    .text
    .thumb_func
    .global al_next
al_next:                         @ -> r0 = hour * 60 + minute of the next alarm to ring (3 alarms + Nap), -1 if none
                                 @    r1 = when, in minutes from the last midnight (>= 0x7fff: none)
    push    {r4, r5, r6, r7, lr}
    sub     sp, #12              @ [sp] best hh:mm, [sp+4] slot hh:mm, [sp+8] slot day mask
    ldr     r3, =TIME
    ldrb    r0, [r3, #4]
    movs    r1, #60
    muls    r0, r1
    ldrb    r1, [r3, #5]
    adds    r6, r0, r1           @ r6 = now (minutes of the day)
    ldr     r7, =0x7fff          @ r7 = best distance in minutes
    movs    r0, #0
    mvns    r0, r0
    str     r0, [sp]
    movs    r4, #0
1:  movs    r0, r4
    bl      al_slotp
    ldrb    r1, [r0]
    cmp     r1, #0
    beq     5f
    ldrb    r1, [r0, #1]
    movs    r2, #60
    muls    r1, r2
    ldrb    r2, [r0, #2]
    adds    r1, r1, r2
    str     r1, [sp, #4]
    ldrb    r1, [r0, #4]
    ldrb    r0, [r0, #3]
    bl      al_daymask
    str     r0, [sp, #8]
    movs    r5, #0               @ r5 = days ahead 0..7 (7 = the same weekday next week)
2:  ldr     r3, =WEEKDAY
    ldrb    r0, [r3]
    adds    r0, r0, r5
    cmp     r0, #7
    blo     3f
    subs    r0, r0, #7
3:  ldr     r1, [sp, #8]
    lsrs    r1, r1, r0
    lsls    r1, r1, #31
    beq     4f
    ldr     r1, =1440
    muls    r1, r5
    ldr     r0, [sp, #4]
    adds    r0, r0, r1
    subs    r0, r0, r6           @ distance (today: only alarms still ahead)
    cmp     r0, #0
    ble     4f
    cmp     r0, r7
    bge     5f
    mov     r7, r0
    ldr     r0, [sp, #4]
    str     r0, [sp]
    b       5f
4:  adds    r5, r5, #1
    cmp     r5, #8
    blo     2b
5:  adds    r4, r4, #1
    cmp     r4, #3
    blo     1b
    ldr     r3, =NAP_ON          @ Nap armed: rings in NAP_REM seconds
    ldrb    r0, [r3]
    cmp     r0, #1
    bne     7f
    ldr     r3, =NAP_REM
    ldrh    r0, [r3]
    bl      k_nap_min
    subs    r1, r0, r6
    cmp     r1, r7
    bge     7f
    mov     r7, r1
    ldr     r2, =1440
    cmp     r0, r2
    blo     6f
    subs    r0, r0, r2
6:  str     r0, [sp]
7:  ldr     r3, =SRA_ON          @ Sunrise al armed: rings at sunrise + offset
    ldrb    r0, [r3]
    cmp     r0, #0
    beq     9f
    bl      sra_target_min
    mov     r1, r0
    subs    r0, r1, r6
    bgt     8f
    ldr     r2, =1440
    adds    r0, r0, r2
8:  cmp     r0, r7
    bge     9f
    mov     r7, r0
    str     r1, [sp]
9:  ldr     r0, [sp]
    adds    r1, r6, r7
    add     sp, #12
    pop     {r4, r5, r6, r7, pc}

    .thumb_func
alm_r:                           @ T_FN: "15:00" / "3:00pm", centred under the time (the bell and its colon are almBellP)
    push    {r4, lr}
    bl      al_next
    cmp     r0, #0
    bge     1f
    ldr     r0, =almOffStr
    bl      ae_puts
    pop     {r4, pc}
1:  movs    r1, #60
    bl      divmod
    bl      clk_hm
    pop     {r4, pc}

    .thumb_func
alt_r:                           @ T_FN: "1234 m" / "4049 ft"
    push    {r4, r5, lr}
    bl      ALT_GET
    sxth    r4, r0
    ldr     r0, =-32768
    cmp     r4, r0
    bne     1f
    ldr     r0, =altNoStr
    bl      ae_puts
    b       3f
1:  ldr     r3, =ALT_UNIT
    ldrb    r5, [r3]
    cmp     r5, #1
    bne     2f
    ldr     r0, =3281            @ ft = m x 3.281
    muls    r4, r0
    movs    r0, #0
    cmp     r4, #0
    bge     11f
    rsbs    r4, r4, #0
    movs    r0, #1
11: push    {r0}
    ldr     r1, =500
    adds    r0, r4, r1
    ldr     r1, =1000
    bl      divmod
    mov     r4, r0
    pop     {r0}
    cmp     r0, #0
    beq     2f
    rsbs    r4, r4, #0
2:  cmp     r4, #0
    bge     21f
    movs    r0, #'-'
    bl      putChar
    rsbs    r4, r4, #0
21: mov     r0, r4
    movs    r1, #1
    bl      pnum
3:  ldr     r0, =altMStr
    cmp     r5, #1
    bne     4f
    ldr     r0, =altFtStr
4:  ldr     r1, =10000
    cmp     r4, r1
    blt     5f
    adds    r0, r0, #1           @ 5 digits: no space
5:  bl      ae_puts
    pop     {r4, r5, pc}

    .thumb_func
alt_tick:                        @ 1 s (c_tick): altitude row on the face: measured twice at once (the value is smoothed), then every 10 s
    push    {r4, lr}
    ldr     r4, =ALR_CNT
    ldr     r3, =VIEW_SP
    ldrb    r0, [r3]
    ldr     r3, =modeIndex
    ldrb    r1, [r3]
    orrs    r0, r1
    bne     5f
    ldr     r3, =LROW_IDX
    ldrb    r0, [r3]
    cmp     r0, #ALT_IDX
    bne     5f
    ldrb    r0, [r4]
    cmp     r0, #ROW_PER
    blo     2f
    ldr     r3, =PRES_BUSY       @ somebody else is measuring: next second
    ldrb    r0, [r3]
    cmp     r0, #0
    bne     9f
    ldr     r0, =row_cb
    movs    r1, #0
    bl      PRES_REQ
    ldrb    r0, [r4]
2:  subs    r0, #1
    bhi     6f
    movs    r0, #ROW_PER
    b       6f
5:  movs    r0, #ROW_PER+1       @ not shown: measure as soon as it is
6:  strb    r0, [r4]
9:  pop     {r4, pc}

    .align  2
    .ltorg

    .global nxaView, prsView, altView, almBellData
nxaView:    .word nmNxaView, nxaChildren, 3
nxaChildren:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, almBellP
    .word HND_PANEL, 0, almSel
prsView:    .word nmPrsView, prsChildren, 2
prsChildren:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, bpPanel            @ "1013.2 hPa" as in the Baro mode bottom row
altView:    .word nmAltView, altChildren, 2
altChildren:
    .word HND_PANEL, 0, PNL_DATE_TOP
    .word HND_PANEL, 0, altPanel
almBellP:   .word 0, nmAlmBell, FLD_MINUTE, almBellData
almBellData: .word 8, almBellRing, 29 << 8, ALM_BELL_POS
almBellRing: .word 29, almBellPts
almBellPts:
    .byte 7,24
    .byte 6,25, 7,25, 8,25
    .byte 5,26, 6,26, 7,26, 8,26, 9,26
    .byte 5,27, 6,27, 7,27, 8,27, 9,27
    .byte 5,28, 6,28, 7,28, 8,28, 9,28
    .byte 4,29, 5,29, 6,29, 7,29, 8,29, 9,29, 10,29
    .byte 7,30
    .byte 12,26, 12,29                     @ colon
    .align  2
    .global icoSty
icoSty:     .byte 4,0,0xe8,0, 14,0,22,7, 0,0x40,0,0   @ STY_TPL_BOTTOM narrowed to x 14..35: same centre, spares the icon left of it
    TXTP almPanel, FLD_MINUTE, icoSty, T_FN, alm_r
almWSty:    .byte 4,0,0xe8,0, 14,0,36,7, 0,0x40,0,0   @ x 14..49 for "12:45pm"
    TXTP almWPanel, FLD_MINUTE, almWSty, T_FN, alm_r
upIconL:    .word upClrP, 0, UPI_PLAY1, 1, UPI_PAUSE1, 2, UPI_PLAY2, 3, UPI_PAUSE2, 4   @ watch-face icon at UP: stock four
            .word UPI_PLAY1, 5, UPI_PAUSE1, 6                                               @ + paused / recording log
    .global upIconL
@ replaces the empty icon panel of the watch face: its box wipes the end of the date with the year, so the date is drawn again
    TXTP upClrP, FIELD, upClrSty, T_FN, up_clr_r
    .global upClrP
upClrSty:   .byte 4,0,0xe8,0, 43,0,5,7, 0,0x02,0,0     @ as the stock empty panel
almSel:     .word 3, nmAlmSel, almSelL, 3, ALM_SELI, TIME_FMT   @ 24 h centred under the time, 12 h needs the width
almSelL:    .word almPanel, 1, almWPanel, 0, almWPanel, 2
    TXTP altPanel, FIELD, STY_TPL_BOTTOM, T_FN, alt_r
altNoStr:   .asciz "----"
altMStr:    .asciz " m"
altFtStr:   .asciz " ft"
nmNxaView:  .asciz "appNextAlarmLowerView"
nmPrsView:  .asciz "appPressureLowerView"
nmAltView:  .asciz "appAltitudeLowerView"
    .align  2

@ ---- long-press circle in the stopwatch: wipe it when it is back at 0 ----
@ The stock circle (PNL_RING_IND) draws by XOR, so a pixel another panel also drew stays lit (right edge x 50
@ after a reset from pause). spcPanel is a type 8 ring panel on the same field 0x77, listed after it:
@ ring_draw_hook wipes the whole circle when the progress is back at 0. Not in the countdown setting: no stale
@ pixel there, and the wipe would take a pixel of its arrow (49, 31).
    .global spcPanel, spcData
spcPanel:   .word 0, nmSpc, 0x77, spcData
spcData:    .word 8, 0, 120 << 8, SPC_V   @ the renderer stores the field value at +12: RAM only
    .align  2
