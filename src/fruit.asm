; Moving bonus: original spawn counts, 16 authored junction paths, sprites and awards.
; Selection draws from the current game tick (not a byte-identical C64 RNG).
FRUIT_RAM = $14880
fruit_check_spawn:
    lda fruit_active
    bne fruit_check_done
    lda game_dots
    cmp #150
    beq fruit_spawn
    cmp #60
    bne fruit_check_done
fruit_spawn:
    lda game_frame
    eor game_score
    and #3
    sta fruit_phase
    lda game_layout
    asl
    asl
    ora fruit_phase
    asl
    tax
    clc
    lda fruit_offsets,x
    adc #<fruit_paths
    sta fruit_ptr
    lda fruit_offsets+1,x
    adc #>fruit_paths
    sta fruit_ptr+1
    ldy #0
    lda (fruit_ptr),y
    sta fruit_x
    iny
    lda (fruit_ptr),y
    sta fruit_y
    iny
    sty fruit_progress
    lda #0
    sta fruit_phase
    ldx game_stage
    cpx #7
    bcc fruit_kind_ready
    lda game_frame
    and #7
    cmp #7
    bcc +
    lda #0
+
    tax
fruit_kind_ready:
    stx fruit_kind
    stx hud_fruit_kind
    lda #1
    sta fruit_active
    inc fruit_spawns
    jsr draw_hud
fruit_check_done:
    rts

fruit_hide:
    lda #0
    sta fruit_active
    ldx #5
    jsr hws_off
    inx
    jmp hws_off

fruit_frame:
    lda fruit_active
    bne +
    rts
+   cmp #2
    bne +
    dec fruit_score_timer
    beq fruit_points_expired
    rts
fruit_points_expired:
    jmp fruit_hide
+   lda fruit_phase
    clc
    adc #$50
    sta fruit_phase
    bcc draw_fruit
    ldy fruit_progress
    lda (fruit_ptr),y
    cmp #$ff
    beq fruit_vanish
    cmp fruit_x
    beq fruit_step_y
    bcc fruit_step_left
    inc fruit_x
    bra draw_fruit
fruit_step_left:
    dec fruit_x
    bra draw_fruit
fruit_step_y:
    iny
    lda (fruit_ptr),y
    cmp fruit_y
    beq fruit_at_node
    bcc fruit_step_up
    inc fruit_y
    bra draw_fruit
fruit_step_up:
    dec fruit_y
    bra draw_fruit
fruit_at_node:
    iny
    sty fruit_progress
    bra draw_fruit
fruit_vanish:
    jmp fruit_hide

draw_fruit:
    lda #0
    sta hws_x+1
    sta hws_y+1
    lda fruit_x
    clc
    adc #26
    sta hws_x
    bcc +
    inc hws_x+1
+   lda hws_x
    clc
    adc #3
    sta fruit_hit_x
    lda fruit_y
    clc
    adc #6
    sta fruit_hit_y
    lda game_frame
    lsr
    lsr
    and #3
    tay
    lda fruit_bob,y
    clc
    adc fruit_hit_y
    sta hws_y

    jsr fruit_hit_test
    lda fruit_active
    cmp #1
    bne fruit_render_done
    ldx #5
    jsr fruit_draw_layer
    ldx #6
    jsr fruit_draw_layer
fruit_render_done:
    rts

fruit_draw_layer:
    stx fruit_layer
    jsr hws_place
    lda fruit_kind
    asl
    ldx fruit_layer
    cpx #5
    beq +
    inc a
+   tay
    lda fruit_meta,y
    jsr hws_colour
    tya
    clc
    adc #2                        ; $14880, indexed as $14800 + (n+2)*64
    pha
    lsr
    lsr
    clc
    adc #$48
    tay
    pla
    asl
    asl
    asl
    asl
    asl
    asl
    ldz #1
    jsr hws_shape_far
    ldx fruit_layer
    jmp hws_on

fruit_hit_test:
    ; Ignore sprite projections outside the original active area.
    lda fruit_x
    cmp #8
    bcc fruit_no_hit
    cmp #240
    bcs fruit_no_hit
    lda hws_x
    sta collision_x
    lda hws_x+1
    sta collision_x+1
    lda hws_y
    sta collision_y
    jsr sprite_overlap
    bcc fruit_no_hit
    ; Remove both fruit layers before HUD writes or the score-display pause.
    jsr fruit_hide
    ldx fruit_kind
    lda fruit_meta+16,x
    sed
    clc
    adc game_score+1
    sta game_score+1
    lda game_score+2
    adc #0
    sta game_score+2
    cld
    jsr draw_score
    jmp fruit_eaten_pause
fruit_no_hit:
    rts

copy_fruit_actors: #dma_copy fruit_actors,FRUIT_RAM,fruit_actors_end-fruit_actors
fruit_bob: .byte 0,1,2,1
fruit_active: .byte 0
fruit_kind: .byte 0
fruit_progress: .byte 0
fruit_phase: .byte 0
fruit_x: .byte 0
fruit_y: .byte 0
fruit_hit_y: .byte 0
fruit_hit_x: .byte 0
fruit_layer: .byte 0
fruit_spawns: .byte 0
pac_screen_x: .byte 0
pac_screen_hi: .byte 0
pac_screen_y: .byte 0
