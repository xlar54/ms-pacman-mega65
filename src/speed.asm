; User-selected pacing: player 33 px/s, normal ghosts 30.9375 px/s,
; frightened ghosts 20.625 px/s. Fractional PAL
; scheduling keeps the same movement rate per second in either video mode.
; Pellet stalls are applied by player_move. Later-level speed tables, tunnel
; speed and cornering acceleration remain native adaptations.
movement_clock: .byte 0
ghost_speed_phase: .byte 0
player_eat_pause: .byte 0

movement_frame:
    lda movement_clock
    clc
    adc #33
    sta movement_clock
movement_frame_loop:
    lda movement_clock
    cmp power_refresh
    bcc movement_frame_done
    sec
    sbc power_refresh
    sta movement_clock
    jsr player_move
    lda game_dots
    beq movement_frame_done
    jsr ghost_move
    ; A death or turn switch ends this display frame's movement immediately.
    lda game_ready
    ora swap_turn
    bne movement_frame_done
    bra movement_frame_loop
movement_frame_done:
    rts

ghost_movement_due:
    lda #15
    ldy game_power
    beq +
    lda #10
+   clc
    adc ghost_speed_phase
    cmp #16
    bcc +
    sbc #16
    sta ghost_speed_phase
    sec
    rts
+   sta ghost_speed_phase
    clc
    rts
