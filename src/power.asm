; Arcade normal difficulty: mspac.asm $0068, $0796, $0861.
; Timers count at 120 Hz; $0AC3 flashes below $0100 remaining ticks,
; changing colour every 14 video frames. $1A70 resets the flash phase.
; https://github.com/BleuLlama/GameDocs/blob/master/disassemble/mspac.asm
power_durations:
    .word 720,600,480,360,240,600,240,240,120
    .word 600,240,120,120,360,120,120,0,120

power_activate:
    phx
    ldx game_stage
    cpx #18
    bcc +
    lda #0
    sta power_ticks
    sta power_ticks+1
    bra power_set_active
+   txa
    asl
    tax
    lda power_durations,x
    sta power_ticks
    lda power_durations+1,x
    sta power_ticks+1
power_set_active:
    lda #0
    ldx #4
power_reset_recovered:
    sta ghost_recovered,x
    dex
    bne power_reset_recovered
    sta power_clock
    sta power_white
    sta power_flash_counter
    sta game_power
    lda power_ticks
    ora power_ticks+1
    beq +
    inc game_power
+   jsr sound_power_start
    plx
    rts

power_update:
    lda game_power
    beq power_done
    lda power_clock
    clc
    adc #60
    sta power_clock
power_clock_loop:
    lda power_clock
    cmp power_refresh
    bcc power_done
    sec
    sbc power_refresh
    sta power_clock
    ; Two arcade logic updates per virtual video frame.
    lda power_ticks
    sec
    sbc #2
    sta power_ticks
    lda power_ticks+1
    sbc #0
    sta power_ticks+1
    ora power_ticks
    beq power_expired
    lda power_flash_counter
    bne power_count_flash
    lda #14
    sta power_flash_counter
    lda power_ticks+1
    bne power_count_flash
    lda power_white
    eor #1
    sta power_white
power_count_flash:
    dec power_flash_counter
    bra power_clock_loop
power_expired:
    lda #0
    sta game_power
    sta power_white
    sta power_flash_counter
    jsr sound_power_stop
power_done:
    rts
