; Ms. Pac-Man $0E36 stays in chase after the second timed reversal.
ghost_period: .byte 0
ghost_clock: .word 0
ghost_ai_clock: .byte 0
ghost_reversal: .byte 0
ghost_force: .fill 5,0
ghost_roam: .fill 5,0
ghost_hold: .fill 5,0
ghost_release_count: .fill 5,0
ghost_release_limit: .fill 5,0
ghost_after_death: .byte 0
ghost_global_count: .byte 0
ghost_idle: .word 0
ghost_idle_limit: .byte 240
ghost_elroy: .byte 0
ghost_elroy_phase: .byte 0
ghost_extra_step: .byte 0

ghost_ai_reset:
    lda #0
    sta ghost_ai_clock
    sta ghost_idle
    sta ghost_idle+1
    sta ghost_global_count
    sta ghost_rng_state
    sta ghost_rng_state+1
    sta ghost_elroy
    sta ghost_elroy_phase
    sta ghost_extra_step
    jsr pen_bounce_reset
    lda #0
    ldx #4
-   sta ghost_hold,x
    sta ghost_release_count,x
    sta ghost_release_limit,x
    sta ghost_planned,x
    dex
    bpl -
    lda #1
    sta ghost_roam+1
    sta ghost_hold+2
    sta ghost_hold+3
    sta ghost_hold+4
    lda #240
    ldx game_stage
    cpx #4
    bcc +
    lda #180
+   sta ghost_idle_limit
    lda ghost_after_death
    beq ghost_fresh_limits
    lda #7
    sta ghost_release_limit+2
    lda #17
    sta ghost_release_limit+3
    lda #32
    sta ghost_release_limit+4
    rts
ghost_fresh_limits:
    cpx #0
    bne +
    lda #30
    sta ghost_release_limit+3
    lda #60
    sta ghost_release_limit+4
    rts
+   cpx #1
    bne +
    lda #50
    sta ghost_release_limit+4
+   rts

ghost_ai_frame:
    lda ghost_ai_clock
    clc
    adc #60
    sta ghost_ai_clock
ghost_ai_tick:
    lda ghost_ai_clock
    cmp power_refresh
    bcc ghost_ai_done
    sec
    sbc power_refresh
    sta ghost_ai_clock
    jsr ghost_release_check
    jsr pen_bounce_tick
    jsr ghost_release_idle
    jsr ghost_check_elroy
    jsr ghost_clock_tick
    bra ghost_ai_tick
ghost_ai_done:
    rts
ghost_clock_tick:
    lda game_power
    bne ghost_ai_done
    inc ghost_clock
    bne +
    inc ghost_clock+1
+   ldy #0
    lda game_stage
    cmp #4
    bcc +
    iny
+   lda ghost_period
    beq +
    iny
    iny
+   lda ghost_clock
    cmp ghost_mode_lo,y
    bne ghost_ai_done
    lda ghost_clock+1
    cmp ghost_mode_hi,y
    bne ghost_ai_done
    lda #1
    sta ghost_period
    inc ghost_reversal
    rts
ghost_mode_lo: .byte <420,<300,<1620,<1500
ghost_mode_hi: .byte >420,>300,>1620,>1500

ghost_pellet_eaten:
    lda #0
    sta ghost_idle
    sta ghost_idle+1
    lda ghost_after_death
    beq +
    inc ghost_global_count
    rts
+   ldx #2
-   lda ghost_hold,x
    bne +
    inx
    cpx #5
    bcc -
    rts
+   inc ghost_release_count,x
    rts
ghost_release_check:
    ldx #2
ghost_release_one:
    lda ghost_hold,x
    beq ghost_release_next
    lda ghost_after_death
    beq +
    lda ghost_global_count
    bra ++
+   lda ghost_release_count,x
+   cmp ghost_release_limit,x
    bcc ghost_release_next
    lda #0
    sta ghost_hold,x
ghost_release_next:
    inx
    cpx #5
    bcc ghost_release_one
    rts
ghost_release_idle:
    inc ghost_idle
    bne +
    inc ghost_idle+1
+   lda ghost_idle+1
    bne ghost_force_release
    lda ghost_idle
    cmp ghost_idle_limit
    bcc ghost_idle_done
ghost_force_release:
    lda #0
    sta ghost_idle
    sta ghost_idle+1
    ldx #2
-   lda ghost_hold,x
    bne +
    inx
    cpx #5
    bcc -
    rts
+   lda #0
    sta ghost_hold,x
ghost_idle_done:
    rts
ghost_check_elroy:
    lda ghost_hold+4
    bne ghost_idle_done
    ldy game_stage
    cpy #21
    bcc +
    ldy #20
+   lda game_dots
    cmp ghost_elroy1,y
    bcc +
    beq +
    rts
+   lda #1
    sta ghost_elroy
    lda game_dots
    cmp ghost_elroy2,y
    bcc +
    beq +
    rts
+   inc ghost_elroy
    rts
ghost_elroy1: .byte 20,30,40,40,40,50,50,50,60,60,60,80,80,80,100,100,100,100,120,120,120
ghost_elroy2: .byte 10,15,20,20,20,25,25,25,30,30,30,40,40,40,50,50,50,50,60,60,60

; Relative to the user's 33-pixel player pace: Elroy 1 = 16/16, Elroy 2 =
; 17/16. Extra pixels run through the full tile-centre decision logic.
ghost_elroy_budget:
    lda ghost_elroy
    cmp #2
    bcc +
    inc ghost_elroy_phase
    lda ghost_elroy_phase
    and #15
    sta ghost_elroy_phase
    bne +
    lda #1
    sta ghost_extra_step
+   rts

ghost_reverse_all:
    lda #0
    sta ghost_reversal
    ldx #4
ghost_reverse_loop:
    lda ghost_eyes,x
    bne ghost_reverse_next
    lda ghost_roam,x
    beq ghost_reverse_next
    lda ghost_hold,x
    bne ghost_reverse_next
    ldy actor_dir,x
    lda reverse_dir,y
    sta ghost_force,x
    lda #0
    sta ghost_planned,x
ghost_reverse_next:
    dex
    bne ghost_reverse_loop
    rts
