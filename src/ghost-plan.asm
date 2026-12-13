; Queue the tile-ahead decision, applying it on arrival at that cell centre.
ghost_planned: .fill 5,0
ghost_decide:
    ldx which_actor
    lda ghost_roam,x
    beq ghost_decide_new
    lda ghost_planned,x
    beq ghost_decide_new
    tay
    lda dir_bits,y
    and exits
    beq ghost_decide_new
    tya
    rts
ghost_decide_new:
    jmp ghost_choose
ghost_plan_next:
    ldx which_actor
    lda ghost_roam,x
    beq ghost_plan_done
    lda actor_x,x
    pha
    lda actor_y,x
    pha
    lda exits
    pha
    ldy actor_dir,x
    lda actor_x,x
    clc
    adc dir_x,y
    and #31
    sta actor_x,x
    lda actor_y,x
    clc
    adc dir_y,y
    sta actor_y,x
    tay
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
+   jsr ghost_choose
    ldx which_actor
    sta ghost_planned,x
    pla
    sta exits
    pla
    sta actor_y,x
    pla
    sta actor_x,x
ghost_plan_done:
    rts
