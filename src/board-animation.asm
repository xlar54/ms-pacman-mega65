; Arcade $0C9D/$0D08/$0DA0: held ghosts bounce vertically between
; Y=$78 and $80. Keep the visual offset separate from corridor coordinates.
pen_offset: .fill 5,4
pen_direction: .byte 4,4,3,4,4
pen_clock: .byte 0
pen_bounce_reset:
    lda #0
    sta pen_clock
    ldx #4
-   lda #4
    sta pen_offset,x
    sta pen_direction,x
    dex
    bpl -
    lda #DIR_DOWN
    sta pen_direction+2
    rts
pen_bounce_tick:
    inc pen_clock
    lda pen_clock
    and #1
    bne pen_bounce_done
    ldx #4
pen_bounce_loop:
    lda ghost_hold,x
    beq pen_bounce_next
    lda pen_offset,x
    bne +
    lda #DIR_DOWN
    sta pen_direction,x
+   lda pen_offset,x
    cmp #8
    bne +
    lda #DIR_UP
    sta pen_direction,x
+   lda pen_direction,x
    cmp #DIR_DOWN
    bne +
    inc pen_offset,x
    bra pen_bounce_next
+   dec pen_offset,x
pen_bounce_next:
    dex
    bne pen_bounce_loop
pen_bounce_done:
    rts
pen_bounce_project:
    cpx #0
    beq pen_bounce_done
    lda ghost_hold,x
    beq pen_bounce_done
    lda hws_y
    clc
    adc pen_offset,x
    sec
    sbc #4
    sta hws_y
    rts

; The door is halfway between logical columns 15 and 16. Offset house
; sprites four pixels right, blending into the outside corridor over the
; eight-pixel approach above the door. This applies in both travel directions.
pen_door_project:
    cpx #0
    beq pen_door_done
    lda ghost_roam,x
    beq pen_door_inside
    lda ghost_eyes,x
    cmp #2
    bne pen_door_done
pen_door_inside:
    lda hws_y
    sec
    sbc #71                     ; row 8 ghost origin = 8*8+7
    bcc pen_door_done
    cmp #8
    bcc +
    lda #8
+   lsr
    clc
    adc hws_x
    sta hws_x
    bcc pen_door_done
    inc hws_x+1
pen_door_done:
    rts

; Arcade $09D8-$0A0C: $54 = twenty tenths, then eight $42
; intervals (two tenths each), alternating white and the maze colours.
maze_clear_clock: .byte 0
maze_clear_ticks: .byte 0
maze_clear_phase: .byte 0
maze_saved_palette: .fill 6,0
maze_clear_animation:
    jsr sound_mute
    lda #0
    sta maze_clear_clock
    lda #120
    sta maze_clear_ticks
    jsr maze_clear_wait
    lda #1
    sta player_start_closed
    jsr draw_actors
    jsr fruit_hide
    ldx #4
-   jsr hws_off
    dex
    bne -
    ldx #1
-   lda $d110,x
    sta maze_saved_palette,x
    lda $d210,x
    sta maze_saved_palette+2,x
    lda $d310,x
    sta maze_saved_palette+4,x
    dex
    bpl -
    lda #0
    sta maze_clear_phase
maze_clear_flash:
    ldx #1
-   lda maze_clear_phase
    and #1
    bne maze_clear_restore
    lda #$ff
    sta $d110,x
    sta $d210,x
    sta $d310,x
    bra maze_clear_colour_next
maze_clear_restore:
    lda maze_saved_palette,x
    sta $d110,x
    lda maze_saved_palette+2,x
    sta $d210,x
    lda maze_saved_palette+4,x
    sta $d310,x
maze_clear_colour_next:
    dex
    bpl -
    lda #12
    sta maze_clear_ticks
    jsr maze_clear_wait
    inc maze_clear_phase
    lda maze_clear_phase
    cmp #8
    bne maze_clear_flash
    jmp sound_init
maze_clear_wait:
    jsr next_frame
    lda maze_clear_clock
    clc
    adc #60
    sta maze_clear_clock
maze_clear_tick:
    lda maze_clear_clock
    cmp power_refresh
    bcc maze_clear_wait
    sec
    sbc power_refresh
    sta maze_clear_clock
    dec maze_clear_ticks
    beq maze_clear_done
    bra maze_clear_tick
maze_clear_done:
    rts
