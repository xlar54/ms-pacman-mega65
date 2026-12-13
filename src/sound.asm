; Native SID voices. The chomp/roam/bonus ramp values are from the C64 data
; ($804b/$805b/$8092); VIC-IV frame pacing replaces the original busy loop.
; The new-game READY jingle is played separately by intro-music.asm.
sound_mute:
    lda #0
    sta SID1+$04
    sta SID1+$0b
    sta SID1+$12
    sta SID1+$18
    rts

sound_init:
    jsr sound_mute
    lda #0
    sta sound_dot
    sta sound_death
    sta bonus_sound_left
    ldx #2
-   ldy sid_offsets,x
    lda #0
    sta SID1+0,y
    sta SID1+2,y
    sta SID1+5,y
    lda #8
    sta SID1+3,y
    lda #$f0
    sta SID1+6,y
    dex
    bpl -
    lda #15
    sta SID1+$18
    rts

sound_frame:
    lda #0
    sta SID1+$04
    sta SID1+$0b
    sta SID1+$12
    lda sound_death
    beq normal_sound
    dec sound_death
    clc
    adc #$30
    sta SID1+$01
    lda #$41
    sta SID1+$04
    rts
normal_sound:
    lda game_ready
    bne sound_done
    lda sound_dot
    beq +
    dec sound_dot
    ldx sound_dot
    lda sid_ramps,x
    sta SID1+$01
    lda #$41
    sta SID1+$04
+   lda game_power
    beq sound_normal_roam
    jsr sound_power_frame
    bra sound_fruit_ambient
sound_normal_roam:
    lda game_frame
    and #15
    tax
    lda roam_step,x
    tax
    lda sid_ramps+16,x
    sta SID1+$08
    lda #$41
    sta SID1+$0b
sound_fruit_ambient:
    jsr bonus_sound_frame
    lda bonus_sound_left
    bne sound_done
    lda fruit_active
    beq sound_done
    lda game_frame
    lsr
    lsr
    and #7
    tax
    lda bounce_freq,x
    beq sound_done
    sta SID1+$0f
    lda #$21
    sta SID1+$12
sound_done:
    rts

sid_offsets: .byte 0,7,14
sid_ramps: .binary "gen/game/sid-ramps.bin"
roam_step: .byte 11,11,10,9,8,7,6,5,4,3,2,1,0,1,2,3
bounce_freq: .byte 0,0,0,4,0,0,0,4
sound_dot: .byte 0
sound_death: .byte 0
