; Border-only FCM palette indices 16..23 follow the bulbs clockwise. Rotating
; their eight colours makes a rainbow chase without changing the title text.
title_marquee_phase: .byte 0
title_marquee_clock: .byte 0
title_marquee_refresh: .byte 60

title_marquee_init:
    lda #0
    sta title_marquee_phase
    sta title_marquee_clock
    lda #60
    bit $d06f
    bmi +
    lda #50
+   sta title_marquee_refresh
    bra title_marquee_paint

title_marquee_frame:
    lda title_marquee_clock
    clc
    adc #10
    cmp title_marquee_refresh
    bcc title_marquee_store
    sec
    sbc title_marquee_refresh
    sta title_marquee_clock
    inc title_marquee_phase
    lda title_marquee_phase
    and #7
    sta title_marquee_phase
    bra title_marquee_paint
title_marquee_store:
    sta title_marquee_clock
    rts

title_marquee_paint:
    ldx #0
title_marquee_colour:
    txa
    sec
    sbc title_marquee_phase
    and #7
    tay
    lda title_marquee_red,y
    sta $d110,x
    lda title_marquee_green,y
    sta $d210,x
    lda title_marquee_blue,y
    sta $d310,x
    inx
    cpx #8
    bne title_marquee_colour
    rts
title_marquee_red:   .byte $ff,$ff,$ff,$04,$04,$04,$0a,$ff
title_marquee_green: .byte $04,$0a,$ff,$ff,$ff,$08,$06,$06
title_marquee_blue:  .byte $04,$02,$04,$07,$ff,$ff,$ff,$0c
