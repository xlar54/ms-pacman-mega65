; Arcade $1235: replace eaten ghost by cyan point value, hide Ms. Pac-Man,
; and wait for timed task $4A (ten tenths of a second). Gameplay and the
; frightened countdown stop. Returning eyes become visible after the pause.
ghost_popup_art: .byte 28
ghost_pause_frames: .byte 0

ghost_eaten_pause:
    phx
    ; Reuse the eaten ghost's sprite, retaining its exact screen position.
    lda l_hws_bit,x
    trb SPR_MC
    lda ghost_popup_art
    jsr place_actor_art
    lda #3
    jsr hws_colour
    ldx #0
    jsr hws_off
    ldx #7
    jsr hws_off
    lda power_refresh
    sta ghost_pause_frames
    jsr sound_ghost_start
ghost_points_wait:
    jsr next_frame
    jsr sound_ghost_frame
    dec ghost_pause_frames
    bne ghost_points_wait
    jsr sound_ghost_stop
    lda #$1e
    sta SPR_MC
    jsr draw_actors
    plx
    rts
