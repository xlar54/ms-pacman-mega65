; Ms. Pac-Man's arcade death timing, from $1291..$1375 in mspac.asm.
; 120 Hz ticks: collision hold 120, first pose 60, nine poses 15 each,
; final pose 30, then blank 95. Lives are deducted only after the sequence.
; Reuse this remake's two-layer Ms. Pac-Man art for the clockwise spin.
death_stage: .byte 0
death_ticks: .byte 0
death_clock: .byte 0
death_sound_divider: .byte 0
death_durations: .byte 120,60,15,15,15,15,15,15,15,15,15,30,95
death_bows: .byte 8,4,12,0
death_bodies: .byte 10,6,14,2

death_animation:
    jsr sound_mute
    lda #0
    sta death_stage
    sta death_clock
    sta death_sound_divider
    sta sound_death
    lda #120
    sta death_ticks
death_display_frame:
    jsr next_frame
    lda death_clock
    clc
    adc #120
    sta death_clock
death_tick:
    lda death_clock
    cmp power_refresh
    bcc death_display_frame
    sec
    sbc power_refresh
    sta death_clock
    jsr death_audio_tick
    dec death_ticks
    bne death_tick
    inc death_stage
    ldx death_stage
    cpx #13
    beq death_finished
    lda death_durations,x
    sta death_ticks
    jsr death_pose
    bra death_tick
death_finished:
    ; Restore ordinary SID settings before the life/turn transition.
    jmp sound_init

death_pose:
    lda death_stage
    cmp #12
    bne +
    lda #0
    sta SPR_ENABLE
    rts
+   cmp #2
    bne +
    lda #48
    sta sound_death
    lda #15
    sta SID1+$18
+   lda death_stage
    cmp #11
    bne +
    jsr sound_mute
+   lda #$81
    sta SPR_ENABLE
    ; The player's hardware positions remain at the collision point.
    lda death_stage
    sec
    sbc #1
    and #3
    tay
    lda death_bows,y
    ldx #0
    jsr place_actor_art
    ; place_actor_art changes Y, so recover the orientation for the body.
    lda death_stage
    sec
    sbc #1
    and #3
    tay
    lda death_bodies,y
    ldx #7
    jmp place_actor_art

death_audio_tick:
    lda death_sound_divider
    eor #1
    sta death_sound_divider
    bne death_audio_done
    lda death_stage
    cmp #2
    bcc death_audio_done
    cmp #11
    bcs death_audio_done
    lda sound_death
    beq death_audio_quiet
    jmp sound_frame
death_audio_quiet:
    lda #0
    sta SID1+4
death_audio_done:
    rts
