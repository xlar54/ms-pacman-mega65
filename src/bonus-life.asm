; Arcade default: one bonus at 10,000 per player, once per game.
; Each score source calls draw_score, so jumps across the threshold count too.
bonus_awarded: .byte 0,0
bonus_check:
    phx
    phy
    ldx player_index
    lda bonus_awarded,x
    bne bonus_check_done
    lda game_lives
    beq bonus_check_done
    lda game_score+2           ; packed BCD: high byte is tens of thousands
    beq bonus_check_done
    lda #1
    sta bonus_awarded,x
    inc game_lives
    lda game_lives
    sta player_lives,x
    jsr draw_hud
    jsr bonus_sound_start
bonus_check_done:
    ply
    plx
    rts

; Short native SID bonus chime, four ascending notes over 32 virtual frames.
; Voice three takes priority over the fruit's ambient bounce while playing.
bonus_sound_left: .byte 0
bonus_sound_clock: .byte 0
bonus_sound_start:
    lda #32
    sta bonus_sound_left
    lda #0
    sta bonus_sound_clock
    rts
bonus_sound_frame:
    lda bonus_sound_left
    beq bonus_sound_done
    lda bonus_sound_clock
    clc
    adc #60
    sta bonus_sound_clock
bonus_sound_tick:
    lda bonus_sound_clock
    cmp power_refresh
    bcc bonus_sound_note
    sec
    sbc power_refresh
    sta bonus_sound_clock
    dec bonus_sound_left
    bne bonus_sound_tick
    lda #0
    sta SID1+$12
    rts
bonus_sound_note:
    lda #32
    sec
    sbc bonus_sound_left
    lsr
    lsr
    lsr
    tax
    lda bonus_note_lo,x
    sta SID1+$0e
    lda bonus_note_hi,x
    sta SID1+$0f
    lda #0
    sta SID1+$13
    lda #$f0
    sta SID1+$14
    lda #$11
    sta SID1+$12
bonus_sound_done:
    rts
bonus_note_lo: .byte $4b,$28,$61,$96
bonus_note_hi: .byte $22,$2b,$33,$44
