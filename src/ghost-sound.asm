; SID adaptation of the arcade's rising ghost-eaten warp. A triangle voice
; sweeps exponentially from about 180 to 1800 Hz over 0.4 seconds, then stays
; silent for the remainder of the point-display pause. Independent 60 Hz
; scheduling preserves effect duration in PAL and NTSC.
sound_ghost_clock: .byte 0
sound_ghost_step: .byte 0
sound_pickup_kind: .byte 0
sound_ghost_start:
    jsr sound_mute
    lda #0
    sta sound_dot
    sta sound_ghost_clock
    sta sound_ghost_step
    sta sound_pickup_kind
    lda #15
    sta SID1+$18
    lda #0
    sta SID1+$13
    lda #$f0
    sta SID1+$14
    jsr sound_ghost_pitch
    lda #$11
    sta SID1+$12
    rts

sound_ghost_frame:
    lda sound_ghost_step
    cmp #24
    bcs sound_ghost_done
    lda sound_ghost_clock
    clc
    adc #60
    sta sound_ghost_clock
sound_ghost_tick:
    lda sound_ghost_clock
    cmp power_refresh
    bcc sound_ghost_done
    sec
    sbc power_refresh
    sta sound_ghost_clock
    inc sound_ghost_step
    lda sound_ghost_step
    cmp #24
    bcs sound_ghost_stop
    jsr sound_ghost_pitch
    bra sound_ghost_tick
sound_ghost_done:
    rts
sound_ghost_stop:
    lda #0
    sta SID1+$12
    rts
sound_ghost_pitch:
    lda sound_ghost_step
    asl
    tax
    lda sound_pickup_kind
    bne sound_fruit_pitch
    lda sound_ghost_frequencies,x
    sta SID1+$0e
    lda sound_ghost_frequencies+1,x
    sta SID1+$0f
    rts
sound_fruit_start:
    jsr sound_ghost_start
    lda #1
    sta sound_pickup_kind
    lda #$41
    sta SID1+$12
    jmp sound_ghost_pitch
sound_fruit_pitch:
    lda sound_fruit_frequencies,x
    sta SID1+$0e
    lda sound_fruit_frequencies+1,x
    sta SID1+$0f
    rts
sound_fruit_frequencies:
    .word 26844,25501,24159,22817,21475,20133,18790,17448
    .word 16106,14764,13422,12080,20133,19126,18119,17113
    .word 16106,15099,14093,13086,12080,11073,10066,9060
sound_ghost_frequencies:
    .word 3020,3338,3689,4078,4507,4982,5506,6086
    .word 6727,7435,8218,9084,10040,11097,12266,13557
    .word 14985,16562,18306,20234,22364,24719,27322,30199
