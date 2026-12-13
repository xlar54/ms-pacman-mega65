; Arcade $0C0D / $9524: toggle energizers every ten 60 Hz video frames.
; Palette slot 18 belongs only to the energizer glyph. Eaten energizers become
; blank cells, so a later palette toggle cannot bring them back.
pellet_clock: .byte 0
pellet_ticks: .byte 0
pellet_visible: .byte 1
pellet_blink_init:
    lda #0
    sta pellet_clock
    sta pellet_ticks
    lda #1
    sta pellet_visible
    lda #$ff
    bra pellet_colour
pellet_blink_frame:
    lda pellet_clock
    clc
    adc #60
    sta pellet_clock
pellet_tick:
    lda pellet_clock
    cmp power_refresh
    bcc pellet_done
    sec
    sbc power_refresh
    sta pellet_clock
    inc pellet_ticks
    lda pellet_ticks
    cmp #10
    bne pellet_tick
    lda #0
    sta pellet_ticks
    lda pellet_visible
    eor #1
    sta pellet_visible
    lda #0
    ldx pellet_visible
    beq +
    lda #$ff
+   jsr pellet_colour
    bra pellet_tick
pellet_done:
    rts
pellet_colour:
    sta $d112
    sta $d212
    sta $d312
    rts
