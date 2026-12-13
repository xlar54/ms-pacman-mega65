; Arcade Ms. Pac-Man's two-part opening jingle, adapted for two SID voices.
; Six bytes per 60 Hz frame: frequency lo/hi and waveform/gate for each voice.
; The normal sound/movement loop waits until the full 252-frame tune completes.
intro_active: .byte 0
intro_clock: .byte 0
intro_left: .byte 0

intro_start:
    jsr sound_mute
    lda #<intro_music
    sta intro_ptr
    lda #>intro_music
    sta intro_ptr+1
    lda #0
    sta intro_clock
    sta sound_dot
    lda #252
    sta intro_left
    lda #1
    sta intro_active
    sta game_ready
    lda #15
    sta SID1+$18
    jmp intro_apply

intro_frame:
    lda intro_clock
    clc
    adc #60
    sta intro_clock
intro_tick:
    lda intro_clock
    cmp power_refresh
    bcc intro_done
    sec
    sbc power_refresh
    sta intro_clock
    dec intro_left
    beq intro_stop
    lda intro_ptr
    clc
    adc #6
    sta intro_ptr
    bcc +
    inc intro_ptr+1
+   jsr intro_apply
    bra intro_tick
intro_done:
    rts
intro_stop:
    lda #0
    sta intro_active
    jsr sound_mute
    lda #15
    sta SID1+$18
    rts

intro_apply:
    ldy #0
    lda (intro_ptr),y
    sta SID1
    iny
    lda (intro_ptr),y
    sta SID1+1
    iny
    lda (intro_ptr),y
    sta SID1+4
    iny
    lda (intro_ptr),y
    sta SID1+7
    iny
    lda (intro_ptr),y
    sta SID1+8
    iny
    lda (intro_ptr),y
    sta SID1+$0b
    rts
intro_music: .binary "gen/game/start-music.bin"
intro_music_end:
.cerror intro_music_end-intro_music != 252*6, "opening music frame count mismatch"
