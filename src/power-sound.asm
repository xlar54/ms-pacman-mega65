; Arcade energizer effect $3B68: 24 00 06 08 02 00 0A 00.
; The sound driver ($2E29) adds 6 to an 8-bit pitch each 60 Hz tick,
; resets it every 8 ticks and raises the sweep's baseline by 2. This replaces
; the ordinary siren on its voice; the separate chomp voice remains audible.
; SID triangle approximates the WSG waveform; pitch contour follows the driver.
sound_power_clock: .byte 0
sound_power_left: .byte 8
sound_power_base: .byte 0
sound_power_pitch: .byte 0

sound_power_start:
    lda #0
    sta sound_power_clock
    sta sound_power_base
    sta sound_power_pitch
    lda #8
    sta sound_power_left
    lda game_power
    beq sound_power_stop
    jmp sound_power_tick

sound_power_frame:
    lda sound_power_clock
    clc
    adc #60
    sta sound_power_clock
sound_power_loop:
    lda sound_power_clock
    cmp power_refresh
    bcc sound_power_play
    sec
    sbc power_refresh
    sta sound_power_clock
    jsr sound_power_tick
    bra sound_power_loop

sound_power_tick:
    dec sound_power_left
    bne +
    lda #8
    sta sound_power_left
    lda sound_power_base
    clc
    adc #2
    sta sound_power_base
    sta sound_power_pitch
+   lda sound_power_pitch
    clc
    adc #6
    sta sound_power_pitch
sound_power_play:
    ldx sound_power_pitch
    lda sound_power_lo,x
    sta SID1+7
    lda sound_power_hi,x
    sta SID1+8
    lda #$11
    sta SID1+$0b
    rts
sound_power_stop:
    lda #0
    sta SID1+$0b
    rts
; Channel 2's WSG register starts at frequency nibble 1: pitch << (2+4).
; 96 kHz / 2^20 phase, converted to a nominal 1 MHz SID's 24-bit phase.
sound_power_lo:
    .for pitch:=0,pitch<256,pitch+=1
        .byte <round(pitch*98.304)
    .endfor
sound_power_hi:
    .for pitch:=0,pitch<256,pitch+=1
        .byte >round(pitch*98.304)
    .endfor
