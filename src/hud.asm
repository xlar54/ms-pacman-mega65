; One-row HUD: score at columns 3..12, reserve lives at 15/17,
; current bonus at 25, LV at 27/28 and level number at 30..32.
hud_fruit_kind: .byte 0
hud_hundreds: .byte 0
hud_tens: .byte 0
hud_ones: .byte 0

draw_hud:
    phx
    phy
    ldy #0
    jsr screen_row
    ldx #15
    lda #67
    jsr hud_cell
    ldx #17
    lda game_lives
    beq +
    sec
    sbc #1
+   cmp #10
    bcc +
    lda #9
+   clc
    adc #34
    jsr hud_cell
    ldx #25
    lda hud_fruit_kind
    cmp #7
    bcc +
    lda #0
    bra ++
+   clc
    adc #68
+   jsr hud_cell
    ldx #27
    lda #75
    jsr hud_cell
    inx
    lda #76
    jsr hud_cell
    lda #0
    sta hud_hundreds
    sta hud_tens
    lda game_stage
    clc
    adc #1
hud_count_hundreds:
    cmp #100
    bcc hud_count_tens
    sec
    sbc #100
    inc hud_hundreds
    bra hud_count_hundreds
hud_count_tens:
    cmp #10
    bcc hud_level_digits
    sec
    sbc #10
    inc hud_tens
    bra hud_count_tens
hud_level_digits:
    sta hud_ones
    ldx #30
    lda hud_hundreds
    beq +
    clc
    adc #34
+   jsr hud_cell
    inx
    lda hud_hundreds
    ora hud_tens
    beq +
    lda hud_tens
    clc
    adc #34
+   jsr hud_cell
    inx
    lda hud_ones
    clc
    adc #34
    jsr hud_cell
    ply
    plx
    rts

hud_cell:
    pha
    txa
    asl
    taz
    pla
    sta [ptr2],z
    rts
