fruit_score_timer: .byte 0
fruit_eaten_pause:
    lda #2
    sta fruit_active
    ldx #5
    jsr hws_place
    lda fruit_kind
    clc
    adc #50
    jsr place_actor_art
    lda #1
    jsr hws_colour
    ldx #5
    jsr hws_on
    jsr sound_fruit_start
    lda power_refresh
    sta ghost_pause_frames
fruit_points_wait:
    jsr next_frame
    jsr sound_ghost_frame
    dec ghost_pause_frames
    bne fruit_points_wait
    jsr sound_ghost_stop
    ; Arcade fruit score lifetime is two seconds. The first is paused here
    ; as requested, then the score stays for another second during gameplay.
    lda power_refresh
    sta fruit_score_timer
    lda #15
    sta SID1+$18
    rts
