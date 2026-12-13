; Arcade Ms. Pac-Man targeting ($2730..$283A), squared-distance turns
; ($2966), priority U/L/D/R, and clockwise frightened fallback ($291E).
; Coordinates are translated to this remake's 32x24 maze.
ghost_choose:
    ldx which_actor
    lda exits
    bne +
    ldy actor_dir,x
    lda reverse_dir,y
    rts
+   lda ghost_roam,x
    bne ghost_outside
    lda actor_y,x
    cmp #8
    bne ghost_gate
    inc ghost_roam,x
    bra ghost_outside
ghost_gate:
    ; House movement is scripted in the arcade: side ghosts first line up
    ; below the door, then rise. Distance steering could choose the side roof.
    lda actor_x,x
    cmp #15
    beq ghost_gate_up
    bcc ghost_gate_right
    lda #DIR_LEFT
    rts
ghost_gate_right:
    lda #DIR_RIGHT
    rts
ghost_gate_up:
    lda #DIR_UP
    rts
ghost_outside:
    lda ghost_recovered,x
    bne ghost_normal
    lda game_power
    beq ghost_normal
    jmp ghost_fright_choice
ghost_normal:
    jsr ghost_target
    jmp ghost_pick_direction

ghost_target:
    ldx which_actor
    lda ghost_period
    bne ghost_chase
    cpx #3
    beq ghost_bottom_right
    cpx #4
    beq ghost_bottom_left
    cpx #1
    bne ghost_random_corner
    lda ghost_elroy
    bne ghost_chase
ghost_random_corner:
    ; Arcade samples the Z80 refresh register. CIA timing supplies native entropy.
    lda $dc04
    eor game_frame
    and #3
    sta ghost_corner_index
    lda game_layout
    asl
    asl
    clc
    adc ghost_corner_index
    tay
    lda ghost_random_x,y
    sta ghost_target_x
    lda ghost_random_y,y
    sta ghost_target_y
    rts
ghost_bottom_right:
    lda #31
    bra ghost_bottom
ghost_bottom_left:
    lda #0
ghost_bottom:
    sta ghost_target_x
    lda #26
    sta ghost_target_y
    rts
ghost_chase:
    lda actor_x
    sta ghost_target_x
    lda actor_y
    sta ghost_target_y
    cpx #1
    beq ghost_target_done
    cpx #2
    beq ghost_pinky
    cpx #3
    beq ghost_inky
    lda actor_x,x
    sta ghost_candidate_x
    lda actor_y,x
    sta ghost_candidate_y
    jsr ghost_distance
    lda ghost_score+1
    bne ghost_target_done
    lda ghost_score
    cmp #64
    bcc ghost_bottom_left
ghost_target_done:
    rts
ghost_pinky:
    ldy actor_dir
    lda actor_x
    clc
    adc ghost_ahead4_x,y
    sta ghost_target_x
    lda actor_y
    clc
    adc ghost_ahead4_y,y
    sta ghost_target_y
    rts
ghost_inky:
    ldy actor_dir
    lda actor_x
    clc
    adc ghost_ahead2_x,y
    asl
    sec
    sbc actor_x+1
    sta ghost_target_x
    lda actor_y
    clc
    adc ghost_ahead2_y,y
    asl
    sec
    sbc actor_y+1
    sta ghost_target_y
    rts

ghost_pick_direction:
    lda #$ff
    sta ghost_best_score
    sta ghost_best_score+1
    lda #0
    sta ghost_choice_index
    sta ghost_best_dir
ghost_try_direction:
    ldy ghost_choice_index
    lda ghost_priority,y
    tay
    lda dir_bits,y
    and exits
    beq ghost_try_next
    sty ghost_candidate_dir
    ldx which_actor
    lda actor_x,x
    clc
    adc dir_x,y
    sta ghost_candidate_x
    lda actor_y,x
    clc
    adc dir_y,y
    sta ghost_candidate_y
    jsr ghost_distance
    lda ghost_score+1
    cmp ghost_best_score+1
    bcc ghost_better_direction
    bne ghost_try_next
    lda ghost_score
    cmp ghost_best_score
    bcs ghost_try_next
ghost_better_direction:
    lda ghost_score
    sta ghost_best_score
    lda ghost_score+1
    sta ghost_best_score+1
    lda ghost_candidate_dir
    sta ghost_best_dir
ghost_try_next:
    inc ghost_choice_index
    lda ghost_choice_index
    cmp #4
    bcc ghost_try_direction
    lda ghost_best_dir
    rts

ghost_distance:
    lda ghost_target_x
    sec
    sbc ghost_candidate_x
    bpl +
    eor #$ff
    inc a
+   tax
    lda ghost_square_lo,x
    sta ghost_score
    lda ghost_square_hi,x
    sta ghost_score+1
    lda ghost_target_y
    sec
    sbc ghost_candidate_y
    bpl +
    eor #$ff
    inc a
+   tax
    lda ghost_square_lo,x
    clc
    adc ghost_score
    sta ghost_score
    lda ghost_square_hi,x
    adc ghost_score+1
    sta ghost_score+1
    rts

ghost_fright_choice:
    jsr ghost_rng
    sta ghost_random_direction
ghost_fright_try:
    ldy ghost_random_direction
    lda ghost_arcade_dirs,y
    tay
    lda dir_bits,y
    and exits
    bne ghost_fright_done
    inc ghost_random_direction
    lda ghost_random_direction
    and #3
    sta ghost_random_direction
    bra ghost_fright_try
ghost_fright_done:
    tya
    rts

ghost_rng:
    ; Arcade recurrence n=(5*n+1)&$1fff with a read-only two-bit lookup.
    ; The native lookup replaces arcade program-ROM bytes, without a ROM file.
    lda ghost_rng_state
    sta tmp0
    lda ghost_rng_state+1
    sta tmp1
    asl ghost_rng_state
    rol ghost_rng_state+1
    asl ghost_rng_state
    rol ghost_rng_state+1
    lda ghost_rng_state
    clc
    adc tmp0
    sta ghost_rng_state
    lda ghost_rng_state+1
    adc tmp1
    and #$1f
    sta ghost_rng_state+1
    inc ghost_rng_state
    bne +
    inc ghost_rng_state+1
    lda ghost_rng_state+1
    and #$1f
    sta ghost_rng_state+1
+   lda ghost_rng_state
    and #3
    sta ghost_random_direction
    lda ghost_rng_state
    sta ptr1
    lda ghost_rng_state+1
    sta ptr1+1
    lsr ptr1+1
    ror ptr1
    lsr ptr1+1
    ror ptr1
    lda ptr1
    clc
    adc #<ghost_random_bits
    sta ptr1
    lda ptr1+1
    adc #>ghost_random_bits
    sta ptr1+1
    ldy #0
    lda (ptr1),y
    ldy ghost_random_direction
    beq ghost_rng_done
ghost_rng_shift:
    lsr
    lsr
    dey
    bne ghost_rng_shift
ghost_rng_done:
    and #3
    rts

ghost_target_x: .byte 0
ghost_target_y: .byte 0
ghost_candidate_x: .byte 0
ghost_candidate_y: .byte 0
ghost_candidate_dir: .byte 0
ghost_choice_index: .byte 0
ghost_best_dir: .byte 0
ghost_score: .word 0
ghost_best_score: .word 0
ghost_corner_index: .byte 0
ghost_rng_state: .word 0
ghost_random_direction: .byte 0
ghost_priority: .byte DIR_UP,DIR_LEFT,DIR_DOWN,DIR_RIGHT
ghost_arcade_dirs: .byte DIR_RIGHT,DIR_DOWN,DIR_LEFT,DIR_UP
; Preserve the arcade's upward-facing overflow in Pinky and Inky's targets.
ghost_ahead4_x: .char 0,4,-4,0,-4
ghost_ahead4_y: .char 0,0,0,4,-4
ghost_ahead2_x: .char 0,2,-2,0,-2
ghost_ahead2_y: .char 0,0,0,2,-2
ghost_random_x: .byte 29,2,31,0, 29,2,31,0, 15,29,2,31, 29,31,2,0
ghost_random_y: .char -3,-3,26,26, -3,-3,26,26, 26,-3,-3,26, -3,26,-3,26
ghost_square_lo:
    .for n:=0,n<256,n+=1
        .byte <(n*n)
    .endfor
ghost_square_hi:
    .for n:=0,n<256,n+=1
        .byte >(n*n)
    .endfor
ghost_random_bits: .binary "gen/game/ghost-random.bin"
