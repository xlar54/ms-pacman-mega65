ghost_eyes: .fill 5,0
ghost_recovered: .fill 5,0
ghost_can_move: .byte 0
eyes_art: .byte 57,57,58,59,60

eyes_move:
    stx which_actor
    ; Two pixels per movement tick; make a new routing decision at cell centres.
    ldy #2
    sty eyes_steps
eyes_step:
    lda actor_phase,x
    bne eyes_advance
    lda ghost_eyes,x
    cmp #2
    beq eyes_enter_pen
    lda actor_x,x
    cmp #15
    bne eyes_route
    lda actor_y,x
    cmp #8
    bne eyes_route
    lda #2
    sta ghost_eyes,x
eyes_enter_pen:
    lda actor_y,x
    cmp #10
    bne +
    lda #0
    sta ghost_eyes,x
    sta ghost_roam,x
    lda #1
    sta ghost_recovered,x
    lda #DIR_UP
    sta actor_dir,x
    rts
+   lda #DIR_DOWN
    bra eyes_direction
eyes_route:
    ldy actor_y,x
    lda actor_x,x
    tax
    jsr read_cell
    and #15
    sta exits
    ldx which_actor
    ldy actor_dir,x
    lda reverse_dir,y
    tay
    lda dir_bits,y
    eor #$ff
    and exits
    beq +
    sta exits
+   lda #15
    sta ghost_target_x
    lda #8
    sta ghost_target_y
    jsr ghost_pick_direction
    ldx which_actor
eyes_direction:
    sta actor_dir,x
eyes_advance:
    jsr advance_actor
    dec eyes_steps
    bne eyes_step
    rts
eyes_steps: .byte 0
copy_extra_actors: #dma_copy extra_actors,$14c80,extra_actors_end-extra_actors
